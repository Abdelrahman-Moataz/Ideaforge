import 'package:flutter/material.dart';
import '../export.dart';
import '../notifier.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../theme.dart';
import 'history_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppState state;
  const ProfileScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final ideas = state.ideas;
    final done = ideas.fold<int>(0, (a, i) => a + i.tasks.where((t) => t.done).length);
    final total = ideas.fold<int>(0, (a, i) => a + i.tasks.length);
    return Scaffold(
      appBar: AppBar(title: const Text('Workspace'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('Profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Text('Your SeedRoad workspace', style: TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              Panel(
                radius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const LogoBadge(size: 56),
                  const SizedBox(height: 10),
                  Text(state.signedIn ? 'Cloud workspace' : 'Local workspace',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(state.signedIn ? state.email : 'Saved on this device', style: const TextStyle(color: kMuted)),
                  const Divider(height: 28),
                  Text('Total ideas: ${ideas.length}'),
                  const SizedBox(height: 6),
                  Text('Tasks completed: $done'),
                  const SizedBox(height: 6),
                  Text('Tasks remaining: ${total - done}'),
                ]),
              ),
              const SizedBox(height: 14),
              Panel(
                radius: 18,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => HistoryScreen(state: state))),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: kAccent.withOpacity(.16), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.history, color: kAccent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('AI history', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('${state.history.length} saved questions and answers',
                          style: const TextStyle(color: kMuted, fontSize: 13)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: kMuted),
                ]),
              ),
              const SizedBox(height: 20),
              const Text('Settings & capabilities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                  'SeedRoad uses Supabase authentication and cloud features. AI coaching requires the deployed idea-coach Edge Function and a server-side AI provider key.',
                  style: TextStyle(color: kMuted)),
              if (state.cloudMessage.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(state.cloudMessage, style: const TextStyle(color: kMuted, fontSize: 12)),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: state.ideas.isEmpty ? null : () => exportXlsx(state.ideas, 'SeedRoad_all_ideas'),
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: const Text('Export all ideas to Excel'),
              ),
              const SizedBox(height: 10),
              if (Notifier.supported) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await Notifier.requestPermission();
                    await Notifier.sync(state.ideas);
                    if (ok) await Notifier.test();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Reminders are on.' : 'Notifications are blocked. Enable them in Android settings.')));
                    }
                  },
                  icon: const Icon(Icons.notifications_active_outlined, size: 18),
                  label: const Text('Turn on / test reminders'),
                ),
                const SizedBox(height: 10),
              ],
              if (state.signedIn) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    await state.syncCloud();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.cloudMessage)));
                    }
                  },
                  icon: const Icon(Icons.sync, size: 18),
                  label: const Text('Sync now'),
                ),
                const SizedBox(height: 10),
              ],
              if (state.signedIn)
                OutlinedButton(
                  onPressed: () async {
                    await state.signOut();
                    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: const Text('Log out'),
                )
              else if (Cloud.enabled)
                OutlinedButton(
                  onPressed: () async {
                    await state.signOut();
                    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: const Text('Sign in to sync'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
