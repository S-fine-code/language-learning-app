import 'package:english_app/data/demo_course.dart';
import 'package:english_app/state/app_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late AppState state;

  setUp(() {
    now = DateTime(2026, 12, 3, 10);
    state = AppState(course: demoCourse, student: demoStudent, clock: () => now);
  });

  test('"Знаю" moves a word up a box and schedules it later', () {
    state.startUnitSession();
    final word = state.session!.current;

    state.answer(known: true);

    final p = state.progressOf(word)!;
    expect(p.box, 1);
    expect(p.nextReview, DateTime(2026, 12, 4));
    expect(state.learnedCount, 1);
    expect(state.dueWords, isEmpty);

    now = DateTime(2026, 12, 4, 9);
    expect(state.dueWords, [word]);
  });

  test('"Не знаю" makes a word due now and difficult', () {
    state.startUnitSession();
    final word = state.session!.current;

    state.answer(known: false);

    expect(state.progressOf(word)!.box, 0);
    expect(state.dueWords, [word]);
    expect(state.wordsFor(state.selectedUnit, WordFilter.difficult), [word]);
    expect(state.wordsFor(state.selectedUnit, WordFilter.newWords), isNot(contains(word)));
  });

  test('finishing a session records history and a study day', () {
    state.wordsPerSession = 5;
    state.startUnitSession();
    for (var i = 0; i < 5; i++) {
      state.answer(known: true);
    }

    expect(state.session!.isFinished, isTrue);
    expect(state.history.single.known, 5);
    expect(state.bestStreak, 1);
    expect(state.wordsToday, 5);

    now = DateTime(2026, 12, 4, 10);
    expect(state.wordsToday, 0);
  });

  test('known words go to the final check; a miss sends one back to review', () {
    state.wordsPerSession = 3;
    state.startUnitSession();
    final session = state.session!;
    final first = session.current;
    state.answer(known: true);
    state.answer(known: false);
    state.answer(known: true);

    expect(session.knownWords.length, 2);
    expect(session.knownWords.first, first);
    expect(session.needsQuiz, isTrue);

    state.quizMistake(first);
    state.finishQuiz(1);

    expect(session.needsQuiz, isFalse);
    expect(session.quizScore, 1);
    expect(state.progressOf(first)!.box, 0);
    expect(state.dueWords, contains(first));
  });

  test('demo seed: units 1–2 learned, 12 due, 7-day streak', () {
    state.seedDemoProgress();

    expect(state.completedUnits, 2);
    expect(state.currentUnit.number, 3);
    expect(state.dueWords.length, 12);
    expect(state.bestStreak, 7);
  });

  test('answers, finished sessions and the goal are sent to the backend', () {
    final backend = _FakeBackend();
    state = AppState(course: demoCourse, student: demoStudent, backend: backend, clock: () => now);
    state.wordsPerSession = 5;
    state.startUnitSession();
    for (var i = 0; i < 5; i++) {
      state.answer(known: i != 0);
    }
    state.setDailyGoal(20);

    expect(backend.progress.length, 5);
    expect(backend.progress['u1-hello']!.timesUnknown, 1);
    expect(backend.progress['u1-name']!.box, 1);
    expect(backend.sessions.single.known, 4);
    expect(backend.goal, 20);
  });

  test('restore: words answered today count toward the goal', () {
    final yesterday = DateTime(2026, 12, 2, 18);
    state.restore(
      progress: {
        'u1-hello': WordProgress(nextReview: DateTime(2026, 12, 3))..box = 1,
        'u1-name': WordProgress(nextReview: DateTime(2026, 12, 6))..box = 2,
      },
      studiedAt: {'u1-hello': DateTime(2026, 12, 3, 8), 'u1-name': yesterday},
      sessions: [
        SessionResult(date: yesterday, title: 'UNIT 1 · HELLO!', known: 2, total: 2),
        SessionResult(date: DateTime(2026, 12, 1, 18), title: 'UNIT 1 · HELLO!', known: 1, total: 2),
      ],
    );

    expect(state.learnedCount, 2);
    expect(state.wordsToday, 1);
    expect(state.dueWords.map((w) => w.id), ['u1-hello']);
    expect(state.bestStreak, 2);
    expect(state.history.length, 2);
  });

  test('a unit with no new words opens with "Все слова"', () {
    state.seedDemoProgress();
    state.openUnit(demoCourse.units.first);

    expect(state.filter, WordFilter.all);
    expect(state.tab, 2);
  });
}

class _FakeBackend implements AppBackend {
  final progress = <String, WordProgress>{};
  final sessions = <SessionResult>[];
  int? goal;

  @override
  void saveProgress(String wordId, WordProgress p) => progress[wordId] = p;

  @override
  void saveSession(SessionResult result) => sessions.add(result);

  @override
  void saveDailyGoal(int value) => goal = value;

  @override
  Future<void> signOut() async {}

  @override
  final hasUnsentChanges = ValueNotifier(false);
}
