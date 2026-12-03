import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'history_screen.dart';

class AssistantScreen extends StatefulWidget {
  final AppState state;
  final String? ideaId;
  const AssistantScreen({super.key, required this.state, this.ideaId});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _prompt = TextEditingController();
  String _response = '';
  bool _loading = false;
  String? _ideaId;
  String _lastPrompt = '';

  // The server caps each reply, so a long answer can stop mid-sentence.
  // We ask for a compact answer, and offer "Continue" when it looks cut off.
  static const _brief =
      '\n\n(Keep the whole answer under about 350 words. Use short sections and finish every sentence.)';

  static const _quick = [
    ('🧪', 'How can I test demand cheaply?'),
    ('🎯', 'What assumptions should I validate first?'),
    ('🧱', 'How should I define my first MVP?'),
    ('💰', 'How could this idea make money?'),
    ('⚠️', 'What are the biggest risks?'),
    ('📅', 'What should I do this week?'),
  ];

  @override
  void initState() {
    super.initState();
    _ideaId = widget.ideaId ?? (widget.state.ideas.isNotEmpty ? widget.state.ideas.first.id : null);
  }

  Idea? get _idea {
    for (final i in widget.state.ideas) {
      if (i.id == _ideaId) return i;
    }
    return null;
  }

  bool get _looksCut {
    final t = _response.trimRight();
    if (t.length < 400) return false;
    return !RegExp(r'[.!?)"\u201d`*]$').hasMatch(t) || t.endsWith('-') || t.endsWith(':');
  }

  Future<void> _continue() async {
    setState(() => _loading = true);
    try {
      final tail = _response.length > 1200 ? _response.substring(_response.length - 1200) : _response;
      final more = await Cloud.askCoach(
          'Continue exactly where the answer below stopped. Do not repeat anything. Finish the unfinished sentence first, then complete the remaining points briefly.\n\nEnd of answer so far:\n$tail',
          _idea?.aiContext ?? '');
      _response = '${_response.trimRight()} $more';
    } catch (e) {
      _response += '\n\n(Could not load the rest: ${e.toString().replaceFirst('Exception: ', '')})';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _ask() async {
    if (_prompt.text.trim().isEmpty) {
      setState(() => _response = 'Describe your idea or ask a specific question first.');
      return;
    }
    if (!Cloud.enabled || !widget.state.signedIn) {
      setState(() => _response = 'Sign in to use the AI coach. It runs through your account.');
      return;
    }
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _response = '';
    });
    _lastPrompt = _prompt.text.trim();
    final idea = _idea;
    try {
      // The idea (with its latest tasks and answers) is rebuilt on every request,
      // so the coach always works from the current state of the idea.
      final text = await Cloud.askCoach(_lastPrompt + _brief, idea?.aiContext ?? '');
      _response = text;
      await widget.state.addHistory(HistoryItem(
          ideaId: idea?.id ?? '', ideaName: idea?.name ?? '', prompt: _lastPrompt, answer: text));
    } catch (e) {
      _response =
          "I couldn't reach the AI coach right now. Try again in a moment.\n\nDetails: ${e.toString().replaceFirst('Exception: ', '')}";
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final ideas = widget.state.ideas;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workspace'),
        titleTextStyle: const TextStyle(color: kAccent, fontSize: 16),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => HistoryScreen(state: widget.state))),
          ),
        ],
      ),
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('AI Assistant', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Text('Get tailored feedback and practical next steps for your idea.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              Panel(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: const [
                    Icon(Icons.auto_awesome, color: kAccent, size: 20),
                    SizedBox(width: 8),
                    Text('Idea coach', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Treat market claims as hypotheses to validate, not verified research.',
                      style: TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 14),
                  const Caption('WHICH IDEA?', color: kMuted),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String?>(
                    value: ideas.any((i) => i.id == _ideaId) ? _ideaId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.lightbulb_outline, size: 20)),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('General question (no idea)')),
                      for (final i in ideas) DropdownMenuItem<String?>(value: i.id, child: Text(i.name, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _ideaId = v),
                  ),
                  if (_idea != null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('The coach reads this idea, its stage and your task progress every time.',
                          style: TextStyle(color: kMuted, fontSize: 12)),
                    ),
                  const SizedBox(height: 14),
                  const Caption('WHAT DO YOU WANT TO KNOW?', color: kMuted),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _prompt,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(hintText: 'Ask anything about your idea'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _loading ? null : _ask,
                    icon: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(_loading ? 'Thinking…' : 'Ask AI coach'),
                  ),
                ]),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: _response.isEmpty
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Panel(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Expanded(child: Caption('AI COACH RESPONSE')),
                              IconButton(
                                tooltip: 'Copy',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                onPressed: () async {
                                  await Clipboard.setData(ClipboardData(text: _response));
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(const SnackBar(content: Text('Answer copied')));
                                  }
                                },
                              ),
                            ]),
                            const SizedBox(height: 6),
                            AnswerMarkdown(_response),
                            if (_response.isNotEmpty && !_loading)
                              const Padding(
                                padding: EdgeInsets.only(top: 10),
                                child: Row(children: [
                                  Icon(Icons.bookmark_added_outlined, size: 14, color: kMuted),
                                  SizedBox(width: 6),
                                  Expanded(child: Text('Saved to History', style: TextStyle(color: kMuted, fontSize: 12))),
                                ]),
                              ),
                            if (_looksCut && !_loading) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _continue,
                                icon: const Icon(Icons.more_horiz),
                                label: const Text('The answer looks cut off. Continue'),
                              ),
                            ],
                          ]),
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              const Text('Quick prompts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Tap one to ask right away.', style: TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final q in _quick)
                  ActionChip(
                    avatar: Text(q.$1),
                    label: Text(q.$2),
                    onPressed: _loading
                        ? null
                        : () {
                            _prompt.text = q.$2;
                            _ask();
                          },
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
