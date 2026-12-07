// Writes docs/words-template.xlsx from docs/words-template.csv.
// Run from mobile/:  dart run tool/make_template.dart
import 'dart:io';

import 'package:english_app/admin/import_parser.dart';
import 'package:excel/excel.dart';

void main() {
  final rows = parseCsv(File('../docs/words-template.csv').readAsStringSync());
  final excel = Excel.createExcel();
  final sheet = excel[excel.getDefaultSheet()!];
  for (final row in rows.where((r) => r.any((c) => c.isNotEmpty))) {
    sheet.appendRow([
      for (final c in row) int.tryParse(c) != null ? IntCellValue(int.parse(c)) : TextCellValue(c),
    ]);
  }
  for (var i = 0; i < rows.first.length; i++) {
    sheet.setColumnWidth(i, 22);
  }
  File('../docs/words-template.xlsx').writeAsBytesSync(excel.encode()!);
  stdout.writeln('docs/words-template.xlsx: ${rows.length - 1} rows');
}
