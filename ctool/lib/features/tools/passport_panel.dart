import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'bg_editor.dart';
import 'panels.dart';

/// The cut-out and where it sits. Kept in the flow, so a cancelled job loses nothing.
class PassportSession extends ChangeNotifier {
  ui.Image? photo, mask;
  List<double>? subject;
  bool weak = false;

  /// The part of the photo inside the frame, as fractions of its width and height.
  Offset corner = Offset.zero;
  double width = 1;

  double get photoRatio => photo == null ? 1 : photo!.height / photo!.width;

  /// [shape] is frame height divided by width.
  double height(double shape) => width * shape / photoRatio;

  /// Head just under the top edge, shoulders filling the width, nothing empty at the bottom.
  void place(double shape) {
    final s = subject ?? const [0.0, 0.0, 1.0, 1.0];
    final span = s[2] - s[0];
    var w = span * 1.14;
    const above = 0.1;
    final room = (1 - s[1]) / (1 - above);
    if (w * shape / photoRatio > room) w = room * photoRatio / shape;
    width = w.clamp(0.05, 3.0);
    corner = Offset((s[0] + s[2]) / 2 - width / 2, s[1] - above * height(shape));
  }

  /// Moves and zooms around [focus], a point inside the frame given as fractions of it.
  void adjust({required double shape, required Offset focus, required Offset shift, required double zoom}) {
    final anchor = Offset(corner.dx + focus.dx * width, corner.dy + focus.dy * height(shape));
    width = (width / zoom).clamp(0.05, 3.0);
    final h = height(shape);
    corner = Offset(anchor.dx - focus.dx * width - shift.dx * width, anchor.dy - focus.dy * h - shift.dy * h);
    // Keep at least some of the person in view.
    corner = Offset(corner.dx.clamp(-width * 0.8, 1 - width * 0.2), corner.dy.clamp(-h * 0.8, 1 - h * 0.2));
  }

  void changed() => notifyListeners();

  @override
  void dispose() {
    photo?.dispose();
    mask?.dispose();
    super.dispose();
  }
}

/// IMG-05.
class PassportPanel extends ConsumerStatefulWidget {
  const PassportPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  ConsumerState<PassportPanel> createState() => _PassportPanelState();
}

class _PassportPanelState extends ConsumerState<PassportPanel> {
  late final PassportSession _s;
  late final Engine _engine;
  double _progress = 0;
  bool _working = false;
  EngineError? _error;
  String? _jobId;
  double _lastScale = 1;

  FlowController get _flow => widget.flow;
  double get _shape => (_flow.options['height_mm']! as double) / (_flow.options['width_mm']! as double);

  static const _sizes = [(20.0, 30.0, '2 x 3'), (30.0, 40.0, '3 x 4'), (40.0, 60.0, '4 x 6')];

  @override
  void initState() {
    super.initState();
    _engine = ref.read(engineProvider);
    if (_flow.session case final PassportSession s) {
      _s = s;
    } else {
      _s = PassportSession();
      _flow.session = _s;
      WidgetsBinding.instance.addPostFrameCallback((_) => _cut());
    }
  }

  @override
  void dispose() {
    if (_jobId case final id?) _engine.cancel(id);
    super.dispose();
  }

  Future<void> _cut() async {
    if (!mounted) return;
    final l = L10n.of(context);
    setState(() {
      _working = true;
      _error = null;
      _progress = 0;
    });
    try {
      // HD is used when it was already downloaded; this screen never asks for it.
      final hd = (await _engine.modelInfo()).ready;
      final done = await _engine.run(
        tool: 'internal.matte',
        inputs: _flow.files,
        options: {'model': hd ? 'hd' : 'fast', 'keep_alpha': true},
        notice: l.ppFinding,
        l10n: l,
        onStarted: (id) => _jobId = id,
        onProgress: (v) {
          if (mounted) setState(() => _progress = v);
        },
      );
      final x = done.extra;
      final mask = await _engine.refineMask(x['raw']! as String, 0.35);
      final (photo, cut) = await (loadImage(x['preview']! as String), loadImage(mask)).wait;
      if (!mounted) {
        photo.dispose();
        cut.dispose();
        return;
      }
      _s
        ..photo = photo
        ..mask = cut
        ..weak = x['weak'] == true
        ..subject = (x['box'] as List?)?.cast<double>()
        ..place(_shape);
      _flow.options['mask'] = mask;
      _store();
    } on EngineError catch (e) {
      if (mounted && e.code != 'E_CANCELLED') setState(() => _error = e);
    } finally {
      _jobId = null;
      if (mounted) setState(() => _working = false);
    }
  }

