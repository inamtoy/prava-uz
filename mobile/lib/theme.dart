import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Yo'l belgisi" dizayn tizimi — yagona manba (saytdagi static/css/main.css bilan bir palitrada).
///
/// Qoidalar:
/// * Primary (`AppColors.primary`) — faqat asosiy harakat (CTA) va aktiv holat uchun.
/// * Matn: `ink` (asosiy) → `ink2` (ikkinchi daraja) → `ink3` (izoh, sana) → `ink4` (nofaol ikon/label, ≥ 3:1).
/// * Shrift: barcha matn — Inter; Barlow — faqat raqamlar va display (ball, taymer, belgilar).
/// * O'lchamlar faqat `AppSpace`, `AppRadius`, `AppText` dan olinadi.
///
/// Qorong'i rejimda ranglar almashadi (`AppColors.dark`), shuning uchun ular `const` emas:
/// mavzu o'zgarganda butun daraxt qayta chiziladi (main.dart).
class AppColors {
  static bool dark = false;

  // Asosiy — axborot belgisi ko'ki
  static Color get primary => dark ? const Color(0xFF2F74B8) : const Color(0xFF0055A4);
  static Color get primaryPressed => dark ? const Color(0xFF2867A5) : const Color(0xFF004588);
  /// Primary rangdagi matn/ikon (havola, aktiv tab) — qorong'i fonda ham ≥ 4.5:1.
  static Color get primaryText => dark ? const Color(0xFF8AB4E0) : const Color(0xFF0055A4);
  static Color get primarySoft => dark ? const Color(0xFF1B2B3D) : const Color(0xFFE7EFF8);
  static const onPrimary = Color(0xFFFFFFFF);

  // Holatlar
  static Color get success => dark ? const Color(0xFF3DB874) : const Color(0xFF00843D);
  static Color get successSoft => dark ? const Color(0xFF15301F) : const Color(0xFFE5F3EB);
  static Color get danger => dark ? const Color(0xFFEF5B60) : const Color(0xFFC8102E);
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

  // Matn darajalari
  static Color get ink => dark ? const Color(0xFFE8EAED) : const Color(0xFF14171A);
  static Color get ink2 => dark ? const Color(0xFFB4BAC1) : const Color(0xFF4A5058);
  static Color get ink3 => dark ? const Color(0xFF9CA3AB) : const Color(0xFF666C73);
  static Color get ink4 => dark ? const Color(0xFF7A828B) : const Color(0xFF858B92);

  // Sirtlar va chiziqlar
  static Color get bg => dark ? const Color(0xFF0F1215) : const Color(0xFFF3F4F5);
  static Color get surface => dark ? const Color(0xFF1A1E23) : const Color(0xFFFFFFFF);
  static Color get surface2 => dark ? const Color(0xFF22272D) : const Color(0xFFF7F8F9);
  static Color get line => dark ? const Color(0xFF2E343B) : const Color(0xFFE2E4E7);
  static Color get lineStrong => dark ? const Color(0xFF3A414A) : const Color(0xFFCDD1D6);

  /// Soyalar shu rangdan (ko'k tusli) olinadi — sof qora emas.
  static Color get shadow => dark ? const Color(0xFF000000) : const Color(0xFF0B2545);

  /// Yo'l belgisining oq foni va undagi qora yozuv — mavzudan qat'i nazar o'zgarmaydi.
  static const signWhite = Color(0xFFFFFFFF);
  static const signInk = Color(0xFF14171A);

  /// Rasm ustidagi qorong'i parda (ikonni istalgan rasmda o'qiladigan qiladi).
  static const scrim = Color(0x73000000);
  static const scrimStrong = Color(0xDD000000);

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
  static const screenPadding = EdgeInsets.fromLTRB(screen, lg, screen, xl);
}

/// Burchaklar oilasi: 8 / 12 / 16 / 24 / to'liq.
class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;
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

/// Tipografiya. Sarlavhalar line-height 1.1–1.3, matn 1.4–1.5.
class AppText {
  static TextStyle _inter(double size, FontWeight w, double h, {double ls = 0}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: w, height: h, letterSpacing: ls, color: AppColors.ink);
  static TextStyle _barlow(double size, double h) =>
      GoogleFonts.barlow(fontSize: size, fontWeight: FontWeight.w700, height: h, color: AppColors.ink);

  // Raqamlar va display — Barlow
  static TextStyle get display => _barlow(44, 1.1);
  static TextStyle get numLg => _barlow(32, 1.1);
  static TextStyle get numMd => _barlow(24, 1.15);
  static TextStyle get numSm => _barlow(18, 1.2);
  static TextStyle get numXs => _barlow(16, 1.2);

  // Sarlavhalar — Inter
  static TextStyle get h1 => _inter(24, FontWeight.w700, 1.25, ls: -.3);
  static TextStyle get h2 => _inter(20, FontWeight.w700, 1.3, ls: -.2);
  static TextStyle get h3 => _inter(17, FontWeight.w600, 1.3);

  // Matn
  static TextStyle get bodyLg => _inter(18, FontWeight.w500, 1.45);
  static TextStyle get bodyMd => _inter(16, FontWeight.w400, 1.5);
  static TextStyle get bodySm => _inter(14, FontWeight.w400, 1.45);

  // UI
  static TextStyle get button => _inter(16, FontWeight.w600, 1.2);
  static TextStyle get label => _inter(13, FontWeight.w600, 1.3, ls: .2);
  static TextStyle get caption => _inter(12, FontWeight.w500, 1.35);
}

extension TextStyleX on TextStyle {
  TextStyle c(Color color) => copyWith(color: color);
  TextStyle w(FontWeight weight) => copyWith(fontWeight: weight);
}

/// Eski helper (Barlow raqamlar uchun). Yangi kodda — `AppText.num*`.
TextStyle barlow({double size = 16, FontWeight weight = FontWeight.w600, Color? color}) =>
    GoogleFonts.barlow(fontSize: size, fontWeight: weight, color: color ?? AppColors.ink);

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
  final btnShape = RoundedRectangleBorder(borderRadius: AppRadius.rMd);
  const btnSize = Size(48, 52);
  const btnPadding = EdgeInsets.symmetric(horizontal: AppSpace.lg);
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: AppRadius.rMd, borderSide: BorderSide(color: c, width: w));

  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    iconTheme: IconThemeData(color: AppColors.ink2, size: AppIcon.md),
    dividerTheme: DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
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
      titleTextStyle: AppText.h2,
      iconTheme: IconThemeData(color: AppColors.ink, size: AppIcon.md),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd, side: BorderSide(color: AppColors.line)),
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
        minimumSize: const Size(48, 44),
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
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
      titleTextStyle: AppText.h2,
      contentTextStyle: AppText.bodyMd.c(AppColors.ink2),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.dark ? AppColors.surface2 : AppColors.ink,
      contentTextStyle: AppText.bodySm.c(AppColors.dark ? AppColors.ink : AppColors.onPrimary),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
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
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.ink4),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.surface2),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.lineStrong),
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
      linearTrackColor: AppColors.line,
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
