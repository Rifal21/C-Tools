import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// A small drawing of a page layout, to choose by eye instead of by name.
class LookCard extends StatelessWidget {
  const LookCard({
    super.key,
    required this.look,
    required this.label,
    required this.accent,
    required this.pro,
    required this.selected,
    required this.onTap,
  });

  final String look, label;
  final Color accent;
  final bool pro, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Squish(
    onTap: onTap,
    selected: selected,
    color: context.tone.card,
    radius: 18,
    border: BorderSide(color: selected ? context.tone.text : context.tone.line, width: selected ? 3 : 1.5),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(9, 9, 9, 10),
      child: Column(
        children: [
          Stack(
            children: [
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AspectRatio(aspectRatio: 0.74, child: CustomPaint(painter: _LookPainter(look, accent))),
                ),
              ),
              if (selected)
                const Positioned(
                  left: 5,
                  bottom: 5,
                  child: CircleAvatar(radius: 11, backgroundColor: Hue.ink, child: Icon(Icons.check_rounded, size: 16, color: Hue.sun)),
                ),
              if (pro) const Positioned(right: 4, bottom: 4, child: ProBadge()),
            ],
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: context.type.labelLarge!.copyWith(height: 1.2)),
        ],
      ),
    ),
  );
}

class _LookPainter extends CustomPainter {
  _LookPainter(this.look, this.accent);

  final String look;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 74);
    const ink = Color(0xFF14183A), grey = Color(0xFFC3C9E2);
    void box(double x, double y, double w, double h, Color c, [double r = 1.4]) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), Paint()..color = c);
    void lines(double x, double y, List<double> widths, [double gap = 4.6]) {
      for (final (i, w) in widths.indexed) {
        box(x, y + i * gap, w, 2, grey, 1);
      }
    }

    void block(double x, double y, double w) {
      box(x, y, w * 0.42, 3, ink);
      lines(x, y + 6.5, [w, w * 0.86, w * 0.94]);
    }

    canvas.drawRect(const Rect.fromLTWH(0, 0, 74, 100), Paint()..color = Colors.white);
    switch (look) {
      case 'side':
        box(0, 0, 25, 100, accent, 0);
        box(5, 8, 15, 18, Colors.white, 3);
        for (var i = 0; i < 6; i++) {
          box(5, 34 + i * 5.2 + (i > 2 ? 6 : 0), i.isEven ? 15 : 11, 2, ink.withValues(alpha: 0.65), 1);
        }
        box(31, 9, 30, 5, ink);
        block(31, 22, 36);
        block(31, 46, 36);
        block(31, 70, 36);
      case 'band':
        box(0, 0, 74, 28, accent, 0);
        box(7, 8, 34, 5, ink);
        box(7, 17, 24, 2.4, ink.withValues(alpha: 0.65), 1);
        box(52, 5, 14, 18, Colors.white, 3);
        block(7, 36, 60);
        block(7, 57, 60);
        block(7, 78, 60);
      case 'timeline':
        box(7, 8, 36, 5.4, ink);
        box(7, 17, 26, 2.4, grey, 1);
        box(23.4, 30, 1.2, 62, grey, 0.5);
        for (var i = 0; i < 3; i++) {
          final y = 29.0 + i * 22;
          canvas.drawCircle(Offset(24, y + 2), 2.6, Paint()..color = accent);
          box(7, y + 0.8, 11, 2.4, ink.withValues(alpha: 0.6), 1);
          block(31, y, 36);
        }
      case 'classic':
        box(17, 8, 40, 4.6, ink, 0.6);
        box(22, 16, 30, 2, grey, 1);
        for (var i = 0; i < 3; i++) {
          final y = 27.0 + i * 23;
          box(8, y, 24, 2.8, ink, 0.6);
          box(8, y + 4.4, 58, 0.9, ink, 0);
          lines(8, y + 8, [58, 54, 40]);
        }
      case 'modern':
        box(0, 0, 74, 5, accent, 0);
        box(8, 12, 36, 5, ink);
        box(8, 20, 44, 2, grey, 1);
        box(8, 26, 58, 0.8, grey, 0);
        lines(8, 33, [26, 30]);
        lines(8, 47, [58, 55, 58, 40]);
        lines(8, 69, [58, 52, 30]);
        box(44, 88, 20, 2.4, ink, 1);
      case _:
        box(7, 9, 36, 5.4, ink);
        box(7, 18, 46, 2.2, grey, 1);
        for (var i = 0; i < 3; i++) {
          final y = 30.0 + i * 22;
          box(7, y, 22, 3, ink);
          box(7, y + 4.4, 9, 1.6, accent, 0.5);
          lines(7, y + 9, [60, 54]);
        }
    }
  }

  @override
  bool shouldRepaint(_LookPainter old) => old.look != look || old.accent != accent;
}
