import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy) return;
    if (_login.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Login va parolni kiriting.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.instance.login(_login.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (_) => false);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.x4, AppSpace.xl, AppSpace.xl),
            children: [
              const Center(child: Logo(size: 72)),
              const SizedBox(height: AppSpace.xl),
              Text('Prava Quiz', style: AppText.h1, textAlign: TextAlign.center),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Haydovchilik imtihoniga tayyorlaning — biletlar, imtihon va xatolar tahlili bir joyda.',
                style: AppText.bodyMd.c(AppColors.ink3),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.xxl),
              TextField(
                controller: _login,
                decoration: const InputDecoration(labelText: 'Login yoki email', prefixIcon: Icon(Icons.person_outline_rounded)),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.username, AutofillHints.email],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpace.md),
              PasswordField(
                controller: _password,
                label: 'Parol',
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpace.md),
                FormErrorBanner(_error!),
              ],
              const SizedBox(height: AppSpace.xl),
              AppButton(label: 'Kirish', loading: _busy, onPressed: _submit),
              const SizedBox(height: AppSpace.lg),
              Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('Hisobingiz yoʻqmi?', style: AppText.bodySm.c(AppColors.ink3)),
                AppButton(
                  label: 'Roʻyxatdan oʻtish',
                  kind: ButtonKind.text,
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _c = {
    for (final k in ['first_name', 'username', 'email', 'password', 'password2']) k: TextEditingController(),
  };
  Map<String, String> _errors = {};
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errors = {};
      _error = null;
    });
    try {
      await Api.instance.register({for (final e in _c.entries) e.key: e.value.text.trim()});
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (_) => false);
    } on ApiException catch (e) {
      setState(() {
        _errors = Map.of(e.errors);
        // Parol xatolari server tomonda 'password' ga yig'iladi
        _error = _errors.isEmpty || !_errors.keys.every(_c.containsKey) ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String label, {required IconData icon, TextInputType? type, String? helper, Iterable<String>? hints}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.md),
        child: TextField(
          controller: _c[key],
          keyboardType: type,
          autocorrect: false,
          autofillHints: hints,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: label, errorText: _errors[key], helperText: helper, prefixIcon: Icon(icon)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Roʻyxatdan oʻtish')),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: AppSpace.screenPadding.copyWith(left: AppSpace.xl, right: AppSpace.xl),
            children: [
              Text('Bepul hisob oching', style: AppText.h2),
              const SizedBox(height: AppSpace.xs),
              Text('Natijalaringiz, xatolaringiz va seriyangiz saqlanib boradi.', style: AppText.bodySm.c(AppColors.ink3)),
              const SizedBox(height: AppSpace.xl),
              _field('first_name', 'Ismingiz', icon: Icons.badge_outlined, hints: const [AutofillHints.givenName]),
              _field(
                'username',
                'Login',
                icon: Icons.person_outline_rounded,
                helper: 'Kirishda ishlatiladi, keyin oʻzgartirilmaydi',
                hints: const [AutofillHints.newUsername],
              ),
              _field('email', 'Email', icon: Icons.alternate_email_rounded, type: TextInputType.emailAddress, hints: const [AutofillHints.email]),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.md),
                child: PasswordField(
                  controller: _c['password']!,
                  label: 'Parol',
                  errorText: _errors['password'],
                  helperText: 'Kamida 8 ta belgi, faqat raqamlardan iborat boʻlmasin',
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                ),
              ),
              PasswordField(
                controller: _c['password2']!,
                label: 'Parolni takrorlang',
                errorText: _errors['password2'],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpace.md),
                FormErrorBanner(_error!),
              ],
              const SizedBox(height: AppSpace.xl),
              AppButton(label: 'Hisob yaratish', loading: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
