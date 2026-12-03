import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../models.dart';
import '../theme.dart';
import 'create_screen.dart';
import 'detail_screen.dart';
import 'assistant_screen.dart';
import 'profile_screen.dart';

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
              const SizedBox(height: 22),
              const Text('Your workspace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${ideas.length} saved projects', style: const TextStyle(color: kMuted)),
              const SizedBox(height: 12),
              if (ideas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No ideas yet. Create your first project to begin.', style: TextStyle(color: kMuted)),
                ),
              for (final idea in ideas) ...[
                _IdeaCard(idea: idea, onTap: () => _open(context, DetailScreen(state: state, ideaId: idea.id))),
                const SizedBox(height: 12),
              ],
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
