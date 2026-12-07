import 'package:english_app/ui/app.dart';
import 'package:english_app/ui/redeem_code_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeInviteApi implements InviteApi {
  final redeemed = <(String, String, String)>[];

  @override
  Future<InviteInfo> check(String code) async {
    if (code != 'K7M4P9QX') {
      throw InviteException('Код не найден или уже использован');
    }
    return const InviteInfo(
      center: 'Demo Language Center',
      fullName: 'Дилноза Рахимова',
      course: 'Beginner · English for everyday life',
    );
  }

  @override
  Future<void> redeemAndSignIn(
    String code, {
    required String login,
    required String password,
  }) async => redeemed.add((code, login, password));
}

void main() {
  testWidgets('student signs up with a code from the center', (tester) async {
    final api = _FakeInviteApi();
    await tester.pumpWidget(EnglishApp(home: RedeemCodeScreen(api: api)));

    await tester.enterText(find.byType(TextField), 'AAAA-BBBB');
    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('Код не найден или уже использован'), findsOneWidget);

    // Lower case and a dash are fine.
    await tester.enterText(find.byType(TextField), 'k7m4-p9qx');
    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('Дилноза Рахимова'), findsOneWidget);
    expect(
      find.text('Ваш курс: Beginner · English for everyday life'),
      findsOneWidget,
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Dilnoza');
    await tester.enterText(fields.at(1), '123');
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pump();
    expect(
      find.text('Пароль должен быть не короче 6 символов'),
      findsOneWidget,
    );

    await tester.enterText(fields.at(1), 'secret1');
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pumpAndSettle();
    expect(api.redeemed, [('k7m4-p9qx', 'dilnoza', 'secret1')]);
  });
}
