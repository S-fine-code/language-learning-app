import 'dart:convert';
import 'dart:io';

import 'package:english_app/admin/admin_home.dart';
import 'package:english_app/admin/demo_admin_repository.dart';
import 'package:english_app/admin/import_parser.dart';
import 'package:english_app/ui/app.dart';
import 'package:excel/excel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('word table import', () {
    test('reads the template CSV that centers fill in', () {
      final bytes = File('../docs/words-template.csv').readAsBytesSync();
      final t = parseWordTable('words-template.csv', bytes);
      expect(t.problems, isEmpty);
      expect(t.rows.length, 4);
      expect(t.rows.first.word.example, "Hello, I'm Anna.");
      expect(t.rows.last.unitNumber, 4);
      expect(t.rows.last.word.term, 'wake up');
    });

    test('reads the Excel template too', () {
      final bytes = File('../docs/words-template.xlsx').readAsBytesSync();
      final t = parseWordTable('words-template.xlsx', bytes);
      expect(t.problems, isEmpty);
      expect(t.rows.map((r) => r.word.term), ['hello', 'name', 'car', 'wake up']);
      expect(t.rows.first.word.translation, 'привет');
    });

    test('Russian Excel CSV: semicolons, quotes, BOM, bad rows reported', () {
      const csv = '﻿unit_number;unit_title;term;translation\r\n'
          '1;Hello!;"say ""hi""";сказать «привет»\r\n'
          'x;Bad;word;слово\r\n'
          '2;Family;;пусто\r\n';
      final t = parseWordTable('a.csv', utf8.encode(csv));
      expect(t.rows.single.word.term, 'say "hi"');
      expect(t.problems, hasLength(2));
      expect(t.problems.first, startsWith('Строка 3'));
    });

    test('reads .xlsx', () {
      final excel = Excel.createExcel();
      final sheet = excel[excel.getDefaultSheet()!];
      sheet.appendRow([TextCellValue('unit_number'), TextCellValue('term'), TextCellValue('translation')]);
      sheet.appendRow([IntCellValue(3), TextCellValue('house'), TextCellValue('дом')]);
      final t = parseWordTable('book.xlsx', excel.encode()!);
      expect(t.rows.single.unitNumber, 3);
      expect(t.rows.single.unitTitle, 'Unit 3');
      expect(t.rows.single.word.translation, 'дом');
    });

    test('a file without the needed columns is refused', () {
      expect(() => parseWordTable('a.csv', utf8.encode('a,b\n1,2\n')), throwsFormatException);
    });
  });

  test('import adds new words and units, skips repeats', () async {
    final repo = DemoAdminRepository();
    final t = rowsFromCells([
      ['unit_number', 'unit_title', 'term', 'translation'],
      ['1', 'Hello!', 'hello', 'привет'], // already in unit 1
      ['1', 'Hello!', 'please', 'пожалуйста'],
      ['13', 'Sport', 'ball', 'мяч'],
    ]);
    final r = await repo.importWords('c1', t.rows);
    expect((r.added, r.skipped, r.newUnits), (2, 1, 1));
    final units = await repo.units('c1');
    expect(units.last.title, 'Sport');
    expect(units.first.words.last.term, 'please');
  });

  testWidgets('admin panel: courses, then students with a new student added', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = DemoAdminRepository();
    await tester.pumpWidget(EnglishApp(home: AdminHome(repo: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Demo Language Center'), findsOneWidget);
    expect(find.text('Beginner · English for everyday life'), findsOneWidget);
    expect(find.text('12 юнитов · 75 слов'), findsOneWidget);

    await tester.tap(find.text('Студенты'));
    await tester.pumpAndSettle();
    expect(find.text('Тимур Каримов'), findsOneWidget);
    expect(find.text('12 дн. назад'), findsOneWidget);

    await tester.tap(find.text('Создать с паролем'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Имя и фамилия *'), 'Алия Рахимова');
    await tester.enterText(find.widgetWithText(TextField, 'Логин *'), 'aliya');
    await tester.enterText(find.widgetWithText(TextField, 'Пароль *'), '123');
    await tester.tap(find.text('Добавить').last);
    await tester.pump();
    expect(find.text('Пароль должен быть не короче 6 символов'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Пароль *'), 'secret1');
    await tester.tap(find.text('Добавить').last);
    await tester.pumpAndSettle();
    expect(find.text('Алия Рахимова'), findsOneWidget);
    expect(find.text('логин: aliya'), findsOneWidget);
  });

  testWidgets('admin issues an individual code for a student', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = DemoAdminRepository();
    await tester.pumpWidget(EnglishApp(home: AdminHome(repo: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Студенты'));
    await tester.pumpAndSettle();
    expect(find.text('Коды ждут регистрации · 1'), findsOneWidget);
    expect(find.text('K7M4-P9QX'), findsOneWidget);

    await tester.tap(find.text('Выдать код'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Имя и фамилия студента *'), 'Алия Рахимова');
    await tester.tap(find.text('Получить код'));
    await tester.pumpAndSettle();

    final code = (await repo.inviteCodes()).first;
    expect(code.fullName, 'Алия Рахимова');
    expect(code.courseId, 'c1');
    expect(code.code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{8}$')));
    expect(find.text('Код для: Алия Рахимова'), findsOneWidget);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('Коды ждут регистрации · 2'), findsOneWidget);
  });
}
