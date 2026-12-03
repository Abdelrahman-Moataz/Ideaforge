import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

String _ago(int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  if (d.inDays < 30) return '${d.inDays} d ago';
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

class HistoryScreen extends StatelessWidget {
  final AppState state;
  const HistoryScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final items = state.history;
        return Scaffold(
          appBar: AppBar(title: const Text('Profile'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
          body: SafeArea(
            child: CenteredPage(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const Text('AI history', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text(
                      state.signedIn
                          ? 'Your questions and the coach answers, saved to your account.'
                          : 'Saved on this device. Sign in to keep it in your account.',
                      style: const TextStyle(color: kMuted)),
                  if (state.historyNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(state.historyNote, style: const TextStyle(color: Color(0xFFFFB86B), fontSize: 12)),
                  ],
                  const SizedBox(height: 16),
                  if (items.isEmpty)
                    const Panel(
                      child: Column(children: [
                        Icon(Icons.forum_outlined, size: 36, color: kMuted),
                        SizedBox(height: 8),
                        Text('Nothing here yet. Ask the AI Assistant a question and it shows up here.',
                            textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                      ]),
                    ),
                  for (final h in items) ...[
                    Dismissible(
                      key: ValueKey(h.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(color: const Color(0xFF7A2E3A), borderRadius: BorderRadius.circular(18)),
                        child: const Icon(Icons.delete_outline),
                      ),
                      onDismissed: (_) => state.deleteHistory(h.id),
                      child: Panel(
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => HistoryDetail(state: state, item: h))),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Icon(Icons.chat_bubble_outline, size: 16, color: kAccent),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(h.ideaName.isEmpty ? 'General question' : h.ideaName,
                                    style: const TextStyle(color: kAccent, fontSize: 12, fontWeight: FontWeight.w700),
                                    overflow: TextOverflow.ellipsis)),
                            Text(_ago(h.createdAt), style: const TextStyle(color: kMuted, fontSize: 12)),
                          ]),
                          const SizedBox(height: 8),
                          Text(h.prompt, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(h.answer.replaceAll(RegExp(r'[#*|>`-]+'), '').replaceAll(RegExp(r'\s+'), ' ').trim(),
                              maxLines: 3, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: kMuted, fontSize: 13)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (items.isNotEmpty)
                    const Center(child: Text('Swipe left to delete', style: TextStyle(color: kMuted, fontSize: 12))),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class HistoryDetail extends StatelessWidget {
  final AppState state;
  final HistoryItem item;
  const HistoryDetail({super.key, required this.state, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        titleTextStyle: const TextStyle(color: kAccent, fontSize: 16),
        actions: [
          IconButton(
            tooltip: 'Copy answer',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: item.answer));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Answer copied')));
              }
            },
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await state.deleteHistory(item.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Caption(item.ideaName.isEmpty ? 'GENERAL QUESTION' : item.ideaName.toUpperCase()),
              const SizedBox(height: 6),
              Text(item.prompt, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(_ago(item.createdAt), style: const TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 16),
              Panel(child: AnswerMarkdown(item.answer)),
            ],
          ),
        ),
      ),
    );
  }
}
