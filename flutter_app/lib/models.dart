import 'dart:convert';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class RoadmapTask {
  final String id;
  final String title;
  final String description;
  final bool done;
  final int? dueAt; // ms since epoch, local midnight of the due day
  final int? doneAt; // ms since epoch when it was ticked off
  RoadmapTask({String? id, required this.title, this.description = '', this.done = false, this.dueAt, this.doneAt})
      : id = id ?? _uuid.v4();

  RoadmapTask copyWith({bool? done, int? dueAt, bool clearDue = false}) => RoadmapTask(
      id: id,
      title: title,
      description: description,
      done: done ?? this.done,
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      doneAt: done == null ? doneAt : (done ? DateTime.now().millisecondsSinceEpoch : null));

  bool get overdue {
    if (done || dueAt == null) return false;
    final n = DateTime.now();
    return dueAt! < DateTime(n.year, n.month, n.day).millisecondsSinceEpoch;
  }

  /// Days until due (negative when late); null when no due date.
  int? get daysLeft {
    if (dueAt == null) return null;
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final d = DateTime.fromMillisecondsSinceEpoch(dueAt!);
    return DateTime(d.year, d.month, d.day).difference(today).inDays;
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'description': description, 'done': done,
        if (dueAt != null) 'dueAt': dueAt,
        if (doneAt != null) 'doneAt': doneAt,
      };

  factory RoadmapTask.fromJson(Map<String, dynamic> j) => RoadmapTask(
        id: (j['id'] ?? _uuid.v4()).toString(),
        title: (j['title'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        done: j['done'] == true,
        dueAt: (j['dueAt'] as num?)?.toInt(),
        doneAt: (j['doneAt'] as num?)?.toInt(),
      );
}

List<RoadmapTask> starterTasks() => [
      RoadmapTask(title: 'Define the target customer', description: 'Describe who experiences the problem and when.'),
      RoadmapTask(title: 'Review existing alternatives', description: 'List competitors and current workarounds.'),
      RoadmapTask(title: 'Interview 5 potential customers', description: 'Ask about current behavior, pain points, and willingness to pay.'),
      RoadmapTask(title: 'Write a clear value proposition', description: 'Explain who you help, which problem you solve, and how.'),
      RoadmapTask(title: 'Choose the smallest testable version', description: 'Define the minimum scope needed to test the main assumption.'),
      RoadmapTask(title: 'Run a small pilot', description: 'Test with real users and record what you learn.'),
    ];

class Idea {
  final String id;
  final String name;
  final String problem;
  final String audience;
  final String solution;
  final String category;
  final int createdAt;
  final String stage;
  final List<RoadmapTask> tasks;
  final String notes;

  Idea({
    String? id,
    required this.name,
    required this.problem,
    this.audience = '',
    this.solution = '',
    this.category = 'Other',
    int? createdAt,
    this.stage = 'Captured',
    List<RoadmapTask>? tasks,
    this.notes = '',
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch,
        tasks = tasks ?? starterTasks();

  int get progress =>
      tasks.isEmpty ? 0 : tasks.where((t) => t.done).length * 100 ~/ tasks.length;

  Idea withTasks(List<RoadmapTask> t) => copyWith(tasks: t);

  Idea copyWith({
    String? name, String? problem, String? audience, String? solution,
    String? category, String? stage, List<RoadmapTask>? tasks, String? notes,
  }) =>
      Idea(
          id: id, name: name ?? this.name, problem: problem ?? this.problem,
          audience: audience ?? this.audience, solution: solution ?? this.solution,
          category: category ?? this.category, createdAt: createdAt, stage: stage ?? this.stage,
          tasks: tasks ?? this.tasks, notes: notes ?? this.notes);

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'problem': problem, 'audience': audience,
        'solution': solution, 'category': category, 'createdAt': createdAt,
        'stage': stage, 'tasks': tasks.map((t) => t.toJson()).toList(), 'notes': notes,
      };

  factory Idea.fromJson(Map<String, dynamic> j) => Idea(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        problem: (j['problem'] ?? '').toString(),
        audience: (j['audience'] ?? '').toString(),
        solution: (j['solution'] ?? '').toString(),
        category: (j['category'] ?? 'Other').toString(),
        createdAt: (j['createdAt'] as num?)?.toInt(),
        stage: (j['stage'] ?? 'Captured').toString(),
        tasks: (j['tasks'] as List?)
            ?.map((e) => RoadmapTask.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        notes: (j['notes'] ?? '').toString(),
      );

  /// Row shape of the Supabase `ideas` table (see supabase/schema.sql).
  Map<String, dynamic> toCloud(String userId) => {
        'id': id, 'user_id': userId, 'name': name, 'problem': problem,
        'audience': audience, 'solution': solution, 'category': category,
        'notes': notes, 'stage': stage,
        'tasks': tasks.map((t) => t.toJson()).toList(),
      };

  factory Idea.fromCloud(Map<String, dynamic> j) => Idea(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        problem: (j['problem'] ?? '').toString(),
        audience: (j['audience'] ?? '').toString(),
        solution: (j['solution'] ?? '').toString(),
        category: (j['category'] ?? 'Personal').toString(),
        createdAt: DateTime.tryParse((j['created_at'] ?? '').toString())?.millisecondsSinceEpoch,
        stage: (j['stage'] ?? 'Captured').toString(),
        tasks: (j['tasks'] is List)
            ? (j['tasks'] as List).map((e) => RoadmapTask.fromJson(Map<String, dynamic>.from(e))).toList()
            : <RoadmapTask>[],
        notes: (j['notes'] ?? '').toString(),
      );
}

String encodeIdeas(List<Idea> ideas) => jsonEncode(ideas.map((i) => i.toJson()).toList());
List<Idea> decodeIdeas(String raw) =>
    (jsonDecode(raw) as List).map((e) => Idea.fromJson(Map<String, dynamic>.from(e))).toList();


extension IdeaContext on Idea {
  /// Everything the AI coach should know about this idea, rebuilt on every request.
  /// Short context for the idea check (long contexts make the free model return nothing).
  String get checkContext => [
        'Idea: $name',
        'Problem: $problem',
        if (audience.isNotEmpty) 'Customer: $audience',
        if (solution.isNotEmpty) 'Solution: $solution',
      ].join('\n');

  String get aiContext {
    final done = tasks.where((t) => t.done).map((t) => t.title).toList();
    final todo = tasks.where((t) => !t.done).map((t) => t.title).toList();
    return [
      'Idea: $name',
      'Problem: $problem',
      if (audience.isNotEmpty) 'Target customer: $audience',
      if (solution.isNotEmpty) 'Proposed solution: $solution',
      'Category: $category',
      'Stage: $stage',
      if (notes.isNotEmpty) 'Extra details:\n$notes',
      if (done.isNotEmpty) 'Tasks already done: ${done.join('; ')}',
      if (todo.isNotEmpty) 'Tasks still to do: ${todo.join('; ')}',
    ].join('\n');
  }
}

class HistoryItem {
  final String id;
  final String ideaId;
  final String ideaName;
  final String prompt;
  final String answer;
  final int createdAt;
  HistoryItem({String? id, this.ideaId = '', this.ideaName = '', required this.prompt, required this.answer, int? createdAt})
      : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id, 'ideaId': ideaId, 'ideaName': ideaName, 'prompt': prompt,
        'answer': answer, 'createdAt': createdAt,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
        id: j['id'].toString(),
        ideaId: (j['ideaId'] ?? '').toString(),
        ideaName: (j['ideaName'] ?? '').toString(),
        prompt: (j['prompt'] ?? '').toString(),
        answer: (j['answer'] ?? '').toString(),
        createdAt: (j['createdAt'] as num?)?.toInt(),
      );

  Map<String, dynamic> toCloud(String userId) => {
        'id': id, 'user_id': userId, 'idea_id': ideaId, 'idea_name': ideaName,
        'prompt': prompt, 'answer': answer,
        'created_at': DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true).toIso8601String(),
      };

  factory HistoryItem.fromCloud(Map<String, dynamic> j) => HistoryItem(
        id: j['id'].toString(),
        ideaId: (j['idea_id'] ?? '').toString(),
        ideaName: (j['idea_name'] ?? '').toString(),
        prompt: (j['prompt'] ?? '').toString(),
        answer: (j['answer'] ?? '').toString(),
        createdAt: DateTime.tryParse((j['created_at'] ?? '').toString())?.millisecondsSinceEpoch,
      );
}

/// Result of an AI idea check. All numbers are model estimates, not market data.
class Validation {
  final String verdict;
  final String summary;
  final Map<String, int> scores;
  final Map<String, String> reasons;
  final List<String> competitors;
  final List<String> risks;
  final String experiment;
  Validation({
    required this.verdict,
    required this.summary,
    required this.scores,
    required this.reasons,
    required this.competitors,
    required this.risks,
    required this.experiment,
  });

  static const labels = {
    'problem': 'Problem strength',
    'market': 'Market size',
    'competition': 'Room vs competitors',
    'feasibility': 'Feasibility',
    'money': 'Ability to earn',
  };

  int get overall {
    if (scores.isEmpty) return 0;
    return (scores.values.reduce((a, b) => a + b) * 10 / scores.length).round();
  }

  static List<String> _list(dynamic v) =>
      v is List ? v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList() : <String>[];

  /// Parses the model reply. Returns null when it holds no usable scores.
  static Validation? parse(String text) {
    final a = text.indexOf('{');
    final b = text.lastIndexOf('}');
    if (a < 0 || b <= a) return null;
    try {
      final j = jsonDecode(text.substring(a, b + 1)) as Map<String, dynamic>;
      final scores = <String, int>{};
      final reasons = <String, String>{};
      for (final k in labels.keys) {
        final v = j['s_$k'];
        final n = v is num ? v.round() : int.tryParse('$v');
        if (n != null) scores[k] = n.clamp(1, 10);
        reasons[k] = (j['r_$k'] ?? '').toString();
      }
      if (scores.length < 4) return null;
      return Validation(
        verdict: (j['verdict'] ?? 'Refine').toString(),
        summary: (j['summary'] ?? '').toString(),
        scores: scores,
        reasons: reasons,
        competitors: _list(j['competitors']),
        risks: _list(j['risks']),
        experiment: (j['experiment'] ?? '').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  String toMarkdown(String name) {
    final sb = StringBuffer('## Idea check: $name\n\n**Verdict: $verdict** (score $overall/100)\n\n$summary\n\n');
    for (final e in labels.entries) {
      if (scores[e.key] == null) continue;
      sb.writeln('- **${e.value}: ${scores[e.key]}/10**. ${reasons[e.key] ?? ''}');
    }
    if (competitors.isNotEmpty) sb.writeln('\n### Competitors to study\n${competitors.map((c) => '- $c').join('\n')}');
    if (risks.isNotEmpty) sb.writeln('\n### Biggest risks\n${risks.map((c) => '- $c').join('\n')}');
    if (experiment.isNotEmpty) sb.writeln('\n### First cheap experiment\n$experiment');
    sb.writeln('\n_AI estimate, not live market data. Verify competitors yourself._');
    return sb.toString();
  }
}

/// Numbers for the Insights card, computed from ideas and their task timestamps.
class Insights {
  final int ideas, tasksTotal, tasksDone, doneThisWeek, streak, overdue;
  final List<int> last7; // oldest first, tasks completed per day
  Insights._(this.ideas, this.tasksTotal, this.tasksDone, this.doneThisWeek, this.streak, this.overdue, this.last7);

  factory Insights.of(List<Idea> ideas) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final perDay = <int, int>{};
    var total = 0, done = 0, overdue = 0;
    for (final i in ideas) {
      for (final t in i.tasks) {
        total++;
        if (t.done) done++;
        if (t.overdue) overdue++;
        if (t.done && t.doneAt != null) {
          final d = DateTime.fromMillisecondsSinceEpoch(t.doneAt!);
          final k = today.difference(DateTime(d.year, d.month, d.day)).inDays;
          perDay[k] = (perDay[k] ?? 0) + 1;
        }
      }
    }
    final last7 = [for (var k = 6; k >= 0; k--) perDay[k] ?? 0];
    var streak = 0;
    // A streak counts consecutive days with at least one completed task, ending today or yesterday.
    var k = (perDay[0] ?? 0) > 0 ? 0 : 1;
    while ((perDay[k] ?? 0) > 0) {
      streak++;
      k++;
    }
    return Insights._(ideas.length, total, done, last7.fold(0, (a, b) => a + b), streak, overdue, last7);
  }
}
