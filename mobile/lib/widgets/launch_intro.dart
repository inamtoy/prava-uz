import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings.dart';
import '../theme.dart';

/// Ochilish animatsiyasi: ko'k fonda P → belgi chiziladi → logotip "tepadi" → birinchi ekran
/// markazdan kengayuvchi aylana ichida ochiladi.
///
/// Geometriya native splash bilan bir xil (o'tishda sakrash yo'q): 512×512 logotip maydoni
/// [kLogoBox] (288 dp — Android 12 splash ikonkasining o'lchami) kvadratga sig'adi, ekran markazida,
/// ichida markazdan [kLogoInnerScale] masshtab (P Android 12'ning 192 dp doira niqobiga sig'ishi uchun).
/// Native tomonda xuddi shu qiymatlar: `android/.../drawable/splash_p.xml`, iOS `LaunchImage` (288 pt).
const double kLogoBox = 288;
const double kLogoInnerScale = 0.75;

const kIntroDuration = Duration(milliseconds: 1100);

/// P shakli (512×512) — logotip yo'li buyruqlari to'g'ridan-to'g'ri Path'ga o'tkazilgan (paketsiz).
Path logoPPath() => Path()
  ..moveTo(124, 118)
  ..quadraticBezierTo(124, 102, 140, 102)
  ..lineTo(312, 102)
  ..cubicTo(372, 102, 413, 160, 413, 225)
  ..cubicTo(413, 290, 372, 347, 312, 347)
  ..lineTo(200, 347)
  ..quadraticBezierTo(184, 347, 184, 362)
  ..lineTo(184, 380)
  ..lineTo(138, 426)
  ..quadraticBezierTo(124, 434, 124, 418)
  ..lineTo(124, 318)
  ..quadraticBezierTo(124, 310, 130, 304)
  ..lineTo(170, 267)
  ..quadraticBezierTo(184, 258, 185, 272)
  ..quadraticBezierTo(185, 295, 203, 295)
  ..lineTo(302, 295)
  ..cubicTo(338, 295, 361, 262, 361, 225)
  ..cubicTo(361, 186, 335, 155, 300, 155)
  ..lineTo(200, 155)
  ..quadraticBezierTo(184, 155, 184, 172)
  ..lineTo(184, 200)
  ..quadraticBezierTo(184, 206, 178, 212)
  ..lineTo(133, 254)
  ..quadraticBezierTo(124, 260, 124, 248)
  ..close();

/// Belgi (✓) — stroke 28, round cap, miter join.
Path logoCheckPath() => Path()
  ..moveTo(224, 226)
  ..lineTo(257, 257)
  ..lineTo(314, 203);

/// Logotipni chizadi: [check] — belgining chizilgan qismi (0..1), [scale] — logotip masshtabi.
class LogoPainter extends CustomPainter {
  LogoPainter({this.check = 1, this.scale = 1, this.color = AppColors.onPrimary});

  final double check;
  final double scale;
  final Color color;

  static final Path _p = logoPPath();
  static final Path _check = logoCheckPath();

  @override
  void paint(Canvas canvas, Size size) {
    final box = kLogoBox;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale * kLogoInnerScale * box / 512);
    canvas.translate(-256, -256);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    canvas.drawPath(_p, paint);
    if (check > 0) {
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.miter
        ..isAntiAlias = true;
      if (check >= 1) {
        canvas.drawPath(_check, stroke);
      } else {
        // Chapdan o'ngga: ikki kesmali yo'lning umumiy uzunligi bo'yicha
        final out = Path();
        var left = check.clamp(0.0, 1.0) * _checkLength;
        for (final m in _check.computeMetrics()) {
          final take = math.min(left, m.length);
          if (take > 0) out.addPath(m.extractPath(0, take), Offset.zero);
          left -= take;
        }
        canvas.drawPath(out, stroke);
      }
    }
    canvas.restore();
  }

  static final double _checkLength = _check.computeMetrics().fold(0.0, (s, m) => s + m.length);

  @override
  bool shouldRepaint(LogoPainter old) => old.check != check || old.scale != scale || old.color != color;
}

/// Ilova ustidagi ochilish animatsiyasi. [child] (birinchi ekran) darhol quriladi va ma'lumot yuklayveradi,
/// faqat ko'rinishi aylana ichida ochiladi. Daraxt tuzilishi animatsiyadan keyin ham o'zgarmaydi —
/// Navigator va uning holati qayta yaratilmaydi.
class LaunchIntro extends StatefulWidget {
  const LaunchIntro({super.key, required this.child});

