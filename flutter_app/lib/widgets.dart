import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'models.dart';
import 'theme.dart';

/// Renders an AI answer (headings, tables, lists) in the app theme.
class AnswerMarkdown extends StatelessWidget {
  final String data;
  const AnswerMarkdown(this.data, {super.key});
  @override
  Widget build(BuildContext context) => MarkdownBody(
        data: data,
        selectable: true,
        styleSheet: MarkdownStyleSheet(
          p: const TextStyle(fontSize: 15, height: 1.5),
          h1: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.6),
          h2: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.6),
          h3: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kAccent, height: 1.7),
          strong: const TextStyle(fontWeight: FontWeight.w700),
          listBullet: const TextStyle(color: kAccent, fontSize: 15),
          blockSpacing: 12,
          horizontalRuleDecoration: const BoxDecoration(border: Border(top: BorderSide(color: kMuted, width: .5))),
          blockquoteDecoration: BoxDecoration(
              color: kBg, borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: kAccent, width: 3))),
          tableBorder: TableBorder.all(color: kMuted.withOpacity(.4), width: .6),
          tableHead: const TextStyle(fontWeight: FontWeight.w700),
          tableCellsPadding: const EdgeInsets.all(8),
          tableColumnWidth: const FlexColumnWidth(),
          code: const TextStyle(fontFamily: 'monospace', fontSize: 13, backgroundColor: kBg),
        ),
      );
}

/// Weekly activity: tasks finished per day, streak and overdue count.
class InsightsCard extends StatelessWidget {
  final Insights data;
  const InsightsCard(this.data, {super.key});
  @override
  Widget build(BuildContext context) {
    final maxV = data.last7.fold<int>(1, (a, b) => b > a ? b : a);
    final now = DateTime.now();
    const wd = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    Widget stat(String v, String l, {Color? c}) => Expanded(
            child: Column(children: [
          Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c)),
          Text(l, style: const TextStyle(color: kMuted, fontSize: 11), textAlign: TextAlign.center),
        ]));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Caption('YOUR PROGRESS'),
        const SizedBox(height: 10),
        Row(children: [
          stat('${data.tasksDone}/${data.tasksTotal}', 'tasks done'),
          stat('${data.doneThisWeek}', 'this week'),
          stat('${data.streak}', 'day streak', c: data.streak > 0 ? const Color(0xFFF5C451) : null),
          stat('${data.overdue}', 'overdue', c: data.overdue > 0 ? const Color(0xFFFF7A7A) : null),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          height: 64,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    height: 4 + 36.0 * data.last7[i] / maxV,
                    decoration: BoxDecoration(
                        color: data.last7[i] > 0 ? kAccent : kBg, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(height: 4),
                  Text(wd[now.subtract(Duration(days: 6 - i)).weekday - 1],
                      style: const TextStyle(color: kMuted, fontSize: 10)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}
