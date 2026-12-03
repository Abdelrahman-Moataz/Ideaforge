import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud.dart';
import 'models.dart';
import 'notifier.dart';

/// Local-first store: ideas always live on the device (shared_preferences,
/// browser storage on web). When signed in, they are also synced to Supabase.
class AppState extends ChangeNotifier {
  static const _key = 'ideas';
  List<Idea> ideas = [];
  bool ready = false;
  bool guest = false;
  String cloudMessage = '';
  List<HistoryItem> history = [];
  String historyNote = '';
  static const _hKey = 'history';
  late SharedPreferences _prefs;

  bool get signedIn => Cloud.user != null;
  String get email => Cloud.user?.email ?? '';
  bool get needsAuth => Cloud.enabled && !signedIn && !guest;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        ideas = decodeIdeas(raw);
      } catch (_) {}
    }
    final hraw = _prefs.getString(_hKey);
    if (hraw != null) {
      try {
        history = (jsonDecode(hraw) as List).map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e))).toList();
      } catch (_) {}
    }
    _sort();
    ready = true;
    notifyListeners();
    if (signedIn) await syncCloud();
  }

  void _sort() => ideas.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> _persist() async {
    await _prefs.setString(_key, encodeIdeas(ideas));
    notifyListeners();
    Notifier.sync(ideas);
  }

  Future<void> syncCloud() async {
    final u = Cloud.user;
    if (u == null) return;
    try {
      ideas = await Cloud.sync(u.id, ideas);
      _sort();
      cloudMessage = 'Synced with your account.';
      await _persist();
      await _syncHistory(u.id);
    } catch (e) {
      cloudMessage = 'Cloud sync failed. Your ideas are safe on this device.';
      notifyListeners();
    }
  }

  Future<void> _persistHistory() async {
    history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _prefs.setString(_hKey, jsonEncode(history.map((h) => h.toJson()).toList()));
    notifyListeners();
  }

  Future<void> _syncHistory(String userId) async {
    try {
      final remote = await Cloud.historyList(userId);
      final remoteIds = remote.map((h) => h.id).toSet();
      for (final h in history.where((h) => !remoteIds.contains(h.id))) {
        await Cloud.historyInsert(userId, h);
      }
      final localIds = history.map((h) => h.id).toSet();
      history = [...history, ...remote.where((h) => !localIds.contains(h.id))];
      historyNote = '';
      await _persistHistory();
    } catch (_) {
      historyNote = 'History is saved on this device. To also save it to your account, run supabase/coach_history.sql once in the Supabase SQL editor.';
      notifyListeners();
    }
  }

  Future<void> addHistory(HistoryItem h) async {
    history.insert(0, h);
    await _persistHistory();
    final u = Cloud.user;
    if (u != null) {
      try {
        await Cloud.historyInsert(u.id, h);
        historyNote = '';
      } catch (_) {
        historyNote = 'History is saved on this device. To also save it to your account, run supabase/coach_history.sql once in the Supabase SQL editor.';
      }
      notifyListeners();
    }
  }

  Future<void> deleteHistory(String id) async {
    history.removeWhere((h) => h.id == id);
    await _persistHistory();
    final u = Cloud.user;
    if (u != null) {
      try {
        await Cloud.historyDelete(u.id, id);
      } catch (_) {}
    }
  }

  Future<void> save(Idea idea) async {
    final i = ideas.indexWhere((x) => x.id == idea.id);
    if (i >= 0) {
      ideas[i] = idea;
    } else {
      ideas.insert(0, idea);
    }
    _sort();
    await _persist();
    final u = Cloud.user;
    if (u != null) {
      try {
        await Cloud.upsert(u.id, idea);
      } catch (_) {
        cloudMessage = 'Saved on this device. Cloud sync will retry at next sign-in.';
      }
    }
  }

  Future<void> toggleTask(Idea idea, String taskId, bool done) => save(idea.withTasks(
      idea.tasks.map((t) => t.id == taskId ? t.copyWith(done: done) : t).toList()));

  Future<void> delete(String id) async {
    ideas.removeWhere((x) => x.id == id);
    await _persist();
    final u = Cloud.user;
    if (u != null) {
      try {
        await Cloud.delete(u.id, id);
      } catch (_) {}
    }
  }

  Future<void> signIn(String email, String password) async {
    await Cloud.signIn(email, password);
    guest = false;
    notifyListeners();
    await syncCloud();
  }

  Future<bool> signUp(String email, String password) async {
    final inNow = await Cloud.signUp(email, password);
    if (inNow) {
      await signIn(email, password);
    }
    return inNow;
  }

  void continueAsGuest() {
    guest = true;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (signedIn) await Cloud.signOut();
    guest = false;
    notifyListeners();
  }
}

extension TaskEdits on AppState {
  Future<void> addTask(Idea idea, String title, {int? dueAt}) =>
      save(idea.withTasks([...idea.tasks, RoadmapTask(title: title, dueAt: dueAt)]));

  Future<void> removeTask(Idea idea, String taskId) =>
      save(idea.withTasks(idea.tasks.where((t) => t.id != taskId).toList()));

  Future<void> setDue(Idea idea, String taskId, int? dueAt) => save(idea.withTasks(
      idea.tasks.map((t) => t.id == taskId ? t.copyWith(dueAt: dueAt, clearDue: dueAt == null) : t).toList()));
}
