import 'package:flutter/material.dart';

/// True when the phone asks for less motion. Every animation in the app checks this.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// True when the reader's font is large enough that side-by-side layouts would break words.
bool largeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(16) / 16 > 1.4;

/// Text that starts out big needs less enlarging to stay readable, and breaks words if it gets more.
Widget capText(Widget child, {double max = 1.4}) => MediaQuery.withClampedTextScaling(maxScaleFactor: max, child: child);

/// A tappable surface that gives under the finger. Keeps ink, focus and screen reader support.
class Squish extends StatefulWidget {
  const Squish({
    super.key,
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.onPressed,
    this.color = Colors.transparent,
    this.radius = 20,
    this.selected,
    this.label,
    this.border,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Fires on touch down, before the tap is certain.
  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final double radius;
  final bool? selected;
  final String? label;
  final BorderSide? border;

  @override
  State<Squish> createState() => _SquishState();
}

class _SquishState extends State<Squish> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      side: widget.border ?? BorderSide.none,
    );
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label != null ? widget.onTap : null,
      child: AnimatedScale(
        scale: _down && !calm(context) ? 0.95 : 1,
        duration: Duration(milliseconds: _down ? 90 : 420),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: Material(
          color: widget.color,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHighlightChanged: (down) {
              setState(() => _down = down);
              if (down) widget.onPressed?.call();
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Grows a screen out of the tile that opened it.
class RevealRoute<T> extends PageRouteBuilder<T> {
  RevealRoute({required Widget page, Rect? from, double radius = 26})
    : super(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubicEmphasized,
            reverseCurve: Curves.easeInCubic,
          );
          if (from == null || calm(context)) return FadeTransition(opacity: curved, child: child);
          return ClipRRect(
            clipper: _RevealClipper(curved, from, radius),
            child: FadeTransition(
              opacity: CurvedAnimation(parent: animation, curve: const Interval(0, 0.2)),
              child: child,
            ),
          );
        },
      );
}

class _RevealClipper extends CustomClipper<RRect> {
  _RevealClipper(this.animation, this.from, this.radius) : super(reclip: animation);

  final Animation<double> animation;
  final Rect from;
  final double radius;

  @override
  RRect getClip(Size size) => RRect.lerp(
    RRect.fromRectAndRadius(from, Radius.circular(radius)),
    RRect.fromRectAndRadius(Offset.zero & size, Radius.zero),
    animation.value,
  )!;

  @override
  bool shouldReclip(_RevealClipper old) => old.from != from || old.animation != animation;
}

/// Where a widget sits on screen, for [RevealRoute].
Rect? globalRect(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
}
