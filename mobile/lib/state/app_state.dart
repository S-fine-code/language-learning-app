import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../data/models.dart';

enum WordFilter { newWords, all, difficult }

/// Spaced repetition (Leitner boxes). "Знаю" moves a word one box up and
/// schedules it further away; "Не знаю" sends it back to box 0, due now.
class WordProgress {
  WordProgress({required this.nextReview});

  int box = 0;
  int timesUnknown = 0;
  DateTime nextReview;

  bool get isLearned => box > 0;
}

/// Days until the next review, indexed by box.
const reviewIntervalsDays = [0, 1, 3, 7, 14, 30];

class StudySession {
  StudySession({required this.title, required this.words});

  final String title;
  final List<Word> words;
  int index = 0;
  int known = 0;

  /// Words answered "Знаю" (button or swipe right); the check at the end
  /// of the session quizzes exactly these.
  final List<Word> knownWords = [];

  /// Correct answers in the final check; null until it is done.
  int? quizScore;

  bool get needsQuiz => isFinished && knownWords.isNotEmpty && quizScore == null;

  bool get isFinished => index >= words.length;
  Word get current => words[index];
}

class SessionResult {
  const SessionResult({
    required this.date,
    required this.title,
    required this.known,
    required this.total,
  });

  final DateTime date;
  final String title;
  final int known;
  final int total;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Where progress is saved. The app uses the Supabase backend; the offline
/// demo and the tests run without one.
abstract interface class AppBackend {
  void saveProgress(String wordId, WordProgress progress);
  void saveSession(SessionResult result);
  void saveDailyGoal(int goal);
  Future<void> signOut();

