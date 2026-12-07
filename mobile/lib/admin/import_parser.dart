import 'dart:convert';

import 'package:excel/excel.dart';

import 'admin_repository.dart';

/// Reads a word table exported from Excel (.xlsx) or saved as .csv.
/// The first row holds column names, as in docs/words-template.csv:
/// unit_number, unit_title, term, translation, transcription,
/// part_of_speech, example, example_translation (level and book are ignored:
/// the admin picks the course before importing).
class ParsedTable {
  const ParsedTable(this.rows, this.problems);

  final List<WordRow> rows;

  /// Rows that could not be read, as "Строка 5: ...".
  final List<String> problems;
}

ParsedTable parseWordTable(String fileName, List<int> bytes) {
  final lower = fileName.toLowerCase();
  final List<List<String>> cells;
  if (lower.endsWith('.xlsx')) {
    final sheet = Excel.decodeBytes(bytes).tables.values.first;
    cells = [
      for (final row in sheet.rows)
        [for (final c in row) c?.value?.toString().trim() ?? ''],
    ];
  } else if (lower.endsWith('.csv')) {
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.startsWith('﻿')) text = text.substring(1);
    cells = parseCsv(text);
  } else {
    throw const FormatException('Нужен файл .xlsx или .csv');
  }
  return rowsFromCells(cells);
}

ParsedTable rowsFromCells(List<List<String>> cells) {
  final nonEmpty = cells.where((r) => r.any((c) => c.trim().isNotEmpty)).toList();
  if (nonEmpty.isEmpty) throw const FormatException('Файл пустой');

  final header = [for (final h in nonEmpty.first) h.trim().toLowerCase()];
  int col(String name) => header.indexOf(name);
  final missing = ['unit_number', 'term', 'translation'].where((c) => col(c) < 0).toList();
  if (missing.isNotEmpty) {
    throw FormatException('В первой строке нет колонок: ${missing.join(', ')}');
  }

  String cell(List<String> row, String name) {
    final i = col(name);
    return i >= 0 && i < row.length ? row[i].trim() : '';
  }

  final rows = <WordRow>[];
  final problems = <String>[];
  for (final (i, row) in nonEmpty.skip(1).indexed) {
    final line = i + 2;
    final number = int.tryParse(cell(row, 'unit_number').replaceAll(RegExp(r'\.0+$'), ''));
    final term = cell(row, 'term');
    final translation = cell(row, 'translation');
    if (number == null || number < 1) {
      problems.add('Строка $line: номер юнита должен быть числом');
    } else if (term.isEmpty || translation.isEmpty) {
      problems.add('Строка $line: нет слова или перевода');
    } else {
      final unitTitle = cell(row, 'unit_title');
      rows.add(WordRow(
        unitNumber: number,
        unitTitle: unitTitle.isEmpty ? 'Unit $number' : unitTitle,
        word: WordData(
          term: term,
          translation: translation,
          transcription: cell(row, 'transcription'),
          partOfSpeech: cell(row, 'part_of_speech'),
          example: cell(row, 'example'),
          exampleTranslation: cell(row, 'example_translation'),
        ),
      ));
    }
  }
  return ParsedTable(rows, problems);
}

/// CSV with quotes ("a, b" and "" inside quotes), comma or semicolon
/// separated (Excel in Russian locale saves with ";").
List<List<String>> parseCsv(String text) {
  final firstLine = text.split('\n').first;
  final sep = ';'.allMatches(firstLine).length > ','.allMatches(firstLine).length ? ';' : ',';
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(ch);
      }
    } else if (ch == '"') {
      quoted = true;
    } else if (ch == sep) {
      row.add(field.toString());
      field.clear();
    } else if (ch == '\n' || ch == '\r') {
      if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
    } else {
      field.write(ch);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}
