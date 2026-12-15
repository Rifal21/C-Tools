import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The C mark: an open-end wrench jaw with a hexagonal nut seat. Same geometry as the app icon.
Path cMarkPath(Offset center, double radius, {double angle = -38}) {
  const seat = 0.5, slot = 0.3;
  final a = angle * math.pi / 180;
  Offset at(double x, double y) => center + Offset(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) * radius;
  final mouth = math.sqrt(1 - slot * slot);
  final corner = seat / math.cos(math.pi / 6);
  final path = Path()..moveTo(at(mouth, slot).dx, at(mouth, slot).dy);
  path.arcToPoint(at(mouth, -slot), radius: Radius.circular(radius), largeArc: true);
  void to(Offset o) => path.lineTo(o.dx, o.dy);
  to(at(seat, -slot));
  for (final d in [330, 270, 210, 150, 90, 30]) {
    final r = d * math.pi / 180;
    to(at(corner * math.cos(r), corner * math.sin(r)));
  }
  to(at(seat, slot));
  return path..close();
}

class CMark extends StatelessWidget {
  const CMark({super.key, required this.size, this.color = Hue.ink, this.angle = -38});

  final double size;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(color, angle));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color, this.angle);

  final Color color;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(cMarkPath(size.center(Offset.zero), size.width / 2, angle: angle), Paint()..color = color);

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color || old.angle != angle;
}

/// Progress as a C that closes. [value] null means the amount is unknown, so the C just turns.
class CRing extends StatefulWidget {
  const CRing({
    super.key,
    required this.size,
    this.value,
    this.child,
    this.track = const Color(0x2914183A),
    this.color = Hue.ink,
  });

  final double size;
  final double? value;
  final Widget? child;
  final Color track, color;

  @override
  State<CRing> createState() => _CRingState();
}

class _CRingState extends State<CRing> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(CRing old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final spin = widget.value == null && !MediaQuery.disableAnimationsOf(context);
    if (spin && !_turn.isAnimating) _turn.repeat();
    if (!spin && _turn.isAnimating) _turn.stop();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: widget.value == null
                ? CustomPaint(painter: _RingPainter(0.72, widget.color, widget.track, turn: _turn))
                : TweenAnimationBuilder(
                    tween: Tween<double>(end: widget.value),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                    builder: (_, v, _) => CustomPaint(painter: _RingPainter(v, widget.color, widget.track)),
                  ),
          ),
        ),
        ?widget.child,
      ],
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track, {this.turn}) : super(repaint: turn);

  final double value;
  final Color color, track;
  final Animation<double>? turn;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.11;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = track;
    final oval = rect.deflate(width / 2);
    canvas.drawOval(oval, paint);
    paint
      ..color = color
      ..strokeCap = StrokeCap.round;
    final start = -math.pi / 2 + (turn?.value ?? 0) * 2 * math.pi;
    if (value > 0) canvas.drawArc(oval, start, math.max(0.02, value) * 2 * math.pi, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// The finished state: the ring is whole and a check draws itself inside.
class DoneRing extends StatelessWidget {
  const DoneRing({super.key, required this.size, required this.animation});

  final double size;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.square(size), painter: _DonePainter(animation)),
  );
}

class _DonePainter extends CustomPainter {
  _DonePainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final v = animation.value;
    final fill = Curves.easeOutBack.transform((v / 0.35).clamp(0, 1));
    canvas.drawCircle(size.center(Offset.zero), size.width / 2 * fill, Paint()..color = Hue.ink);
    final draw = Curves.easeInOut.transform(((v - 0.25) / 0.3).clamp(0, 1));
    if (draw <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.29, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.36);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * draw),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_DonePainter old) => old.animation != animation;
}

/// One burst of paper scraps from the centre, then nothing. Skipped when motion is reduced.
class Scraps extends StatelessWidget {
  const Scraps({super.key, required this.animation, required this.avoid});

  final Animation<double> animation;

  /// The colour behind the scraps, left out so every piece is visible.
  final Color avoid;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _ScrapPainter(animation, avoid)),
    ),
  );
}

class _ScrapPainter extends CustomPainter {
  _ScrapPainter(this.animation, Color avoid)
    : colors = [...Hue.all.where((c) => c != avoid), Colors.white],
      super(repaint: animation);

  final Animation<double> animation;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final t = ((animation.value - 0.18) / 0.82).clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return;
    final random = math.Random(4);
    final center = Offset(size.width / 2, size.height * 0.42);
    final paint = Paint();
    for (var i = 0; i < 34; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final speed = 90 + random.nextDouble() * 170;
      final reach = Curves.easeOutCubic.transform(t) * speed;
      final at = center + Offset(math.cos(angle) * reach, math.sin(angle) * reach * 0.8 + 150 * t * t);
      final s = (5 + random.nextDouble() * 8) * (1 - t * t);
      paint.color = colors[i % colors.length];
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle + t * (4 + random.nextDouble() * 6));
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 1.5, height: s), Radius.circular(s * 0.2)),
          paint,
        );
      } else {
        canvas.drawPath(cMarkPath(Offset.zero, s * 0.8), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ScrapPainter old) => old.animation != animation;
}
