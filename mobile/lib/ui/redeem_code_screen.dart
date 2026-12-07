import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'widgets.dart';

/// Who an individual code is for, as the center set it up.
class InviteInfo {
  const InviteInfo({
    required this.center,
    required this.fullName,
    required this.course,
  });

  final String center;
  final String fullName;
  final String? course;
}

/// The server side of sign-up by code (the redeem-invite function).
abstract interface class InviteApi {
  Future<InviteInfo> check(String code);

  /// Creates the account and signs in; the app then opens the student's course.
  Future<void> redeemAndSignIn(
    String code, {
    required String login,
    required String password,
  });
}

/// An error to show as is (already in Russian).
class InviteException implements Exception {
  InviteException(this.message);
  final String message;
}

class SupabaseInviteApi implements InviteApi {
  SupabaseClient get _db => Supabase.instance.client;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final res = await _db.functions.invoke('redeem-invite', body: body);
      return Map<String, dynamic>.from(res.data as Map);
    } on FunctionException catch (e) {
      final d = e.details;
      throw InviteException(
        d is Map && d['error'] != null
            ? '${d['error']}'
            : 'Ошибка сервера (${e.status})',
      );
    } catch (_) {
      throw InviteException('Нет связи с сервером. Проверьте интернет');
    }
  }

  @override
  Future<InviteInfo> check(String code) async {
    final r = await _call({'action': 'check', 'code': code});
    return InviteInfo(
      center: r['center'] as String? ?? '',
      fullName: r['full_name'] as String? ?? '',
      course: r['course'] as String?,
    );
  }

  @override
  Future<void> redeemAndSignIn(
    String code, {
    required String login,
    required String password,
  }) async {
    await _call({
      'action': 'redeem',
      'code': code,
      'login': login,
      'password': password,
    });
    await _db.auth.signInWithPassword(
      email: loginToEmail(login),
      password: password,
    );
  }
}

/// Sign-up with the individual code a center gave the student: enter the
/// code, see whose it is, pick a login and password.
class RedeemCodeScreen extends StatefulWidget {
  const RedeemCodeScreen({super.key, this.api});

  final InviteApi? api;

  @override
  State<RedeemCodeScreen> createState() => _RedeemCodeScreenState();
}

class _RedeemCodeScreenState extends State<RedeemCodeScreen> {
  late final InviteApi _api = widget.api ?? SupabaseInviteApi();
  final _code = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  InviteInfo? _info;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on InviteException catch (e) {
      _error = e.message;
    } on AuthException catch (e) {
      _error =
          'Аккаунт создан, но войти не удалось: ${e.message}. Войдите с логином и паролем.';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _check() async {
    final code = _code.text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (code.length != 8) {
      setState(
        () => _error = 'Код состоит из 8 букв и цифр, например K7M4-P9QX',
      );
      return;
    }
    await _run(() async {
      final info = await _api.check(code);
      _info = info;
    });
  }

  Future<void> _register() async {
    final login = _login.text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9._-]{3,32}$').hasMatch(login)) {
      setState(
        () => _error =
            'Логин: от 3 символов, латинские буквы, цифры, точка, дефис или _',
      );
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'Пароль должен быть не короче 6 символов');
      return;
    }
    await _run(
      () => _api.redeemAndSignIn(
        _code.text,
        login: login,
        password: _password.text,
      ),
    );
    // On success the app replaces this screen with the student's course.
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.white, elevation: 0),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              children: [
                Text(
                  'Регистрация по коду',
                  style: appText(26, weight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  info == null ? 'Введите код, который вам дал учебный центр' : 'Придумайте логин и пароль: с ними вы будете входить в приложение',
                  style: appText(14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                if (info == null)
                  LoginField(
                    controller: _code,
                    label: 'Код, например K7M4-P9QX',
                    autofillHints: const [AutofillHints.oneTimeCode],
                    capitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _check(),
                  )
                else ...[
                  _InviteCard(info: info),
                  const SizedBox(height: 18),
                  LoginField(
                    controller: _login,
                    label: 'Придумайте логин (латиницей)',
                    autofillHints: const [AutofillHints.newUsername],
                    onSubmitted: (_) {},
                  ),
                  const SizedBox(height: 14),
                  LoginField(
                    controller: _password,
                    label: 'Придумайте пароль (от 6 символов)',
                    obscure: true,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => _register(),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: appText(13, color: AppColors.warmText)),
                ],
                const SizedBox(height: 24),
                if (_busy)
                  const SizedBox(
                    height: 50,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  PrimaryButton(
                    label: info == null ? 'Далее' : 'Зарегистрироваться',
                    onTap: info == null ? _check : _register,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.info});

  final InviteInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            info.center,
            style: appText(
              13,
              weight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(info.fullName, style: appText(18, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            info.course == null
                ? 'Уровень назначит центр'
                : 'Ваш курс: ${info.course}',
            style: appText(14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