  final Widget child;

  static bool _started = false;

  /// Ilova noldan ochilganda animatsiya ko'rsatiladimi (sozlama va telefonning "animatsiyalarni o'chirish"i).
  static bool get willPlay =>
      !_started &&
      AppSettings.instance.animations &&
      !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
  static Completer<void> _done = Completer<void>();

  /// Animatsiya tugaganda (o'tkazib yuborilganda yoki umuman ko'rsatilmaganda ham) bajariladi.
  /// Masalan, yangilanish oynasi shundan keyin chiqadi.
  static Future<void> get done => _done.future;

  /// Animatsiya tugaganmi (yoki umuman ko'rsatilmaganmi).
  static bool get isDone => _done.isCompleted;

  @visibleForTesting
  static void debugReset() {
    _started = false;
    if (!_done.isCompleted) _done.complete();
    _done = Completer<void>();
  }

  @override
  State<LaunchIntro> createState() => _LaunchIntroState();
}

class _LaunchIntroState extends State<LaunchIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: kIntroDuration);
  bool _active = false;

  static const _ms = 1100.0;
  static Interval _iv(double a, double b, [Curve curve = Curves.linear]) => Interval(a / _ms, b / _ms, curve: curve);

  final _check = _iv(180, 460, Curves.easeInOutCubic);
  final _reveal = _iv(720, 1100, Curves.easeInOutCubic);
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 440),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.07).chain(CurveTween(curve: Curves.easeOut)), weight: 110),
    TweenSequenceItem(tween: Tween(begin: 1.07, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 110),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 440),
  ]).animate(_c);

  @override
  void initState() {
    super.initState();
    if (LaunchIntro._started) return; // faqat ilova noldan ochilganda — keyin hech qachon
    final play = LaunchIntro.willPlay;
    LaunchIntro._started = true;
    if (!play) {
      _finish();
      return;
    }
    _active = true;
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _c.forward();
  }

  void _finish() {
    if (!LaunchIntro._done.isCompleted) LaunchIntro._done.complete();
    if (_active && mounted) setState(() => _active = false);
    _active = false;
  }

  /// Ekranga bosilganda — darhol oxiriga.
  void _skip() {
    if (!_active) return;
    _c.stop();
    _c.value = 1;
    _finish();
  }

  @override
  void dispose() {
    _c.dispose();
    if (!LaunchIntro._done.isCompleted) LaunchIntro._done.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Slotlar doim bir xil: [fon, kesilgan ilova, bosishni ushlovchi qatlam] — faqat ichi o'zgaradi
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            _active
                ? AnnotatedRegion<SystemUiOverlayStyle>(
                    value: launchOverlayStyle,
                    child: ColoredBox(
                      color: AppColors.splash,
                      child: CustomPaint(
                        painter: LogoPainter(check: _check.transform(t), scale: _scale.value),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
            ClipPath(
              clipper: _CircleReveal(_active ? _reveal.transform(t) : 1),
              clipBehavior: _active ? Clip.antiAlias : Clip.none,
              child: child,
            ),
            _active
                ? GestureDetector(
                    key: const ValueKey('launch-intro-skip'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _skip,
                  )
                : const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}

/// Ko'k fonda: status bar ikonkalari oq, navigatsiya paneli ko'k (aylana ochilgach ilova uslubi qaytadi).
const launchOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light, // Android
  statusBarBrightness: Brightness.dark, // iOS
  systemNavigationBarColor: AppColors.splash,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// Markazdan kengayuvchi aylana; oxirgi radius — ekran diagonalining yarmi.
class _CircleReveal extends CustomClipper<Path> {
  _CircleReveal(this.progress);
  final double progress;

  @override
  Path getClip(Size size) {
    final r = progress * math.sqrt(size.width * size.width + size.height * size.height) / 2;
    return Path()..addOval(Rect.fromCircle(center: size.center(Offset.zero), radius: r));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.progress != progress;
}

/// iOS LaunchImage uchun: P'ni (belgisiz) [kLogoBox] × [scale] pikselli shaffof PNG'ga chizadi.
Future<Uint8List> renderLaunchLogoPng(double scale) async {
  final side = kLogoBox * scale;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(scale);
  LogoPainter(check: 0).paint(canvas, const Size(kLogoBox, kLogoBox));
  final image = await recorder.endRecording().toImage(side.round(), side.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
