import 'dart:convert';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

class RoadmapTask {
  final String id;
  final String title;
  final String description;
  final bool done;
  RoadmapTask({String? id, required this.title, this.description = '', this.done = false})
      : id = id ?? _uuid.v4();

  RoadmapTask copyWith({bool? done}) =>
      RoadmapTask(id: id, title: title, description: description, done: done ?? this.done);

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'description': description, 'done': done};

  factory RoadmapTask.fromJson(Map<String, dynamic> j) => RoadmapTask(
        id: (j['id'] ?? _uuid.v4()).toString(),
        title: (j['title'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        done: j['done'] == true,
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

  Idea withTasks(List<RoadmapTask> t) => Idea(
      id: id, name: name, problem: problem, audience: audience, solution: solution,
      category: category, createdAt: createdAt, stage: stage, tasks: t, notes: notes);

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
