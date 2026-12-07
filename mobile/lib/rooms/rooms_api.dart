import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Room levels, as in the database check on rooms.level.
const roomLevels = ['Beginner', 'Elementary', 'Pre-Intermediate', 'Intermediate', 'Upper-Intermediate', 'Advanced'];

/// Most people a room holds (the room-token function enforces it).
const maxRoomPeople = 6;

class RoomMember {
  const RoomMember({required this.userId, required this.fullName});

  final String userId;
  final String fullName;
}

/// An open voice room of the student's center.
class VoiceRoom {
  const VoiceRoom({required this.id, required this.title, required this.level, required this.members});

  final String id;
  final String title;
  final String level;

  /// Who is inside right now.
  final List<RoomMember> members;

  bool get isFull => members.length >= maxRoomPeople;
}

/// What the app needs to connect to a room in LiveKit.
class RoomTicket {
  const RoomTicket({required this.roomId, required this.url, required this.token});

  final String roomId;
  final String url;
  final String token;
}

/// An error to show as is (already in Russian).
class RoomsException implements Exception {
  RoomsException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Voice rooms on the server: the list comes from the rooms tables (Row Level
/// Security keeps it to the student's center), opening and joining go through
/// the room-token function, which hands out LiveKit tokens.
class RoomsApi {
  RoomsApi([SupabaseClient? db]) : _db = db ?? Supabase.instance.client;

  final SupabaseClient _db;

  String get myId => _db.auth.currentUser!.id;

  Future<List<VoiceRoom>> fetchRooms() async {
    final rows = await _db
        .from('rooms')
        .select('id, title, level, room_members(user_id, full_name, joined_at)')
        .isFilter('closed_at', null)
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        VoiceRoom(
          id: r['id'] as String,
          title: r['title'] as String,
          level: r['level'] as String,
          members: [
            for (final m
                in (r['room_members'] as List).cast<Map<String, dynamic>>().toList()
                  ..sort((a, b) => (a['joined_at'] as String).compareTo(b['joined_at'] as String)))
              RoomMember(userId: m['user_id'] as String, fullName: m['full_name'] as String),
          ],
        ),
    ];
  }

  /// Calls [onChange] whenever a room opens or closes or someone comes or
  /// goes. Cancel the returned subscription when the list is closed.
  RealtimeChannel watch(void Function() onChange) {
    return _db
        .channel('rooms-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'rooms',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_members',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  Future<void> stopWatching(RealtimeChannel channel) => _db.removeChannel(channel);

  /// Opens a new room and returns the ticket to enter it.
  Future<RoomTicket> create({required String title, required String level}) =>
      _ticket({'action': 'create', 'title': title, 'level': level});

  Future<RoomTicket> join(String roomId) => _ticket({'action': 'join', 'room_id': roomId});

  /// A complaint about someone in a room, for the center admin.
  Future<void> report({required String roomId, required String userId, required String reason}) async {
    try {
      await _db.from('room_reports').insert({'room_id': roomId, 'reported_id': userId, 'reason': reason});
    } catch (_) {
      throw RoomsException('Не удалось отправить жалобу. Проверьте интернет');
    }
  }

  Future<RoomTicket> _ticket(Map<String, dynamic> body) async {
    final Map<String, dynamic> r;
    try {
      final res = await _db.functions.invoke('room-token', body: body);
      r = Map<String, dynamic>.from(res.data as Map);
    } on FunctionException catch (e) {
      final d = e.details;
      throw RoomsException(d is Map && d['error'] != null ? '${d['error']}' : 'Ошибка сервера (${e.status})');
    } catch (_) {
      throw RoomsException('Нет связи с сервером. Проверьте интернет');
    }
    return RoomTicket(roomId: r['room_id'] as String, url: r['url'] as String, token: r['token'] as String);
  }
}
