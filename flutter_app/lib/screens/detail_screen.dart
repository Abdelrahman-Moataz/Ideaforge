import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../cloud.dart';
import '../models.dart';
import 'assistant_screen.dart';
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
          appBar: AppBar(title: const Text('Workspace'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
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
                        onPressed: _generating || !Cloud.enabled || !state.signedIn ? null : () => _regenerate(idea),
                        icon: _generating
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.auto_awesome, size: 18),
                        label: Text(_generating ? 'Planning…' : 'AI task plan'),
                      ),
                    ),
                  ]),
                  if (!state.signedIn)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('Sign in to get AI-written tasks.', style: TextStyle(color: kMuted, fontSize: 12)),
                    ),
                  const SizedBox(height: 18),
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
                        ])),
                      ]),
                    ),
                    const SizedBox(height: 10),
                  ],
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
