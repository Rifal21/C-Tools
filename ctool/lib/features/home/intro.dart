import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../widgets/c_ring.dart';

/// Takes over from Android's splash on a cold start: the wrench steps aside for the name, then the
/// screen opens onto the app, which has been getting ready underneath the whole time. A tap skips it.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});

  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250));
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t.isAnimating || _done) return;
    // With motion turned down it is only a short fade, so the app is never held up for show.
    if (calm(context)) _t.value = 0.72;
    _t.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_t.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final open = _part(0.72, 1, Curves.easeInCubic);
            final name = _part(0.12, 0.5, Curves.easeOutBack);
            final mark = 104 - 38 * _part(0.08, 0.42, Curves.easeInOutCubic);
            final type = Theme.of(context).textTheme;
            return IgnorePointer(
              ignoring: open > 0.5,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _t.value < 0.72 ? _t.forward(from: 0.72) : null,
                child: Opacity(
                  opacity: 1 - open,
                  child: Transform.scale(
                    scale: 1 + open * 0.12,
                    child: AnnotatedRegion(
                      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
                      child: ColoredBox(
                        color: Hue.sun,
                        child: Stack(
                          children: [
                            Center(
                              child: Semantics(
                                label: 'C-Tools',
                                excludeSemantics: true,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Transform.rotate(
                                      // A nudge as the name pushes in, then back upright so it reads as a C again.
                                      angle: -0.45 * math.sin(math.pi * _part(0.08, 0.5)),
                                      child: CMark(size: mark),
                                    ),
                                    // The name grows out from behind the mark instead of appearing on its own.
                                    ClipRect(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: name.clamp(0.0, 1.0),
                                        child: Padding(
                                          padding: const EdgeInsets.only(left: 9),
                                          child: Transform.translate(
                                            offset: Offset(-24 * (1 - name), 0),
                                            child: Text(
                                              'Tools',
                                              textScaler: TextScaler.noScaling,
                                              style: type.displayMedium!.copyWith(color: Hue.ink, fontSize: 66, height: 1),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Where Android's splash leaves it, so the line does not jump.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 56,
                              child: Text(
                                'by FKStudio IT Solution',
                                textAlign: TextAlign.center,
                                textScaler: TextScaler.noScaling,
                                style: type.titleSmall!.copyWith(
                                  color: Hue.ink,
                                  fontFamily: 'PlusJakartaSans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
