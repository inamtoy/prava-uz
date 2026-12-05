import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../theme.dart';
import '../updater.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import '../widgets/update_dialog.dart';
import 'auth.dart';

/// Sozlamalar: ko'rinish, javob berganda (vibratsiya/ovoz/animatsiya), profil, parol, ilova haqida.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _s = AppSettings.instance;
  String? _version;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _s.addListener(_refresh);
    Updater.currentVersionName().then((v) {
      if (mounted) setState(() => _version = v);
    });
  }

  @override
  void dispose() {
    _s.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Map get _user => Api.instance.user ?? const {};

  Future<void> _saveProfile(Map<String, dynamic> changes, String done) async {
    try {
      final u = await Api.instance.post('/me/', changes);
      Api.instance.user = Map<String, dynamic>.from(u as Map);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _editText({
    required String title,
    required String field,
    required String initial,
    required String label,
    String? helper,
    TextInputType? type,
    String? Function(String)? validate,
  }) async {
    final value = await showAppSheet<String>(
      context,
      title: title,
      builder: (ctx) => _EditForm(initial: initial, label: label, helper: helper, type: type, validate: validate),
    );
    if (value == null || value.isEmpty || value == initial) return;
    await _saveProfile({field: value}, 'Saqlandi.');
  }

  Future<void> _changePassword() async {
    final ok = await showAppSheet<bool>(context, title: 'Parolni oʻzgartirish', builder: (_) => const _PasswordForm());
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Parol oʻzgartirildi.')));
    }
  }

  Future<void> _checkUpdate() async {
    setState(() => _checking = true);
    final update = await Updater.check();
    if (!mounted) return;
    setState(() => _checking = false);
    if (update != null) {
      await showUpdateDialog(context, update);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sizda eng soʻnggi versiya.')));
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmSheet(
      context,
      title: 'Hisobdan chiqasizmi?',
      message: 'Natijalaringiz saqlanib qoladi — qayta kirganingizda davom ettirasiz.',
      confirmLabel: 'Chiqish',
      destructive: true,
    );
    if (!ok) return;
    await Api.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final firstName = (user['first_name'] as String?) ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(
        padding: AppSpace.screenPadding,
        children: [
          const _Header('Koʻrinish'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Yorugʻ')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Qorongʻi')),
              ButtonSegment(value: ThemeMode.system, label: Text('Tizim')),
            ],
            selected: {_s.themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (v) => _s.setThemeMode(v.first),
          ),
          const _Header('Javob berganda'),
          _Group(children: [
            SwitchListTile(
              secondary: const Icon(Icons.vibration_outlined),
              title: const Text('Vibratsiya'),
              subtitle: const Text('Toʻgʻri va xato javobda telefon titraydi'),
              value: _s.vibration,
              onChanged: _s.setVibration,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: const Text('Ovoz'),
              subtitle: const Text('Toʻgʻri va xato javobda qisqa ovoz'),
              value: _s.sound,
              onChanged: _s.setSound,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Animatsiyalar'),
              subtitle: const Text('Silkinish, chaqnash, konfetti'),
              value: _s.animations,
              onChanged: _s.setAnimations,
            ),
          ]),
          const _Header('Profil'),
          _Group(children: [
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Ism'),
              subtitle: Text(firstName.isNotEmpty ? firstName : 'Kiritilmagan'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _editText(
                title: 'Ismingiz',
                field: 'first_name',
                initial: firstName,
                label: 'Ism',
                helper: 'Salomlashuvda va reytingda koʻrinadi',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email_rounded),
              title: const Text('Email'),
              subtitle: Text(user['email'] ?? ''),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _editText(
                title: 'Email',
                field: 'email',
                initial: user['email'] ?? '',
                label: 'Email',
                type: TextInputType.emailAddress,
                validate: (v) => v.contains('@') && v.contains('.') ? null : 'Email manzilini toʻgʻri kiriting.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('Login'),
              subtitle: Text('${user['username'] ?? ''} (oʻzgartirilmaydi)'),
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline_rounded),
              title: const Text('Parolni oʻzgartirish'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _changePassword,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.emoji_events_outlined),
              title: const Text('Reytingda koʻrinish'),
              subtitle: const Text('Oʻchirilsa, haftalik TOP-10 da ismingiz chiqmaydi'),
              value: user['show_in_leaderboard'] != false,
              onChanged: (v) => _saveProfile(
                {'show_in_leaderboard': v},
                v ? 'Endi reytingda koʻrinasiz.' : 'Reytingda yashirindingiz.',
              ),
            ),
          ]),
          const _Header('Ilova haqida'),
          _Group(children: [
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('Versiya'),
              subtitle: Text(_version ?? '—'),
            ),
            ListTile(
              leading: const Icon(Icons.system_update_outlined),
              title: const Text('Yangilanishni tekshirish'),
              trailing: _checking
                  ? const SizedBox(width: AppIcon.sm, height: AppIcon.sm, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _checking ? null : _checkUpdate,
            ),
          ]),
          const SizedBox(height: AppSpace.xl),
          AppButton(label: 'Chiqish', kind: ButtonKind.secondary, danger: true, icon: Icons.logout_rounded, onPressed: _logout),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.xs, AppSpace.xl, AppSpace.xs, AppSpace.sm),
        child: Text(text, style: AppText.label.c(AppColors.ink3)),
      );
}

/// Sozlamalar guruhi: bitta karta ichida, qatorlar orasida nozik chiziq.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            children[i],
          ],
        ]),
      );
}

class _EditForm extends StatefulWidget {
  const _EditForm({required this.initial, required this.label, this.helper, this.type, this.validate});
  final String initial;
  final String label;
  final String? helper;
  final TextInputType? type;
  final String? Function(String)? validate;

  @override
  State<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends State<_EditForm> {
  late final _c = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = _c.text.trim();
    final err = v.isEmpty ? 'Maydon boʻsh boʻlmasin.' : widget.validate?.call(v);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _c,
          autofocus: true,
          keyboardType: widget.type,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(labelText: widget.label, helperText: widget.helper, errorText: _error),
        ),
        const SizedBox(height: AppSpace.xl),
        AppButton(label: 'Saqlash', onPressed: _save),
      ]);
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm();

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _new2 = TextEditingController();
  Map<String, String> _errors = const {};
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _new2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_new.text != _new2.text) {
      setState(() => _errors = {'new_password': 'Yangi parollar bir xil emas.'});
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
      _error = null;
    });
    try {
      await Api.instance.post('/me/password/', {'old_password': _old.text, 'new_password': _new.text});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (e.unauthorized) {
        if (mounted) showError(context, e);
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
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PasswordField(
          controller: _old,
          label: 'Joriy parol',
          errorText: _errors['old_password'],
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpace.md),
        PasswordField(
          controller: _new,
          label: 'Yangi parol',
          errorText: _errors['new_password'],
          helperText: 'Kamida 8 ta belgi, faqat raqamlardan iborat boʻlmasin',
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: AppSpace.md),
        PasswordField(
          controller: _new2,
          label: 'Yangi parolni takrorlang',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpace.md),
          FormErrorBanner(_error!),
        ],
        const SizedBox(height: AppSpace.xl),
        AppButton(label: 'Saqlash', loading: _busy, onPressed: _submit),
      ]);
}
