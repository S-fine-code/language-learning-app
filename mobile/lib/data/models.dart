/// Content model: a center's course (one level, one book) → units → words.
/// Mirrors the planned Supabase tables (courses, units, words).
class Word {
  const Word({
    required this.id,
    required this.term,
    required this.translation,
    required this.transcription,
    required this.partOfSpeech,
    required this.example,
    required this.exampleTranslation,
  });

  final String id;
  final String term;
  final String translation;
  final String transcription;
  final String partOfSpeech;
  final String example;
  final String exampleTranslation;
}

class Unit {
  const Unit({required this.number, required this.title, required this.words});

  final int number;
  final String title;
  final List<Word> words;

  String get numberLabel => number.toString().padLeft(2, '0');
}

class Course {
  const Course({
    required this.level,
    required this.title,
    required this.units,
  });

  final String level;
  final String title;
  final List<Unit> units;

  int get wordCount => units.fold(0, (sum, u) => sum + u.words.length);
}

class Student {
  const Student({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;

  String get fullName => '$firstName $lastName';
}
