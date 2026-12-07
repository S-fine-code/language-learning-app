import 'package:english_app/data/demo_course.dart';
import 'package:english_app/state/app_state.dart';
import 'package:english_app/ui/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home shows demo data and a unit session runs to the end',
      (tester) async {
    // A tall phone screen so the flashcard is visible without scrolling.
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState(course: demoCourse, student: demoStudent)
      ..seedDemoProgress();
    await tester.pumpWidget(EnglishApp(state: state));

    expect(find.text('Привет, Мадина 👋'), findsOneWidget);
    expect(find.text('0 / 15'), findsWidgets);
    expect(find.text('Пора повторить · 12 слов →'), findsOneWidget);

    // Units 1–2 are learned, so "Открыть" leads to unit 3.
    await tester.tap(find.text('Открыть →'));
    await tester.pump();
    expect(find.text('Unit 3 · My home'), findsOneWidget);

    await tester.tap(find.text('Начать занятие'));
    await tester.pumpAndSettle();
    expect(find.text('house'), findsOneWidget);
    expect(find.text('1 / 8'), findsOneWidget);

    // Like Anki: the answer stays hidden until the card is turned over.
    expect(find.text('Знаю →'), findsNothing);
    await tester.tap(find.text('house'));
    await tester.pumpAndSettle();
    expect(find.text('дом'), findsOneWidget);

    // A corner of the card, away from the speaker button.
    Offset cardCorner() =>
        tester.getTopLeft(find.byType(IndexedStack).last) + const Offset(30, 30);

    // Cards 1–4 are answered with the buttons, 5–8 with swipes;
    // even cards are "known" either way.
    for (var i = 0; i < 8; i++) {
      final known = i.isEven;
      if (i < 4) {
        if (i > 0) {
          await tester.tapAt(cardCorner());
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(known ? 'Знаю →' : '← Не знаю'));
      } else {
        await tester.dragFrom(cardCorner(), Offset(known ? 300 : -300, 0));
      }
      await tester.pumpAndSettle();
    }

    // The four known words come back as a translation check.
    expect(find.text('Проверка знаний'), findsOneWidget);
    final knownWords = state.session!.knownWords;
    for (var i = 0; i < knownWords.length; i++) {
      final asked = knownWords.firstWhere((w) => find.text(w.term).evaluate().isNotEmpty);
      await tester.tap(find.text(asked.translation));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }
    expect(find.text('Проверка: 4 из 4'), findsOneWidget);
    expect(find.text('Знаю: 4 из 8'), findsOneWidget);
    expect(state.wordsToday, 8);
  });
}
