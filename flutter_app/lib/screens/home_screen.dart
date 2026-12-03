import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../models.dart';
import '../theme.dart';
import 'create_screen.dart';
import 'detail_screen.dart';
import 'assistant_screen.dart';
import 'profile_screen.dart';
import '../widgets.dart';

class HomeScreen extends StatelessWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  void _open(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final ideas = state.ideas;
    return Scaffold(
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(children: const [
                LogoBadge(),
                SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SeedRoad', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('From first seed to launch', style: TextStyle(color: kMuted)),
                ]),
              ]),
              const SizedBox(height: 16),
              Panel(
                radius: 22,
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Caption('YOUR NEXT BIG THING'),
                  const SizedBox(height: 10),
                  const Text('Every great product starts as a seed.',
                      style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, height: 1.2)),
                  const SizedBox(height: 8),
                  const Text('Capture it. Check it. Grow it.', style: TextStyle(color: kMuted)),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () => _open(context, CreateScreen(state: state)),
                    icon: const Icon(Icons.add),
                    label: const Text('Create a new idea'),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => _open(context, AssistantScreen(state: state)),
                            icon: const Icon(Icons.auto_awesome, size: 18),
                            label: const Text('AI Assistant'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => _open(context, ProfileScreen(state: state)),
                            icon: const Icon(Icons.person_outline, size: 18),
                            label: const Text('Profile'))),
                  ]),
                ]),
              ),
              if (ideas.isNotEmpty) ...[
                const SizedBox(height: 14),
                InsightsCard(Insights.of(ideas)),
              ],
              _DueSoon(ideas: ideas, onOpen: (id) => _open(context, DetailScreen(state: state, ideaId: id))),
              const SizedBox(height: 22),
              _IdeaList(state: state, onOpen: (id) => _open(context, DetailScreen(state: state, ideaId: id))),
              const SizedBox(height: 4),
              Text(
                Cloud.enabled
                    ? (state.signedIn
                        ? 'Your ideas are saved on this device and synced to your account.'
                        : 'Your ideas are saved on this device only. Sign in from Profile to sync.')
                    : 'Your ideas are saved on this device (browser storage on the web).',
                style: const TextStyle(color: kMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final Idea idea;
  final VoidCallback onTap;
  const _IdeaCard({required this.idea, required this.onTap});
  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(idea.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(idea.problem, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 12),
          Row(children: [
            const Text('Roadmap progress', style: TextStyle(color: kMuted, fontSize: 12)),
            const Spacer(),
            Text('${idea.progress}%', style: const TextStyle(color: kAccent, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: idea.progress / 100),
              duration: const Duration(milliseconds: 400),
              builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 6, color: kAccent, backgroundColor: kBg),
            ),
          ),
        ]),
      );
}

/// Tasks that are late or due within 3 days, across all ideas.
class _DueSoon extends StatelessWidget {
  final List<Idea> ideas;
  final void Function(String ideaId) onOpen;
  const _DueSoon({required this.ideas, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final items = <(Idea, RoadmapTask)>[];
    for (final i in ideas) {
      for (final t in i.tasks) {
        if (!t.done && t.daysLeft != null && t.daysLeft! <= 3) items.add((i, t));
      }
    }
    items.sort((a, b) => a.$2.dueAt!.compareTo(b.$2.dueAt!));
    if (items.isEmpty) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Caption('DUE SOON', color: Color(0xFFF5C451)),
          const SizedBox(height: 8),
          for (final (i, t) in items.take(5))
            InkWell(
              onTap: () => onOpen(i.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Icon(t.overdue ? Icons.warning_amber_rounded : Icons.schedule,
                      size: 18, color: t.overdue ? const Color(0xFFFF7A7A) : const Color(0xFFF5C451)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(i.name, style: const TextStyle(color: kMuted, fontSize: 12)),
                  ])),
                  Text(t.daysLeft! < 0 ? '${-t.daysLeft!}d late' : (t.daysLeft == 0 ? 'today' : 'in ${t.daysLeft}d'),
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700,
                          color: t.overdue ? const Color(0xFFFF7A7A) : const Color(0xFFF5C451))),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Search box, filter chips and the idea cards.
class _IdeaList extends StatefulWidget {
  final AppState state;
  final void Function(String ideaId) onOpen;
  const _IdeaList({required this.state, required this.onOpen});
  @override
  State<_IdeaList> createState() => _IdeaListState();
}

class _IdeaListState extends State<_IdeaList> {
  String _q = '';
  String _filter = 'All';
  static const _filters = ['All', 'In progress', 'Done', 'Not started'];

  bool _match(Idea i) {
    final q = _q.trim().toLowerCase();
    if (q.isNotEmpty &&
        !('${i.name} ${i.problem} ${i.audience} ${i.solution} ${i.category} ${i.notes}').toLowerCase().contains(q)) {
      return false;
    }
    switch (_filter) {
      case 'In progress':
        return i.progress > 0 && i.progress < 100;
      case 'Done':
        return i.tasks.isNotEmpty && i.progress == 100;
      case 'Not started':
        return i.progress == 0;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.state.ideas;
    final shown = all.where(_match).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Your workspace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      Text(shown.length == all.length ? '${all.length} saved projects' : '${shown.length} of ${all.length} projects',
          style: const TextStyle(color: kMuted)),
      if (all.length > 1) ...[
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(
              hintText: 'Search your ideas', prefixIcon: Icon(Icons.search, size: 20), isDense: true),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final f in _filters)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(f), selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
              ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      if (all.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('No ideas yet. Create your first project to begin.', style: TextStyle(color: kMuted)),
        )
      else if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('No idea matches. Try another word or filter.', style: TextStyle(color: kMuted)),
        ),
      for (final idea in shown) ...[
        _IdeaCard(idea: idea, onTap: () => widget.onOpen(idea.id)),
        const SizedBox(height: 12),
      ],
    ]);
  }
}
