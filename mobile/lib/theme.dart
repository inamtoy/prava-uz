import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "Yo'l belgisi" dizayn tizimi — yagona manba (saytdagi static/css/main.css bilan bir palitrada).
///
/// Qoidalar:
/// * Primary (`AppColors.primary`) — faqat asosiy harakat (CTA) va aktiv holat uchun.
/// * Matn: `ink` (asosiy) → `ink2` (ikkinchi daraja) → `ink3` (izoh, sana) → `ink4` (nofaol ikon/label, ≥ 3:1).
/// * Shrift: Onest (400/500/700) — ilova ichida (`assets/fonts/`), internetsiz ham ishlaydi.
/// * O'lchamlar faqat `AppSpace`, `AppRadius`, `AppText` dan olinadi.
///
/// Qorong'i rejimda ranglar almashadi (`AppColors.dark`), shuning uchun ular `const` emas:
/// mavzu o'zgarganda butun daraxt qayta chiziladi (main.dart).
class AppColors {
  static bool dark = false;

  // Asosiy — axborot belgisi ko'ki (design/prava-redesign.html :root)
  /// To'ldirish rangi: CTA, hero, aktiv kalit. Ustidagi oq matn ≥ 4.5:1 (yorug' 7.4, qorong'i 6.0).
  static Color get primary => dark ? const Color(0xFF1F64AC) : const Color(0xFF0054A6);
  /// Bosilgan holat va hero ichidagi yo'l (`--primary-dark`).
  static Color get primaryPressed => dark ? const Color(0xFF174F8A) : const Color(0xFF00468C);
  /// Primary rangdagi matn/ikon (havola, aktiv tab) — sirt va fonda ≥ 4.5:1.
  static Color get primaryText => dark ? const Color(0xFF7DBBF5) : const Color(0xFF0054A6);
  static Color get primarySoft => dark ? const Color(0xFF1D3A5C) : const Color(0xFFD9E8F8);
  /// [primarySoft] ustidagi matn (avatar harfi).
  static Color get onPrimarySoft => dark ? const Color(0xFFCFE3F8) : const Color(0xFF00396F);
  static const onPrimary = Color(0xFFFFFFFF);
  /// Primary fon ustidagi ikkinchi darajali matn (hero izohlari) — ≥ 4.5:1.
  static const onPrimaryMuted = Color(0xFFD3E5F8);
  /// Hero (ko'k fon) ichidagi plitka: primary + 16% oq (shaffof emas — yo'l rasmi ustida ham raqam toza o'qiladi).
  static Color get onPrimaryTile => dark ? const Color(0xFF437DB9) : const Color(0xFF296FB4);
  /// Hero ichidagi oq tugma matni (`--primary-dark`, oq fonda 9.3:1) — ikkala mavzuda bir xil.
  static const onHeroButton = Color(0xFF00468C);

  // Holatlar
  static Color get success => dark ? const Color(0xFF3DB874) : const Color(0xFF00843D);
  static Color get successSoft => dark ? const Color(0xFF15301F) : const Color(0xFFE5F3EB);
  static Color get danger => dark ? const Color(0xFFF28B8F) : const Color(0xFFB81C24);
  static Color get dangerSoft => dark ? const Color(0xFF3A1A1F) : const Color(0xFFFBE8EB);

  /// Ogohlantirish to'ldirish rangi (fon, ikon). Matn uchun — [warningText] (kontrast ≥ 4.5:1).
  static Color get warning => dark ? const Color(0xFFE0A526) : const Color(0xFFF2A900);
  static Color get warningSoft => dark ? const Color(0xFF3A2E12) : const Color(0xFFFDF3DC);
  static Color get warningText => dark ? const Color(0xFFF2C14E) : const Color(0xFF8A5A00);

  // Yumshoq accentlar — faqat dekorativ ikon plitkalari uchun (CTA emas)
  static Color get teal => dark ? const Color(0xFF5CC8C4) : const Color(0xFF0F6E73);
  static Color get tealSoft => dark ? const Color(0xFF14302F) : const Color(0xFFE3F4F4);
  static Color get violet => dark ? const Color(0xFFA898F0) : const Color(0xFF5B3FB8);
  static Color get violetSoft => dark ? const Color(0xFF26213D) : const Color(0xFFEEEAFB);

