import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../cloud.dart';
import '../models.dart';
import '../theme.dart';

class ValidateScreen extends StatefulWidget {
  final AppState state;
  final Idea idea;
  const ValidateScreen({super.key, required this.state, required this.idea});
  @override
  State<ValidateScreen> createState() => _ValidateScreenState();
}

class _ValidateScreenState extends State<ValidateScreen> {
  Validation? _v;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    if (!Cloud.enabled) {
      setState(() {
        _loading = false;
        _error = 'AI is not set up in this build.';
      });
      return;
    }
    final v = await Cloud.validate(widget.idea);
    if (!mounted) return;
    if (v == null) {
      setState(() {
        _loading = false;
        _error = 'The AI did not return a usable check. This is usually a short outage of the free AI model. Try again.';
      });
      return;
    }
    await widget.state.addHistory(HistoryItem(
        ideaId: widget.idea.id,
        ideaName: widget.idea.name,
        prompt: 'Idea check',
        answer: v.toMarkdown(widget.idea.name)));
    setState(() {
      _v = v;
      _loading = false;
    });
  }

  Color _col(num n) => n >= 7 ? const Color(0xFF5BE08A) : (n >= 5 ? const Color(0xFFF5C451) : const Color(0xFFFF7A7A));

  @override
  Widget build(BuildContext context) {
    final v = _v;
    return Scaffold(
      appBar: AppBar(title: const Text('Idea check'), titleTextStyle: const TextStyle(color: kAccent, fontSize: 16)),
      body: SafeArea(
        child: CenteredPage(
          child: _loading
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text('Checking "${widget.idea.name}"…', style: const TextStyle(color: kMuted)),
                  const SizedBox(height: 4),
                  const Text('This takes up to a minute.', style: TextStyle(color: kMuted, fontSize: 12)),
                ]))
              : v == null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_error, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _run, child: const Text('Try again')),
                      ]))
                  : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
                      Panel(
                        child: Row(children: [
                          SizedBox(
                            width: 84,
                            height: 84,
                            child: Stack(alignment: Alignment.center, children: [
                              SizedBox.expand(
                                  child: CircularProgressIndicator(
                                      value: v.overall / 100, strokeWidth: 8, color: _col(v.overall / 10), backgroundColor: kBg)),
                              Text('${v.overall}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                            ]),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(v.verdict.toUpperCase(),
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: _col(v.overall / 10))),
                            const SizedBox(height: 4),
                            Text(v.summary),
                          ])),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      Panel(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          for (final e in Validation.labels.entries)
                            if (v.scores[e.key] != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(child: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600))),
                                    Text('${v.scores[e.key]}/10', style: TextStyle(color: _col(v.scores[e.key]!), fontWeight: FontWeight.w700)),
                                  ]),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                          value: v.scores[e.key]! / 10, minHeight: 6, color: _col(v.scores[e.key]!), backgroundColor: kBg)),
                                  if ((v.reasons[e.key] ?? '').isNotEmpty)
                                    Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(v.reasons[e.key]!, style: const TextStyle(color: kMuted, fontSize: 12.5))),
                                ]),
                              ),
                        ]),
                      ),
                      if (v.competitors.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Panel(child: _list('COMPETITORS TO STUDY', v.competitors)),
                      ],
                      if (v.risks.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Panel(child: _list('BIGGEST RISKS', v.risks)),
                      ],
                      if (v.experiment.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Panel(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Caption('FIRST CHEAP EXPERIMENT'),
                          const SizedBox(height: 6),
                          Text(v.experiment),
                        ])),
                      ],
                      const SizedBox(height: 12),
                      const Text(
                          'An AI estimate from a language model. It has no live market data and can be wrong, so check the competitors yourself. Saved to History.',
                          style: TextStyle(color: kMuted, fontSize: 12)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: v.toMarkdown(widget.idea.name)));
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(const SnackBar(content: Text('Report copied.')));
                                },
                                icon: const Icon(Icons.copy, size: 18),
                                label: const Text('Copy'))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: _run, icon: const Icon(Icons.refresh, size: 18), label: const Text('Re-check'))),
                      ]),
                    ]),
        ),
      ),
    );
  }

  Widget _list(String title, List<String> items) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Caption(title),
        const SizedBox(height: 8),
        for (final c in items)
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('•  ', style: TextStyle(color: kAccent)),
                Expanded(child: Text(c)),
              ])),
      ]);
}
