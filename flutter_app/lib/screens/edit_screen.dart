import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

const _categories = ['Personal', 'Work', 'Learning', 'Other'];
const _stages = ['Just a thought', 'Researching', 'Building', 'Launched'];

/// Edit every field of a saved idea. Tasks are kept as they are.
class EditScreen extends StatefulWidget {
  final AppState state;
  final Idea idea;
  const EditScreen({super.key, required this.state, required this.idea});
  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final _name = TextEditingController(text: widget.idea.name);
  late final _problem = TextEditingController(text: widget.idea.problem);
  late final _audience = TextEditingController(text: widget.idea.audience);
  late final _solution = TextEditingController(text: widget.idea.solution);
  late final _notes = TextEditingController(text: widget.idea.notes);
  late String _category = _categories.contains(widget.idea.category) ? widget.idea.category : 'Other';
  late String _stage = _stages.contains(widget.idea.stage) ? widget.idea.stage : _stages.first;
  bool _saving = false;

  Widget _field(String label, TextEditingController c, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Caption(label, color: kMuted),
          const SizedBox(height: 6),
          TextField(controller: c, minLines: lines, maxLines: lines + 3, onChanged: (_) => setState(() {})),
        ]),
      );

  bool get _valid => _name.text.trim().isNotEmpty && _problem.text.trim().isNotEmpty;

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.state.save(widget.idea.copyWith(
      name: _name.text.trim(),
      problem: _problem.text.trim(),
      audience: _audience.text.trim(),
      solution: _solution.text.trim(),
      notes: _notes.text.trim(),
      category: _category,
      stage: _stage,
    ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit idea'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
        body: SafeArea(
          child: CenteredPage(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
              _field('NAME', _name),
              _field('THE PROBLEM', _problem, lines: 2),
              _field('TARGET CUSTOMER', _audience),
              _field('PROPOSED SOLUTION', _solution, lines: 2),
              const Caption('CATEGORY', color: kMuted),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final c in _categories)
                  ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c)),
              ]),
              const SizedBox(height: 14),
              const Caption('STAGE', color: kMuted),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final s in _stages)
                  ChoiceChip(label: Text(s), selected: _stage == s, onSelected: (_) => setState(() => _stage = s)),
              ]),
              const SizedBox(height: 14),
              _field('NOTES', _notes, lines: 3),
              FilledButton(onPressed: _valid && !_saving ? _save : null, child: Text(_saving ? 'Saving…' : 'Save changes')),
            ]),
          ),
        ),
      );
}