  // Matn darajalari (`--text`, `--text-muted`)
  static Color get ink => dark ? const Color(0xFFE8EEF5) : const Color(0xFF0E1B2C);
  static Color get ink2 => dark ? const Color(0xFFC3CDD9) : const Color(0xFF3A4757);
  static Color get ink3 => dark ? const Color(0xFF9DAABA) : const Color(0xFF5A6778);
  /// Nofaol ikon/label (≥ 3:1, matn uchun emas).
  static Color get ink4 => dark ? const Color(0xFF7D8B9C) : const Color(0xFF7E8896);

  // Sirtlar va chiziqlar (`--bg`, `--card`, `--divider`, `--track`)
  static Color get bg => dark ? const Color(0xFF0E1B2C) : const Color(0xFFF4F6FA);
  static Color get surface => dark ? const Color(0xFF182A40) : const Color(0xFFFFFFFF);
  /// Karta ichidagi to'ldirilgan bo'sh joy (hafta kuni doirasi, chip).
  static Color get surface2 => dark ? const Color(0xFF22344B) : const Color(0xFFEDF0F5);
  static Color get line => dark ? const Color(0xFF2A3D55) : const Color(0xFFE2E6EC);
  static Color get lineStrong => dark ? const Color(0xFF3A4E68) : const Color(0xFFCDD3DC);
  /// Ro'yxat qatorlari orasidagi nozik chiziq.
  static Color get divider => dark ? const Color(0xFF22344B) : const Color(0xFFEEF1F5);
  /// Progress chizig'ining bo'sh qismi.
  static Color get track => dark ? const Color(0xFF2A3D55) : const Color(0xFFE6EAF0);
  /// O'chiq kalit (switch) fon rangi — sirtga nisbatan ≥ 3:1.
  static Color get switchOff => dark ? const Color(0xFF6B7A8C) : const Color(0xFF8793A3);

  /// Soyalar shu rangdan (ko'k tusli) olinadi — sof qora emas.
  static Color get shadow => dark ? const Color(0xFF000000) : const Color(0xFF0B2545);

  /// Yo'l belgilari ranglari — mavzudan qat'i nazar o'zgarmaydi (haqiqiy belgi ranglari).
  static const signWhite = Color(0xFFFFFFFF);
  static const signInk = Color(0xFF0E1B2C);
  static const signRed = Color(0xFFD3222A);
  static const signBlue = Color(0xFF0054A6);

  /// Ochilish ekrani foni — ikkala mavzuda bir xil (Android `splash_blue`, iOS LaunchScreen bilan bir xil).
  static const splash = Color(0xFF0054A6);
  static const signYellow = Color(0xFFF8B800);
  /// Oq yorliq ustidagi holat ranglari (hero ichida) — mavzudan qat'i nazar oq fonda ≥ 4.5:1.
  static const signSuccess = Color(0xFF00843D);
  static const signDanger = Color(0xFFB81C24);

  /// Rasm ustidagi qorong'i parda (ikonni istalgan rasmda o'qiladigan qiladi).
  static const scrim = Color(0x73000000);
  static const scrimStrong = Color(0xDD000000);

  /// Sozlamalardagi mavzu plitkalari: har biri o'sha mavzuning o'z ranglarini ko'rsatadi
  /// (fon, urg'u, karta), shuning uchun joriy mavzuga bog'liq emas.
  static const previewLight = (bg: Color(0xFFF4F6FA), accent: Color(0xFF0054A6), card: Color(0xFFFFFFFF));
  static const previewDark = (bg: Color(0xFF0E1B2C), accent: Color(0xFF7DBBF5), card: Color(0xFF22344B));
  static const previewSystem = (accent: Color(0xFF3E8AD6), card: Color(0xFF8C9AAC));

  // Eski nom (moslik uchun)
  static Color get primaryHover => primaryPressed;
}

/// Bo'shliqlar shkalasi: 4, 8, 12, 16, 24, 32, 40, 48. Ekran cheti — [screen].
class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double x3 = 40;
  static const double x4 = 48;
  static const double screen = 16;
  /// Karta ichki chekinishi (`--pad`) va kartalar orasidagi oraliq (`--gap`).
  static const double cardPad = 16;
  static const double gap = 12;
  static const screenPadding = EdgeInsets.fromLTRB(screen, lg, screen, xl);
}