  void _store() {
    _s.changed();
    _flow.set('view', [_s.corner.dx, _s.corner.dy, _s.width]);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final o = _flow.options;
    final color = _flow.tool.color;
    Widget chips(String key, List<(Object, String)> values) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (value, label) in values)
          Choice(label: label, selected: o[key] == value, color: color, onTap: () => _flow.set(key, value)),
      ],
    );
    if (_s.photo == null || _s.mask == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _error != null
              ? Notice(
                  _error!.message(l),
                  icon: Icons.warning_amber_rounded,
                  action: BigButton(label: l.errRetry, color: color, onTap: _cut),
                )
              : Column(
                  children: [
                    CRing(
                      size: 148,
                      value: _working ? _progress : 0,
                      color: context.tone.text,
                      track: context.tone.line,
                      child: GlyphLoop(tool: _flow.tool),
                    ),
                    const SizedBox(height: 18),
                    Text(l.ppFinding, textAlign: TextAlign.center, style: context.type.titleMedium),
                  ],
                ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          flex: 10,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1 / _shape,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = box.biggest;
                    return Semantics(
                      image: true,
                      label: l.toolPassport,
                      hint: l.ppHint,
                      child: GestureDetector(
                        onScaleStart: (_) => _lastScale = 1,
                        onScaleUpdate: (d) {
                          _s.adjust(
                            shape: _shape,
                            focus: Offset(d.localFocalPoint.dx / size.width, d.localFocalPoint.dy / size.height),
                            shift: Offset(d.focalPointDelta.dx / size.width, d.focalPointDelta.dy / size.height),
                            zoom: d.scale / _lastScale,
                          );
                          _lastScale = d.scale;
                          _s.changed();
                        },
                        onScaleEnd: (_) => _store(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: RepaintBoundary(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _PassportPainter(_s, Color(o['color']! as int), _shape),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 11,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.ppHint, style: context.type.bodySmall)),
                      RoundIcon(
                        icon: Icons.filter_center_focus_rounded,
                        label: l.ppReset,
                        color: context.tone.card,
                        onTap: () {
                          _s.place(_shape);
                          _store();
                        },
                      ),
                    ],
                  ),
                  if (_s.weak) ...[const SizedBox(height: 8), Notice(l.ppWeak, icon: Icons.warning_amber_rounded)],
                  OptionGroup(
                    label: l.ppBackdrop,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in const [2, 3, 0, 7])
                          if (namedColors(l)[i] case (final c, final name))
                            Swatch(
                              label: l.bgColor(name),
                              selected: o['color'] == c.toARGB32(),
                              onTap: () => _flow.set('color', c.toARGB32()),
                              child: ColoredBox(color: c),
                            ),
                      ],
                    ),
                  ),
                  OptionGroup(
                    label: l.ppSize,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (w, h, label) in _sizes)
                          Choice(
                            label: '$label cm',
                            selected: o['width_mm'] == w,
                            color: color,
                            onTap: () {
                              o['width_mm'] = w;
                              o['height_mm'] = h;
                              _s.place(h / w);
                              _store();
                            },
                          ),
                      ],
                    ),
                  ),
                  OptionGroup(
                    label: l.ppMake,
                    child: chips('output', [('both', l.ppBoth), ('digital', l.ppDigital), ('print', l.ppPrint)]),
                  ),
                  if (o['output'] != 'digital')
                    OptionGroup(label: l.ppPaper, child: chips('paper', [('4r', '4R (10 x 15 cm)'), ('a4', 'A4')])),
                  if (o['output'] != 'print')
                    OptionGroup(
                      label: l.ppLimit,
                      child: chips('target_kb', [(100.0, '100 KB'), (200.0, '200 KB'), (500.0, '500 KB'), (0.0, l.ppNoLimit)]),
                    ),
                  const SizedBox(height: 18),
                  Text(l.ppRules, style: context.type.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PassportPainter extends CustomPainter {
  _PassportPainter(this.session, this.color, this.shape) : super(repaint: session);

  final PassportSession session;
  final Color color;
  final double shape;

  @override
  void paint(Canvas canvas, Size size) {
    final photo = session.photo;
    final mask = session.mask;
    if (photo == null || mask == null) return;
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final full = size.width / session.width;
    final to = Rect.fromLTWH(
      -session.corner.dx * full,
      -session.corner.dy * full * session.photoRatio,
      full,
      full * session.photoRatio,
    );
    final smooth = Paint()..filterQuality = FilterQuality.medium;
    Rect all(ui.Image i) => Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble());
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawImageRect(photo, all(photo), to, smooth);
    canvas.saveLayer(Offset.zero & size, Paint()..blendMode = BlendMode.dstIn);
    canvas.drawImageRect(mask, all(mask), to, smooth);
    canvas.restore();
    canvas.restore();

    // Where a face usually belongs: an oval and a centre line, shown only here.
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.75);
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.36),
      width: math.min(size.width * 0.5, size.height * 0.42),
      height: size.height * 0.5,
    );
    const dash = 0.09;
    for (var a = 0.0; a < 2 * math.pi; a += dash * 2) {
      canvas.drawArc(oval, a, dash, false, guide);
    }
  }

  @override
  bool shouldRepaint(_PassportPainter old) => old.color != color || old.shape != shape || old.session != session;
}
