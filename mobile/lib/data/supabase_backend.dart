import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/app_state.dart';
import 'local_cache.dart';
import 'models.dart';

/// The student has no level yet: the center has not assigned a course.
class NoCourseException implements Exception {}

/// Loads the signed-in student's course and progress and saves answers back.
///
/// Works offline: the last download is kept on the device, and answers given
/// without internet wait in an outbox that is sent when the connection is back.
/// Row Level Security on the server limits every query to the student's own
/// center and own progress.
class SupabaseBackend implements AppBackend {
  SupabaseBackend(this._db, {SharedPreferencesAsync? prefs, String? userId})
      : _uid = userId ?? _db.auth.currentUser!.id {
    _cache = LocalCache(prefs ?? SharedPreferencesAsync(), _uid);
  }

  final SupabaseClient _db;
  final String _uid;
  late final LocalCache _cache;
  late CachedData _data;
  Outbox _outbox = Outbox();
  bool _flushing = false;
  Timer? _retry;

  @override
  final ValueNotifier<bool> hasUnsentChanges = ValueNotifier(false);

  Future<AppState> loadState() async {
    _outbox = await _cache.readOutbox();
    hasUnsentChanges.value = !_outbox.isEmpty;
    try {
      await flush(rethrowErrors: true);
      _data = await _download().timeout(const Duration(seconds: 20));
      await _cache.writeData(_data);
    } on NoCourseException {
      rethrow;
    } catch (e) {
      // No connection: study from the copy on the device, if there is one.
      final cached = await _cache.readData();
      if (cached == null) rethrow;
      debugPrint('Offline, using the cached course: $e');
      _data = cached;
      _scheduleRetry();
    }
    return _buildState(_data);
  }

  Future<CachedData> _download() async {
    final profile = await _db
        .from('profiles')
        .select('full_name, daily_goal, course_id')
        .eq('id', _uid)
        .maybeSingle();
    final courseId = profile?['course_id'] as String?;
    if (profile == null || courseId == null) throw NoCourseException();

    final (course, progress, sessions) = await (
      _db
          .from('courses')
          .select('level, title, units(number, title, words(id, term, translation, '
              'transcription, part_of_speech, example, example_translation, sort_order))')
          .eq('id', courseId)
          .single(),
      _db
          .from('word_progress')
          .select('word_id, box, times_unknown, next_review, updated_at')
          .eq('user_id', _uid),
      _db
          .from('study_sessions')
          .select('id, title, words_total, words_known, finished_at')
          .eq('user_id', _uid)
          .order('finished_at', ascending: false)
          .limit(200),
    ).wait;
    return CachedData(profile: profile, course: course, progress: progress, sessions: sessions);
  }

  AppState _buildState(CachedData d) {
    final state = AppState(
      course: parseCourse(d.course),
      student: parseStudent(d.profile['full_name'] as String),
      backend: this,
    )..dailyGoal = d.profile['daily_goal'] as int;

    state.restore(
      progress: {
        for (final r in d.progress)
          r['word_id'] as String: WordProgress(
            nextReview: DateTime.parse(r['next_review'] as String).toLocal(),
          )
            ..box = r['box'] as int
            ..timesUnknown = r['times_unknown'] as int,
      },
      studiedAt: {
        for (final r in d.progress)
          r['word_id'] as String: DateTime.parse(r['updated_at'] as String).toLocal(),
      },
      sessions: [
        for (final r in d.sessions)
          SessionResult(
            date: DateTime.parse(r['finished_at'] as String).toLocal(),
            title: r['title'] as String,
            known: r['words_known'] as int,
            total: r['words_total'] as int,
          ),
      ],
    );
    return state;
  }

  // ---- Saving: apply to the device copy, queue, then try to send ----

  @override
  void saveProgress(String wordId, WordProgress p) {
    final row = {
      'word_id': wordId,
      'box': p.box,
      'times_unknown': p.timesUnknown,
      'next_review': p.nextReview.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    _data.progress
      ..removeWhere((r) => r['word_id'] == wordId)
      ..add(row);
    _outbox.progress[wordId] = row;
    _changed();
  }

  @override
  void saveSession(SessionResult r) {
    final row = {
      'id': _uuid(),
      'title': r.title,
      'words_total': r.total,
      'words_known': r.known,
      'finished_at': r.date.toUtc().toIso8601String(),
    };
    _data.sessions.insert(0, row);
    _outbox.sessions.add(row);
    _changed();
  }

  @override
  void saveDailyGoal(int goal) {
    _data.profile['daily_goal'] = goal;
    _outbox.dailyGoal = goal;
    _changed();
  }

  void _changed() {
    hasUnsentChanges.value = true;
    () async {
      await _cache.writeData(_data);
      await _cache.writeOutbox(_outbox);
      await flush();
    }();
  }

  /// Sends everything in the outbox. On failure keeps it and retries later.
  Future<void> flush({bool rethrowErrors = false}) async {
    if (_flushing || _outbox.isEmpty) return;
    _flushing = true;
    final progress = Map.of(_outbox.progress);
    final sessions = List.of(_outbox.sessions);
    final goal = _outbox.dailyGoal;
    try {
      if (progress.isNotEmpty) {
        await _db.from('word_progress').upsert([
          for (final r in progress.values) {...r, 'user_id': _uid},
        ]);
      }
      if (sessions.isNotEmpty) {
        await _db.from('study_sessions').upsert([
          for (final r in sessions) {...r, 'user_id': _uid},
        ]);
      }
      if (goal != null) {
        await _db.from('profiles').update({'daily_goal': goal}).eq('id', _uid);
      }
      // Remove only what was sent: new answers may have arrived meanwhile.
      progress.forEach((word, row) {
        if (identical(_outbox.progress[word], row)) _outbox.progress.remove(word);
      });
      _outbox.sessions.removeWhere(sessions.contains);
      if (_outbox.dailyGoal == goal) _outbox.dailyGoal = null;
      await _cache.writeOutbox(_outbox);
      hasUnsentChanges.value = !_outbox.isEmpty;
    } catch (e) {
      debugPrint('Not sent yet, will retry: $e');
      _scheduleRetry();
      if (rethrowErrors) rethrow;
    } finally {
      _flushing = false;
    }
  }

  void dispose() => _retry?.cancel();

  void _scheduleRetry() {
    if (_retry?.isActive ?? false) return;
    _retry = Timer(const Duration(seconds: 30), flush);
  }

  @override
  Future<void> signOut() async {
    await flush();
    _retry?.cancel();
    await _cache.clearData();
    await _db.auth.signOut();
  }
}

Course parseCourse(Map<String, dynamic> row) {
  int byKey(String key, Map<String, dynamic> a, Map<String, dynamic> b) =>
      (a[key] as int).compareTo(b[key] as int);
  final units = (row['units'] as List).cast<Map<String, dynamic>>().toList()
    ..sort((a, b) => byKey('number', a, b));
  return Course(
    level: row['level'] as String,
    title: row['title'] as String,
    units: [
      for (final u in units)
        Unit(
          number: u['number'] as int,
          title: u['title'] as String,
          words: [
            for (final w in (u['words'] as List).cast<Map<String, dynamic>>().toList()
              ..sort((a, b) => byKey('sort_order', a, b)))
              Word(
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
    ],
  );
}

Student parseStudent(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  return Student(firstName: parts.first, lastName: parts.skip(1).join(' '));
}

final _random = Random.secure();

/// Random (version 4) UUID.
String _uuid() {
  final b = List<int>.generate(16, (_) => _random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
