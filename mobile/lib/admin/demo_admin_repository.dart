import 'dart:math';

import '../data/demo_course.dart';
import 'admin_repository.dart';

/// The admin panel without a server: demo data in memory, for showing the
/// panel to a center (`--dart-define=DEMO=admin`) and for tests.
class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository({DateTime? now, this.onExit}) {
    final today = now ?? DateTime.now();
    _courses['c1'] = _Course('c1', 'Beginner', demoCourse.title);
    _courses['c2'] = _Course('c2', 'Elementary', 'English for everyday life 2');
    for (final u in demoCourse.units) {
      _courses['c1']!.units.add(UnitData(
        id: 'u${u.number}',
        number: u.number,
        title: u.title,
        words: [
          for (final w in u.words)
            WordData(
              id: w.id,
              term: w.term,
              translation: w.translation,
              transcription: w.transcription,
              partOfSpeech: w.partOfSpeech,
              example: w.example,
              exampleTranslation: w.exampleTranslation,
            ),
        ],
      ));
    }
    for (final s in [
      ('s1', 'Мадина Саидова', 'madina', 'c1', 16, today.subtract(const Duration(days: 1))),
      ('s2', 'Тимур Каримов', 'timur', 'c1', 41, today),
      ('s3', 'Зарина Набиева', 'zarina', 'c1', 5, today.subtract(const Duration(days: 12))),
      ('s4', 'Фарход Алиев', 'farhod', null, 0, null),
    ]) {
      _students[s.$1] = StudentInfo(
        id: s.$1,
        fullName: s.$2,
        login: s.$3,
        courseId: s.$4,
        learnedWords: s.$5,
        lastSessionAt: s.$6,
      );
    }
  }

  final _courses = <String, _Course>{};
  final _students = <String, StudentInfo>{};
  var _nextId = 100;

  String _id() => 'id${_nextId++}';

  @override
  Future<String> centerName() async => 'Demo Language Center';

  @override
  Future<List<CourseInfo>> courses() async => [
        for (final c in _courses.values)
          CourseInfo(
            id: c.id,
            level: c.level,
            title: c.title,
            unitCount: c.units.length,
            wordCount: c.units.fold(0, (sum, u) => sum + u.words.length),
          ),
      ];

  @override
  Future<void> addCourse({required String level, required String title}) async {
    final id = _id();
    _courses[id] = _Course(id, level, title);
  }

  @override
  Future<void> deleteCourse(String courseId) async {
    _courses.remove(courseId);
    _students.updateAll((_, s) => s.courseId == courseId ? _withCourse(s, null) : s);
  }

  @override
  Future<List<UnitData>> units(String courseId) async =>
      [..._courses[courseId]!.units]..sort((a, b) => a.number.compareTo(b.number));

  @override
  Future<void> addUnit(String courseId, {required int number, required String title}) async {
    final units = _courses[courseId]!.units;
    if (units.any((u) => u.number == number)) {
      throw AdminException('Юнит с номером $number уже есть');
    }
    units.add(UnitData(id: _id(), number: number, title: title, words: []));
  }

  @override
  Future<void> deleteUnit(String unitId) async {
    for (final c in _courses.values) {
      c.units.removeWhere((u) => u.id == unitId);
    }
  }

  @override
  Future<void> saveWord(String unitId, WordData word) async {
    for (final c in _courses.values) {
      for (final u in c.units.where((u) => u.id == unitId)) {
        final saved = WordData(
          id: word.id ?? _id(),
          term: word.term,
          translation: word.translation,
          transcription: word.transcription,
          partOfSpeech: word.partOfSpeech,
          example: word.example,
          exampleTranslation: word.exampleTranslation,
        );
        final i = u.words.indexWhere((w) => w.id == word.id);
        if (word.id != null && i >= 0) {
          u.words[i] = saved;
        } else {
          u.words.add(saved);
        }
      }
    }
  }

  @override
  Future<void> deleteWord(String wordId) async {
    for (final c in _courses.values) {
      for (final u in c.units) {
        u.words.removeWhere((w) => w.id == wordId);
      }
    }
  }

  @override
  Future<ImportResult> importWords(String courseId, List<WordRow> rows) async {
    final units = _courses[courseId]!.units;
    var added = 0, skipped = 0, newUnits = 0;
    for (final r in rows) {
      var unit = units.where((u) => u.number == r.unitNumber).firstOrNull;
      if (unit == null) {
        unit = UnitData(id: _id(), number: r.unitNumber, title: r.unitTitle, words: []);
        units.add(unit);
        newUnits++;
      }
      if (unit.words.any((w) => w.term.toLowerCase() == r.word.term.toLowerCase())) {
        skipped++;
      } else {
        await saveWord(unit.id, r.word);
        added++;
      }
    }
    return ImportResult(added: added, skipped: skipped, newUnits: newUnits);
  }

  @override
  Future<List<StudentInfo>> students() async =>
      _students.values.toList()..sort((a, b) => a.fullName.compareTo(b.fullName));

  @override
  Future<void> createStudent({
    required String fullName,
    required String login,
    required String password,
    String? courseId,
  }) async {
    if (_students.values.any((s) => s.login == login)) {
      throw AdminException('Такой логин уже занят');
    }
    final id = _id();
    _students[id] = StudentInfo(
      id: id,
      fullName: fullName,
      login: login,
      courseId: courseId,
      learnedWords: 0,
      lastSessionAt: null,
    );
  }

  @override
  Future<void> setStudentCourse(String studentId, String? courseId) async {
    _students[studentId] = _withCourse(_students[studentId]!, courseId);
  }

  @override
  Future<void> setStudentPassword(String studentId, String password) async {}

  @override
  Future<void> deleteStudent(String studentId) async => _students.remove(studentId);

  final _codes = <InviteCode>[
    const InviteCode(code: 'K7M4P9QX', fullName: 'Дилноза Рахимова', courseId: 'c1'),
  ];

  @override
  Future<List<InviteCode>> inviteCodes() async => List.of(_codes);

  @override
  Future<String> createInviteCode({required String fullName, String? courseId}) async {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final random = Random();
    final code = String.fromCharCodes(
      List.generate(8, (_) => alphabet.codeUnitAt(random.nextInt(alphabet.length))),
    );
    _codes.insert(0, InviteCode(code: code, fullName: fullName, courseId: courseId));
    return code;
  }

  @override
  Future<void> deleteInviteCode(String code) async => _codes.removeWhere((c) => c.code == code);

  @override
  Future<void> signOut() async => onExit?.call();

  /// Called on "Выйти" (back to the login screen when opened from there).
  final void Function()? onExit;

  static StudentInfo _withCourse(StudentInfo s, String? courseId) => StudentInfo(
        id: s.id,
        fullName: s.fullName,
        login: s.login,
        courseId: courseId,
        learnedWords: s.learnedWords,
        lastSessionAt: s.lastSessionAt,
      );
}

class _Course {
  _Course(this.id, this.level, this.title);

  final String id;
  final String level;
  final String title;
  final units = <UnitData>[];
}
