import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'redeem_code_screen.dart';
import 'widgets.dart';

/// Sign-in with the login and password the center gave the student.
/// Not in the mockup: drawn in the same style as the other screens.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onDemo});

  /// Opens the demo (student app or center panel) without an account.
  final void Function({required bool admin})? onDemo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_login.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Введите логин и пароль');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: loginToEmail(_login.text),
        password: _password.text,
      );
      // AuthGate notices the new session and opens the app.
    } on AuthException catch (e) {
      _fail(
        e.code == 'invalid_credentials'
            ? 'Неверный логин или пароль'
            : 'Не удалось войти: ${e.message}',
      );
    } catch (_) {
      _fail('Нет связи с сервером. Проверьте интернет');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
                  children: [
                    Text(
                      'English App',
                      style: appText(15, weight: FontWeight.w700, color: AppColors.primary),
                    ),
                    const SizedBox(height: 12),
                    Text('Вход', style: appText(26, weight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Text(
                      'Логин и пароль выдаёт ваш учебный центр',
                      style: appText(14, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 28),
                    LoginField(
                      controller: _login,
                      label: 'Логин',
                      autofillHints: const [AutofillHints.username],
                      onSubmitted: (_) => _signIn(),
                    ),
                    const SizedBox(height: 14),
                    LoginField(
                      controller: _password,
                      label: 'Пароль',
                      obscure: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _signIn(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!, style: appText(13, color: AppColors.warmText)),
                    ],
                    const SizedBox(height: 24),
                    _busy
                        ? const SizedBox(
                            height: 50,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : PrimaryButton(label: 'Войти', onTap: _signIn),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const RedeemCodeScreen()),
                            ),
                      child: Text(
                        'У меня есть код от центра',
                        style: appText(14, weight: FontWeight.w600, color: AppColors.primary),
                      ),
                    ),
                    if (widget.onDemo case final onDemo?) ...[
                      const SizedBox(height: 36),
                      Text(
                        'Посмотреть без входа',
                        textAlign: TextAlign.center,
                        style: appText(13, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _DemoButton(
                              label: 'Демо: студент',
                              onTap: () => onDemo(admin: false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DemoButton(
                              label: 'Демо: центр',
                              onTap: () => onDemo(admin: true),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoButton extends StatelessWidget {
  const _DemoButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassButton(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      tint: AppColors.white,
      opacity: 0.6,
      blur: false,
      child: SizedBox(
        height: 46,
        child: Center(
          child: Text(
            label,
            style: appText(14, weight: FontWeight.w600, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

/// A text field in the style of the sign-in screens.
class LoginField extends StatelessWidget {
  const LoginField({
    super.key,
    required this.controller,
    required this.label,
    required this.autofillHints,
    required this.onSubmitted,
    this.obscure = false,
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final List<String> autofillHints;
  final ValueChanged<String> onSubmitted;
  final bool obscure;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: autofillHints,
      textCapitalization: capitalization,
      textInputAction: obscure ? TextInputAction.done : TextInputAction.next,
      onSubmitted: onSubmitted,
      style: appText(15, weight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: appText(14, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.primarySoft,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
