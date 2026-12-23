import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'screens/auth.dart';
import 'screens/home_shell.dart';
import 'settings.dart';
import 'theme.dart';
import 'widgets/launch_intro.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // Sozlama runApp'dan OLDIN o'qiladi: birinchi kadrdayoq to'g'ri mavzu (default → saqlangan sakrash yo'q)
  await AppSettings.instance.load();
  // Ochilish animatsiyasi bo'lsa — ko'k fonda oq ikonkalar (native splash bilan bir xil), keyin mavzuga mos
  SystemChrome.setSystemUIOverlayStyle(
    LaunchIntro.willPlay ? launchOverlayStyle : statusBarStyle(dark: AppSettings.instance.resolveDark()),
  );
  await Api.instance.load();
  runApp(const PravaApp());
}

/// Ilova ichidagi Onest shriftining litsenziyasi (SIL OFL 1.1) — Sozlamalar → "Litsenziyalar" sahifasida chiqadi.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Onest (shrift)'], text);
  });
}

class PravaApp extends StatefulWidget {
  const PravaApp({super.key});

  @override
  State<PravaApp> createState() => _PravaAppState();
}

/// Mavzu almashinuvi yagona joyda: [AppSettings.themeMode] (tanlov) → [_dark] (qo'llangan holat).
///
/// Ranglar `AppColors` (statik getter) orqali olinadi va Theme'ga bog'lanmagan, shuning uchun ularni
/// kadrma-kadr lerp qilib bo'lmaydi. O'rniga: eski kadrning surati olinadi, butun daraxt BIR kadrda
/// yangi ranglar bilan qayta chiziladi, surat ustidan 200 ms da so'nadi — barcha ranglar bitta o'tish
/// bilan almashadi. Theme'ning o'z animatsiyasi o'chirilgan (aks holda ikki xil tezlik bo'ladi).
/// Navigator, holat va scroll saqlanadi — hech narsa qayta yaratilmaydi.
class _PravaAppState extends State<PravaApp> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _settings = AppSettings.instance;
  final _boundary = GlobalKey();
  late final AnimationController _fade;
  late bool _dark = _settings.resolveDark();
  late ThemeData _theme = buildTheme(dark: _dark);
  ui.Image? _snapshot;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppMotion.fast)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _dropSnapshot();
      });
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_onChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.removeListener(_onChanged);
    _fade.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  // Telefonning yorug'/qorong'i rejimi o'zgarganda ("Tizim" tanlangan bo'lsa)
  @override
  void didChangePlatformBrightness() => _onChanged();

  void _onChanged() {
    final dark = _settings.resolveDark();
    // "Tizim" telefon mavzusi bilan bir xil bo'lsa — ranglar o'zgarmaydi, faqat tanlov ramkasi (sozlamalar ekranida)
    if (dark == _dark) return;

    final motion =
        _settings.animations &&
        !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    final snap = motion ? _takeSnapshot() : null; // surat — ranglar almashishidan OLDIN

    _snapshot?.dispose();
    _snapshot = snap;
    _dark = dark;
    _theme = buildTheme(dark: dark); // AppColors.dark shu yerda (yagona joyda) o'rnatiladi
    setState(() {});
    // AppColors Theme'ga bog'lanmagan: ochiq ekranlar shu kadrning o'zida (holati saqlangan holda) qayta chiziladi
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
    if (snap != null) {
      _fade.forward(from: 0);
    } else {
      _fade.stop();
    }
  }

  /// Joriy ekran surati (ochiq oyna/sheet va o'tib borayotgan surat bilan birga — tez-tez bosilganda ham uzluksiz).
  ui.Image? _takeSnapshot() {
    try {
      final box = _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (box == null || !box.hasSize) return null;
      return box.toImageSync(pixelRatio: View.of(context).devicePixelRatio);
    } catch (_) {
      return null; // surat olinmasa — animatsiyasiz, bir zumda almashadi
    }
  }

  void _dropSnapshot() {
    if (_snapshot == null) return;
    setState(() {
      _snapshot!.dispose();
      _snapshot = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prava Quiz',
      debugShowCheckedModeBanner: false,
      theme: _theme,
      // Tizim oynalari (sana tanlash, litsenziyalar) ham o'zbekcha
      locale: const Locale('uz'),
      supportedLocales: const [Locale('uz')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Theme o'zi 200 ms lerp qilmasin — o'tish faqat bitta (surat so'nishi)
      themeAnimationDuration: Duration.zero,
      home: Api.instance.isLoggedIn ? const HomeShell() : const LoginScreen(),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // AppBar'siz ekranlarda ham status bar ikonkalari mavzu bilan bir kadrda almashadi
        value: statusBarStyle(dark: _dark),
        // Ochilish animatsiyasi butun ilova ustida; ichidagi daraxt (Navigator, snapshot) o'zgarmaydi
        child: LaunchIntro(
          child: RepaintBoundary(
            key: _boundary,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child!,
                // Slot doim bor — Navigator daraxtdagi joyini o'zgartirmaydi (qayta yaratilmaydi)
                IgnorePointer(
                  child: _snapshot == null
                      ? const SizedBox.shrink()
                      : FadeTransition(
                          opacity: ReverseAnimation(CurvedAnimation(parent: _fade, curve: Curves.easeOut)),
                          child: RawImage(image: _snapshot, scale: View.of(context).devicePixelRatio, fit: BoxFit.fill),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