  /// True while answers given offline are waiting to be sent.
  ValueListenable<bool> get hasUnsentChanges;
}

/// All app state for the student app. Loaded from the server at sign-in;
/// every answer is saved back as it happens.
class AppState extends ChangeNotifier {
  AppState({
    required this.course,
    required this.student,
    this.backend,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final Course course;
  final Student student;
  final AppBackend? backend;
  final DateTime Function() _now;

  // ---- Navigation ----
  int tab = 0;

  void openTab(int index) {
    tab = index;
    notifyListeners();
  }

  // ---- Settings ----
  int dailyGoal = 15;

  void setDailyGoal(int value) {
    dailyGoal = value;
    backend?.saveDailyGoal(value);
    notifyListeners();
  }

  // ---- Progress ----
  final Map<String, WordProgress> _progress = {};
  final Set<DateTime> _studyDays = {};
  final List<SessionResult> history = [];
  DateTime? _todayDate;
  final Set<String> _wordsToday = {};

  WordProgress? progressOf(Word w) => _progress[w.id];

  int get wordsToday =>
      _todayDate == _day(_now()) ? _wordsToday.length : 0;

  int get learnedCount => _progress.values.where((p) => p.isLearned).length;

  int learnedInUnit(Unit u) =>
      u.words.where((w) => _progress[w.id]?.isLearned ?? false).length;

  bool isUnitCompleted(Unit u) => learnedInUnit(u) == u.words.length;

  int get completedUnits => course.units.where(isUnitCompleted).length;

  /// The first unit that is not completed yet.
  Unit get currentUnit => course.units.firstWhere(
        (u) => !isUnitCompleted(u),
        orElse: () => course.units.last,
      );

  List<Word> get dueWords {
    final now = _now();
    return [
      for (final u in course.units)
        for (final w in u.words)
          if (_progress[w.id] case final p? when !p.nextReview.isAfter(now)) w,
    ];
  }

  /// Longest run of consecutive study days.
  int get bestStreak {
    // UTC so a daylight-saving shift cannot turn one day into 23 hours.
    final days = [
      for (final d in _studyDays) DateTime.utc(d.year, d.month, d.day),
    ]..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      best = max(best, run);
      prev = d;
    }
    return best;
  }

  // ---- Study ----
  int selectedUnitIndex = 0;
  WordFilter filter = WordFilter.newWords;
  int wordsPerSession = 15;
  StudySession? session;

  Unit get selectedUnit => course.units[selectedUnitIndex];

  void selectUnit(int index) {
    selectedUnitIndex = index;
    notifyListeners();
  }

  void setFilter(WordFilter value) {
    filter = value;
    notifyListeners();
  }

  void changeWordsPerSession(int delta) {
    wordsPerSession = (wordsPerSession + delta).clamp(5, 50);
    notifyListeners();
  }

  List<Word> wordsFor(Unit unit, WordFilter filter) {
    return unit.words.where((w) {
      final p = _progress[w.id];
      return switch (filter) {
        WordFilter.newWords => p == null,
        WordFilter.all => true,
        WordFilter.difficult => p != null && p.timesUnknown > 0,
      };
    }).toList();
  }

  /// Opens the "Учить" tab set up for [unit].
  void openUnit(Unit unit) {
    selectedUnitIndex = course.units.indexOf(unit);
    filter = wordsFor(unit, WordFilter.newWords).isEmpty
        ? WordFilter.all
        : WordFilter.newWords;
    session = null;
    tab = 2;
    notifyListeners();
  }

  /// Returns false when the filter leaves no words to study.
  bool startUnitSession() {
    final words = wordsFor(selectedUnit, filter).take(wordsPerSession).toList();
    if (words.isEmpty) return false;
    final u = selectedUnit;
    session = StudySession(
      title: 'UNIT ${u.number} · ${u.title.toUpperCase()}',
      words: words,
    );
    notifyListeners();
    return true;
  }

  void startReviewSession() {
    final words = dueWords.take(wordsPerSession).toList();
    if (words.isEmpty) return;
    session = StudySession(title: 'ПОВТОРЕНИЕ', words: words);
    tab = 2;
    notifyListeners();
  }

  void answer({required bool known}) {
    final s = session;
    if (s == null || s.isFinished) return;
    final now = _now();
    final word = s.current;
    final p = _progress.putIfAbsent(word.id, () => WordProgress(nextReview: now));
    if (known) {
      p.box = min(p.box + 1, reviewIntervalsDays.length - 1);
      p.nextReview = _day(now).add(Duration(days: reviewIntervalsDays[p.box]));
      s.known++;
      s.knownWords.add(word);
    } else {
      p.box = 0;
      p.timesUnknown++;
      p.nextReview = now;
    }

    final today = _day(now);
    if (_todayDate != today) {
      _todayDate = today;
      _wordsToday.clear();
    }
    _wordsToday.add(word.id);
    backend?.saveProgress(word.id, p);

    s.index++;
    if (s.isFinished) {
      _studyDays.add(today);
      final result = SessionResult(
        date: now,
        title: s.title,
        known: s.known,
        total: s.words.length,
      );
      history.insert(0, result);
      backend?.saveSession(result);
    }
    notifyListeners();
  }

  /// A word marked as known but missed in the final check goes back to
  /// the start of the review cycle, like a "Не знаю" answer.
  void quizMistake(Word word) {
    final p = _progress.putIfAbsent(word.id, () => WordProgress(nextReview: _now()));
    p.box = 0;
    p.timesUnknown++;
    p.nextReview = _now();
    backend?.saveProgress(word.id, p);
    notifyListeners();
  }

  void finishQuiz(int correct) {
    final s = session;
    if (s == null) return;
    s.quizScore = correct;
    notifyListeners();
  }

  void closeSession() {
    session = null;
    notifyListeners();
  }

  /// Puts back what the server returned at sign-in. [studiedAt] is when each
  /// word was last answered; those answered today count toward the goal.
  void restore({
    required Map<String, WordProgress> progress,
    required Map<String, DateTime> studiedAt,
    required List<SessionResult> sessions,
  }) {
    final today = _day(_now());
    _progress.addAll(progress);
    _todayDate = today;
    _wordsToday.addAll([
      for (final e in studiedAt.entries)
        if (_day(e.value) == today) e.key,
    ]);
    history.addAll(sessions);
    _studyDays.addAll(sessions.map((r) => _day(r.date)));
  }

  /// Fills in a believable history so the demo does not start empty:
  /// units 1–2 learned (12 words due for review), a 7-day streak.
  void seedDemoProgress() {
    final now = _now();
    final today = _day(now);
    var i = 0;
    for (final u in course.units.take(2)) {
      for (final w in u.words) {
        final due = i++ < 12;
        _progress[w.id] = WordProgress(
          nextReview: due
              ? today.subtract(const Duration(days: 1))
              : today.add(const Duration(days: 3)),
        )..box = due ? 1 : 2;
      }
    }
    for (var d = 1; d <= 7; d++) {
      _studyDays.add(today.subtract(Duration(days: d)));
    }
    history.addAll([
      SessionResult(
        date: today.subtract(const Duration(days: 1, hours: -19)),
        title: 'UNIT 2 · MY FAMILY',
        known: 7,
        total: 8,
      ),
      SessionResult(
        date: today.subtract(const Duration(days: 2, hours: -18)),
        title: 'UNIT 1 · HELLO!',
        known: 8,
        total: 8,
      ),
    ]);
  }
}

/// Makes [AppState] available to every screen and rebuilds them on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
