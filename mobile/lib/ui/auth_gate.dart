import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../admin/admin_home.dart';
import '../admin/admin_repository.dart';
import '../admin/demo_admin_repository.dart';
import '../admin/supabase_admin_repository.dart';
import '../data/demo_backend.dart';
import '../data/demo_course.dart';
import '../data/supabase_backend.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app.dart';
import 'login_screen.dart';
import 'widgets.dart';

/// Shows the login screen until someone signs in. A center admin gets the
/// admin panel; a student gets their course and progress (from the server,
/// or from the device when offline).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _db = Supabase.instance.client;
  late final StreamSubscription<AuthState> _sub;
  String? _userId;
  Future<Object>? _loading;

  @override
  void initState() {
    super.initState();
    _setUser(_db.auth.currentUser?.id);
    _sub = _db.auth.onAuthStateChange.listen((e) {
      if (mounted) setState(() => _setUser(e.session?.user.id));
    });
  }

  void _setUser(String? id) {
    if (id == _userId) return;
    _userId = id;
    _loading = id == null ? null : _load(id);
  }

  Future<Object> _load(String id) async {
    try {
      final p = await _db.from('profiles').select('role').eq('id', id).maybeSingle()
          .timeout(const Duration(seconds: 15));
      if (p?['role'] == 'center_admin') return SupabaseAdminRepository(_db);
    } catch (_) {
      // Offline: only students can work from the copy on the device.
    }
    return SupabaseBackend(_db).loadState();
  }

  void _retry() {
    final next = _load(_userId!);
    setState(() {
      _loading = next;
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  /// Demo opened from the login screen: an [AppState] or an [AdminRepository]
  /// on built-in data, no account needed.
  Object? _demo;

  void _openDemo({required bool admin}) {
    void exit() => setState(() => _demo = null);
    setState(() {
      _demo = admin
          ? DemoAdminRepository(onExit: exit)
          : (AppState(
              course: demoCourse,
              student: demoStudent,
              backend: DemoBackend(onExit: exit),
            )..seedDemoProgress());
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_demo) {
      case final AppState state:
        return EnglishApp(state: state);
      case final AdminRepository repo:
        return EnglishApp(home: AdminHome(repo: repo));
    }
    final loading = _loading;
    if (loading == null) return EnglishApp(home: LoginScreen(onDemo: _openDemo));
    return FutureBuilder<Object>(
      future: loading,
      builder: (context, snap) {
        switch (snap.data) {
          case final AppState state:
            return EnglishApp(state: state);
          case final AdminRepository repo:
            return EnglishApp(home: AdminHome(repo: repo));
        }
        if (snap.hasError) {
          return EnglishApp(
            home: _Problem(
              message: snap.error is NoCourseException
                  ? 'Учебный центр ещё не назначил вам уровень. Обратитесь к администратору центра.'
                  : 'Не удалось загрузить материалы. Проверьте интернет и попробуйте снова.',
              onRetry: _retry,
              onSignOut: _db.auth.signOut,
            ),
          );
        }
        return const EnglishApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      },
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry, required this.onSignOut});

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center, style: appText(15)),
                  const SizedBox(height: 24),
                  PrimaryButton(label: 'Повторить', onTap: onRetry),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onSignOut,
                    child: Text('Выйти', style: appText(14, weight: FontWeight.w500, color: AppColors.accent)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
