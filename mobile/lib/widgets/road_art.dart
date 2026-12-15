import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

// =====================================================================
//  design/prava-redesign.html dagi SVG'lar — koordinatalar aynan ko'chirilgan.
//  Har painter o'z viewBox'ida chizadi va berilgan o'lchamga masshtablanadi.
// =====================================================================

/// Hero kartasining o'ng yuqori burchagidagi yo'l (viewBox 150×210).
/// Balandlik cheklangan bo'lsa (Positioned top+bottom) — vertikal bo'yicha shu balandlikka cho'ziladi.
class HeroRoad extends StatelessWidget {
  const HeroRoad({super.key, this.width = 150});
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, c) => CustomPaint(
        size: Size(width, c.hasBoundedHeight ? c.maxHeight : width * 210 / 150),
        painter: _HeroRoadPainter(AppColors.primaryPressed),
      ),
    ),
  );
}

class _HeroRoadPainter extends CustomPainter {
  _HeroRoadPainter(this.road);
  final Color road;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150, size.height / 210);
    // <path d="M92 0H106L150 120V210H10Z" fill="#00468C"/>
    final asphalt = Path()
      ..moveTo(92, 0)
      ..lineTo(106, 0)
      ..lineTo(150, 120)
      ..lineTo(150, 210)
      ..lineTo(10, 210)
      ..close();
    canvas.drawPath(asphalt, Paint()..color = road);
    // <path d="M98 14L97 34M96 50L93 78M91 98L86 136M83 160L77 210" stroke="#fff" stroke-width="5"/>
    final marks = Paint()
      ..color = AppColors.signWhite
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    const dashes = [
      [98.0, 14.0, 97.0, 34.0],
      [96.0, 50.0, 93.0, 78.0],
      [91.0, 98.0, 86.0, 136.0],
      [83.0, 160.0, 77.0, 210.0],
    ];
    for (final d in dashes) {
      canvas.drawLine(Offset(d[0], d[1]), Offset(d[2], d[3]), marks);
    }
  }

  @override
  bool shouldRepaint(_HeroRoadPainter old) => old.road != road;
}

/// Yo'l belgilari turkumlari (namunadagi "Belgilarni mashq qiling" bloki uchun).
enum SignKind { warning, prohibitory, mandatory, priority }

/// Yo'l belgisi ikonkasi (viewBox 46×44). Ranglari haqiqiy belgi ranglari — mavzuga bog'liq emas.
class RoadSign extends StatelessWidget {
  const RoadSign(this.kind, {super.key, this.width = 46});
  final SignKind kind;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(width, width * 44 / 46), painter: _SignPainter(kind)),
  );
}

class _SignPainter extends CustomPainter {
  _SignPainter(this.kind);
  final SignKind kind;

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;

  /// `<rect ... transform="rotate(45 22 22)">`
  void _rotatedRect(Canvas canvas, Rect r, double rx, Paint paint) {
    canvas.save();
    canvas.translate(22, 22);
    canvas.rotate(math.pi / 4);
    canvas.translate(-22, -22);
    canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(rx)), paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 46, size.height / 44);
    switch (kind) {
      case SignKind.warning:
        // <path d="M23 4L42 39H4Z" fill="#fff" stroke="#D3222A" stroke-width="5" stroke-linejoin="round"/>
        final tri = Path()
          ..moveTo(23, 4)
          ..lineTo(42, 39)
          ..lineTo(4, 39)
          ..close();
        canvas.drawPath(tri, _fill(AppColors.signWhite));
        canvas.drawPath(tri, _stroke(AppColors.signRed, 5)..strokeJoin = StrokeJoin.round);
        // <path d="M23 16V27M23 31V34" stroke="#0E1B2C" stroke-width="4"/>
        final ink = _stroke(AppColors.signInk, 4);
        canvas.drawLine(const Offset(23, 16), const Offset(23, 27), ink);
        canvas.drawLine(const Offset(23, 31), const Offset(23, 34), ink);
      case SignKind.prohibitory:
        // <circle cx="22" cy="22" r="20" fill="#D3222A"/><rect x="9" y="18" width="26" height="8" fill="#fff"/>
        canvas.drawCircle(const Offset(22, 22), 20, _fill(AppColors.signRed));
        canvas.drawRect(const Rect.fromLTWH(9, 18, 26, 8), _fill(AppColors.signWhite));
      case SignKind.mandatory:
        // <circle cx="22" cy="22" r="20" fill="#0054A6"/>
        // <path d="M22 34V13M14 20L22 11L30 20" stroke="#fff" stroke-width="5" fill="none"/>
        canvas.drawCircle(const Offset(22, 22), 20, _fill(AppColors.signBlue));
        final arrow = Path()
          ..moveTo(22, 34)
          ..lineTo(22, 13)
          ..moveTo(14, 20)
          ..lineTo(22, 11)
          ..lineTo(30, 20);
        canvas.drawPath(arrow, _stroke(AppColors.signWhite, 5));
      case SignKind.priority:
        // <rect x="8" y="8" width="28" height="28" rx="3" transform="rotate(45 22 22)" fill="#fff" stroke="#0E1B2C" stroke-width="1.5"/>
        // <rect x="13" y="13" width="18" height="18" transform="rotate(45 22 22)" fill="#F8B800"/>
        const outer = Rect.fromLTWH(8, 8, 28, 28);
        _rotatedRect(canvas, outer, 3, _fill(AppColors.signWhite));
        _rotatedRect(canvas, outer, 3, _stroke(AppColors.signInk, 1.5));
        _rotatedRect(canvas, const Rect.fromLTWH(13, 13, 18, 18), 0, _fill(AppColors.signYellow));
    }
  }

  @override
  bool shouldRepaint(_SignPainter old) => old.kind != kind;
}
