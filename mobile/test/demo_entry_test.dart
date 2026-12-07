import 'package:english_app/admin/demo_admin_repository.dart';
import 'package:english_app/data/demo_backend.dart';
import 'package:english_app/ui/app.dart';
import 'package:english_app/ui/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login screen opens the student and center demos', (tester) async {
    final opened = <bool>[];
    await tester.pumpWidget(EnglishApp(
      home: LoginScreen(onDemo: ({required admin}) => opened.add(admin)),
    ));

    await tester.tap(find.text('Демо: студент'));
    await tester.tap(find.text('Демо: центр'));
    expect(opened, [false, true]);
  });

  test('"Выйти" in a demo returns to the login screen', () async {
    var exits = 0;
    await DemoBackend(onExit: () => exits++).signOut();
    await DemoAdminRepository(onExit: () => exits++).signOut();
    expect(exits, 2);
  });
}
