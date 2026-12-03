import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';
import 'save_file.dart';

String _d(int? ms) {
  if (ms == null) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String _fileBase(String s) {
  final c = s.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return c.isEmpty ? 'idea' : c;
}

/// The built-in PDF font covers Latin text only. Other scripts become '?'.
String _latin(String s) =>
    String.fromCharCodes(s.runes.map((r) => (r == 10 || (r >= 32 && r < 127) || (r >= 160 && r <= 255) || r == 0x2022 || r == 0x2013 || r == 0x2019) ? r : 63));

Future<Uint8List> buildPdf(Idea idea) async {
  final doc = pw.Document(title: idea.name, author: 'SeedRoad');
  const green = PdfColor.fromInt(0xFF2E9E6B);
  pw.Widget field(String label, String v) => v.trim().isEmpty
      ? pw.SizedBox()
      : pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label.toUpperCase(), style: pw.TextStyle(fontSize: 9, color: green, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 2),
            pw.Text(_latin(v), style: const pw.TextStyle(fontSize: 12)),
          ]));
  final done = idea.tasks.where((t) => t.done).length;
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('SeedRoad  -  page ${c.pageNumber}/${c.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))),
    build: (c) => [
      pw.Text(_latin(idea.name), style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      pw.Text('${_latin(idea.category)}  |  Stage: ${_latin(idea.stage)}  |  Created ${_d(idea.createdAt)}',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.Divider(color: green),
      field('The problem', idea.problem),
      field('Target customer', idea.audience),
      field('Proposed solution', idea.solution),
      field('Notes', idea.notes),
      pw.SizedBox(height: 6),
      pw.Text('Execution roadmap  ($done of ${idea.tasks.length} done, ${idea.progress}%)',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headers: ['', 'Task', 'Details', 'Due'],
        data: [
          for (final t in idea.tasks) [t.done ? 'x' : '', _latin(t.title), _latin(t.description), _d(t.dueAt)]
        ],
        headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: green),
        cellStyle: const pw.TextStyle(fontSize: 10),
        columnWidths: {
          0: const pw.FixedColumnWidth(18),
          1: const pw.FlexColumnWidth(3),
          2: const pw.FlexColumnWidth(4),
          3: const pw.FixedColumnWidth(72),
        },
        cellAlignment: pw.Alignment.centerLeft,
      ),
    ],
  ));
  return doc.save();
}

Uint8List buildXlsx(List<Idea> ideas) {
  final book = xl.Excel.createExcel();
  final s1 = book['Ideas'];
  final s2 = book['Roadmap'];
  book.delete('Sheet1');
  xl.CellStyle head() => xl.CellStyle(bold: true);
  void row(xl.Sheet s, List<Object?> v, {bool bold = false}) {
    s.appendRow([
      for (final x in v)
        x is int ? xl.IntCellValue(x) : xl.TextCellValue((x ?? '').toString())
    ]);
    if (bold) {
      final r = s.maxRows - 1;
      for (var c = 0; c < v.length; c++) {
        s.cell(xl.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r)).cellStyle = head();
      }
    }
  }

  row(s1, ['Name', 'Category', 'Stage', 'Progress %', 'Problem', 'Target customer', 'Solution', 'Notes', 'Created'], bold: true);
  row(s2, ['Idea', 'Task', 'Details', 'Done', 'Due date', 'Completed on'], bold: true);
  for (final i in ideas) {
    row(s1, [i.name, i.category, i.stage, i.progress, i.problem, i.audience, i.solution, i.notes, _d(i.createdAt)]);
    for (final t in i.tasks) {
      row(s2, [i.name, t.title, t.description, t.done ? 'Yes' : 'No', _d(t.dueAt), _d(t.doneAt)]);
    }
  }
  s1.setColumnWidth(0, 28);
  for (var c = 4; c < 8; c++) {
    s1.setColumnWidth(c, 40);
  }
  s2.setColumnWidth(0, 28);
  s2.setColumnWidth(1, 34);
  s2.setColumnWidth(2, 50);
  return Uint8List.fromList(book.encode()!);
}

Future<void> exportPdf(Idea idea) async =>
    saveFile(await buildPdf(idea), '${_fileBase(idea.name)}_plan.pdf', 'application/pdf');

Future<void> exportXlsx(List<Idea> ideas, String base) async => saveFile(buildXlsx(ideas), '${_fileBase(base)}.xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
