import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../registry/tool.dart';

/// Draws a tool acting out what it does. At [t] = 0 and 1 the picture is at rest, so playing it
/// once and looping it both end cleanly.
class GlyphPainter extends CustomPainter {
  GlyphPainter(this.kind, this.accent, {this.animation, this.t = 0}) : super(repaint: animation);

  final GlyphKind kind;
  final Color accent;
  final Animation<double>? animation;
  final double t;

  static final _fill = Paint()..isAntiAlias = true;
  static final _line = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Hue.ink;

  Paint _f(Color c) => _fill..color = c;
  Paint _s(double w) => _line..strokeWidth = w;

  @override
  void paint(Canvas canvas, Size size) {
    final v = animation?.value ?? t;
    // 0 -> 1 -> 0 with soft ends.
    final p = 0.5 - 0.5 * math.cos(v * 2 * math.pi);
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    switch (kind) {
      case GlyphKind.merge:
        _merge(canvas, p);
      case GlyphKind.split:
        _split(canvas, p);
      case GlyphKind.imageToPdf:
        _imageToPdf(canvas, p);
      case GlyphKind.compressPdf:
        _compressPdf(canvas, p);
      case GlyphKind.pdfToImage:
        _pdfToImage(canvas, p);
      case GlyphKind.organize:
        _organize(canvas, p);
      case GlyphKind.scan:
        _scan(canvas, v, p);
      case GlyphKind.removeBg:
        _removeBg(canvas, p);
      case GlyphKind.compressImage:
        _compressImage(canvas, p);
      case GlyphKind.resize:
        _resize(canvas, p);
      case GlyphKind.convert:
        _convert(canvas, v);
    }
    canvas.restore();
  }

  void _sheet(Canvas c, Rect r, {Color color = Colors.white, int lines = 3, double fold = 12}) {
    final path = Path()
      ..moveTo(r.left + 5, r.top)
      ..lineTo(r.right - fold, r.top)
      ..lineTo(r.right, r.top + fold)
      ..lineTo(r.right, r.bottom - 5)
      ..quadraticBezierTo(r.right, r.bottom, r.right - 5, r.bottom)
      ..lineTo(r.left + 5, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - 5)
      ..lineTo(r.left, r.top + 5)
      ..quadraticBezierTo(r.left, r.top, r.left + 5, r.top)
      ..close();
    c.drawPath(path, _f(color));
    c.drawPath(path, _s(4));
    c.drawPath(
      Path()
        ..moveTo(r.right - fold, r.top)
        ..lineTo(r.right - fold, r.top + fold)
        ..lineTo(r.right, r.top + fold),
      _s(4),
    );
    for (var i = 0; i < lines; i++) {
      final y = r.top + fold + 10 + i * 10;
      if (y > r.bottom - 8) break;
      c.drawLine(Offset(r.left + 9, y), Offset(i == lines - 1 ? r.center.dx + 2 : r.right - 9, y), _s(3.6));
    }
  }

