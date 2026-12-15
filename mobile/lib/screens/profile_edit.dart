import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Profilni tahrirlash: ism va email o'zgaradi, login faqat ko'rsatiladi (o'zgartirilmaydi).
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  Map get _user => Api.instance.user ?? const {};
  late final _name = TextEditingController(text: _user['first_name'] as String? ?? '');
  late final _email = TextEditingController(text: _user['email'] as String? ?? '');
  late final _login = TextEditingController(text: _user['username'] as String? ?? '');
  Map<String, String> _errors = const {};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onType);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _login.dispose();
    super.dispose();
  }

  void _onType() => setState(() {}); // avatar harfi yozish bilan yangilanadi

  Future<void> _save() async {
    if (_busy) return;
    final name = _name.text.trim();
    final email = _email.text.trim();
    final errors = <String, String>{
      if (name.isEmpty) 'first_name': 'Ismingizni kiriting.',
      if (!(email.contains('@') && email.contains('.'))) 'email': 'Email manzilini toʻgʻri kiriting.',
    };
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
      _error = null;
    });
    try {
      final u = await Api.instance.post('/me/', {'first_name': name, 'email': email});
      Api.instance.user = Map<String, dynamic>.from(u as Map);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saqlandi.')));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        showError(context, e);
        return;
      }
      setState(() {
        _errors = e.errors;
        _error = e.errors.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = _user['username'] as String? ?? '';
    final shown = _name.text.trim().isNotEmpty ? _name.text : username;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
        children: [
          Center(child: InitialAvatar(name: shown, size: 88, filled: true)),
          const SizedBox(height: AppSpace.sm),
          Text('@$username', textAlign: TextAlign.center, style: AppText.sub),
          const SizedBox(height: AppSpace.xl),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.givenName],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Ism',
                    helperText: 'Salomlashuvda va reytingda koʻrinadi',
                    errorText: _errors['first_name'],
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  decoration: InputDecoration(
                    labelText: 'Email',
                    errorText: _errors['email'],
                    prefixIcon: const Icon(Icons.alternate_email_outlined),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                // readOnly (disabled emas): matn to'liq kontrastda o'qiladi, lekin tahrirlanmaydi
                TextField(
                  controller: _login,
                  readOnly: true,
                  enableInteractiveSelection: false,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface2,
                    labelText: 'Login',
                    helperText: 'Login oʻzgartirilmaydi',
                    prefixIcon: const Icon(Icons.person_outline),
                    suffixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.md),
                  FormErrorBanner(_error!),
                ],
                const SizedBox(height: AppSpace.lg),
                AppButton(label: 'Saqlash', loading: _busy, onPressed: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
