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
  Paint _s(double w) => _line
    ..strokeWidth = w
    ..color = Hue.ink;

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
      case GlyphKind.sign:
        _sign(canvas, v);
      case GlyphKind.passport:
        _passport(canvas, p);
      case GlyphKind.protect:
        _protect(canvas, p);
      case GlyphKind.compressVideo:
        _compressVideo(canvas, p);
      case GlyphKind.videoToAudio:
        _videoToAudio(canvas, v, p);
      case GlyphKind.qr:
        _qr(canvas, p);
      case GlyphKind.apply:
        _apply(canvas, p);
      case GlyphKind.letter:
        _letter(canvas, v);
      case GlyphKind.card:
        _card(canvas, p);
      case GlyphKind.stamp:
        _stamp(canvas, p);
      case GlyphKind.lock:
        _lock(canvas, p);
      case GlyphKind.edit:
        _edit(canvas, v);
      case GlyphKind.cover:
        _cover(canvas, v);
      case GlyphKind.excel:
        _excel(canvas, v);
      case GlyphKind.link:
        _link(canvas, v);
      case GlyphKind.word:
        _word(canvas, v);
      case GlyphKind.ocr:
        _ocr(canvas, v);
      case GlyphKind.collage:
        _collage(canvas, p);
      case GlyphKind.trim:
        _trim(canvas, p);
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

  void _sign(Canvas c, double v) {
    _sheet(c, const Rect.fromLTWH(22, 12, 54, 76), lines: 2);
    final ink = Path()
      ..moveTo(31, 70)
      ..cubicTo(38, 44, 47, 52, 41, 66)
      ..cubicTo(37, 77, 52, 70, 54, 60)
      ..cubicTo(56, 72, 62, 74, 70, 62);
    // Full at rest; redraws itself once while playing.
    final t = v == 0 || v == 1 ? 1.0 : Curves.easeInOut.transform(((v - 0.08) / 0.7).clamp(0, 1));
    final m = ink.computeMetrics().first;
    c.drawPath(m.extractPath(0, m.length * t), _s(8)..color = accent);
    c.drawPath(m.extractPath(0, m.length * t), _s(4)..color = Hue.ink);
    final tip = m.getTangentForOffset(m.length * t)!.position;
    c.save();
    c.translate(tip.dx, tip.dy);
    c.rotate(0.62);
    final pen = Path()
      ..moveTo(0, 0)
      ..lineTo(-6, -11)
      ..lineTo(-6, -36)
      ..lineTo(6, -36)
      ..lineTo(6, -11)
      ..close();
    c.drawPath(pen, _f(accent));
    c.drawPath(pen, _s(4));
    c.restore();
  }

  void _passport(Canvas c, double p) {
    const r = Rect.fromLTWH(24, 10, 52, 72);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(6));
    c.save();
    c.clipRRect(rr);
    c.drawRect(r, _f(const Color(0xFFDB1514)));
    // The blue backdrop slides over the red one.
    c.drawRect(Rect.fromLTWH(24, 10, 52 * p, 72), _f(const Color(0xFF0B5ED7)));
    c.drawCircle(const Offset(50, 38), 13, _f(Colors.white));
    c.drawPath(
      Path()
        ..moveTo(28, 84)
        ..cubicTo(28, 62, 38, 56, 50, 56)
        ..cubicTo(62, 56, 72, 62, 72, 84)
        ..close(),
      _f(Colors.white),
    );
    c.restore();
    c.drawRRect(rr, _s(4.5));
    // Ruler ticks: the size is exact.
    for (var i = 0; i < 5; i++) {
      c.drawLine(Offset(26 + i * 12, 90), Offset(26 + i * 12, i.isEven ? 97 : 94), _s(3.6));
    }
  }

  void _protect(Canvas c, double p) {
    const r = Rect.fromLTWH(8, 22, 84, 56);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(9));
    c.drawRRect(rr, _f(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(62, 32, 22, 27), const Radius.circular(4)), _f(accent));
    c.drawCircle(const Offset(73, 42), 5, _f(Hue.ink));
    c.drawArc(const Rect.fromLTWH(65, 50, 16, 18), 3.14, 3.14, true, _f(Hue.ink));
    c.drawLine(const Offset(18, 36), const Offset(46, 36), _s(4));
    c.drawLine(const Offset(18, 66), const Offset(40, 66), _s(4));
    // The bar sweeps over the number it hides.
    c.drawLine(const Offset(18, 51), const Offset(52, 51), _s(4)..color = const Color(0xFFB9C0DC));
    final w = 38 * (p == 0 ? 1.0 : (1 - p).clamp(0.12, 1.0));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16, 45, w, 12), const Radius.circular(3)), _f(Hue.ink));
    c.drawRRect(rr, _s(4.5));
  }

  void _film(Canvas c, Rect r) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(9));
    c.drawRRect(rr, _f(Colors.white));
    for (final y in [r.top, r.bottom - 11]) {
      c.drawRect(Rect.fromLTWH(r.left + 2, y, r.width - 4, 11), _f(Hue.ink));
      for (var i = 0; i < 4; i++) {
        c.drawRect(Rect.fromLTWH(r.left + 7 + i * (r.width - 8) / 4, y + 3.5, 6, 4), _f(Colors.white));
      }
    }
    final o = r.center;
    c.drawPath(
      Path()
        ..moveTo(o.dx - 6, o.dy - 9)
        ..lineTo(o.dx + 10, o.dy)
        ..lineTo(o.dx - 6, o.dy + 9)
        ..close(),
      _f(accent),
    );
    c.drawRRect(rr, _s(4.5));
  }

  void _compressVideo(Canvas c, double p) {
    final s = 1 - 0.26 * p;
    c.save();
    c.translate(50, 50);
    c.scale(s, 1 + 0.06 * p);
    _film(c, const Rect.fromLTWH(-29, -26, 58, 52));
    c.restore();
    for (final sign in [-1.0, 1.0]) {
      final x = 50 + sign * (36 * s + 3);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 50), width: 8, height: 54), const Radius.circular(4)),
        _f(Hue.ink),
      );
      c.drawLine(Offset(x, 50), Offset(x + sign * 7, 50), _s(7));
    }
  }

  void _videoToAudio(Canvas c, double v, double p) {
    c.save();
    c.translate(-2.0 * p, 0);
    _film(c, const Rect.fromLTWH(8, 14, 52, 48));
    c.restore();
    for (var i = 0; i < 5; i++) {
      final wave = 0.5 + 0.5 * math.sin(v * 4 * math.pi + i * 1.3);
      final h = const [16.0, 30.0, 22.0, 36.0, 18.0][i] * (1 - 0.45 * p * wave);
      final bar = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(42 + i * 11.5, 70), width: 8, height: h + 5),
        const Radius.circular(4),
      );
      c.drawRRect(bar, _f(i.isOdd ? accent : Colors.white));
      c.drawRRect(bar, _s(3.6));
    }
  }

  void _qr(Canvas c, double p) {
    const r = Rect.fromLTWH(14, 14, 72, 72);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(11));
    c.drawRRect(rr, _f(Colors.white));
    for (final o in const [Offset(22, 22), Offset(57, 22), Offset(22, 57)]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + 2, o.dy + 2, 17, 17), const Radius.circular(4)), _s(4.5));
      c.drawRect(Rect.fromLTWH(o.dx + 7, o.dy + 7, 7, 7), _f(Hue.ink));
    }
    const dots = [(0, 0), (1, 1), (2, 0), (3, 2), (0, 3), (2, 3), (3, 3), (1, 2)];
    for (final (i, (x, y)) in dots.indexed) {
      c.drawRect(Rect.fromLTWH(56 + x * 6, 56 + y * 6, 6, 6), _f(i % 3 == 0 ? accent : Hue.ink));
    }
    c.drawRRect(rr, _s(4.5));
    if (p > 0) c.drawLine(Offset(8, 18 + 64 * p), Offset(92, 18 + 64 * p), _s(6)..color = accent);
  }

  void _apply(Canvas c, double p) {
    // Papers drop into the folder.
    for (final (i, x) in [26.0, 42.0, 58.0].indexed) {
      c.save();
      c.translate(x, 20 + 12 * p * (1 - i * 0.2) + i * 3);
      c.rotate((i - 1) * 0.07);
      _sheet(c, const Rect.fromLTWH(0, 0, 30, 44), color: i == 1 ? accent : Colors.white, lines: 1, fold: 8);
      c.restore();
    }
    final folder = Path()
      ..moveTo(12, 46)
      ..lineTo(38, 46)
      ..lineTo(45, 54)
      ..lineTo(88, 54)
      ..lineTo(88, 83)
      ..quadraticBezierTo(88, 89, 82, 89)
      ..lineTo(18, 89)
      ..quadraticBezierTo(12, 89, 12, 83)
      ..close();
    c.drawPath(folder, _f(Colors.white));
    c.drawPath(folder, _s(4.5));
    c.drawLine(const Offset(24, 74), const Offset(52, 74), _s(5));
  }

  void _letter(Canvas c, double v) {
    _sheet(c, const Rect.fromLTWH(20, 10, 60, 80), lines: 0, fold: 15);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(29, 20, 16, 19), const Radius.circular(4)), _f(accent));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(29, 20, 16, 19), const Radius.circular(4)), _s(3.5));
    // Lines type themselves in.
    final t = v == 0 || v == 1 ? 1.0 : (v / 0.8).clamp(0.0, 1.0);
    for (final (i, w) in [40.0, 40.0, 40.0, 24.0].indexed) {
      final part = (t * 4 - i).clamp(0.0, 1.0);
      if (part > 0) c.drawLine(Offset(30, 50 + i * 10), Offset(30 + w * part, 50 + i * 10), _s(4.2));
    }
  }

  void _card(Canvas c, double p) {
    _sheet(c, const Rect.fromLTWH(18, 8, 64, 84), lines: 0, fold: 14);
    for (final (i, y) in [28.0, 58.0].indexed) {
      c.save();
      // Crooked photos straighten into the sheet.
      c.translate(50, y + 12);
      c.rotate((i == 0 ? -0.2 : 0.2) * p);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 42, height: 24), const Radius.circular(4));
      c.drawRRect(r, _f(i == 0 ? accent : Colors.white));
      c.drawRRect(r, _s(3.6));
      if (i == 0) {
        c.drawCircle(const Offset(-11, 0), 4.5, _f(Hue.ink));
        c.drawLine(const Offset(0, -3), const Offset(13, -3), _s(3));
        c.drawLine(const Offset(0, 4), const Offset(9, 4), _s(3));
      } else {
        c.drawRect(const Rect.fromLTWH(-19, -6, 38, 5), _f(Hue.ink));
      }
      c.restore();
    }
  }

  void _stamp(Canvas c, double p) {
    _sheet(c, const Rect.fromLTWH(20, 26, 60, 66), lines: 2, fold: 13);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 70, 40, 14), const Radius.circular(4)), _s(4)..color = accent);
    // The stamp lifts, then lands again.
    final y = -26 * p;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(28, 54 + y, 44, 13), const Radius.circular(4)), _f(accent));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(28, 54 + y, 44, 13), const Radius.circular(4)), _s(4));
    c.drawRect(Rect.fromLTWH(45, 36 + y, 10, 18), _f(Hue.ink));
    c.drawCircle(Offset(50, 32 + y), 10, _f(Hue.ink));
  }

  void _lock(Canvas c, double p) {
    _sheet(c, const Rect.fromLTWH(14, 10, 52, 70), lines: 3);
    c.save();
    // The shackle opens and snaps shut.
    c.translate(64, 56 - 9 * p);
    c.drawArc(const Rect.fromLTWH(-12, -14, 24, 26), math.pi, math.pi, false, _s(6));
    c.drawLine(const Offset(-12, -1), const Offset(-12, 12), _s(6));
    c.drawLine(const Offset(12, -1), Offset(12, 12 - 9 * p), _s(6));
    c.restore();
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(44, 58, 40, 32), const Radius.circular(8));
    c.drawRRect(body, _f(accent));
    c.drawRRect(body, _s(4.5));
    c.drawCircle(const Offset(64, 71), 4.5, _f(Hue.ink));
    c.drawLine(const Offset(64, 72), const Offset(64, 80), _s(4));
  }

  /// A form: a line gets written in, then a box gets its tick.
  void _edit(Canvas c, double v) {
    _sheet(c, const Rect.fromLTWH(18, 12, 60, 76), lines: 0);
    final t = v == 0 || v == 1 ? 1.0 : (v / 0.8).clamp(0.0, 1.0);
    c.drawLine(const Offset(28, 34), const Offset(68, 34), _s(3)..color = const Color(0xFFC3C9E2));
    c.drawLine(const Offset(28, 34), Offset(28 + 36 * (t * 2).clamp(0.0, 1.0), 31), _s(4.5)..color = accent);
    for (final y in [52.0, 68.0]) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(28, y, 11, 11), const Radius.circular(3)), _s(3.5));
      c.drawLine(Offset(46, y + 5.5), const Offset(68, 0).translate(0, y + 5.5), _s(3)..color = const Color(0xFFC3C9E2));
    }
    final k = ((t - 0.5) * 2).clamp(0.0, 1.0);
    if (k > 0) {
      final a = const Offset(29, 57), b = const Offset(33, 62), d = const Offset(41, 49);
      c.drawLine(a, Offset.lerp(a, b, (k * 2).clamp(0.0, 1.0))!, _s(4.5));
      if (k > 0.5) c.drawLine(b, Offset.lerp(b, d, k * 2 - 1)!, _s(4.5));
    }
  }

  /// A cover page: the title centred, the campus emblem popping into place under it.
  void _cover(Canvas c, double v) {
    _sheet(c, const Rect.fromLTWH(20, 10, 60, 80), lines: 0);
    c.drawLine(const Offset(34, 24), const Offset(66, 24), _s(4.5));
    c.drawLine(const Offset(39, 33), const Offset(61, 33), _s(3)..color = const Color(0xFFC3C9E2));
    final t = v == 0 || v == 1 ? 1.0 : Curves.easeOutBack.transform((v / 0.7).clamp(0.0, 1.0));
    if (t > 0) {
      c.drawCircle(const Offset(50, 52), 10 * t, _f(accent));
      c.drawCircle(const Offset(50, 52), 10 * t, _s(3.5));
    }
    for (final (i, w) in [28.0, 20.0].indexed) {
      c.drawLine(Offset(50 - w / 2, 72 + i * 8.0), Offset(50 + w / 2, 72 + i * 8.0), _s(3.5));
    }
  }

  /// A sheet slides out from behind a page and its cells fill in, one after another.
  void _excel(Canvas c, double v) {
    final t = v == 0 || v == 1 ? 1.0 : Curves.easeOutBack.transform((v / 0.5).clamp(0.0, 1.0));
    final back = RRect.fromRectAndRadius(const Rect.fromLTWH(12, 10, 46, 60), const Radius.circular(9));
    c.drawRRect(back, _f(Colors.white));
    c.drawRRect(back, _s(4.5));
    c.save();
    c.translate(-16 * (1 - t), -10 * (1 - t));
    final sheet = RRect.fromRectAndRadius(const Rect.fromLTWH(34, 26, 54, 64), const Radius.circular(9));
    c.drawRRect(sheet, _f(Colors.white));
    final w = v == 0 || v == 1 ? 1.0 : ((v - 0.3) / 0.5).clamp(0.0, 1.0);
    for (var i = 0; i < 6; i++) {
      if (w * 6 <= i) continue;
      c.drawRect(Rect.fromLTWH(i.isEven ? 37 : 61, 40 + (i ~/ 2) * 16, 24, 16), _f(i < 2 ? accent : const Color(0xFFE3F7EA)));
    }
    c.drawLine(const Offset(61, 28), const Offset(61, 88), _s(3.5));
    for (final y in [40.0, 56.0, 72.0]) {
      c.drawLine(Offset(36, y), Offset(86, y), _s(3.5));
    }
    c.drawRRect(sheet, _s(4.5));
    c.restore();
  }

  /// A long chain of links pulls together into a short one.
  void _link(Canvas c, double v) {
    final t = v == 0 || v == 1 ? 1.0 : Curves.easeInOutBack.transform((v / 0.7).clamp(0.0, 1.0));
    final gap = 10 * (1 - t);
    void ring(Offset center, double angle, Color color) {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(angle);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 44, height: 24), const Radius.circular(12));
      c.drawRRect(r, _s(7)..color = Hue.ink);
      c.drawRRect(r, _s(3.2)..color = color);
      c.restore();
    }

    ring(Offset(36 - gap, 58 + gap), -0.75, Colors.white);
    ring(Offset(64 + gap, 42 - gap), -0.75, accent);
    if (t > 0.6) {
      final o = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
      c.drawLine(Offset(43, 57), Offset(43 + 14 * o, 57 - 14 * o), _s(6)..color = Hue.ink);
    }
  }

  /// A page slides out from behind another and its lines fill in, ready to be typed in.
  void _word(Canvas c, double v) {
    final t = v == 0 || v == 1 ? 1.0 : Curves.easeOutBack.transform((v / 0.5).clamp(0.0, 1.0));
    final back = RRect.fromRectAndRadius(const Rect.fromLTWH(12, 10, 46, 60), const Radius.circular(9));
    c.drawRRect(back, _f(accent));
    c.drawRRect(back, _s(4.5));
    c.save();
    c.translate(-16 * (1 - t), -10 * (1 - t));
    final page = RRect.fromRectAndRadius(const Rect.fromLTWH(34, 26, 54, 64), const Radius.circular(9));
    c.drawRRect(page, _f(Colors.white));
    c.drawRRect(page, _s(4.5));
    c.drawPath(
      Path()
        ..moveTo(44, 40)
        ..lineTo(50, 58)
        ..lineTo(57, 44)
        ..lineTo(64, 58)
        ..lineTo(70, 40),
      _s(4.5),
    );
    c.restore();
    final w = v == 0 || v == 1 ? 1.0 : ((v - 0.4) / 0.4).clamp(0.0, 1.0);
    for (var i = 0; i < 2; i++) {
      final part = (w * 2 - i).clamp(0.0, 1.0);
      if (part > 0) c.drawLine(Offset(45, 69 + i * 10), Offset(45 + (i == 0 ? 32 : 20) * part, 69 + i * 10), _s(4));
    }
  }

  void _ocr(Canvas c, double v) {
    _photo(c, const Rect.fromLTWH(10, 12, 50, 42));
    final card = RRect.fromRectAndRadius(const Rect.fromLTWH(36, 44, 54, 44), const Radius.circular(9));
    c.drawRRect(card, _f(Colors.white));
    c.drawRRect(card, _s(4.5));
    c.drawPath(
      Path()
        ..moveTo(46, 72)
        ..lineTo(53, 54)
        ..lineTo(60, 72)
        ..moveTo(49, 66)
        ..lineTo(57, 66),
      _s(4.5),
    );
    final t = v == 0 || v == 1 ? 1.0 : (v / 0.75).clamp(0.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final part = (t * 3 - i).clamp(0.0, 1.0);
      final w = i == 2 ? 10.0 : 15.0;
      if (part > 0) {
        c.drawLine(Offset(67, 56 + i * 9), Offset(67 + w * part, 56 + i * 9), _s(4)..color = i == 0 ? accent : Hue.ink);
      }
    }
  }

  void _collage(Canvas c, double p) {
    final g = 3 + 5 * p;
    final cells = [
      Rect.fromLTRB(12, 12, 50 - g / 2, 58 - g / 2),
      Rect.fromLTRB(50 + g / 2, 12, 88, 40 - g / 2),
      Rect.fromLTRB(50 + g / 2, 40 + g / 2, 88, 88),
      Rect.fromLTRB(12, 58 + g / 2, 50 - g / 2, 88),
    ];
    _photo(c, cells[0]);
    for (final (i, color) in [(1, accent), (2, Colors.white), (3, Hue.ink)]) {
      final r = RRect.fromRectAndRadius(cells[i], const Radius.circular(7));
      c.drawRRect(r, _f(color));
      c.drawRRect(r, _s(4));
    }
    c.drawCircle(cells[2].center, 10, _f(accent));
    c.drawCircle(cells[2].center, 10, _s(4));
  }

  void _trim(Canvas c, double p) {
    final cut = 12 * p;
    _film(c, const Rect.fromLTWH(12, 24, 76, 52));
    c.drawRect(Rect.fromLTRB(12, 22, 20 + cut, 78), _f(Hue.ink.withValues(alpha: 0.35)));
    c.drawRect(Rect.fromLTRB(80 - cut, 22, 88, 78), _f(Hue.ink.withValues(alpha: 0.35)));
    for (final (x, s) in [(20 + cut, 1.0), (80 - cut, -1.0)]) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 50), width: 11, height: 68), const Radius.circular(5));
      c.drawRRect(r, _f(accent));
      c.drawRRect(r, _s(4));
      c.drawLine(Offset(x + s * 0.5, 43), Offset(x + s * 0.5, 57), _s(3));
    }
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
  Hue.aqua => Hue.sun,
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
