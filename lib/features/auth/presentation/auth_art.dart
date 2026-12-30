import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum AuthArt { welcome, login, recovery, verification, sent }

/// Scalable artwork with a common folded wing mark and brushed gold finish.
class AuthIllustration extends StatelessWidget {
  const AuthIllustration(this.art, {super.key});

  final AuthArt art;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ArtPainter(art, dark),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

const _gold = [Color(0xFFFFF0BB), Color(0xFFF2C377), Color(0xFFB16C26)];
const _ink = [Color(0xFF49453F), Color(0xFF211F1C), Color(0xFF100F0E)];

Paint _metal(Rect rect, List<Color> colors) => Paint()
  ..shader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  ).createShader(rect);

Paint _line(Color color, [double width = 1]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = color;

void _wing(Canvas canvas, Color color) {
  final paint = Paint()..color = color;
  canvas.drawPath(
    Path()
      ..moveTo(0, 12)
      ..lineTo(34, 1)
      ..lineTo(22, 32)
      ..lineTo(15, 21)
      ..lineTo(28, 7)
      ..lineTo(11, 17)
      ..close(),
    paint,
  );
  canvas.drawPath(
    Path()
      ..moveTo(11, 21)
      ..lineTo(15, 26)
      ..lineTo(10, 30)
      ..close(),
    paint,
  );
}

class WingMark extends CustomPainter {
  const WingMark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 34, size.height / 34);
    _wing(canvas, color);
  }

  @override
  bool shouldRepaint(WingMark oldDelegate) => color != oldDelegate.color;
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.art, this.dark);
  final AuthArt art;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 340, size.height / 246);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final accent = dark ? const Color(0xFFEBC17A) : const Color(0xFFB4782E);
    final glow = Rect.fromCircle(center: Offset.zero, radius: 124);
    canvas.drawCircle(
      Offset.zero,
      124,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: dark ? .28 : .22),
            accent.withValues(alpha: 0),
          ],
        ).createShader(glow),
    );
    canvas.save();
    canvas.rotate(-.33);
    final orbit = Rect.fromCenter(center: Offset.zero, width: 332, height: 132);
    canvas.drawOval(orbit, _line(accent.withValues(alpha: .35), .9));
    canvas.drawOval(
      orbit.deflate(12),
      _line(accent.withValues(alpha: .18), .8),
    );
    canvas.restore();
    _star(canvas, const Offset(-118, -68), 9, accent);
    _star(canvas, const Offset(113, -87), 6, accent);
    _star(canvas, const Offset(136, 45), 9, accent);
    _star(canvas, const Offset(-92, 79), 5, accent);
    for (final p in const [
      Offset(-145, 24),
      Offset(-97, -87),
      Offset(96, 68),
      Offset(142, -72),
    ]) {
      canvas.drawCircle(p, 2.4, Paint()..color = accent);
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 92), width: 180, height: 14),
      Paint()
        ..color = const Color(0x5031200D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    switch (art) {
      case AuthArt.welcome:
        _card(canvas);
      case AuthArt.login:
        _lock(canvas);
      case AuthArt.recovery:
        _key(canvas);
      case AuthArt.verification:
      case AuthArt.sent:
        _envelope(canvas, art == AuthArt.sent);
    }
  }

  void _star(Canvas c, Offset point, double r, Color color) {
    c.save();
    c.translate(point.dx, point.dy);
    final path = Path()..moveTo(0, -r);
    path.quadraticBezierTo(0, 0, r, 0);
    path.quadraticBezierTo(0, 0, 0, r);
    path.quadraticBezierTo(0, 0, -r, 0);
    path.quadraticBezierTo(0, 0, 0, -r);
    c.drawPath(path, Paint()..color = color);
    c.restore();
  }

  void _card(Canvas c) {
    c.save();
    c.translate(-5, -7);
    c.rotate(-.23);
    const rect = Rect.fromLTWH(-111, -68, 222, 136);
    final card = RRect.fromRectAndRadius(rect, const Radius.circular(16));
    c.drawShadow(Path()..addRRect(card), const Color(0xA040290D), 12, false);
    c.drawRRect(card.shift(const Offset(1, 4)), _metal(rect, _gold));
    c.drawRRect(card, _metal(rect, _ink));
    c.drawRRect(card, _line(const Color(0xBBDAC19B), .9));
    c.save();
    c.clipRRect(card);
    for (var i = 0; i < 33; i++) {
      final d = i * 3.0;
      c.drawPath(
        Path()
          ..moveTo(-128, 23 + d)
          ..cubicTo(-42, 106 - d, 28 + d / 2, -113 + d * 2, 144, -27 + d),
        _line(const Color(0x77E5B969), .7),
      );
    }
    c.restore();
    c.save();
    c.translate(-94, -53);
    c.scale(.8);
    _wing(c, _gold.first);
    c.restore();
    final chip = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-90, -7, 33, 24),
      const Radius.circular(5),
    );
    c.drawRRect(chip, _metal(chip.outerRect, _gold));
    final etched = _line(const Color(0xAA704719), .9);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-80, -2, 13, 14),
        const Radius.circular(3),
      ),
      etched,
    );
    for (final y in [1.0, 9.0]) {
      c.drawLine(Offset(-90, y), Offset(-80, y), etched);
      c.drawLine(Offset(-67, y), Offset(-57, y), etched);
    }
    for (var i = 0; i < 3; i++) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(-52, 5), radius: 6 + 4.0 * i),
        -.65,
        1.3,
        false,
        _line(_gold.first, 1.5),
      );
    }
    for (final x in [73.0, 88.0]) {
      c.drawCircle(
        Offset(x, -40),
        12,
        Paint()..color = _gold[1].withValues(alpha: .75),
      );
    }
    c.restore();
    _coin(c, const Offset(-110, 50), 29, -.26);
    _coin(c, const Offset(76, 51), 45, .22);
  }

  void _coin(
    Canvas c,
    Offset center,
    double radius,
    double angle, {
    bool check = false,
  }) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    c.scale(radius / 44);
    final rect = Rect.fromCircle(center: Offset.zero, radius: 44);
    c.drawShadow(Path()..addOval(rect), const Color(0xA039210E), 5, false);
    c.drawCircle(const Offset(2, 4), 44, _metal(rect, _gold.reversed.toList()));
    c.drawCircle(Offset.zero, 44, _metal(rect, _gold));
    c.drawCircle(Offset.zero, 39, _line(const Color(0xFFFDE5A3), 1.4));
    c.drawCircle(Offset.zero, 35, _metal(rect, _gold.reversed.toList()));
    c.drawCircle(Offset.zero, 35, _line(const Color(0xFFB27832), 1.2));
    final mark = _line(const Color(0xFF62380D), 5);
    c.drawPath(
      check
          ? (Path()
              ..moveTo(-16, 0)
              ..lineTo(-4, 12)
              ..lineTo(18, -12))
          : (Path()
              ..moveTo(-13, -18)
              ..lineTo(13, -18)
              ..moveTo(-13, -9)
              ..lineTo(13, -9)
              ..moveTo(-7, -18)
              ..cubicTo(11, -18, 11, 2, -10, 2)
              ..lineTo(-13, 2)
              ..lineTo(5, 20)),
      mark,
    );
    c.restore();
  }

  void _lock(Canvas c) {
    c.save();
    c.rotate(.12);
    final hoop = Path()
      ..moveTo(-41, -6)
      ..lineTo(-41, -43)
      ..arcToPoint(const Offset(41, -43), radius: const Radius.circular(41))
      ..lineTo(41, -6);
    c.drawPath(
      hoop,
      _metal(hoop.getBounds(), _gold)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17,
    );
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-70, -22, 140, 103),
      const Radius.circular(21),
    );
    c.drawRRect(body, _metal(body.outerRect, _ink));
    c.drawRRect(body, _line(_gold[1], 1.5));
    c.drawCircle(const Offset(0, 20), 13, Paint()..color = _gold[1]);
    c.drawLine(const Offset(0, 24), const Offset(0, 47), _line(_gold[1], 11));
    c.restore();
  }

  void _key(Canvas c) {
    c.save();
    c.rotate(-.68);
    final key = Path()
      ..addOval(Rect.fromCircle(center: const Offset(-55, 0), radius: 49))
      ..addOval(Rect.fromCircle(center: const Offset(-55, 0), radius: 25))
      ..fillType = PathFillType.evenOdd;
    final shaft = Path()
      ..moveTo(-10, -12)
      ..lineTo(91, -12)
      ..lineTo(101, 0)
      ..lineTo(101, 26)
      ..lineTo(82, 26)
      ..lineTo(82, 12)
      ..lineTo(66, 12)
      ..lineTo(66, 31)
      ..lineTo(47, 31)
      ..lineTo(47, 12)
      ..lineTo(-10, 12)
      ..close();
    final whole = Path.combine(PathOperation.union, key, shaft);
    c.drawPath(whole.shift(const Offset(0, 5)), Paint()..color = _gold.last);
    c.drawPath(whole, _metal(whole.getBounds(), _gold));
    c.drawLine(
      const Offset(-2, -5),
      const Offset(86, -5),
      _line(_gold.first, 2),
    );
    c.restore();
  }

  void _envelope(Canvas c, bool sent) {
    c.save();
    c.rotate(-.09);
    final back = Path()
      ..moveTo(-89, -26)
      ..lineTo(-8, -89)
      ..quadraticBezierTo(0, -95, 8, -89)
      ..lineTo(89, -26)
      ..lineTo(89, 69)
      ..lineTo(-89, 69)
      ..close();
    c.drawPath(back, _metal(back.getBounds(), _gold.reversed.toList()));
    final paper = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-67, -67, 134, 116),
      const Radius.circular(10),
    );
    c.drawRRect(
      paper,
      _metal(paper.outerRect, const [Color(0xFFFFFEF8), Color(0xFFF0E6D5)]),
    );
    c.save();
    c.translate(-16, -53);
    _wing(c, const Color(0xFF8A500D));
    c.restore();
    for (final y in [-9.0, 2.0]) {
      c.drawLine(
        Offset(-36, y),
        Offset(36, y),
        _line(const Color(0xFFD9C49E), 4),
      );
    }
    final front = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-89, -27, 178, 104),
      const Radius.circular(12),
    );
    c.clipRRect(front);
    c.drawPath(
      Path()
        ..moveTo(-89, -27)
        ..lineTo(0, 29)
        ..lineTo(89, -27)
        ..lineTo(89, 77)
        ..lineTo(-89, 77)
        ..close(),
      _metal(front.outerRect, _ink),
    );
    final flap = Path()
      ..moveTo(-97, 80)
      ..lineTo(-7, 18)
      ..quadraticBezierTo(0, 13, 7, 18)
      ..lineTo(97, 80)
      ..close();
    c.drawPath(flap, _metal(flap.getBounds(), _ink));
    c.drawPath(flap, _line(_gold[1], 1.4));
    c.restore();
    if (sent) _coin(c, const Offset(73, 48), 36, 0, check: true);
  }

  @override
  bool shouldRepaint(_ArtPainter oldDelegate) =>
      art != oldDelegate.art || dark != oldDelegate.dark;
}