/// Burchaklar oilasi: 8 / 12 / 16 / 24 / to'liq + komponent rollari (hero 24, karta 20, tugma 14).
class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;
  static const double hero = 24;
  static const double card = 20;
  static const double button = 14;
  static BorderRadius get rHero => BorderRadius.circular(hero);
  static BorderRadius get rCard => BorderRadius.circular(card);
  static BorderRadius get rButton => BorderRadius.circular(button);
  static BorderRadius get rSm => BorderRadius.circular(sm);
  static BorderRadius get rMd => BorderRadius.circular(md);
  static BorderRadius get rLg => BorderRadius.circular(lg);
  static BorderRadius get rXl => BorderRadius.circular(xl);
  static BorderRadius get rFull => BorderRadius.circular(full);
}

/// Yumshoq, ko'k tusli soyalar — faqat suzuvchi elementlar uchun (menyu, sticky panel, sheet).
class AppShadow {
  static List<BoxShadow> get up => [
    BoxShadow(color: AppColors.shadow.withValues(alpha: AppColors.dark ? .35 : .06), blurRadius: 24, offset: const Offset(0, -4)),
  ];
  static List<BoxShadow> get soft => [
    BoxShadow(color: AppColors.shadow.withValues(alpha: AppColors.dark ? .35 : .07), blurRadius: 24, offset: const Offset(0, 8)),
  ];
}

/// Mikro-interaksiyalar: 200–300 ms, ease-out.
class AppMotion {
  static const fast = Duration(milliseconds: 200);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 300);
  static const curve = Curves.easeOutCubic;
}

/// Ikon o'lchamlari: asosiy 24, kichik 20, ixcham 16.
class AppIcon {
  static const double md = 24;
  static const double sm = 20;
  static const double xs = 16;
}

/// Tipografiya — Onest (400/500/700, `assets/fonts/`, internetsiz ishlaydi).
/// Sarlavhalar line-height 1.1–1.3, matn 1.4–1.5.
class AppText {
  static const family = 'Onest';
  static TextStyle _f(double size, FontWeight w, double h, {double ls = 0}) =>
      TextStyle(fontFamily: family, fontSize: size, fontWeight: w, height: h, letterSpacing: ls, color: AppColors.ink);

  // Raqamlar va display
  static TextStyle get hero => _f(60, FontWeight.w700, 1.05, ls: -2);
  static TextStyle get display => _f(44, FontWeight.w700, 1.1, ls: -1);
  static TextStyle get numLg => _f(32, FontWeight.w700, 1.1, ls: -.5);
  static TextStyle get numMd => _f(24, FontWeight.w700, 1.15);
  static TextStyle get numSm => _f(18, FontWeight.w700, 1.2);
  static TextStyle get numXs => _f(16, FontWeight.w700, 1.2);

  // Sarlavhalar
  static TextStyle get h1 => _f(22, FontWeight.w700, 1.25, ls: -.3);
  static TextStyle get h2 => _f(20, FontWeight.w700, 1.3, ls: -.2);
  static TextStyle get h3 => _f(16, FontWeight.w700, 1.3);

  // Matn
  static TextStyle get bodyLg => _f(18, FontWeight.w500, 1.45);
  /// Savol matni (savol yechish, xatolar tahlili): 18 px.
  static TextStyle get question => _f(18, FontWeight.w500, 1.45);
  static TextStyle get bodyMd => _f(16, FontWeight.w400, 1.5);
  static TextStyle get bodySm => _f(14, FontWeight.w400, 1.4);

  // UI
  static TextStyle get button => _f(16, FontWeight.w700, 1.2);
  static TextStyle get label => _f(13, FontWeight.w500, 1.3, ls: .1);
  static TextStyle get caption => _f(12, FontWeight.w400, 1.35);
  /// Ikkinchi darajali izoh (namunadagi `.muted` 13 px).
  static TextStyle get sub => _f(13, FontWeight.w400, 1.4).copyWith(color: AppColors.ink3);
}

extension TextStyleX on TextStyle {
  TextStyle c(Color color) => copyWith(color: color);
  TextStyle w(FontWeight weight) => copyWith(fontWeight: weight);
}

/// Eski helper (raqamlar uchun, endi Onest). Yangi kodda — `AppText.num*`.
TextStyle barlow({double size = 16, FontWeight weight = FontWeight.w700, Color? color}) =>
    TextStyle(fontFamily: AppText.family, fontSize: size, fontWeight: weight, color: color ?? AppColors.ink);

