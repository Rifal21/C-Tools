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

/// Where the ad leads. The tag lets the website tell visitors from C-Tools apart from others.
const adLink = 'https://fkstudio.id/products?utm_source=ctool&utm_medium=app';

/// How long the ad runs before the work may start.
int adSeconds(Tool tool) => alwaysHeavy(tool) ? 30 : 20;

/// Tools that are Pro whatever the settings, so they say so on Home.
bool alwaysHeavy(Tool tool) => tool.id == 'doc.pdf_to_word' || tool.id == 'doc.pdf_to_excel';

/// Wears the PRO badge on Home: the heavy ones, and short links, which an ad cannot unlock.
bool proTool(Tool tool) => alwaysHeavy(tool) || tool.id == 'util.shorten';

/// The work a free user pays for with a few seconds of attention. Everything else stays free of ads.
bool heavyWork(Tool tool, List<PickedFile> files, Map<String, Object?> options) => switch (tool.id) {
  _ when alwaysHeavy(tool) || tool.batch && files.length > 1 => true,
  'doc.pdf_to_image' => options['dpi'] == '300',
  'med.compress_video' => options['mode'] == '1080',
  // Pages caught by the scanner arrive one by one, not as a batch.
  'doc.scan' => false,
  _ => files.length > 10,
};

/// Lets Pro owners through. Everyone else chooses between Pro and an ad; false when they choose neither.
Future<bool> passAd(BuildContext context, WidgetRef ref, Tool tool) async {
  bool owner() => ref.read(proProvider).active;
  final flags = ref.read(flagsProvider);
  if (!flags.ads || owner()) return true;
  final navigator = Navigator.of(context);
  final seconds = adSeconds(tool);
  if (flags.pro) {
    final ad = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Gate(seconds: seconds),
    );
    if (ad == null) return false;
    if (!ad) {
      await navigator.push(RevealRoute<void>(page: const ProScreen()));
      return context.mounted && owner();
    }
  }
  return await navigator.push(RevealRoute<bool>(page: AdScreen(seconds: seconds))) == true;
}

class _Gate extends ConsumerWidget {
  const _Gate({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final price = int.tryParse(ref.watch(settingsProvider).values['pro_price'] ?? '');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.gateTitle, style: context.type.headlineMedium),
            const SizedBox(height: 6),
            Text(l.gateBody, style: context.type.bodyMedium),
            const SizedBox(height: 18),
            _GateOption(
              icon: Icons.bolt_rounded,
              color: Hue.sun,
              title: l.gatePro,
              hint: price == null ? l.gateProHintPlain : l.gateProHint(rupiah(price)),
              onTap: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 10),
            _GateOption(
              icon: Icons.play_arrow_rounded,
              color: Hue.sky,
              title: l.gateAd,
              hint: l.gateAdHint(seconds),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
  }
}

class _GateOption extends StatelessWidget {
  const _GateOption({required this.icon, required this.color, required this.title, required this.hint, required this.onTap});

  final IconData icon;
  final Color color;
  final String title, hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Squish(
    color: color,
    radius: 22,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      child: Row(
        children: [
          Icon(icon, color: Hue.ink, size: 32),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.type.titleLarge!.copyWith(color: Hue.ink)),
                Text(hint, style: context.type.bodyMedium!.copyWith(color: Hue.ink)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Our own ad, shipped inside the app: nothing is loaded, counted or sent. Three short scenes, so the
/// wait has something to look at.
class AdScreen extends ConsumerStatefulWidget {
  const AdScreen({super.key, required this.seconds});

  final int seconds;

  @override
  ConsumerState<AdScreen> createState() => _AdScreenState();
}

class _AdScreenState extends ConsumerState<AdScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _scenes = 3;

  // The wait is a wait, so it runs at full length even where animations are turned off.
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds),
    animationBehavior: AnimationBehavior.preserve,
  );
  late final Engine _engine = ref.read(engineProvider);

  /// Someone reading our website has seen more than the ad; the clock keeps going for them.
  bool _visiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine.keepAwake(true);
    _clock.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _visiting = false;
      _clock.forward();
    } else if (state == AppLifecycleState.paused && !_visiting) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _engine.keepAwake(false);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final ready = _clock.isCompleted;
          final at = _clock.value * _scenes;
          final scene = at.floor().clamp(0, _scenes - 1);
          final left = (widget.seconds * (1 - _clock.value)).ceil();
          return AnimatedContainer(
            duration: Duration(milliseconds: calm(context) ? 0 : 420),
            color: [Hue.sun, Hue.aqua, Hue.pink][scene],
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        _top(l, at),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: Duration(milliseconds: calm(context) ? 0 : 420),
                            child: _Scene(key: ValueKey(scene), index: scene),
                          ),
                        ),
                        _buttons(l, ready, left),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _top(L10n l, double at) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
    child: Column(
      children: [
        ExcludeSemantics(
          child: Row(
            spacing: 6,
            children: [
              for (var i = 0; i < _scenes; i++)
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: (at - i).clamp(0.0, 1.0),
                      minHeight: 5,
                      color: Hue.ink,
                      backgroundColor: Hue.ink.withValues(alpha: 0.2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Transform.translate(
              offset: const Offset(-12, 0),
              child: RoundIcon(icon: Icons.close_rounded, label: l.cancel, iconColor: Hue.ink, onTap: () => Navigator.pop(context, false)),
            ),
            Expanded(
              child: capText(Text('FKStudio IT Solution', style: context.type.titleSmall!.copyWith(color: Hue.ink))),
            ),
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
      ],
    ),
  );

  Widget _buttons(L10n l, bool ready, int left) => Padding(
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
            _visiting = true;
            if (await _engine.openLink(adLink)) return;
            _visiting = false;
            if (mounted) toast(context, l.noApp);
          },
        ),
        const SizedBox(height: 10),
        BigButton(
          label: ready ? l.adContinue : l.adWait(left),
          color: Colors.white,
          textColor: Hue.ink,
          onTap: ready ? () => Navigator.pop(context, true) : null,
        ),
        if (ref.watch(flagsProvider).pro)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Hue.ink),
            onPressed: () async {
              _clock.stop();
              await Navigator.push(context, RevealRoute<void>(page: const ProScreen()));
              if (!mounted) return;
              // Bought or restored just now, so there is nothing left to wait for.
              ref.read(proProvider).active ? Navigator.pop(context, true) : unawaited(_clock.forward());
            },
            child: capText(Text(l.adPro, textAlign: TextAlign.center)),
          ),
      ],
    ),
  );
}

