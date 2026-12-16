import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import '../pro/pro_screen.dart';

/// Where the ad leads. The tag lets the website tell visitors from C-Tool apart from others.
const adLink = 'https://fkstudio.id/products?utm_source=ctool&utm_medium=app';

/// How long the ad stays before the work may start.
const adSeconds = 5;

/// The work a free user pays for with a few seconds of attention. Everything else stays free of ads.
bool heavyWork(Tool tool, List<PickedFile> files, Map<String, Object?> options) => switch (tool.id) {
  'doc.pdf_to_word' => true,
  'doc.pdf_to_image' => options['dpi'] == '300',
  'med.compress_video' => options['mode'] == '1080',
  // Pages caught by the scanner arrive one by one, not as a batch.
  'doc.scan' => false,
  _ => files.length > 10,
};

/// Shows the ad unless Pro is active. False when the user backed out, and then the work should not start.
Future<bool> passAd(BuildContext context, WidgetRef ref) async {
  if (!ref.read(flagsProvider).ads || ref.read(proProvider).active) return true;
  final seen = await Navigator.push(context, RevealRoute<bool>(page: const AdScreen()));
  return seen == true;
}

/// Our own ad, shipped inside the app: nothing is loaded, counted or sent.
class AdScreen extends ConsumerStatefulWidget {
  const AdScreen({super.key});

  @override
  ConsumerState<AdScreen> createState() => _AdScreenState();
}

class _AdScreenState extends ConsumerState<AdScreen> with SingleTickerProviderStateMixin {
  late final _build = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  late final Timer _timer;
  int _left = adSeconds;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (--_left <= 0) t.cancel();
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _build.value = 1 : _build.forward();
  }

  @override
  void dispose() {
    _timer.cancel();
    _build.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final ready = _left <= 0;
    final ink = context.type.bodyLarge!.copyWith(color: Hue.ink);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Hue.sun,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                    child: Row(
                      children: [
                        RoundIcon(
                          icon: Icons.close_rounded,
                          label: l.cancel,
                          iconColor: Hue.ink,
                          onTap: () => Navigator.pop(context, false),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Hue.ink, width: 1.5),
                          ),
                          child: capText(Text(l.adLabel, style: context.type.labelLarge!.copyWith(color: Hue.ink))),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 12),
                              ExcludeSemantics(
                                child: RepaintBoundary(
                                  child: AspectRatio(aspectRatio: 1.45, child: CustomPaint(painter: _SitePainter(_build))),
                                ),
                              ),
                              const SizedBox(height: 26),
                              Semantics(
                                header: true,
                                child: capText(Text(l.adTitle, style: context.type.displayMedium!.copyWith(color: Hue.ink))),
                              ),
                              const SizedBox(height: 10),
                              Text(l.adBody, style: ink),
                              const SizedBox(height: 10),
                              Text('fkstudio it solution', style: context.type.titleSmall!.copyWith(color: Hue.ink)),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BigButton(
                          label: l.adOpen,
                          icon: Icons.open_in_new_rounded,
                          color: Hue.ink,
                          textColor: Colors.white,
                          onTap: () async {
                            if (!await ref.read(engineProvider).openLink(adLink) && context.mounted) toast(context, l.noApp);
                          },
                        ),
                        const SizedBox(height: 10),
                        BigButton(
                          label: ready ? l.adContinue : l.adWait(_left),
                          color: Colors.white,
                          textColor: Hue.ink,
                          onTap: ready ? () => Navigator.pop(context, true) : null,
                        ),
                        if (ref.watch(flagsProvider).pro)
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: Hue.ink),
                            onPressed: () async {
                              await Navigator.push(context, RevealRoute<void>(page: const ProScreen()));
                              // Bought or restored just now, so there is nothing left to wait for.
                              if (context.mounted && ref.read(proProvider).active) Navigator.pop(context, true);
                            },
                            child: capText(Text(l.adPro, textAlign: TextAlign.center)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A web page putting itself together: frame, picture, words, button.
class _SitePainter extends CustomPainter {
  _SitePainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 290;
    canvas.scale(s);
    const height = 200.0;
    double part(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
        curve.transform(((t.value - from) / (to - from)).clamp(0.0, 1.0));
    final line = Paint()
      ..color = Hue.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint fill(Color c) => Paint()..color = c;

    void block(Rect r, double v, Color color, {double radius = 8, bool outline = true}) {
      if (v <= 0) return;
      canvas.save();
      canvas.translate(r.center.dx, r.center.dy);
      canvas.scale(v);
      final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height), Radius.circular(radius));
      canvas.drawRRect(rr, fill(color));
      if (outline) canvas.drawRRect(rr, line);
      canvas.restore();
    }

    // Browser window.
    final frame = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 6, 240, height - 20), const Radius.circular(18));
    canvas.drawRRect(frame, fill(Colors.white));
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRect(const Rect.fromLTWH(4, 6, 240, 28), fill(Hue.sky));
    canvas.restore();
    canvas.drawLine(const Offset(4, 34), const Offset(244, 34), line);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(22.0 + i * 13, 20), 3.6, fill(Hue.ink));
    }
    canvas.drawRRect(frame, line);

    block(const Rect.fromLTWH(22, 50, 86, 70), part(0.1, 0.4, Curves.easeOutBack), Hue.aqua);
    for (final (i, w) in [96.0, 78.0, 88.0].indexed) {
      final v = part(0.3 + i * 0.08, 0.55 + i * 0.08);
      if (v > 0) canvas.drawLine(Offset(124, 60.0 + i * 15), Offset(124 + w * v, 60.0 + i * 15), line..strokeWidth = i == 0 ? 7 : 4);
    }
    line.strokeWidth = 4;
    block(const Rect.fromLTWH(124, 100, 60, 20), part(0.55, 0.8, Curves.easeOutBack), Hue.tomato, radius: 10);
    for (var i = 0; i < 3; i++) {
      block(Rect.fromLTWH(22.0 + i * 69, 134, 60, 38), part(0.6 + i * 0.07, 0.82 + i * 0.07, Curves.easeOutBack), [Hue.leaf, Hue.pink, Hue.sun][i]);
    }

    // The same site on a phone.
    final rise = part(0.45, 0.85, Curves.easeOutBack);
    if (rise > 0) {
      canvas.save();
      canvas.translate(0, (1 - rise) * 60);
      canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: math.min(1, rise * 1.6)));
      final phone = RRect.fromRectAndRadius(const Rect.fromLTWH(214, 78, 68, 116), const Radius.circular(14));
      canvas.drawRRect(phone, fill(Colors.white));
      canvas.drawRRect(phone, line);
      final top = RRect.fromRectAndRadius(const Rect.fromLTWH(224, 92, 48, 34), const Radius.circular(7));
      canvas.drawRRect(top, fill(Hue.aqua));
      canvas.drawRRect(top, line);
      canvas.drawLine(const Offset(225, 139), const Offset(270, 139), line);
      canvas.drawLine(const Offset(225, 151), const Offset(256, 151), line);
      final button = RRect.fromRectAndRadius(const Rect.fromLTWH(224, 163, 48, 17), const Radius.circular(8));
      canvas.drawRRect(button, fill(Hue.tomato));
      canvas.drawRRect(button, line);
      canvas.restore();
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SitePainter old) => false;
}
