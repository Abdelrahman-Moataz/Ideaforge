import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

/// Supabase settings come from build-time defines, so no key lives in the repo:
///   flutter build web --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// Only the publishable (client) key belongs here, never a service_role key.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL',
    defaultValue: 'https://jvqjgymftnohgbbcxkoo.supabase.co');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

class Cloud {
  static bool get enabled => supabaseKey.isNotEmpty;
  static SupabaseClient get client => Supabase.instance.client;
  static User? get user => enabled ? client.auth.currentUser : null;

  static Future<void> init() async {
    if (!enabled) return;
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }

  static Future<void> signIn(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  /// Returns true when the new account is signed in right away (email
  /// confirmation turned off); false when a confirmation email was sent.
  static Future<bool> signUp(String email, String password) async {
    final res = await client.auth.signUp(email: email.trim(), password: password);
    return res.session != null;
  }

  static Future<void> resendConfirmation(String email) =>
      client.auth.resend(type: OtpType.signup, email: email.trim());

  static Future<void> resetPassword(String email) =>
      client.auth.resetPasswordForEmail(email.trim());

  static Future<void> signOut() => client.auth.signOut();

  static Future<List<Idea>> list(String userId) async {
    final rows = await client.from('ideas').select().eq('user_id', userId);
    return (rows as List).map((r) => Idea.fromCloud(Map<String, dynamic>.from(r))).toList();
  }

  static Future<void> upsert(String userId, Idea idea) =>
      client.from('ideas').upsert(idea.toCloud(userId));

  static Future<void> delete(String userId, String id) =>
      client.from('ideas').delete().eq('id', id).eq('user_id', userId);

  /// Uploads local ideas the cloud does not have yet and pulls cloud ideas the
  /// device does not have. Nothing is ever deleted by this step.
  static Future<List<Idea>> sync(String userId, List<Idea> local) async {
    final remote = await list(userId);
    final remoteIds = remote.map((i) => i.id).toSet();
    // Push every local idea so the account always holds the latest local edits.
    for (final i in local) {
      await upsert(userId, i);
    }
    final localIds = local.map((i) => i.id).toSet();
    return [...local, ...remote.where((i) => !localIds.contains(i.id))];
  }

  static const _coachPersona =
      "You are SeedRoad's practical startup idea coach. Be clear, constructive, specific and realistic. "
      "Separate assumptions from known facts. Do not claim to have verified current market data. "
      "Follow the output format the user asks for exactly.";

  /// Backup AI used when the main AI service is unavailable.
  static Future<String> _askBackup(String prompt, String ideaContext) async {
    final user = ideaContext.isEmpty ? prompt : 'Idea context:\n$ideaContext\n\nUser request:\n$prompt';
    final res = await http
        .post(Uri.parse('https://text.pollinations.ai/openai'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': 'openai',
              'max_tokens': 3000,
              'messages': [
                {'role': 'system', 'content': _coachPersona},
                {'role': 'user', 'content': user},
              ],
            }))
        .timeout(const Duration(seconds: 75));
    if (res.statusCode != 200) throw Exception('backup ${res.statusCode}');
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    final c = data['choices']?[0]?['message']?['content'];
    final text = c is String ? c.trim() : '';
    if (text.isEmpty) throw Exception('backup empty');
    return text;
  }

  /// Main AI service first (one quick try), then the backup AI.
  static Future<String> askCoach(String prompt, String ideaContext, {int tries = 3}) async {
    try {
      final res = await client.functions
          .invoke('idea-coach', body: {'prompt': prompt, 'ideaContext': ideaContext});
      final data = res.data;
      final text = data is Map ? (data['text'] ?? '').toString() : '';
      if (text.trim().isNotEmpty) return text;
    } catch (_) {}
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _askBackup(prompt, ideaContext);
      } catch (_) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    throw Exception('The AI is busy right now. Please try again in a moment.');
  }

  /// Asks the AI for a tailored task list. Returns null if nothing usable came back.
  /// The server caps reply length, so a half-finished JSON list is salvaged
  /// object by object instead of being thrown away.
  static Future<List<RoadmapTask>?> generateTasks(Idea idea) async {
    try {
      final text = await askCoach(
          'Create an execution plan for this idea. Return ONLY a JSON array (no markdown, no text before or after) of 6 objects with keys "title" (max 7 words, starts with a verb) and "description" (one short sentence, max 16 words, concrete, with a number or a deliverable). Order them from first to last. Tailor them to the idea, its stage and its goal.',
          idea.aiContext);
      final re = RegExp(
          r'\{\s*"title"\s*:\s*"((?:[^"\\]|\\.)*)"\s*,\s*"description"\s*:\s*"((?:[^"\\]|\\.)*)"\s*\}');
      String dec(String raw) {
        try {
          return (jsonDecode('"$raw"') as String).trim();
        } catch (_) {
          return raw.trim();
        }
      }
      final tasks = re
          .allMatches(text)
          .map((m) => RoadmapTask(title: dec(m.group(1)!), description: dec(m.group(2)!)))
          .where((t) => t.title.isNotEmpty)
          .take(10)
          .toList();
      return tasks.length >= 3 ? tasks : null;
    } catch (_) {
      return null;
    }
  }

  /// Asks the AI to check an idea. Compact flat JSON so a capped reply still parses.
  static Future<Validation?> validate(Idea idea) async {
    for (var attempt = 0; attempt < 6; attempt++) {
      try {
        final text = await askCoach(
            'Rate this startup idea critically. Reply ONLY with JSON: {"verdict":"Refine","summary":"..","s_problem":6,"s_market":7,"s_competition":4,"s_feasibility":6,"s_money":5,"r_problem":"..","r_market":"..","r_competition":"..","r_feasibility":"..","r_money":"..","competitors":["Name: gap"],"risks":["..",".."],"experiment":".."} Verdict Go/Refine/Pivot. Scores 1-10 (competition: high means lots of room). Real competitors only. Short strings.',
            idea.checkContext,
            tries: 1);
        final v = Validation.parse(text);
        if (v != null) return v;
      } catch (_) {}
    }
    return null;
  }

  // ---- saved AI conversations (table coach_history, see supabase/coach_history.sql)
  static Future<List<HistoryItem>> historyList(String userId) async {
    final rows = await client
        .from('coach_history')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(200);
    return (rows as List).map((r) => HistoryItem.fromCloud(Map<String, dynamic>.from(r))).toList();
  }

  static Future<void> historyInsert(String userId, HistoryItem h) =>
      client.from('coach_history').upsert(h.toCloud(userId));

  static Future<void> historyDelete(String userId, String id) =>
      client.from('coach_history').delete().eq('id', id).eq('user_id', userId);
}
