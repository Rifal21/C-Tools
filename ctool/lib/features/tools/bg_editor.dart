import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../ads/ad_screen.dart';
import '../../widgets/glyph.dart';
import '../flow/flow_controller.dart';
import 'panels.dart';

/// A brush stroke in fractions of the picture width, so it fits both preview and full photo.
class BgStroke {
  BgStroke({required this.erase, required this.width});

  final bool erase;
  final double width;
  final List<Offset> points = [];

  Map<String, Object?> toMap() => {
    'erase': erase,
    'width': width,
    'points': [
      for (final p in points) ...[p.dx, p.dy],
    ],
  };
}

/// Everything the editor knows. Lives in the flow so a cancelled export loses nothing.
class BgSession extends ChangeNotifier {
  ui.Image? preview, mask, blur, backdrop;
  String? raw;
  bool weak = false, reduced = false, hd = false;
  double softness = 0.5;
  final strokes = <BgStroke>[];
  final undone = <BgStroke>[];
  bool _gone = false;

  void changed() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    for (final i in [preview, mask, blur, backdrop]) {
      i?.dispose();
    }
    super.dispose();
  }
}

/// Decodes a local picture for use on a canvas.
Future<ui.Image> loadImage(String path) async {
  final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

enum _Tab { backdrop, brush, edge }

enum _Brush { erase, restore, move }

/// IMG-01. The cut-out updates live; the full-size photo is only touched on export.
class BgEditor extends ConsumerStatefulWidget {
  const BgEditor({super.key, required this.flow});

  final FlowController flow;

  @override
  ConsumerState<BgEditor> createState() => _BgEditorState();
}

class _BgEditorState extends ConsumerState<BgEditor> {
  late final BgSession _s;
  _Tab _tab = _Tab.backdrop;
  _Brush _brush = _Brush.erase;
  double _brushSize = 36;
  double _progress = 0;
  String? _working;
  String? _jobId;
  EngineError? _error;

  double _scale = 1;
  Offset _pan = Offset.zero;
  double _startScale = 1;
  Offset _startFocal = Offset.zero;
  Offset _startPan = Offset.zero;
  BgStroke? _stroke;
  DateTime _strokeStart = DateTime(0);
  Size _canvas = Size.zero;

  FlowController get _flow => widget.flow;
  late final Engine _engine;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(engineProvider);
    if (_flow.session case final BgSession s) {
      _s = s;
    } else {
      _s = BgSession();
      _flow.session = _s;
      _flow.options.addAll({'background': 'transparent', 'format': 'png', 'color': 0xFFFFFFFF, 'color2': 0xFFFFFFFF});
      WidgetsBinding.instance.addPostFrameCallback((_) => _cut());
    }
  }

  @override
  void dispose() {
    if (_jobId case final id?) _engine.cancel(id);
    super.dispose();
  }

  Future<JobResult?> _job(String tool, String message, Map<String, Object?> options) async {
    setState(() {
      _working = message;
      _progress = 0;
      _error = null;
    });
    try {
      return await _engine.run(
        tool: tool,
        inputs: _flow.files,
        options: options,
        notice: message,
        l10n: L10n.of(context),
        onStarted: (id) => _jobId = id,
        onProgress: (v) {
          if (mounted) setState(() => _progress = v);
        },
      );
    } finally {
      _jobId = null;
      if (mounted) setState(() => _working = null);
    }
  }

  Future<void> _cut() async {
    if (!mounted) return;
    final l = L10n.of(context);
    try {
      final done = (await _job('internal.matte', l.bgFinding, {'model': _s.hd ? 'hd' : 'fast'}))!;
      final x = done.extra;
      _s
        ..raw = x['raw']! as String
        ..weak = x['weak'] == true
        ..reduced = x['reduced'] == true;
      final (preview, blur) = await (loadImage(x['preview']! as String), loadImage(x['blur']! as String)).wait;
      if (!mounted) return;
      _s
        ..preview?.dispose()
        ..blur?.dispose()
        ..preview = preview
        ..blur = blur;
      await _soften(_s.softness);
      if (mounted && _s.weak) setState(() => _tab = _Tab.brush);
    } on EngineError catch (e) {
      if (mounted && e.code != 'E_CANCELLED') setState(() => _error = e);
    }
  }

  Future<void> _soften(double value) async {
    final raw = _s.raw;
    if (raw == null) return;
    final path = await _engine.refineMask(raw, value);
    final mask = await loadImage(path);
    if (!mounted) return mask.dispose();
    _s
      ..mask?.dispose()
      ..mask = mask
      ..softness = value
      ..changed();
    _flow.set('mask', path);
  }

  Future<void> _useHd() async {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final info = await _engine.modelInfo();
    if (!info.ready) {
      if (!mounted) return;
      final size = formatBytes(info.size, locale);
      final yes = await confirm(context, title: l.bgHdTitle, body: l.bgHdBody(size), yes: l.bgHdDownload(size), no: l.cancel);
      if (!yes) return;
      try {
        await _job('internal.download_model', l.bgHdDownloading, const {});
      } on EngineError catch (e) {
        if (mounted) toast(context, e.code == 'E_STORAGE_FULL' ? e.message(l) : l.bgDownloadPaused);
        return;
      }
    }
    if (!mounted || !await passAd(context, ref, _flow.tool) || !mounted) return;
    _s.hd = true;
    await _cut();
  }

  void _setStrokes() {
    _flow.options['strokes'] = [for (final s in _s.strokes) s.toMap()];
    _s.changed();
    setState(() {});
  }

  // Canvas geometry: the picture is fitted, then zoomed and moved by the user.

  Rect get _fitted {
    final image = _s.preview!;
    final fit = applyBoxFit(BoxFit.contain, Size(image.width.toDouble(), image.height.toDouble()), _canvas);
    return Alignment.center.inscribe(fit.destination, Offset.zero & _canvas);
  }

  Offset _toImage(Offset at) {
    final r = _fitted;
    final p = (at - _pan) / _scale;
    return Offset((p.dx - r.left) / r.width, (p.dy - r.top) / r.width);
  }

  bool get _painting => _tab == _Tab.brush && _brush != _Brush.move;

  BgStroke _newStroke() => BgStroke(erase: _brush == _Brush.erase, width: _brushSize / (_scale * _fitted.width));

  void _onStart(ScaleStartDetails d) {
    if (_s.preview == null) return;
    if (d.pointerCount == 1 && _painting) {
      _stroke = _newStroke()..points.add(_toImage(d.localFocalPoint));
      _strokeStart = DateTime.now();
      _s.strokes.add(_stroke!);
      _s.changed();
      return;
    }
    // The first finger of a pinch leaves a speck behind; take it back.
    if (d.pointerCount > 1 && _s.strokes.isNotEmpty && DateTime.now().difference(_strokeStart).inMilliseconds < 350) {
      _s.strokes.removeLast();
      _setStrokes();
    }
    _startScale = _scale;
    _startPan = _pan;
    _startFocal = d.localFocalPoint;
  }

  void _onUpdate(ScaleUpdateDetails d) {
    if (_stroke case final s?) {
      final p = _toImage(d.localFocalPoint);
      if ((p - s.points.last).distance > 0.0015) {
        s.points.add(p);
        _s.changed();
      }
      return;
    }
    setState(() {
      _scale = (_startScale * d.scale).clamp(1.0, 8.0);
      final anchor = (_startFocal - _startPan) / _startScale;
      final pan = d.localFocalPoint - anchor * _scale;
      _pan = Offset(pan.dx.clamp(_canvas.width * (1 - _scale), 0), pan.dy.clamp(_canvas.height * (1 - _scale), 0));
    });
  }

  void _onEnd(ScaleEndDetails d) {
    if (_stroke == null) return;
    _stroke = null;
    _s.undone.clear();
    _setStrokes();
  }

  void _dot(TapUpDetails d) {
    if (!_painting || _s.preview == null) return;
    _s.strokes.add(_newStroke()..points.add(_toImage(d.localPosition)));
    _s.undone.clear();
    _setStrokes();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tool = _flow.tool;
    final ready = _s.preview != null && _s.mask != null;
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ready)
                LayoutBuilder(
                  builder: (context, box) {
                    _canvas = box.biggest;
                    return Semantics(
                      image: true,
                      label: l.preview,
                      child: GestureDetector(
                        dragStartBehavior: DragStartBehavior.down,
                        onScaleStart: _onStart,
                        onScaleUpdate: _onUpdate,
                        onScaleEnd: _onEnd,
                        onTapUp: _dot,
                        child: ClipRect(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _CutoutPainter(
                                session: _s,
                                fitted: _fitted,
                                scale: _scale,
                                pan: _pan,
                                background: _flow.options['background']! as String,
                                color: Color(_flow.options['color']! as int),
                                color2: Color(_flow.options['color2']! as int),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              if (_working != null)
                ColoredBox(
                  color: context.tone.page.withValues(alpha: ready ? 0.82 : 1),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CRing(
                            size: 148,
                            value: _progress,
                            color: context.tone.text,
                            track: context.tone.line,
                            child: GlyphLoop(tool: tool),
                          ),
                          const SizedBox(height: 18),
                          Text(_working!, textAlign: TextAlign.center, style: context.type.titleMedium),
                          if (ready)
                            TextButton(
                              onPressed: () {
                                if (_jobId case final id?) _engine.cancel(id);
                              },
                              child: Text(l.cancel),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_error != null && !ready)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Notice(
                      _error!.message(l),
                      icon: Icons.warning_amber_rounded,
                      action: BigButton(label: l.errRetry, color: tool.color, onTap: _cut),
                    ),
                  ),
                ),
              if (ready && _tab == _Tab.brush)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Row(
                    children: [
                      RoundIcon(
                        icon: Icons.undo_rounded,
                        label: l.bgUndo,
                        color: context.tone.card,
                        onTap: _s.strokes.isEmpty
                            ? null
                            : () {
                                _s.undone.add(_s.strokes.removeLast());
                                _setStrokes();
                              },
                      ),
                      const SizedBox(width: 8),
                      RoundIcon(
                        icon: Icons.redo_rounded,
                        label: l.bgRedo,
                        color: context.tone.card,
                        onTap: _s.undone.isEmpty
                            ? null
                            : () {
                                _s.strokes.add(_s.undone.removeLast());
                                _setStrokes();
                              },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (tab, label) in [
                        (_Tab.backdrop, l.bgTabBackdrop),
                        (_Tab.brush, l.bgTabBrush),
                        (_Tab.edge, l.bgTabEdge),
                      ])
                        Choice(label: label, selected: _tab == tab, color: tool.color, onTap: () => setState(() => _tab = tab)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: 118,
                    maxHeight: (MediaQuery.sizeOf(context).height * 0.3).clamp(118, 240),
                  ),
                  child: SingleChildScrollView(
                    child: switch (_tab) {
                      _Tab.backdrop => _backdrops(l),
                      _Tab.brush => _brushes(l),
                      _Tab.edge => _edges(l),
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _background(String kind, {Color? a, Color? b}) {
    final options = _flow.options;
    final clear = kind == 'transparent';
    // Nothing is transparent any more, so JPG becomes the smaller and more accepted choice.
    if (clear != (options['background'] == 'transparent')) options['format'] = clear ? 'png' : 'jpg';
    options['background'] = kind;
    if (a != null) options['color'] = a.toARGB32();
    if (b != null) options['color2'] = b.toARGB32();
    _flow.edit(() {});
    _s.changed();
  }

  Future<void> _photoBackdrop() async {
    final l = L10n.of(context);
    try {
      final picked = await _engine.pickImages(multiple: false);
      if (picked.isEmpty || !mounted) return;
      if (picked.single.error != null) {
        return toast(context, EngineError(picked.single.error!, picked.single.name).message(l));
      }
      final image = await loadImage(await _engine.thumbnail(picked.single.path, width: 1200));
      if (!mounted) return image.dispose();
      _s
        ..backdrop?.dispose()
        ..backdrop = image;
      _flow.options['image'] = picked.single.path;
      _background('image');
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(l));
    }
  }

  Widget _backdrops(L10n l) {
    final kind = _flow.options['background'];
    final color = _flow.options['color'];
    final format = _flow.options['format'];
    final gradients = [
      (l.gradSunset, const Color(0xFFFFC52E), const Color(0xFFFF7A66)),
      (l.gradSea, const Color(0xFFBDF3F6), const Color(0xFF6BA6FF)),
      (l.gradMint, const Color(0xFFFFFFFF), const Color(0xFF8DE5B8)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 8,
            children: [
              Swatch(
                label: l.bgTransparent,
                selected: kind == 'transparent',
                onTap: () => _background('transparent'),
                child: CustomPaint(painter: _Checker()),
              ),
              Swatch(
                label: l.bgPhoto,
                selected: kind == 'image',
                onTap: _photoBackdrop,
                child: ColoredBox(
                  color: context.tone.card,
                  child: _s.backdrop != null
                      ? RawImage(image: _s.backdrop, fit: BoxFit.cover)
                      : Icon(Icons.add_photo_alternate_rounded, color: context.tone.text),
                ),
              ),
              Swatch(
                label: l.bgBlur,
                selected: kind == 'blur',
                onTap: () => _background('blur'),
                child: RawImage(image: _s.blur, fit: BoxFit.cover),
              ),
              for (final (c, name) in namedColors(l))
                Swatch(
                  label: l.bgColor(name),
                  selected: kind == 'color' && color == c.toARGB32(),
                  onTap: () => _background('color', a: c),
                  child: ColoredBox(color: c),
                ),
              for (final (name, a, b) in gradients)
                Swatch(
                  label: l.bgGradient(name),
                  selected: kind == 'gradient' && color == a.toARGB32(),
                  onTap: () => _background('gradient', a: a, b: b),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in kind == 'transparent' ? ['png', 'webp'] : ['jpg', 'png', 'webp'])
                Choice(
                  label: f == 'webp' ? 'WebP' : f.toUpperCase(),
                  selected: format == f,
                  color: _flow.tool.color,
                  onTap: () => _flow.set('format', f),
                ),
            ],
          ),
        ),
        if (_s.reduced)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(l.bgReduced, style: context.type.bodySmall),
          ),
      ],
    );
  }

  Widget _brushes(L10n l) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_s.weak ? l.bgWeak : l.bgBrushHint, style: context.type.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (brush, label) in [(_Brush.erase, l.bgErase), (_Brush.restore, l.bgRestore), (_Brush.move, l.bgMove)])
              Choice(
                label: label,
                selected: _brush == brush,
                color: _flow.tool.color,
                onTap: () => setState(() => _brush = brush),
              ),
          ],
        ),
        Row(
          children: [
            Text(l.bgBrushSize, style: context.type.labelMedium),
            Expanded(
              child: Slider(
                value: _brushSize,
                min: 8,
                max: 90,
                semanticFormatterCallback: (v) => '${l.bgBrushSize} ${v.round()}',
                onChanged: (v) => setState(() => _brushSize = v),
              ),
            ),
            SizedBox.square(
              dimension: 46,
              child: Center(
                child: Container(
                  width: _brushSize / 2,
                  height: _brushSize / 2,
                  decoration: BoxDecoration(color: context.tone.text, shape: BoxShape.circle),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _edges(L10n l) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(l.bgSoftness, style: context.type.labelMedium),
            Expanded(
              child: Slider(
                value: _s.softness,
                divisions: 10,
                semanticFormatterCallback: (v) => '${l.bgSoftness} ${(v * 100).round()}%',
                onChanged: (v) => setState(() => _s.softness = v),
                onChangeEnd: _soften,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(l.bgModel, style: context.type.labelMedium),
            ),
            Choice(
              label: l.bgFast,
              selected: !_s.hd,
              color: _flow.tool.color,
              onTap: () {
                if (!_s.hd) return;
                _s.hd = false;
                _cut();
              },
            ),
            Choice(
              label: l.bgHd,
              pro: true,
              selected: _s.hd,
              color: _flow.tool.color,
              onTap: () {
                if (!_s.hd) _useHd();
              },
            ),
          ],
        ),
      ],
    ),
  );
}

/// The tool's own picture, looping on its colour while the ring around it fills.
class GlyphLoop extends StatelessWidget {
  const GlyphLoop({super.key, required this.tool});

  final Tool tool;

  @override
  Widget build(BuildContext context) => Container(
    width: 96,
    height: 96,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: tool.color, shape: BoxShape.circle),
    child: ToolGlyph(tool, size: 64, loop: true),
  );
}

void _checker(Canvas canvas, Rect r, double cell) {
  canvas.drawRect(r, Paint()..color = Colors.white);
  final grey = Paint()..color = const Color(0xFFD3D8EA);
  for (var y = 0; y * cell < r.height; y++) {
    for (var x = y % 2; x * cell < r.width; x += 2) {
      canvas.drawRect(Rect.fromLTWH(r.left + x * cell, r.top + y * cell, cell, cell).intersect(r), grey);
    }
  }
}

/// The usual sign for "nothing here", so the cut-out reads as transparent.
class _Checker extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _checker(canvas, Offset.zero & size, 8);

  @override
  bool shouldRepaint(_Checker old) => false;
}

class _CutoutPainter extends CustomPainter {
  _CutoutPainter({
    required this.session,
    required this.fitted,
    required this.scale,
    required this.pan,
    required this.background,
    required this.color,
    required this.color2,
  }) : super(repaint: session);

  final BgSession session;
  final Rect fitted;
  final double scale;
  final Offset pan;
  final String background;
  final Color color, color2;

  static final _smooth = Paint()..filterQuality = FilterQuality.medium;

  void _draw(Canvas canvas, ui.Image image, Rect to, Paint paint, {BoxFit fit = BoxFit.fill}) {
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final sizes = applyBoxFit(fit, size, to.size);
    canvas.drawImageRect(image, Alignment.center.inscribe(sizes.source, Offset.zero & size), to, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final photo = session.preview;
    final mask = session.mask;
    if (photo == null || mask == null) return;
    canvas.translate(pan.dx, pan.dy);
    canvas.scale(scale);
    final r = fitted;
    switch (background) {
      case 'color':
        canvas.drawRect(r, Paint()..color = color);
      case 'gradient':
        canvas.drawRect(r, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [color, color2]));
      case 'image' when session.backdrop != null:
        _draw(canvas, session.backdrop!, r, _smooth, fit: BoxFit.cover);
      case 'blur' when session.blur != null:
        _draw(canvas, session.blur!, r, _smooth);
      default:
        _checker(canvas, r, 12 / scale);
    }

    canvas.saveLayer(r, Paint());
    _draw(canvas, photo, r, _smooth);
    canvas.saveLayer(r, Paint()..blendMode = BlendMode.dstIn);
    _draw(canvas, mask, r, _smooth);
    for (final s in session.strokes) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s.width * r.width
        ..color = Colors.black
        ..blendMode = s.erase ? BlendMode.clear : BlendMode.srcOver;
      final points = [for (final p in s.points) r.topLeft + p * r.width];
      if (points.length == 1) {
        canvas.drawLine(points.first, points.first + const Offset(0.01, 0), paint);
      } else {
        canvas.drawPath(Path()..addPolygon(points, false), paint);
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CutoutPainter old) =>
      old.scale != scale ||
      old.pan != pan ||
      old.fitted != fitted ||
      old.background != background ||
      old.color != color ||
      old.color2 != color2 ||
      old.session != session;
}
