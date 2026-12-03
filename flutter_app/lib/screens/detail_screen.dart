import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../cloud.dart';
import '../models.dart';
import 'assistant_screen.dart';
import 'validate_screen.dart';
import 'edit_screen.dart';
import '../export.dart';
import '../notifier.dart';
import '../app_state.dart';
import '../theme.dart';

class DetailScreen extends StatefulWidget {
  final AppState state;
  final String ideaId;
  const DetailScreen({super.key, required this.state, required this.ideaId});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  AppState get state => widget.state;
  String get ideaId => widget.ideaId;
  bool _generating = false;

  Future<void> _regenerate(Idea idea) async {
    HapticFeedback.mediumImpact();
    setState(() => _generating = true);
    final fresh = await Cloud.generateTasks(idea);
    if (fresh != null) {
      // Keep tasks the user already finished, replace the rest.
      final kept = idea.tasks.where((t) => t.done).toList();
      await state.save(idea.withTasks([...kept, ...fresh]));
    }
    if (!mounted) return;
    setState(() => _generating = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(fresh == null ? 'The AI could not build a plan right now. Try again.' : 'New AI task plan added.')));
  }

  Future<void> _export(Future<void> Function() f, String kind) async {
    try {
      await f();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$kind export failed. Try again.')));
    }
  }

  String _dueLabel(RoadmapTask t) {
    final d = t.daysLeft!;
    if (t.done) return 'Done';
    if (d < 0) return 'Overdue by ${-d} day${d == -1 ? '' : 's'}';
    if (d == 0) return 'Due today';
    if (d == 1) return 'Due tomorrow';
    final dt = DateTime.fromMillisecondsSinceEpoch(t.dueAt!);
    return 'Due ${dt.day}/${dt.month} (in $d days)';
  }

  Future<void> _addTask(Idea idea) async {
    final c = TextEditingController();
    int? due;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('New task'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'What needs to be done?')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                    context: ctx, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 3650)));
                if (d != null) set(() => due = DateTime(d.year, d.month, d.day).millisecondsSinceEpoch);
              },
              icon: const Icon(Icons.event, size: 18),
              label: Text(due == null
                  ? 'Add a due date (optional)'
                  : 'Due ${DateTime.fromMillisecondsSinceEpoch(due!).day}/${DateTime.fromMillisecondsSinceEpoch(due!).month}'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok == true && due != null) await Notifier.requestPermission();
    if (ok == true && c.text.trim().isNotEmpty) await state.addTask(idea, c.text.trim(), dueAt: due);
  }

  Widget _section(String title, String body) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Caption(title),
        const SizedBox(height: 6),
        Text(body),
      ]);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final matches = state.ideas.where((i) => i.id == ideaId);
        if (matches.isEmpty) return const Scaffold(body: SizedBox());
        final idea = matches.first;
        final done = idea.tasks.where((t) => t.done).length;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Workspace'),
            titleTextStyle: const TextStyle(color: kAccent, fontSize: 16),
            actions: [
              IconButton(
                tooltip: 'Edit idea',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => EditScreen(state: state, idea: idea))),
              ),
            ],
          ),
          body: SafeArea(
            child: CenteredPage(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(idea.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('${idea.category} · ${idea.stage}', style: const TextStyle(color: kMuted)),
                  const SizedBox(height: 14),
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _section('THE PROBLEM', idea.problem),
                      if (idea.audience.isNotEmpty) ...[const SizedBox(height: 14), _section('TARGET CUSTOMER', idea.audience)],
                      if (idea.solution.isNotEmpty) ...[const SizedBox(height: 14), _section('PROPOSED SOLUTION', idea.solution)],
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AssistantScreen(state: state, ideaId: idea.id))),
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: const Text('Ask AI'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _generating || !Cloud.enabled ? null : () => _regenerate(idea),
                        icon: _generating
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.auto_awesome, size: 18),
                        label: Text(_generating ? 'Planning…' : 'AI task plan'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: !Cloud.enabled
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => ValidateScreen(state: state, idea: idea))),
                        icon: const Icon(Icons.fact_check_outlined, size: 18),
                        label: const Text('Check this idea'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(110, 50)),
                      onPressed: () {
                        final b = StringBuffer('# ${idea.name}\n\nProblem: ${idea.problem}\n');
                        if (idea.audience.isNotEmpty) b.writeln('Customer: ${idea.audience}');
                        if (idea.solution.isNotEmpty) b.writeln('Solution: ${idea.solution}');
                        b.writeln('\nRoadmap:');
                        for (final t in idea.tasks) {
                          b.writeln('${t.done ? '[x]' : '[ ]'} ${t.title}${t.description.isEmpty ? '' : ' - ${t.description}'}');
                        }
                        Clipboard.setData(ClipboardData(text: b.toString()));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plan copied.')));
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy plan'),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _export(() => exportPdf(idea), 'PDF'),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Download PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _export(() => exportXlsx([idea], '${idea.name}_plan'), 'Excel'),
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: const Text('Download Excel'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  _StageTrack(progress: idea.progress),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Execution roadmap', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('$done of ${idea.tasks.length} tasks complete', style: const TextStyle(color: kMuted)),
                    ])),
                    Text('${idea.progress}%', style: const TextStyle(color: kAccent, fontWeight: FontWeight.bold, fontSize: 18)),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: idea.progress / 100),
                      duration: const Duration(milliseconds: 400),
                      builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 7, color: kAccent, backgroundColor: kPanel),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final t in idea.tasks) ...[
                    Panel(
                      radius: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (!t.done && done + 1 == idea.tasks.length) HapticFeedback.heavyImpact();
                        state.toggleTask(idea, t.id, !t.done);
                      },
                      child: Row(children: [
                        Checkbox(value: t.done, shape: const CircleBorder(), onChanged: (v) {
                          HapticFeedback.selectionClick();
                          state.toggleTask(idea, t.id, v ?? false);
                        }),
                        Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.title,
                              style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  decoration: t.done ? TextDecoration.lineThrough : null,
                                  color: t.done ? kMuted : null)),
                          if (t.description.isNotEmpty)
                            Text(t.description, style: const TextStyle(color: kMuted, fontSize: 12)),
                          if (t.dueAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(_dueLabel(t),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: t.done ? kMuted : (t.overdue ? const Color(0xFFFF7A7A) : const Color(0xFFF5C451)))),
                            ),
                        ])),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, size: 20, color: kMuted),
                          onSelected: (v) async {
                            if (v == 'due') {
                              final now = DateTime.now();
                              final d = await showDatePicker(
                                  context: context,
                                  initialDate: t.dueAt != null ? DateTime.fromMillisecondsSinceEpoch(t.dueAt!) : now,
                                  firstDate: now.subtract(const Duration(days: 365)),
                                  lastDate: now.add(const Duration(days: 3650)));
                              if (d != null) {
                                await Notifier.requestPermission();
                                await state.setDue(idea, t.id, DateTime(d.year, d.month, d.day).millisecondsSinceEpoch);
                              }
                            } else if (v == 'clear') {
                              await state.setDue(idea, t.id, null);
                            } else if (v == 'delete') {
                              await state.removeTask(idea, t.id);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'due', child: Text('Set due date')),
                            if (t.dueAt != null) const PopupMenuItem(value: 'clear', child: Text('Clear due date')),
                            const PopupMenuItem(value: 'delete', child: Text('Delete task')),
                          ],
                        ),
                      ]),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => _addTask(idea),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add a task'),
                  ),
                  const SizedBox(height: 10),
                  if (idea.tasks.isNotEmpty && done == idea.tasks.length) ...[
                    const SizedBox(height: 4),
                    Panel(
                      child: Row(children: const [
                        Text('🎉', style: TextStyle(fontSize: 26)),
                        SizedBox(width: 12),
                        Expanded(child: Text('Every task is done. Time to ask the AI for your next plan.',
                            style: TextStyle(fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ],
                  if (idea.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Panel(child: _section('NOTES', idea.notes)),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete this idea?'),
                          content: Text('"${idea.name}" and its roadmap will be removed.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await state.delete(idea.id);
                        if (context.mounted) Navigator.of(context).pop();
                      }
                    },
                    child: const Text('Delete idea'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Seed, Sprout, Build, Launch: where the idea is on its road, from roadmap progress.
class _StageTrack extends StatelessWidget {
  final int progress;
  const _StageTrack({required this.progress});
  @override
  Widget build(BuildContext context) {
    const names = ['Seed', 'Sprout', 'Build', 'Launch'];
    final cur = progress >= 100 ? 3 : (progress >= 60 ? 2 : (progress >= 25 ? 1 : 0));
    return Row(children: [
      for (var i = 0; i < names.length; i++) ...[
        Expanded(
          child: Column(children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                  color: i <= cur ? kAccent : kPanel, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 5),
            Text(names[i],
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == cur ? FontWeight.w800 : FontWeight.w500,
                    color: i == cur ? kAccent : kMuted)),
          ]),
        ),
        if (i < names.length - 1) const SizedBox(width: 6),
      ]
    ]);
  }
}
