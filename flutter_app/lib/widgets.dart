import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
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
