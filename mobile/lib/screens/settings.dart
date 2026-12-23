import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../theme.dart';
import '../updater.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import '../widgets/update_dialog.dart';
import 'auth.dart';
import 'profile_edit.dart';

/// Imtihon sanasini tanlash oynasi (belgilangan bo'lsa — o'zgartirish yoki olib tashlash). `true` — saqlandi.
Future<bool> pickExamDate(BuildContext context) async {
  final user = Api.instance.user ?? const {};
  final now = DateUtils.dateOnly(DateTime.now());
  final last = now.add(const Duration(days: 729));
  final current = DateTime.tryParse(user['exam_date'] as String? ?? '');
  final active = current != null && !current.isBefore(now) && !current.isAfter(last);
  if (active) {
    final change = await showAppSheet<bool>(
      context,
      title: 'Imtihon sanasi',
      message: formatDate(user['exam_date'] as String),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AppButton(label: 'Boshqa sana tanlash', onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: AppSpace.sm),
        AppButton(label: 'Sanani olib tashlash', kind: ButtonKind.text, danger: true, onPressed: () => Navigator.pop(ctx, false)),
      ]),
    );
    if (change == null || !context.mounted) return false;
    if (!change) return _saveExamDate(context, null);
  }
  final picked = await showDatePicker(
    context: context,
    initialDate: active ? current : now,
    firstDate: now,
    lastDate: last,
    helpText: 'Imtihon sanasi',
    cancelText: 'Bekor qilish',
    confirmText: 'Saqlash',
  );
  if (picked == null || !context.mounted) return false;
  return _saveExamDate(context, picked);
}

