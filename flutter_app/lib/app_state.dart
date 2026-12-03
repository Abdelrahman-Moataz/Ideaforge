import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud.dart';
import 'models.dart';

/// Local-first store: ideas always live on the device (shared_preferences,
/// browser storage on web). When signed in, they are also synced to Supabase.
class AppState extends ChangeNotifier {
  static const _key = 'ideas';
  List<Idea> ideas = [];
  bool ready = false;
  bool guest = false;
  String cloudMessage = '';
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
    _sort();
    ready = true;
    notifyListeners();
    if (signedIn) await syncCloud();
  }

  void _sort() => ideas.sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> _persist() async {
    await _prefs.setString(_key, encodeIdeas(ideas));
    notifyListeners();
  }

  Future<void> syncCloud() async {
    final u = Cloud.user;
    if (u == null) return;
    try {
      ideas = await Cloud.sync(u.id, ideas);
      _sort();
      cloudMessage = 'Synced with your account.';
      await _persist();
    } catch (e) {
      cloudMessage = 'Cloud sync failed. Your ideas are safe on this device.';
      notifyListeners();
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
