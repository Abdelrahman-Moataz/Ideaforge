import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../theme.dart';

class AssistantScreen extends StatefulWidget {
  final AppState state;
  const AssistantScreen({super.key, required this.state});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _prompt = TextEditingController();
  String _response = '';
  bool _loading = false;

  Future<void> _ask() async {
    if (_prompt.text.trim().isEmpty) {
      setState(() => _response = 'Describe your idea or ask a specific question first.');
      return;
    }
    if (!Cloud.enabled || !widget.state.signedIn) {
      setState(() => _response = 'Sign in to use the AI coach. It runs through your account.');
      return;
    }
    setState(() {
      _loading = true;
      _response = '';
    });
    try {
      final ideas = widget.state.ideas;
      final ctx = ideas.isEmpty
          ? ''
          : 'Idea: ${ideas.first.name}\nProblem: ${ideas.first.problem}\nAudience: ${ideas.first.audience}\nSolution: ${ideas.first.solution}\nCategory: ${ideas.first.category}';
      final text = await Cloud.askCoach(_prompt.text.trim(), ctx);
      _response = text;
    } catch (e) {
      _response =
          "I couldn't reach the AI coach. Check your connection, sign-in session, and Supabase Edge Function setup.\n\nDetails: ${e.toString().replaceFirst('Exception: ', '')}";
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workspace'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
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
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Idea coach', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text(
                      'AI coaching powered by Gemini. Treat market claims as hypotheses to validate, not verified research.',
                      style: TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 12),
                  const Caption('WHAT ARE YOU WORKING ON?', color: kMuted),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _prompt,
                    minLines: 4,
                    maxLines: 8,
                    decoration: const InputDecoration(hintText: 'Describe your idea or challenge'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _loading ? null : _ask, child: Text(_loading ? 'Thinking…' : 'Ask AI coach')),
                ]),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Row(children: [
                    SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Thinking through your idea…', style: TextStyle(color: kMuted)),
                  ]),
                ),
              if (_response.isNotEmpty) ...[
                const SizedBox(height: 16),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Caption('AI COACH RESPONSE'),
                    const SizedBox(height: 10),
                    SelectableText(_response),
                  ]),
                ),
              ],
              const SizedBox(height: 20),
              const Text('Quick prompts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              for (final p in const [
                'How can I test demand cheaply?',
                'What assumptions should I validate?',
                'How should I define my first MVP?'
              ]) ...[
                OutlinedButton(
                    onPressed: () => setState(() {
                          _prompt.text = p;
                          _response = '';
                        }),
                    child: Text(p)),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
