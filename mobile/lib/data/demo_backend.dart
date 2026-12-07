import 'package:flutter/foundation.dart';

import '../state/app_state.dart';

/// The student app on demo data: answers stay in memory, and "Выйти"
/// returns to the login screen. Opened from the login screen for showing
/// the app to a center.
class DemoBackend implements AppBackend {
  DemoBackend({required this.onExit});

  final VoidCallback onExit;

  @override
  void saveProgress(String wordId, WordProgress progress) {}

  @override
  void saveSession(SessionResult result) {}

  @override
  void saveDailyGoal(int goal) {}

  @override
  Future<void> signOut() async => onExit();

  @override
  final ValueListenable<bool> hasUnsentChanges = ValueNotifier(false);
}
