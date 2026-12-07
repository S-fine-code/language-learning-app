import 'dart:convert';

import 'package:english_app/data/supabase_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A stand-in for the Supabase REST API that can be switched off.
class FakeServer {
  bool online = true;
  final writes = <String>[];

  late final client = MockClient((req) async {
    if (!online) throw http.ClientException('No internet');
    final table = req.url.pathSegments.last;
    if (req.method != 'GET') {
      writes.add('${req.method} $table ${req.body}');
      return http.Response('', 201, request: req);
    }
    final object = req.headers['Accept']?.contains('vnd.pgrst.object') ?? false;
    final body = switch (table) {
      'profiles' => {'full_name': 'Мадина Саидова', 'daily_goal': 15, 'course_id': 'c1'},
      'courses' => {
          'level': 'Beginner',
          'title': 'Book',
          'units': [
            {
              'number': 1,
              'title': 'Hello!',
              'words': [
                for (final (i, t) in ['hello', 'name'].indexed)
                  {
                    'id': 'w$i', 'term': t, 'translation': 'x', 'transcription': null,
                    'part_of_speech': null, 'example': null, 'example_translation': null,
                    'sort_order': i,
                  },
              ],
            },
          ],
        },
      _ => <Object>[],
    };
    return http.Response(jsonEncode(object || body is List ? body : [body]), 200,
        headers: {'content-type': 'application/json; charset=utf-8'}, request: req);
  });
}

Future<void> settle() async {
  for (var i = 0; i < 50; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeServer server;
  late SupabaseClient db;
  late SharedPreferencesAsync prefs;

  SupabaseBackend backend() => SupabaseBackend(db, prefs: prefs, userId: 'u1');

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    server = FakeServer();
    db = SupabaseClient('https://example.supabase.co', 'key', httpClient: server.client);
  });

  test('without internet the app opens the saved course and sends answers later', () async {
    // First start online: the course is downloaded and kept on the device.
    final first = backend();
    expect((await first.loadState()).course.wordCount, 2);
    first.dispose();

    // Offline: the course comes from the device, the answer waits.
    server.online = false;
    final offline = backend();
    final state = await offline.loadState();
    expect(state.course.units.single.title, 'Hello!');
    state.startUnitSession();
    state.answer(known: true);
    await settle();
    expect(offline.hasUnsentChanges.value, isTrue);
    expect(server.writes, isEmpty);
    offline.dispose();

    // Restart still offline: the answer is remembered.
    final again = await backend().loadState();
    expect(again.learnedCount, 1);

    // Online again: the waiting answer is sent before anything else.
    server.online = true;
    final online = backend();
    await online.loadState();
    expect(server.writes.single, contains('"word_id":"w0"'));
    expect(online.hasUnsentChanges.value, isFalse);
    online.dispose();
  });

  test('without internet and nothing saved, loading fails', () async {
    server.online = false;
    await expectLater(backend().loadState(), throwsA(isNot(isA<NoCourseException>())));
  });
}