Future<bool> _saveExamDate(BuildContext context, DateTime? date) async {
  try {
    final r = await Api.instance.post('/me/exam-date/', {'exam_date': date?.toIso8601String().substring(0, 10)});
    Api.instance.user = {...?Api.instance.user, 'exam_date': r['exam_date'], 'exam_days_left': r['exam_days_left']};
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

/// Sozlamalar: profil kartasi, ko'rinish, javob berganda (vibratsiya/ovoz/animatsiya),
/// mashq va hisob (kunlik maqsad, parol, reyting), ilova haqida, chiqish.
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

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _editProfile() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileEditScreen()));
    if (mounted) setState(() {}); // ism/email yangilangan bo'lishi mumkin
  }

  Future<void> _setLeaderboard(bool v) async {
    try {
      final u = await Api.instance.post('/me/', {'show_in_leaderboard': v});
      Api.instance.user = Map<String, dynamic>.from(u as Map);
      if (!mounted) return;
      setState(() {});
      _toast(v ? 'Endi reytingda koʻrinasiz.' : 'Reytingda yashirindingiz.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _pickGoal() async {
    final goal = _user['daily_goal'] as int? ?? 20;
    final choices = List<int>.from((_user['daily_goal_choices'] as List?) ?? const [10, 20, 30, 50]);
    final picked = await showAppSheet<int>(
      context,
      title: 'Kunlik maqsad',
      message: 'Har kuni nechta savol yechmoqchisiz? Keyin istalgan vaqt oʻzgartirasiz.',
      builder: (ctx) => Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final c in choices)
            ChoiceChip(
              label: Text('$c ta'),
              selected: c == goal,
              onSelected: (_) => Navigator.pop(ctx, c),
              labelStyle: AppText.button.c(c == goal ? AppColors.primaryText : AppColors.ink),
              side: BorderSide(color: c == goal ? AppColors.primary : AppColors.lineStrong),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
            ),
        ],
      ),
    );
    if (picked == null || picked == goal) return;
    try {
      await Api.instance.post('/me/goal/', {'daily_goal': picked});
      Api.instance.user = {...?Api.instance.user, 'daily_goal': picked};
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _changePassword() async {
    final ok = await showAppSheet<bool>(context, title: 'Parolni oʻzgartirish', builder: (_) => const _PasswordForm());
    if (ok == true && mounted) _toast('Parol oʻzgartirildi.');
  }

  Future<void> _checkUpdate() async {
    setState(() => _checking = true);
    final update = await Updater.check();
    if (!mounted) return;
    setState(() => _checking = false);
    if (update != null) {
      await showUpdateDialog(context, update);
    } else {
      _toast('Sizda eng soʻnggi versiya.');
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
    final name = firstName.isNotEmpty ? firstName : (user['username'] as String? ?? '');
    final goal = user['daily_goal'] as int? ?? 20;
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.screen, AppSpace.sm, AppSpace.screen, AppSpace.xl),
        children: [
          // Profil kartasi → ism, email va login turgan tahrirlash sahifasi
          AppCard(
            onTap: _editProfile,
            child: Semantics(
              button: true,
              hint: 'Profilni tahrirlash',
              child: Row(
                children: [
                  InitialAvatar(name: name, size: 52, filled: true),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: AppText.h3),
                        if ((user['email'] as String? ?? '').isNotEmpty)
                          Text(user['email'] as String, style: AppText.caption.c(AppColors.ink3)),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, size: AppIcon.sm, color: AppColors.primaryText),
                ],
              ),
            ),
          ),
          const SectionHeader('Koʻrinish', top: AppSpace.xl - 4),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (mode, label) in const [
                  (ThemeMode.light, 'Yorugʻ'),
                  (ThemeMode.dark, 'Qorongʻi'),
                  (ThemeMode.system, 'Tizim'),
                ]) ...[
                  if (mode != ThemeMode.light) const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeOption(
                      mode: mode,
                      label: label,
                      selected: _s.themeMode == mode,
                      onTap: () => _s.setThemeMode(mode),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SectionHeader('Javob berganda', top: AppSpace.xl - 4),
          ListGroup(children: [
            SwitchRow(icon: Icons.vibration_outlined, label: 'Vibratsiya', value: _s.vibration, onChanged: _s.setVibration),
            SwitchRow(icon: Icons.volume_up_outlined, label: 'Ovoz', value: _s.sound, onChanged: _s.setSound),
            SwitchRow(icon: Icons.auto_awesome_outlined, label: 'Animatsiyalar', value: _s.animations, onChanged: _s.setAnimations),
          ]),
          const SectionHeader('Mashq va hisob', top: AppSpace.xl - 4),
          ListGroup(children: [
            ListRow(icon: Icons.track_changes_outlined, label: 'Kunlik maqsad', value: '$goal savol', onTap: _pickGoal),
            ListRow(
              icon: Icons.event_outlined,
              label: 'Imtihon sanasi',
              value: user['exam_days_left'] == null ? 'Belgilanmagan' : formatDate(user['exam_date'] as String),
              onTap: () async {
                if (await pickExamDate(context) && mounted) setState(() {});
              },
            ),
            ListRow(icon: Icons.lock_outline, label: 'Parolni oʻzgartirish', onTap: _changePassword),
            SwitchRow(
              icon: Icons.emoji_events_outlined,
              label: 'Reytingda koʻrinish',
              value: user['show_in_leaderboard'] != false,
              onChanged: _setLeaderboard,
            ),
          ]),
          const SectionHeader('Ilova haqida', top: AppSpace.xl - 4),
          ListGroup(children: [
            ListRow(icon: Icons.info_outline, label: 'Versiya', value: _version ?? '—'),
            ListRow(
              icon: Icons.system_update_outlined,
              label: 'Yangilanishni tekshirish',
              onTap: _checking ? null : _checkUpdate,
              trailing: _checking
                  ? const SizedBox(width: AppIcon.sm, height: AppIcon.sm, child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
            ),
            ListRow(
              icon: Icons.description_outlined,
              label: 'Litsenziyalar',
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Prava Quiz',
                applicationVersion: _version,
                applicationLegalese: 'Ilovadagi shrift va kutubxonalar litsenziyalari',
              ),
            ),
          ]),
          const SizedBox(height: AppSpace.md),
          TextButton(
            onPressed: _logout,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              minimumSize: const Size(double.infinity, 50),
              textStyle: AppText.button.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            child: const Text('Hisobdan chiqish'),
          ),
        ],
      ),
    );
  }
}

/// Mavzu plitkasi: o'sha mavzuning kichik ko'rinishi (fon, urg'u chizig'i, karta) va nomi.
class _ThemeOption extends StatelessWidget {
  const _ThemeOption({required this.mode, required this.label, required this.selected, required this.onTap});
  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, accent, card) = switch (mode) {
      ThemeMode.light => (AppColors.previewLight.bg, AppColors.previewLight.accent, AppColors.previewLight.card),
      ThemeMode.dark => (AppColors.previewDark.bg, AppColors.previewDark.accent, AppColors.previewDark.card),
      ThemeMode.system => (null, AppColors.previewSystem.accent, AppColors.previewSystem.card),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: '$label mavzu',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.rMd,
        child: Column(
          children: [
            // Ichki ranglar o'zgarmas (preview*), faqat ramka tanlovga qarab — o'z animatsiyasi yo'q
            Container(
              height: 64,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bg,
                gradient: bg == null
                    ? LinearGradient(
                        colors: [AppColors.previewLight.bg, AppColors.previewLight.bg, AppColors.previewDark.bg, AppColors.previewDark.bg],
                        stops: const [0, .5, .5, 1],
                      )
                    : null,
                borderRadius: AppRadius.rButton,
                border: Border.all(color: selected ? AppColors.primary : AppColors.lineStrong, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: .7,
                    child: Container(height: 8, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
                  ),
                  const SizedBox(height: 6),
                  Container(height: 20, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(5))),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: selected ? AppColors.primaryText : AppColors.ink3,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
