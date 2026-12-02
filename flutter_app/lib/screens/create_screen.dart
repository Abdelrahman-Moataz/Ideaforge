import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'detail_screen.dart';

class CreateScreen extends StatefulWidget {
  final AppState state;
  const CreateScreen({super.key, required this.state});
  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  final _name = TextEditingController();
  final _problem = TextEditingController();
  final _audience = TextEditingController();
  final _solution = TextEditingController();
  final _notes = TextEditingController();
  String _category = 'Personal';

  bool get _valid => _name.text.trim().isNotEmpty && _problem.text.trim().isNotEmpty;

  Widget _field(String label, TextEditingController c, String hint, [int lines = 1]) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Caption(label, color: kMuted),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            minLines: lines,
            maxLines: lines == 1 ? 1 : lines + 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: hint),
          ),
        ]),
      );

  Future<void> _create() async {
    final idea = Idea(
      name: _name.text.trim(),
      problem: _problem.text.trim(),
      audience: _audience.text.trim(),
      solution: _solution.text.trim(),
      category: _category,
      notes: _notes.text.trim(),
    );
    await widget.state.save(idea);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DetailScreen(state: widget.state, ideaId: idea.id)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Back'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('Capture an idea', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Start rough. Improve it as you learn.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 18),
              _field('IDEA NAME *', _name, 'e.g. Trustworthy home services'),
              _field('PROBLEM *', _problem, 'What problem does it solve?', 3),
              _field('TARGET CUSTOMER', _audience, 'Who has this problem?'),
              _field('PROPOSED SOLUTION', _solution, 'How would your idea help?', 3),
              const Caption('CATEGORY', color: kMuted),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final c in ['Personal', 'Work', 'Learning', 'Other'])
                  ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c)),
              ]),
              const SizedBox(height: 14),
              _field('NOTES (OPTIONAL)', _notes, 'Extra thoughts or assumptions', 2),
              const SizedBox(height: 6),
              FilledButton(onPressed: _valid ? _create : null, child: const Text('Create my roadmap →')),
            ],
          ),
        ),
      ),
    );
  }
}
