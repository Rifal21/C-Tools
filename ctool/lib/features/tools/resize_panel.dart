import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';

/// IMG-03. The crop frame on top, the exact output size below.
class ResizePanel extends StatefulWidget {
  const ResizePanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<ResizePanel> createState() => _ResizePanelState();
}

enum _Mode { pixels, percent, preset }

class _ResizePanelState extends State<ResizePanel> {
  final _width = TextEditingController();
  final _height = TextEditingController();
  _Mode _mode = _Mode.pixels;
  bool _lock = true;
  bool _typed = false;
  double _percent = 100;
  String _ratio = 'free';
  String? _preset;
  Rect _crop = const Rect.fromLTRB(0, 0, 1, 1);

  static const _ratios = {'1:1': 1.0, '4:3': 4 / 3, '3:4': 3 / 4, '16:9': 16 / 9};

  FlowController get _flow => widget.flow;
  int get _turns => ((_flow.options['rotate'] as int?) ?? 0) ~/ 90;
  bool get _sideways => _turns.isOdd;
  int get _imageW => (_sideways ? _flow.files.single.height : _flow.files.single.width) ?? 1;
  int get _imageH => (_sideways ? _flow.files.single.width : _flow.files.single.height) ?? 1;
  int get _cropW => math.max(1, (_crop.width * _imageW).round());
  int get _cropH => math.max(1, (_crop.height * _imageH).round());