class _Scene extends StatefulWidget {
  const _Scene({super.key, required this.index});

  final int index;

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> with SingleTickerProviderStateMixin {
  late final _build = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _build.value = 1 : _build.forward();
  }

  @override
  void dispose() {
    _build.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final (title, body) = switch (widget.index) {
      0 => (l.adTitle, l.adBody),
      1 => (l.ad2Title, null),
      _ => (l.ad3Title, l.ad3Body),
    };
    final heading = Semantics(
      header: true,
      child: capText(Text(title, style: context.type.displayMedium!.copyWith(color: Hue.ink))),
    );
    Widget picture(CustomPainter painter) => ExcludeSemantics(
      child: RepaintBoundary(
        child: AspectRatio(aspectRatio: 1.45, child: CustomPaint(painter: painter)),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              if (widget.index == 0) picture(_SitePainter(_build)),
              if (widget.index == 2) picture(_ChatPainter(_build)),
              if (widget.index != 1) const SizedBox(height: 24),
              heading,
              const SizedBox(height: 12),
              if (body != null) Text(body, style: context.type.bodyLarge!.copyWith(color: Hue.ink)),
              if (widget.index == 1)
                for (final (i, step) in [l.ad2Step1, l.ad2Step2, l.ad2Step3, l.ad2Step4].indexed) _step(i, step),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(int i, String text) {
    final show = CurvedAnimation(parent: _build, curve: Interval(0.1 + i * 0.18, 0.4 + i * 0.18, curve: Curves.easeOutBack));
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ScaleTransition(
        scale: show,
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Hue.ink, width: 2.5),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: [Hue.sun, Hue.leaf, Hue.pink, Hue.sky][i], shape: BoxShape.circle),
                child: capText(Text('${i + 1}', style: context.type.titleMedium!.copyWith(color: Hue.ink)), max: 1.2),
              ),
              const SizedBox(width: 13),
              Expanded(child: Text(text, style: context.type.titleSmall!.copyWith(color: Hue.ink))),
            ],
          ),
        ),
      ),
    );
  }
}

/// A conversation that ends in a plan: a question, an answer, and ticks on a list.
class _ChatPainter extends CustomPainter {
  _ChatPainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 290);
    final line = Paint()
      ..color = Hue.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    double part(double from, double to) => Curves.easeOutBack.transform(((t.value - from) / (to - from)).clamp(0.0, 1.0));

    void bubble(Rect r, double v, Color color, bool left, void Function() inside) {
      if (v <= 0) return;
      canvas.save();
      final corner = left ? r.bottomLeft : r.bottomRight;
      canvas.translate(corner.dx, corner.dy);
      canvas.scale(v);
      canvas.translate(-corner.dx, -corner.dy);
      const round = Radius.circular(20), point = Radius.circular(4);
      final shape = RRect.fromRectAndCorners(
        r,
        topLeft: round,
        topRight: round,
        bottomLeft: left ? point : round,
        bottomRight: left ? round : point,
      );
      canvas.drawRRect(shape, Paint()..color = color);
      canvas.drawRRect(shape, line);
      inside();
      canvas.restore();
    }

    bubble(const Rect.fromLTWH(8, 10, 168, 58), part(0.05, 0.3), Colors.white, true, () {
      canvas.drawLine(const Offset(28, 32), const Offset(150, 32), line);
      canvas.drawLine(const Offset(28, 48), const Offset(108, 48), line);
    });
    bubble(const Rect.fromLTWH(92, 82, 190, 108), part(0.35, 0.6), Hue.sun, false, () {
      for (final (i, w) in [112.0, 88.0, 100.0].indexed) {
        final y = 108.0 + i * 28;
        final tick = ((t.value - 0.6 - i * 0.12) / 0.12).clamp(0.0, 1.0);
        canvas.drawCircle(Offset(120, y), 10, Paint()..color = tick > 0 ? Hue.leaf : Colors.white);
        canvas.drawCircle(Offset(120, y), 10, line..strokeWidth = 3);
        if (tick > 0) {
          final a = Offset(115.5, y), b = Offset(119, y + 3.8), c = Offset(125, y - 3.5);
          canvas.drawLine(a, Offset.lerp(a, b, math.min(1, tick * 2))!, line);
          if (tick > 0.5) canvas.drawLine(b, Offset.lerp(b, c, tick * 2 - 1)!, line);
        }
        canvas.drawLine(Offset(144, y), Offset(144 + w, y), line..strokeWidth = 4);
      }
    });
  }

  @override
  bool shouldRepaint(_ChatPainter old) => false;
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