/// Status bar: shaffof fon, ikonkalar mavzuga qarab (navigatsiya paneliga tegilmaydi).
SystemUiOverlayStyle statusBarStyle({required bool dark}) => SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark, // Android
      statusBarBrightness: dark ? Brightness.dark : Brightness.light, // iOS
    );

/// `AppColors.dark` faqat shu yerda o'rnatiladi (main.dart mavzu almashganda bir marta chaqiradi).
ThemeData buildTheme({bool dark = false}) {
  AppColors.dark = dark;
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      error: AppColors.danger,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.ink3,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      surfaceTint: Colors.transparent,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
  final btnShape = RoundedRectangleBorder(borderRadius: AppRadius.rButton);
  const btnSize = Size(48, 50);
  const btnPadding = EdgeInsets.symmetric(horizontal: AppSpace.lg);
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: AppRadius.rButton, borderSide: BorderSide(color: c, width: w)); // tugmalar bilan bir xil (14)

  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: AppText.family, bodyColor: AppColors.ink, displayColor: AppColors.ink),
    iconTheme: IconThemeData(color: AppColors.ink2, size: AppIcon.md),
    dividerTheme: DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: AppSpace.screen,
      titleTextStyle: AppText.h1, // namunadagi `.title` 22 px
      iconTheme: IconThemeData(color: AppColors.ink, size: AppIcon.md),
      // AppBar fon rangidan taxmin qilmasin — mavzu bilan bir kadrda almashsin
      systemOverlayStyle: statusBarStyle(dark: dark),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rCard),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.line,
        disabledForegroundColor: AppColors.ink4,
        minimumSize: btnSize,
        padding: btnPadding,
        shape: btnShape,
        textStyle: AppText.button,
      ).copyWith(overlayColor: WidgetStatePropertyAll(AppColors.primaryPressed.withValues(alpha: .35))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        disabledForegroundColor: AppColors.ink4,
        backgroundColor: AppColors.surface,
        minimumSize: btnSize,
        padding: btnPadding,
        shape: btnShape,
        side: BorderSide(color: AppColors.lineStrong),
        textStyle: AppText.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryText,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        shape: btnShape,
        textStyle: AppText.button,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.ink2, minimumSize: const Size(48, 48)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.lg),
      labelStyle: AppText.bodyMd.c(AppColors.ink3),
      floatingLabelStyle: AppText.label.c(AppColors.primaryText),
      hintStyle: AppText.bodyMd.c(AppColors.ink4),
      helperStyle: AppText.caption.c(AppColors.ink3),
      errorStyle: AppText.caption.c(AppColors.danger),
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIconColor: AppColors.ink3,
      suffixIconColor: AppColors.ink3,
      border: border(AppColors.lineStrong),
      enabledBorder: border(AppColors.lineStrong),
      focusedBorder: border(AppColors.primary, 2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primarySoft,
      disabledColor: AppColors.surface2,
      side: BorderSide(color: AppColors.line),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rFull),
      labelStyle: AppText.label.c(AppColors.ink2),
      secondaryLabelStyle: AppText.label.c(AppColors.primaryText),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
      showCheckmark: false,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.lineStrong,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rCard), // kartalar bilan bir xil (20)
      titleTextStyle: AppText.h2,
      contentTextStyle: AppText.bodyMd.c(AppColors.ink2),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.dark ? AppColors.surface2 : AppColors.ink,
      contentTextStyle: AppText.bodySm.c(AppColors.dark ? AppColors.ink : AppColors.onPrimary),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rButton,
        side: AppColors.dark ? BorderSide(color: AppColors.line) : BorderSide.none,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.ink2,
      titleTextStyle: AppText.bodyMd.w(FontWeight.w500),
      subtitleTextStyle: AppText.bodySm.c(AppColors.ink3),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      minVerticalPadding: AppSpace.md,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(AppColors.onPrimary),
      thumbIcon: const WidgetStatePropertyAll(null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.switchOff),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink2,
        selectedBackgroundColor: AppColors.primarySoft,
        selectedForegroundColor: AppColors.primaryText,
        side: BorderSide(color: AppColors.lineStrong),
        textStyle: AppText.label,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.track,
      circularTrackColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      indicatorShape: RoundedRectangleBorder(borderRadius: AppRadius.rFull),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.primaryText)
            : AppText.caption.c(AppColors.ink3),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(size: AppIcon.md, color: s.contains(WidgetState.selected) ? AppColors.primaryText : AppColors.ink3),
      ),
    ),
  );
}
