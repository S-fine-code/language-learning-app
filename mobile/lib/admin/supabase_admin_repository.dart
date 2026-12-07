import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_repository.dart';

/// The admin panel on Supabase. RLS lets a center admin read and edit only
/// their own center; creating or deleting sign-in accounts goes through the
/// manage-students Edge Function.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._db);

  final SupabaseClient _db;
  String? _centerId;

  String get _uid => _db.auth.currentUser!.id;

  Future<String> _myCenterId() async => _centerId ??= (await _db
      .from('profiles')
      .select('center_id')
      .eq('id', _uid)
      .single())['center_id'] as String;

  @override
  Future<String> centerName() async {
    final row = await _db.from('centers').select('name').eq('id', await _myCenterId()).single();
    return row['name'] as String;
  }

  @override
  Future<List<CourseInfo>> courses() async {
    final rows = await _db
        .from('courses')
        .select('id, level, title, sort_order, units(id, words(count))')
        .order('sort_order')
        .order('level');
    return [
      for (final r in rows)
        CourseInfo(
          id: r['id'] as String,
          level: r['level'] as String,
          title: r['title'] as String,
          unitCount: (r['units'] as List).length,
          wordCount: (r['units'] as List).fold<int>(
            0,
            (sum, u) => sum + ((u['words'] as List).firstOrNull?['count'] as int? ?? 0),
          ),
        ),
    ];
  }

  @override
  Future<void> addCourse({required String level, required String title}) async {
    final existing = await _db.from('courses').select('id');
    await _db.from('courses').insert({
      'center_id': await _myCenterId(),
      'level': level,
      'title': title,
      'sort_order': existing.length,
    });
  }

  @override
  Future<void> deleteCourse(String courseId) => _db.from('courses').delete().eq('id', courseId);

  @override
  Future<List<UnitData>> units(String courseId) async {
    final rows = await _db
        .from('units')
        .select('id, number, title, words(id, term, translation, transcription, '
            'part_of_speech, example, example_translation, sort_order)')
        .eq('course_id', courseId)
        .order('number');
    return [
      for (final u in rows)
        UnitData(
          id: u['id'] as String,
          number: u['number'] as int,
          title: u['title'] as String,
          words: [
            for (final w in (u['words'] as List).cast<Map<String, dynamic>>().toList()
              ..sort((a, b) => (a['sort_order'] as int).compareTo(b['sort_order'] as int)))
              WordData(
                id: w['id'] as String,
                term: w['term'] as String,
                translation: w['translation'] as String,
                transcription: w['transcription'] as String? ?? '',
                partOfSpeech: w['part_of_speech'] as String? ?? '',
                example: w['example'] as String? ?? '',
                exampleTranslation: w['example_translation'] as String? ?? '',
              ),
          ],
        ),
    ];
  }

  @override
  Future<void> addUnit(String courseId, {required int number, required String title}) async {
    try {
      await _db.from('units').insert({'course_id': courseId, 'number': number, 'title': title});
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw AdminException('Юнит с номером $number уже есть');
      rethrow;
    }
  }

  @override
  Future<void> deleteUnit(String unitId) => _db.from('units').delete().eq('id', unitId);

  Map<String, dynamic> _wordRow(WordData w) => {
        'term': w.term,
        'translation': w.translation,
        'transcription': w.transcription,
        'part_of_speech': w.partOfSpeech,
        'example': w.example,
        'example_translation': w.exampleTranslation,
      };

  @override
  Future<void> saveWord(String unitId, WordData word) async {
    if (word.id != null) {
      await _db.from('words').update(_wordRow(word)).eq('id', word.id!);
      return;
    }
    final last = await _db
        .from('words')
        .select('sort_order')
        .eq('unit_id', unitId)
        .order('sort_order', ascending: false)
        .limit(1);
    final next = last.isEmpty ? 0 : (last.first['sort_order'] as int) + 1;
    await _db.from('words').insert({..._wordRow(word), 'unit_id': unitId, 'sort_order': next});
  }

  @override
  Future<void> deleteWord(String wordId) => _db.from('words').delete().eq('id', wordId);

  @override
  Future<ImportResult> importWords(String courseId, List<WordRow> rows) async {
    final existing = await units(courseId);
    final unitIds = {for (final u in existing) u.number: u.id};
    final terms = {
      for (final u in existing) u.number: {for (final w in u.words) w.term.toLowerCase()},
    };
    final nextOrder = {for (final u in existing) u.number: u.words.length};

    // Missing units first, in one request.
    final newUnits = <int, String>{};
    for (final r in rows) {
      if (!unitIds.containsKey(r.unitNumber)) newUnits.putIfAbsent(r.unitNumber, () => r.unitTitle);
    }
    if (newUnits.isNotEmpty) {
      final created = await _db
          .from('units')
          .insert([
            for (final e in newUnits.entries) {'course_id': courseId, 'number': e.key, 'title': e.value},
          ])
          .select('id, number');
      for (final u in created) {
        unitIds[u['number'] as int] = u['id'] as String;
      }
    }

    final inserts = <Map<String, dynamic>>[];
    var skipped = 0;
    for (final r in rows) {
      final seen = terms.putIfAbsent(r.unitNumber, () => {});
      if (!seen.add(r.word.term.toLowerCase())) {
        skipped++;
        continue;
      }
      final order = nextOrder[r.unitNumber] ?? 0;
      nextOrder[r.unitNumber] = order + 1;
      inserts.add({..._wordRow(r.word), 'unit_id': unitIds[r.unitNumber], 'sort_order': order});
    }
    for (var i = 0; i < inserts.length; i += 500) {
      await _db.from('words').insert(inserts.sublist(i, (i + 500).clamp(0, inserts.length)));
    }
    return ImportResult(added: inserts.length, skipped: skipped, newUnits: newUnits.length);
  }

  @override
  Future<List<StudentInfo>> students() async {
    final rows = await _db
        .from('student_stats')
        .select('id, full_name, login, course_id, learned_words, last_session_at')
        .order('full_name');
    return [
      for (final r in rows)
        StudentInfo(
          id: r['id'] as String,
          fullName: r['full_name'] as String,
          login: r['login'] as String? ?? '',
          courseId: r['course_id'] as String?,
          learnedWords: r['learned_words'] as int,
          lastSessionAt: r['last_session_at'] == null
              ? null
              : DateTime.parse(r['last_session_at'] as String).toLocal(),
        ),
    ];
  }

  Future<void> _manage(Map<String, dynamic> body) async {
    try {
      await _db.functions.invoke('manage-students', body: body);
    } on FunctionException catch (e) {
      final details = e.details;
      throw AdminException(
        details is Map && details['error'] != null ? '${details['error']}' : 'Ошибка сервера (${e.status})',
      );
    }
  }

  @override
  Future<void> createStudent({
    required String fullName,
    required String login,
    required String password,
    String? courseId,
  }) =>
      _manage({
        'action': 'create',
        'full_name': fullName,
        'login': login,
        'password': password,
        'course_id': courseId,
      });

  @override
  Future<void> setStudentCourse(String studentId, String? courseId) =>
      _db.from('profiles').update({'course_id': courseId}).eq('id', studentId);

  @override
  Future<void> setStudentPassword(String studentId, String password) =>
      _manage({'action': 'set_password', 'user_id': studentId, 'password': password});

  @override
  Future<void> deleteStudent(String studentId) =>
      _manage({'action': 'delete', 'user_id': studentId});

  @override
  Future<List<InviteCode>> inviteCodes() async {
    final rows = await _db
        .from('invite_codes')
        .select('code, full_name, course_id')
        .isFilter('used_at', null)
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        InviteCode(
          code: r['code'] as String,
          fullName: r['full_name'] as String,
          courseId: r['course_id'] as String?,
        ),
    ];
  }

  @override
  Future<String> createInviteCode({required String fullName, String? courseId}) async {
    // The database fills in the code and the admin's center.
    final row = await _db
        .from('invite_codes')
        .insert({'full_name': fullName, 'course_id': courseId})
        .select('code')
        .single();
    return row['code'] as String;
  }

  @override
  Future<void> deleteInviteCode(String code) => _db.from('invite_codes').delete().eq('code', code);

  @override
  Future<void> signOut() => _db.auth.signOut();
}
