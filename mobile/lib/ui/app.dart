import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'shell.dart';

/// The MaterialApp. With a [state] it shows the student app; AppScope sits
/// above the navigator so pushed screens (history) can read the state too.
class EnglishApp extends StatelessWidget {
  const EnglishApp({super.key, this.state, this.home = const AppShell()});

  final AppState? state;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'English App',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: home,
    );
    final s = state;
    return s == null ? app : AppScope(state: s, child: app);
  }
}
