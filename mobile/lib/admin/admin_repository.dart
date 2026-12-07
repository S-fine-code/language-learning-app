/// What the center admin panel reads and changes. Implemented on Supabase
/// and in memory (demo mode and tests).
abstract interface class AdminRepository {
  Future<String> centerName();

  Future<List<CourseInfo>> courses();
  Future<void> addCourse({required String level, required String title});
  Future<void> deleteCourse(String courseId);

  Future<List<UnitData>> units(String courseId);
  Future<void> addUnit(String courseId, {required int number, required String title});
  Future<void> deleteUnit(String unitId);
  Future<void> saveWord(String unitId, WordData word);
  Future<void> deleteWord(String wordId);

  /// Adds the rows to the course, creating units by number as needed.
  /// A word already in its unit (same term) is skipped.
  Future<ImportResult> importWords(String courseId, List<WordRow> rows);

  Future<List<StudentInfo>> students();
  Future<void> createStudent({
    required String fullName,
    required String login,
    required String password,
    String? courseId,
  });
  Future<void> setStudentCourse(String studentId, String? courseId);
  Future<void> setStudentPassword(String studentId, String password);
  Future<void> deleteStudent(String studentId);

  /// Individual sign-up codes not used yet, newest first.
  Future<List<InviteCode>> inviteCodes();

  /// Makes a code for one student; returns it.
  Future<String> createInviteCode({required String fullName, String? courseId});
  Future<void> deleteInviteCode(String code);

  Future<void> signOut();
}

/// A code a student enters in the app to sign up into the center and level.
class InviteCode {
  const InviteCode({required this.code, required this.fullName, required this.courseId});

  final String code;
  final String fullName;
  final String? courseId;

  /// "K7M4P9QX" → "K7M4-P9QX", easier to read out and type.
  static String format(String code) =>
      code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;
}

/// A user-facing error (already in Russian) from the admin backend.
class AdminException implements Exception {
  AdminException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CourseInfo {
  const CourseInfo({
    required this.id,
    required this.level,
    required this.title,
    required this.unitCount,
    required this.wordCount,
  });

  final String id;
  final String level;
  final String title;
  final int unitCount;
  final int wordCount;

  String get label => '$level · $title';
}

class UnitData {
  const UnitData({required this.id, required this.number, required this.title, required this.words});

  final String id;
  final int number;
  final String title;
  final List<WordData> words;
}

class WordData {
  const WordData({
    this.id,
    required this.term,
    required this.translation,
    this.transcription = '',
    this.partOfSpeech = '',
    this.example = '',
    this.exampleTranslation = '',
  });

  /// Null for a word not saved yet.
  final String? id;
  final String term;
  final String translation;
  final String transcription;
  final String partOfSpeech;
  final String example;
  final String exampleTranslation;
}

/// One row of an imported table (see docs/words-template.csv).
class WordRow {
  const WordRow({required this.unitNumber, required this.unitTitle, required this.word});

  final int unitNumber;
  final String unitTitle;
  final WordData word;
}

class ImportResult {
  const ImportResult({required this.added, required this.skipped, required this.newUnits});

  final int added;
  final int skipped;
  final int newUnits;
}

class StudentInfo {
  const StudentInfo({
    required this.id,
    required this.fullName,
    required this.login,
    required this.courseId,
    required this.learnedWords,
    required this.lastSessionAt,
  });

  final String id;
  final String fullName;
  final String login;
  final String? courseId;
  final int learnedWords;
  final DateTime? lastSessionAt;
}
