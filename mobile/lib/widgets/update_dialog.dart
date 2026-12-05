import 'package:flutter/material.dart';

import '../theme.dart';
import '../updater.dart';
import 'ui.dart';

/// "Yangi versiya" oynasi: nima yangi, "Yangilash" → yuklab olish (progress) → o'rnatish oynasi.
/// Majburiy yangilanishda yopib bo'lmaydi.
Future<void> showUpdateDialog(BuildContext context, AppUpdate update) => showDialog<void>(
  context: context,
  barrierDismissible: !update.required,
  builder: (_) => PopScope(
    canPop: !update.required,
    child: UpdateDialog(update: update),
  ),
);

enum _Stage { idle, downloading, needPermission, installing, error }

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.update});
  final AppUpdate update;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> with WidgetsBindingObserver {
  _Stage _stage = _Stage.idle;
  double? _progress;
  String? _path;
  String _error = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Sozlamalardan ruxsat berib qaytganda o'rnatishni avtomatik davom ettiramiz
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _stage == _Stage.needPermission && _path != null) {
      _install();
    }
  }

  Future<void> _start() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
    });
    try {
      _path = await Updater.download(widget.update, (p) {
        if (mounted) setState(() => _progress = p);
      });
      await _install();
    } catch (e) {
      if (mounted) {
        setState(() {
          _stage = _Stage.error;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _install() async {
    if (!await Updater.canInstall()) {
      if (mounted) setState(() => _stage = _Stage.needPermission);
      return;
    }
    if (mounted) setState(() => _stage = _Stage.installing);
    await Updater.install(_path!);
  }

  String _mb(int bytes) => (bytes / 1024 / 1024).toStringAsFixed(bytes > 10 * 1024 * 1024 ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    return AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: AppRadius.rLg),
        child: Icon(Icons.system_update_outlined, color: AppColors.primaryText, size: 30),
      ),
      title: Text('Yangi versiya: ${u.versionName}', textAlign: TextAlign.center, style: AppText.h2),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (u.notes.isNotEmpty) ...[
            Text(u.notes, style: AppText.bodyMd.c(AppColors.ink2)),
            const SizedBox(height: AppSpace.md),
          ],
          if (u.required && _stage == _Stage.idle)
            Text(
              'Bu yangilanish majburiy — davom etish uchun ilovani yangilang.',
              style: AppText.bodySm.c(AppColors.danger),
            ),
          if (_stage == _Stage.downloading) ...[
            ClipRRect(
              borderRadius: AppRadius.rFull,
              child: LinearProgressIndicator(value: _progress, minHeight: 8),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              _progress == null
                  ? 'Yuklab olinmoqda...'
                  : 'Yuklab olinmoqda: ${(_progress! * 100).round()}%'
                        '${u.size != null ? ' · ${_mb((u.size! * _progress!).round())} / ${_mb(u.size!)} MB' : ''}',
              textAlign: TextAlign.center,
              style: AppText.bodySm.c(AppColors.ink3),
            ),
          ],
          if (_stage == _Stage.needPermission)
            Text(
              'Telefon ilovaga yangilanishni oʻrnatishga ruxsat soʻraydi. “Sozlamalar”da '
              '“Ushbu manbadan ruxsat berish”ni yoqing va orqaga qayting.',
              style: AppText.bodySm,
            ),
          if (_stage == _Stage.installing)
            Text(
              'Oʻrnatish oynasida “Yangilash” (yoki “Oʻrnatish”) tugmasini bosing.',
              textAlign: TextAlign.center,
              style: AppText.bodySm,
            ),
          if (_stage == _Stage.error) FormErrorBanner(_error),
          if (_stage == _Stage.idle && u.size != null) ...[
            const SizedBox(height: AppSpace.xs),
            Text('Hajmi: ${_mb(u.size!)} MB', style: AppText.caption.c(AppColors.ink3)),
          ],
        ],
      ),
      actions: [
        if (!u.required && _stage != _Stage.downloading)
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keyinroq')),
        switch (_stage) {
          _Stage.idle => FilledButton(onPressed: _start, child: const Text('Yangilash')),
          _Stage.downloading => const FilledButton(onPressed: null, child: Text('Yuklanmoqda...')),
          _Stage.needPermission => FilledButton(
            onPressed: Updater.openInstallSettings,
            child: const Text('Sozlamalar'),
          ),
          _Stage.installing => FilledButton(onPressed: _install, child: const Text('Qayta ochish')),
          _Stage.error => FilledButton(onPressed: _start, child: const Text('Qayta urinish')),
        },
      ],
    );
  }
}

/// Oyna yopilgandan keyin ekran pastida qoladigan eslatma ("Keyinroq" bosilganda).
class UpdateBar extends StatelessWidget {
  const UpdateBar({super.key, required this.update, required this.onTap});
  final AppUpdate update;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primarySoft,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
        child: Row(
          children: [
            Icon(Icons.system_update_outlined, color: AppColors.primaryText),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text('Yangi versiya ${update.versionName} mavjud', style: AppText.bodySm.c(AppColors.ink)),
            ),
            Text('Yangilash', style: AppText.label.c(AppColors.primaryText)),
            Icon(Icons.chevron_right_rounded, color: AppColors.primaryText),
          ],
        ),
      ),
    ),
  );
}