  @override
  void initState() {
    super.initState();
    // Coming back from a cancelled job: pick up where the user left off.
    if (_flow.options['crop'] case final List<Object?> c) {
      final v = c.cast<double>();
      _crop = Rect.fromLTRB(v[0], v[1], v[2], v[3]);
    }
    final w = _flow.options['width'] as int?;
    final h = _flow.options['height'] as int?;
    if (w != null && h != null) {
      _typed = true;
      _lock = (w / h - _cropW / _cropH).abs() < 0.02;
      _width.text = '$w';
      _height.text = '$h';
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  @override
  void dispose() {
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  /// Recomputes the output size from the crop and writes everything to the job options.
  void _sync({bool fromHeight = false}) {
    if (!mounted) return;
    int? w;
    int? h;
    switch (_mode) {
      case _Mode.percent:
        w = math.max(1, (_cropW * _percent / 100).round());
        h = math.max(1, (_cropH * _percent / 100).round());
      case _Mode.preset when _preset != null:
        final (_, pw, ph) = _presets(L10n.of(context)).firstWhere((p) => '${p.$2}x${p.$3}' == _preset);
        w = pw;
        h = ph;
      default:
        if (!_typed) {
          w = _cropW;
          h = _cropH;
        } else {
          w = int.tryParse(_width.text);
          h = int.tryParse(_height.text);
          if (_lock && fromHeight && h != null) w = math.max(1, (h * _cropW / _cropH).round());
          if (_lock && !fromHeight && w != null) h = math.max(1, (w * _cropH / _cropW).round());
        }
    }
    void show(TextEditingController c, int? v) {
      final text = v == null ? '' : '$v';
      if (c.text != text) c.text = text;
    }

    if (_mode != _Mode.pixels || !_typed || !fromHeight) show(_height, h);
    if (_mode != _Mode.pixels || !_typed || fromHeight) show(_width, w);
    setState(() {});
    _flow.edit(() {
      _flow.options['crop'] = [_crop.left, _crop.top, _crop.right, _crop.bottom];
      _flow.options['width'] = w;
      _flow.options['height'] = h;
    });
  }

  double? get _aspect {
    if (_mode == _Mode.preset && _preset != null) {
      final p = _preset!.split('x').map(int.parse).toList();
      return p[0] / p[1];
    }
    return _ratios[_ratio];
  }

  void _fitCrop() {
    final a = _aspect;
    if (a == null) return;
    final n = a * _imageH / _imageW;
    final w = n > 1 ? 1.0 : n;
    final h = n > 1 ? 1 / n : 1.0;
    _crop = Rect.fromCenter(center: const Offset(0.5, 0.5), width: w, height: h);
  }

  List<(String, int, int)> _presets(L10n l) => [
    (l.presetSquare, 1080, 1080),
    (l.presetFeed, 1080, 1350),
    (l.presetStory, 1080, 1920),
    (l.presetMarket, 1200, 1200),
    (l.presetWide, 1920, 1080),
  ];

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final color = _flow.tool.color;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final w = _flow.options['width'] as int?;
    final h = _flow.options['height'] as int?;
    final number = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)];
    return Column(
      children: [
        if (!typing)
          Expanded(
            flex: 10,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
              child: _CropBox(
                path: _flow.files.single.path,
                turns: _turns,
                imageRatio: _imageW / _imageH,
                aspect: _aspect,
                crop: _crop,
                color: color,
                onChanged: (r) {
                  _crop = r;
                  _sync();
                },
              ),
            ),
          ),
        Expanded(
          flex: 11,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(w == null || h == null ? '' : l.resizeOut(h, w), style: context.type.titleMedium)),
                      RoundIcon(
                        icon: Icons.rotate_90_degrees_cw_rounded,
                        label: l.cropRotate,
                        color: context.tone.card,
                        onTap: () {
                          _flow.options['rotate'] = ((_turns + 1) % 4) * 90;
                          _crop = const Rect.fromLTRB(0, 0, 1, 1);
                          _typed = false;
                          _fitCrop();
                          _sync();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (mode, label) in [
                        (_Mode.pixels, l.resizePixels),
                        (_Mode.percent, l.resizePercent),
                        (_Mode.preset, l.resizePreset),
                      ])
                        Choice(
                          label: label,
                          selected: _mode == mode,
                          color: color,
                          onTap: () {
                            _mode = mode;
                            _typed = false;
                            if (mode == _Mode.preset) _preset ??= '1080x1080';
                            _fitCrop();
                            _sync();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  switch (_mode) {
                    _Mode.pixels => Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _width,
                            keyboardType: TextInputType.number,
                            inputFormatters: number,
                            style: context.type.titleLarge,
                            decoration: InputDecoration(labelText: l.resizeWidth),
                            onChanged: (_) {
                              _typed = true;
                              _sync();
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Semantics(
                            toggled: _lock,
                            child: RoundIcon(
                              icon: _lock ? Icons.link_rounded : Icons.link_off_rounded,
                              label: l.resizeLock,
                              color: _lock ? color : null,
                              iconColor: _lock ? Hue.ink : null,
                              onTap: () {
                                _lock = !_lock;
                                _sync();
                              },
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _height,
                            keyboardType: TextInputType.number,
                            inputFormatters: number,
                            style: context.type.titleLarge,
                            decoration: InputDecoration(labelText: l.resizeHeight),
                            onChanged: (_) {
                              _typed = true;
                              _sync(fromHeight: true);
                            },
                          ),
                        ),
                      ],
                    ),
                    _Mode.percent => Row(
                      children: [
                        Expanded(
                          child: Slider(
                            value: _percent,
                            min: 5,
                            max: 200,
                            divisions: 39,
                            label: '${_percent.round()}%',
                            onChanged: (v) {
                              _percent = v;
                              _sync();
                            },
                          ),
                        ),
                        SizedBox(
                          width: 72,
                          child: Text('${_percent.round()}%', textAlign: TextAlign.end, style: context.type.titleLarge),
                        ),
                      ],
                    ),
                    _Mode.preset => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, pw, ph) in _presets(l))
                          Choice(
                            label: '$label $pw x $ph',
                            selected: _preset == '${pw}x$ph',
                            color: color,
                            onTap: () {
                              _preset = '${pw}x$ph';
                              _fitCrop();
                              _sync();
                            },
                          ),
                      ],
                    ),
                  },
                  if (_mode != _Mode.preset)
                    OptionGroup(
                      label: l.cropRatio,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final r in ['free', ..._ratios.keys])
                            Choice(
                              label: r == 'free' ? l.cropFree : r,
                              selected: _ratio == r,
                              color: color,
                              onTap: () {
                                _ratio = r;
                                if (r == 'free') _crop = const Rect.fromLTRB(0, 0, 1, 1);
                                _fitCrop();
                                _sync();
                              },
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CropBox extends StatefulWidget {
  const _CropBox({
    required this.path,
    required this.turns,
    required this.imageRatio,
    required this.aspect,
    required this.crop,
    required this.color,
    required this.onChanged,
  });

  final String path;
  final int turns;
  final double imageRatio;
  final double? aspect;
  final Rect crop;
  final Color color;
  final ValueChanged<Rect> onChanged;

  @override
  State<_CropBox> createState() => _CropBoxState();
}

class _CropBoxState extends State<_CropBox> {
  /// Which sides move: -1 left or top, 1 right or bottom, 0 neither. (0, 0) moves the frame.
  (int, int)? _grab;

  /// The frame as of the last move. `widget.crop` only catches up on the next frame, and several
  /// moves can arrive before that.
  late Rect _now;

  void _start(Offset at, Size size) {
    _now = widget.crop;
    final r = Rect.fromLTRB(
      widget.crop.left * size.width,
      widget.crop.top * size.height,
      widget.crop.right * size.width,
      widget.crop.bottom * size.height,
    );
    const reach = 34.0;
    int side(double v, double lo, double hi) {
      final a = (v - lo).abs(), b = (v - hi).abs();
      if (math.min(a, b) > reach) return 0;
      return a < b ? -1 : 1;
    }

    final x = side(at.dx, r.left, r.right);
    final y = side(at.dy, r.top, r.bottom);
    // With a fixed ratio only corners resize; a side on its own would break the ratio.
    _grab = widget.aspect != null && (x == 0 || y == 0) ? (0, 0) : (x, y);
    if (_grab == (0, 0) && !r.inflate(reach).contains(at)) _grab = null;
  }

  void _drag(Offset delta, Size size) {
    final grab = _grab;
    if (grab == null) return;
    final dx = delta.dx / size.width;
    final dy = delta.dy / size.height;
    final c = _now;
    final (x, y) = grab;
    if (x == 0 && y == 0) {
      final ox = dx.clamp(-c.left, 1 - c.right);
      final oy = dy.clamp(-c.top, 1 - c.bottom);
      return _report(c.shift(Offset(ox, oy)));
    }
    const least = 0.04;
    var l = c.left, t = c.top, r = c.right, b = c.bottom;
    if (x < 0) l = (l + dx).clamp(0, r - least);
    if (x > 0) r = (r + dx).clamp(l + least, 1);
    if (y < 0) t = (t + dy).clamp(0, b - least);
    if (y > 0) b = (b + dy).clamp(t + least, 1);
    if (widget.aspect case final a?) {
      final n = a / widget.imageRatio;
      final roomH = y < 0 ? c.bottom : 1 - c.top;
      final w = math.min(r - l, roomH * n);
      final h = w / n;
      if (x < 0) l = r - w;
      if (x > 0) r = l + w;
      if (y < 0) t = b - h;
      if (y > 0) b = t + h;
    }
    _report(Rect.fromLTRB(l, t, r, b));
  }

  void _report(Rect r) {
    _now = r;
    widget.onChanged(r);
  }

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: widget.imageRatio,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          return Semantics(
            label: L10n.of(context).cropArea,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => _start(d.localPosition, size),
              onPanUpdate: (d) => _drag(d.delta, size),
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  Preview(widget.path, width: 1000, fit: BoxFit.fill, turns: widget.turns),
                  CustomPaint(painter: _CropPainter(widget.crop, widget.color)),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.crop, this.color);

  final Rect crop;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(crop.left * size.width, crop.top * size.height, crop.right * size.width, crop.bottom * size.height);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(r),
      Paint()..color = const Color(0xA614183A),
    );
    final thin = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(Offset(r.left + r.width * i / 3, r.top), Offset(r.left + r.width * i / 3, r.bottom), thin);
      canvas.drawLine(Offset(r.left, r.top + r.height * i / 3), Offset(r.right, r.top + r.height * i / 3), thin);
    }
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final dot = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 22, height: 22), const Radius.circular(7));
      canvas.drawRRect(dot, Paint()..color = color);
      canvas.drawRRect(
        dot,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Hue.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.crop != crop || old.color != color;
}
