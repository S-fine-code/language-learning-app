import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What the student app keeps on the device, per user: the last server
/// snapshot (course, profile, progress, sessions) and the changes not yet
/// sent. Rows keep the server's shape so one parser reads both.
class CachedData {
  CachedData({
    required this.profile,
    required this.course,
    required this.progress,
    required this.sessions,
  });

  Map<String, dynamic> profile;
  Map<String, dynamic> course;
  List<Map<String, dynamic>> progress;
  List<Map<String, dynamic>> sessions;

  Map<String, dynamic> toJson() => {
        'profile': profile,
        'course': course,
        'progress': progress,
        'sessions': sessions,
      };

  static CachedData fromJson(Map<String, dynamic> j) => CachedData(
        profile: j['profile'] as Map<String, dynamic>,
        course: j['course'] as Map<String, dynamic>,
        progress: (j['progress'] as List).cast<Map<String, dynamic>>(),
        sessions: (j['sessions'] as List).cast<Map<String, dynamic>>(),
      );
}

/// Changes made on the device and not yet confirmed by the server.
/// Progress is kept per word (only the latest answer matters); sessions carry
/// their own id so sending one twice cannot create a duplicate.
class Outbox {
  Outbox({Map<String, Map<String, dynamic>>? progress, List<Map<String, dynamic>>? sessions, this.dailyGoal})
      : progress = progress ?? {},
        sessions = sessions ?? [];

  final Map<String, Map<String, dynamic>> progress;
  final List<Map<String, dynamic>> sessions;
  int? dailyGoal;

  bool get isEmpty => progress.isEmpty && sessions.isEmpty && dailyGoal == null;

  Map<String, dynamic> toJson() => {
        'progress': progress,
        'sessions': sessions,
        'daily_goal': dailyGoal,
      };

  static Outbox fromJson(Map<String, dynamic> j) => Outbox(
        progress: (j['progress'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, v as Map<String, dynamic>)),
        sessions: (j['sessions'] as List).cast<Map<String, dynamic>>(),
        dailyGoal: j['daily_goal'] as int?,
      );
}

class LocalCache {
  LocalCache(this._prefs, this._userId);

  final SharedPreferencesAsync _prefs;
  final String _userId;

  String get _dataKey => 'cache.$_userId.data';
  String get _outboxKey => 'cache.$_userId.outbox';

  Future<CachedData?> readData() async {
    final s = await _prefs.getString(_dataKey);
    return s == null ? null : CachedData.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  Future<void> writeData(CachedData data) => _prefs.setString(_dataKey, jsonEncode(data.toJson()));

  Future<Outbox> readOutbox() async {
    final s = await _prefs.getString(_outboxKey);
    return s == null ? Outbox() : Outbox.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  Future<void> writeOutbox(Outbox outbox) => outbox.isEmpty
      ? _prefs.remove(_outboxKey)
      : _prefs.setString(_outboxKey, jsonEncode(outbox.toJson()));

  /// Forgets the downloaded course; unsent changes stay until they are sent.
  Future<void> clearData() => _prefs.remove(_dataKey);
}
