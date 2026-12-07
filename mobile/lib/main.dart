import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin/admin_home.dart';
import 'admin/demo_admin_repository.dart';
import 'config.dart';
import 'data/demo_course.dart';
import 'state/app_state.dart';
import 'ui/app.dart';
import 'ui/auth_gate.dart';

/// Demo modes with built-in data, no sign-in and no server (for showing the
/// app to a center without internet):
///   flutter run --dart-define=DEMO=true    the student app
///   flutter run --dart-define=DEMO=admin   the center admin panel
const _demo = String.fromEnvironment('DEMO');

Future<void> main() async {
  if (_demo == 'admin') {
    runApp(EnglishApp(home: AdminHome(repo: DemoAdminRepository())));
    return;
  }
  if (_demo.isNotEmpty) {
    final state = AppState(course: demoCourse, student: demoStudent)
      ..seedDemoProgress();
    runApp(EnglishApp(state: state));
    return;
  }
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  runApp(const AuthGate());
}