  void _photo(Canvas c, Rect r, {Color sky = Colors.white}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(7));
    c.save();
    c.clipRRect(rr);
    c.drawRect(r, _f(sky));
    c.drawCircle(Offset(r.left + r.width * 0.3, r.top + r.height * 0.32), r.shortestSide * 0.13, _f(accent));
    c.drawPath(
      Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left, r.bottom - r.height * 0.2)
        ..lineTo(r.left + r.width * 0.32, r.bottom - r.height * 0.45)
        ..lineTo(r.left + r.width * 0.5, r.bottom - r.height * 0.26)
        ..lineTo(r.left + r.width * 0.72, r.bottom - r.height * 0.58)
        ..lineTo(r.right, r.bottom - r.height * 0.28)
        ..lineTo(r.right, r.bottom)
        ..close(),
      _f(Hue.ink),
    );
    c.restore();
    c.drawRRect(rr, _s(4));
  }

  void _merge(Canvas c, double p) {
    c.save();
    c.translate(33 + 12 * p, 48);
    c.rotate(-0.16 * (1 - p));
    _sheet(c, const Rect.fromLTWH(-21, -28, 42, 56), color: accent);
    c.restore();
    c.save();
    c.translate(66 - 11 * p, 54);
    c.rotate(0.12 * (1 - p));
    _sheet(c, const Rect.fromLTWH(-21, -28, 42, 56));
    c.restore();
  }

  void _split(Canvas c, double p) {
    final gap = 5 + 8 * p;
    for (final top in [true, false]) {
      c.save();
      c.translate(0, top ? -gap : gap);
      c.rotate(0);
      c.clipRect(top ? const Rect.fromLTRB(0, 0, 100, 50) : const Rect.fromLTRB(0, 50, 100, 100));
      _sheet(c, const Rect.fromLTWH(26, 18, 48, 64), color: top ? Colors.white : accent, lines: 5);
      c.restore();
    }
    for (var x = 12.0; x < 90; x += 13) {
      c.drawLine(Offset(x, 50), Offset(x + 6, 50), _s(4));
    }
  }

  void _imageToPdf(Canvas c, double p) {
    _sheet(c, const Rect.fromLTWH(40, 18, 46, 64), lines: 0);
    c.save();
    c.translate(33 + 30 * p, 58 - 3 * p);
    c.rotate(-0.2 * (1 - p));
    c.scale(1 - 0.22 * p);
    _photo(c, const Rect.fromLTWH(-22, -18, 44, 36));
    c.restore();
  }

  void _compressPdf(Canvas c, double p) {
    final s = 1 - 0.34 * p;
    c.save();
    c.translate(50, 50);
    c.scale(1 + 0.08 * p, s);
    _sheet(c, const Rect.fromLTWH(-23, -27, 46, 54));
    c.restore();
    // Two clamp jaws push the sheet together.
    for (final sign in [-1.0, 1.0]) {
      final y = 50 + sign * (33 * s + 3);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(50, y), width: 62, height: 9), const Radius.circular(4.5)),
        _f(Hue.ink),
      );
      c.drawLine(Offset(50, y), Offset(50, y + sign * 11), _s(7));
    }
  }

  void _pdfToImage(Canvas c, double p) {
    _sheet(c, const Rect.fromLTWH(16, 16, 46, 64), lines: 4);
    c.save();
    c.translate(62 + 6 * p, 66 - 12 * p);
    c.rotate(0.14 * p);
    c.scale(1 + 0.1 * p);
    _photo(c, const Rect.fromLTWH(-20, -17, 42, 36));
    c.restore();
  }

  void _organize(Canvas c, double p) {
    const w = 28.0, h = 34.0;
    void mini(Offset at, Color color, double turn) {
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(turn);
      _sheet(
        c,
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        color: color,
        lines: 1,
        fold: 9,
      );
      c.restore();
    }

    mini(const Offset(30, 28), Colors.white, 0);
    mini(const Offset(70, 72), Colors.white, 0);
    final arc = math.sin(p * math.pi) * 8;
    mini(Offset(30 + 40 * p, 72 - 44 * p - arc), accent, p * math.pi / 2 * (1 - p) * 2);
    mini(Offset(70 - 40 * p, 28 + 44 * p + arc), Colors.white, 0);
  }

  void _scan(Canvas c, double v, double p) {
    _sheet(c, const Rect.fromLTWH(30, 20, 40, 58), lines: 3);
    for (final (x, y) in [(1, 1), (-1, 1), (1, -1), (-1, -1)]) {
      final o = Offset(50 - x * (38 - 3 * p), 49 - y * (42 - 3 * p));
      c.drawPath(
        Path()
          ..moveTo(o.dx + x * 14, o.dy)
          ..lineTo(o.dx, o.dy)
          ..lineTo(o.dx, o.dy + y * 14),
        _s(6),
      );
    }
    final y = 34 + 34 * p;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(18, y - 4, 64, 8), const Radius.circular(4)), _f(accent));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(18, y - 4, 64, 8), const Radius.circular(4)), _s(3));
  }

  void _removeBg(Canvas c, double p) {
    const r = Rect.fromLTWH(14, 14, 72, 72);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
    c.save();
    c.clipRRect(rr);
    c.drawRect(r, _f(Colors.white));
    for (var i = 0; i < 6; i++) {
      for (var j = 0; j < 6; j++) {
        if ((i + j).isOdd) c.drawRect(Rect.fromLTWH(14 + i * 12, 14 + j * 12, 12, 12), _f(const Color(0xFFC9D0EA)));
      }
    }
    // The backdrop slides away and comes back.
    final edge = 50 - 40 * p;
    c.drawPath(
      Path()
        ..moveTo(14, 14)
        ..lineTo(edge + 8, 14)
        ..lineTo(edge - 8, 86)
        ..lineTo(14, 86)
        ..close(),
      _f(accent),
    );
    c.drawCircle(const Offset(50, 43), 14, _f(Hue.ink));
    c.drawPath(
      Path()
        ..moveTo(24, 88)
        ..cubicTo(24, 66, 36, 61, 50, 61)
        ..cubicTo(64, 61, 76, 66, 76, 88)
        ..close(),
      _f(Hue.ink),
    );
    c.restore();
    c.drawRRect(rr, _s(4));
  }

  void _compressImage(Canvas c, double p) {
    final s = 1 - 0.28 * p;
    c.save();
    c.translate(50, 50);
    c.scale(s);
    _photo(c, const Rect.fromLTWH(-27, -22, 54, 44));
    c.restore();
    for (final (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      final tip = Offset(50 + x * (32 * s + 2), 50 + y * (27 * s + 2));
      final tail = tip + Offset(x * 12, y * 12);
      c.drawLine(tail, tip, _s(5));
      c.drawPath(
        Path()
          ..moveTo(tip.dx + x * 8, tip.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(tip.dx, tip.dy + y * 8),
        _s(5),
      );
    }
  }

  void _resize(Canvas c, double p) {
    _photo(c, const Rect.fromLTWH(16, 20, 68, 60));
    final r = Rect.fromLTRB(28 + 8 * p, 28 - 14 * p, 72 - 8 * p, 72 + 14 * p);
    c.drawRect(r, _s(3)..color = Colors.white);
    _line.color = Hue.ink;
    for (final o in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final dot = Rect.fromCenter(center: o, width: 13, height: 13);
      c.drawRRect(RRect.fromRectAndRadius(dot, const Radius.circular(4)), _f(accent));
      c.drawRRect(RRect.fromRectAndRadius(dot, const Radius.circular(4)), _s(3.5));
    }
  }

  void _convert(Canvas c, double v) {
    // One half turn per play: the arrows look the same at both ends.
    final turn = Curves.easeInOutCubic.transform(v) * math.pi;
    c.save();
    c.translate(50, 50);
    c.rotate(turn);
    for (final start in [0.0, math.pi]) {
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 40), start + 0.35, 2.1, false, _s(6.5));
      final a = start + 2.45;
      final tip = Offset(math.cos(a), math.sin(a)) * 40;
      final dir = Offset(-math.sin(a), math.cos(a));
      final out = Offset(math.cos(a), math.sin(a));
      final end = tip + dir * 5;
      c.drawPath(
        Path()
          ..moveTo(end.dx - dir.dx * 11 + out.dx * 10, end.dy - dir.dy * 11 + out.dy * 10)
          ..lineTo(end.dx, end.dy)
          ..lineTo(end.dx - dir.dx * 11 - out.dx * 10, end.dy - dir.dy * 11 - out.dy * 10),
        _s(6.5),
      );
    }
    c.restore();
    _photo(c, const Rect.fromLTWH(28, 31, 44, 38));
  }

  @override
  bool shouldRepaint(GlyphPainter old) => old.kind != kind || old.accent != accent || old.t != t || old.animation != animation;
}

/// The second colour inside a glyph, always different from the tile behind it.
Color glyphAccent(Color tile) => switch (tile) {
  Hue.tomato => Hue.sun,
  Hue.sky => Hue.sun,
  Hue.leaf => Hue.sun,
  Hue.pink => Hue.sun,
  Hue.aqua => Hue.tomato,
  _ => Hue.tomato,
};

/// A glyph that plays once when it appears, and can loop while work is going on.
class ToolGlyph extends StatefulWidget {
  const ToolGlyph(this.tool, {super.key, required this.size, this.loop = false, this.playOnShow = false});

  final Tool tool;
  final double size;
  final bool loop;
  final bool playOnShow;

  @override
  State<ToolGlyph> createState() => _ToolGlyphState();
}

class _ToolGlyphState extends State<ToolGlyph> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || MediaQuery.disableAnimationsOf(context)) return;
    _started = true;
    if (widget.loop) {
      _c.repeat();
    } else if (widget.playOnShow) {
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        if (mounted) _c.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: GlyphPainter(widget.tool.glyph, glyphAccent(widget.tool.color), animation: _c),
    ),
  );
}
