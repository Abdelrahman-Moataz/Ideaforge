import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../models.dart';
import '../theme.dart';
import 'detail_screen.dart';

class _Preset {
  final String emoji, label, name, problem, audience, solution;
  const _Preset(this.emoji, this.label, this.name, this.problem, this.audience, this.solution);
}

const _presets = [
  _Preset('📚', 'Study helper', 'Study Buddy', 'Students lose time deciding what to study and forget what they learned.', 'University students', 'A planner that turns a syllabus into daily study tasks with quick quizzes.'),
  _Preset('🛠️', 'Local services', 'Trusted Fixers', 'It is hard to find a reliable plumber or electrician quickly.', 'Home owners and renters', 'A marketplace with verified providers, fixed prices and reviews.'),
  _Preset('💪', 'Health habit', 'Habit Buddy', 'People start healthy habits and drop them within two weeks.', 'Busy adults', 'Gentle reminders, streaks and a friend who gets nudged when you skip.'),
  _Preset('🍽️', 'Food', 'Meal Prep Club', 'Cooking healthy meals every day takes too much time and planning.', 'Working professionals', 'Weekly meal plans with one shopping list and batch-cooking steps.'),
  _Preset('💼', 'Freelancers', 'Invoice Pilot', 'Freelancers chase late payments and lose track of invoices.', 'Freelancers and small studios', 'Automatic invoices with payment reminders and a simple cash-flow view.'),
];

const _stages = ['Just a thought', 'Researching', 'Building', 'Launched'];
const _categories = {
  'Personal': Icons.person_outline,
  'Work': Icons.work_outline,
  'Learning': Icons.school_outlined,
  'Other': Icons.more_horiz,
};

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
  final _goal = TextEditingController();
  final _resources = TextEditingController();
  final _notes = TextEditingController();
  String _category = 'Personal';
  String _stage = _stages.first;
  bool _busy = false;
  String _status = '';

  bool get _valid => _name.text.trim().isNotEmpty && _problem.text.trim().isNotEmpty;

  void _applyPreset(_Preset p) {
    HapticFeedback.selectionClick();
    setState(() {
      _name.text = p.name;
      _problem.text = p.problem;
      _audience.text = p.audience;
      _solution.text = p.solution;
    });
  }

  Widget _field(String label, IconData icon, TextEditingController c, String hint, [int lines = 1]) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Caption(label, color: kMuted),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            minLines: lines,
            maxLines: lines == 1 ? 1 : lines + 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, size: 20)),
          ),
        ]),
      );

  Future<void> _create() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _status = 'Saving your idea…';
    });
    final extra = [
      if (_goal.text.trim().isNotEmpty) 'Goal in 90 days: ${_goal.text.trim()}',
      if (_resources.text.trim().isNotEmpty) 'Time and budget: ${_resources.text.trim()}',
      if (_notes.text.trim().isNotEmpty) _notes.text.trim(),
    ].join('\n');
    var idea = Idea(
      name: _name.text.trim(),
      problem: _problem.text.trim(),
      audience: _audience.text.trim(),
      solution: _solution.text.trim(),
      category: _category,
      stage: _stage,
      notes: extra,
    );
    if (Cloud.enabled && widget.state.signedIn) {
      setState(() => _status = 'AI is building your task plan…');
      final tasks = await Cloud.generateTasks(idea);
      if (tasks != null) idea = idea.withTasks(tasks);
    }
    await widget.state.save(idea);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DetailScreen(state: widget.state, ideaId: idea.id)));
  }

  @override
  Widget build(BuildContext context) {
    final ai = Cloud.enabled && widget.state.signedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('Back'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('Capture an idea', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Start rough. The more you tell us, the better your plan.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 16),
              const Caption('NEED INSPIRATION? TAP A STARTER'),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final p in _presets)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Text(p.emoji),
                        label: Text(p.label),
                        onPressed: () => _applyPreset(p),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 18),
              _field('IDEA NAME *', Icons.lightbulb_outline, _name, 'e.g. Trustworthy home services'),
              _field('PROBLEM *', Icons.report_problem_outlined, _problem, 'What problem does it solve, and for whom?', 3),
              _field('TARGET CUSTOMER', Icons.groups_outlined, _audience, 'Who exactly has this problem?'),
              _field('PROPOSED SOLUTION', Icons.build_circle_outlined, _solution, 'How would your idea help?', 3),
              const Caption('CATEGORY', color: kMuted),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in _categories.entries)
                  ChoiceChip(
                    avatar: Icon(e.value, size: 18),
                    label: Text(e.key),
                    selected: _category == e.key,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _category = e.key);
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              const Caption('WHERE ARE YOU NOW?', color: kMuted),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in _stages)
                  ChoiceChip(
                    label: Text(s),
                    selected: _stage == s,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _stage = s);
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              _field('YOUR GOAL IN 90 DAYS', Icons.flag_outlined, _goal, 'e.g. 50 paying users, or a working prototype'),
              _field('TIME AND BUDGET', Icons.schedule_outlined, _resources, 'e.g. 5 hours a week, no budget'),
              _field('NOTES (OPTIONAL)', Icons.notes_outlined, _notes, 'Anything else the AI should know', 2),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: _valid && !_busy ? _create : null,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(ai ? Icons.auto_awesome : Icons.arrow_forward),
                label: Text(_busy ? _status : ai ? 'Create with AI task plan' : 'Create my roadmap'),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                    ai
                        ? 'AI writes tasks tailored to your answers.'
                        : 'Sign in to get an AI-written task plan. You get a standard plan for now.',
                    style: const TextStyle(color: kMuted, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
