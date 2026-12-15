import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'bg_editor.dart';

/// DOC-11. Page by page: pick a saved signature, then drag it where it belongs.
class SignPanel extends ConsumerStatefulWidget {
  const SignPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  ConsumerState<SignPanel> createState() => _SignPanelState();
}

class _SignPanelState extends ConsumerState<SignPanel> {
  late final Engine _engine = ref.read(engineProvider);
  List<String>? _saved;
  String _dir = '';
  int _page = 1;
  int? _active;
  double _pageRatio = 1.414;
  double _pinchStart = 0;

  /// Width divided by height of each signature picture.
  final _shapes = <String, double>{};

  FlowController get _flow => widget.flow;
  List<Map<String, Object?>> get _marks => _flow.options['marks']! as List<Map<String, Object?>>;
  int get _count => _flow.files.single.pages ?? 1;

  @override
  void initState() {
    super.initState();
    _load();
    _measure();
  }

  Future<void> _load() async {
    final s = await _engine.signatures();
    for (final f in s.files) {
      await _shape(f);
    }
    if (!mounted) return;
    setState(() {
      _dir = s.dir;
      _saved = s.files;
    });
  }

  Future<double> _shape(String path) async {
    if (_shapes[path] case final known?) return known;
    final image = await loadImage(path);
    final ratio = image.width / image.height;
    image.dispose();
    return _shapes[path] = ratio;
  }

  /// The page picture carries its own proportions, rotation included.
  Future<void> _measure() async {
    final page = _page;
    try {
      final image = await loadImage(await _engine.thumbnail(_flow.files.single.path, page: page - 1, width: 1000));
      final ratio = image.height / image.width;
      image.dispose();
      if (mounted && page == _page) setState(() => _pageRatio = ratio);
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(L10n.of(context)));
    }
  }

  void _go(int page) {
    setState(() {
      _page = page;
      _active = null;
    });
    _measure();
  }

  void _add(String path) {
    const w = 0.34;
    final h = w / _shapes[path]! / _pageRatio;
    // Bottom right, where letters are usually signed.
    final mark = <String, Object?>{'page': _page, 'image': path, 'x': 0.56, 'y': (0.82 - h).clamp(0.0, 1 - h), 'w': w};
    _active = _marks.length;
    _flow.set('marks', [..._marks, mark]);
  }

  void _change(int i, {double dx = 0, double dy = 0, double? width}) {
    final m = {..._marks[i]};
    final shape = _shapes[m['image']]!;
    final w = (width ?? m['w']! as double).clamp(0.08, 0.95);
    final h = w / shape / _pageRatio;
    m['w'] = w;
    m['x'] = ((m['x']! as double) + dx).clamp(0.0, 1 - w);
    m['y'] = ((m['y']! as double) + dy).clamp(0.0, h >= 1 ? 0.0 : 1 - h);
    _flow.set('marks', [..._marks]..[i] = m);
  }

  void _remove(int i) {
    _active = null;
    _flow.set('marks', [..._marks]..removeAt(i));
  }

  Future<void> _draw() async {
    final png = await Navigator.push(
      context,
      MaterialPageRoute<List<int>>(builder: (_) => SignaturePad(color: _flow.tool.color)),
    );
    if (png == null) return;
    final file = File('$_dir/${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(png);
    await _keep(file.path);
  }

  Future<void> _fromPaper() async {
    final l = L10n.of(context);
    try {
      final picked = await _engine.takePhoto();
      if (picked.isEmpty) return;
      await _keep(await _engine.signaturePhoto(picked.single.path));
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(l), lift: 84);
    }
  }

  Future<void> _keep(String path) async {
    await _shape(path);
    if (!mounted) return;
    setState(() => _saved = [path, ...?_saved]);
    _add(path);
  }

  Future<void> _forget(String path) async {
    final l = L10n.of(context);
    if (!await confirm(context, title: l.sgDeleteTitle, body: l.sgDeleteBody, yes: l.delete, no: l.cancel)) return;
    _flow.set('marks', [
      for (final m in _marks)
        if (m['image'] != path) m,
    ]);
    await File(path).delete();
    if (mounted) {
      setState(() {
        _active = null;
        _saved = [
          for (final s in _saved!)
            if (s != path) s,
        ];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1 / _pageRatio,
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    onTap: () => setState(() => _active = null),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: Colors.white,
                          child: Preview(_flow.files.single.path, page: _page - 1, width: 1000, fit: BoxFit.fill),
                        ),
                        for (final (i, m) in _marks.indexed)
                          if (m['page'] == _page) _mark(i, m, box.biggest, l),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_count > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundIcon(icon: Icons.chevron_left_rounded, label: l.sgPrev, onTap: _page > 1 ? () => _go(_page - 1) : null),
              Text(l.sgPageOf(_count, _page), style: context.type.labelLarge),
              RoundIcon(icon: Icons.chevron_right_rounded, label: l.sgNext, onTap: _page < _count ? () => _go(_page + 1) : null),
            ],
          ),
        SizedBox(
          height: 84,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            children: [
              for (final (i, path) in (_saved ?? const <String>[]).indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Squish(
                    color: Colors.white,
                    radius: 16,
                    border: BorderSide(color: context.tone.line, width: 1.5),
                    label: l.sgAdd(i + 1),
                    onTap: () => _add(path),
                    onLongPress: () => _forget(path),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(width: 104, child: Image.file(File(path), fit: BoxFit.contain)),
                    ),
                  ),
                ),
              _tile(l.sgDraw, Icons.draw_rounded, _saved == null ? null : _draw),
              _tile(l.sgPhoto, Icons.photo_camera_rounded, _saved == null ? null : _fromPaper),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Text(l.sgNote, textAlign: TextAlign.center, style: context.type.bodySmall),
        ),
      ],
    );
  }

  Widget _tile(String label, IconData icon, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Squish(
      color: _flow.tool.color,
      radius: 16,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(icon, color: Hue.ink, size: 22),
            const SizedBox(width: 8),
            capText(Text(label, style: context.type.labelLarge!.copyWith(color: Hue.ink))),
          ],
        ),
      ),
    ),
  );

  Widget _mark(int i, Map<String, Object?> m, Size area, L10n l) {
    final w = (m['w']! as double) * area.width;
    final h = w / _shapes[m['image']]!;
    final on = _active == i;
    const knob = 44.0;
    return Positioned(
      left: (m['x']! as double) * area.width - knob / 2,
      top: (m['y']! as double) * area.height - knob / 2,
      width: w + knob,
      height: h + knob,
      child: Semantics(
        container: true,
        label: l.sgMark,
        customSemanticsActions: {
          CustomSemanticsAction(label: l.sgBigger): () => _change(i, width: (m['w']! as double) * 1.15),
          CustomSemanticsAction(label: l.sgSmaller): () => _change(i, width: (m['w']! as double) / 1.15),
          CustomSemanticsAction(label: l.sgRemove): () => _remove(i),
        },
        child: Stack(
          children: [
            Positioned.fill(
              left: knob / 2,
              top: knob / 2,
              right: knob / 2,
              bottom: knob / 2,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _active = i),
                onScaleStart: (_) {
                  setState(() => _active = i);
                  _pinchStart = m['w']! as double;
                },
                onScaleUpdate: (d) => _change(
                  i,
                  dx: d.focalPointDelta.dx / area.width,
                  dy: d.focalPointDelta.dy / area.height,
                  width: d.pointerCount > 1 ? _pinchStart * d.scale : null,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: on ? const Color(0xFF0B5ED7) : Colors.transparent, width: 2),
                  ),
                  child: Image.file(File(m['image']! as String), fit: BoxFit.fill, gaplessPlayback: true),
                ),
              ),
            ),
            if (on) ...[
              Positioned(right: 0, top: 0, child: _knob(Icons.close_rounded, l.sgRemove, onTap: () => _remove(i))),
              Positioned(
                right: 0,
                bottom: 0,
                child: _knob(
                  Icons.open_in_full_rounded,
                  l.sgBigger,
                  onDrag: (d) => _change(i, width: (m['w']! as double) + d.dx / area.width),
                  onTap: () => _change(i, width: (m['w']! as double) * 1.15),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _knob(IconData icon, String label, {required VoidCallback onTap, void Function(Offset delta)? onDrag}) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onPanUpdate: onDrag == null ? null : (d) => onDrag(d.delta),
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: Color(0xFF0B5ED7), shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

/// A sheet to sign on. The line thins out as the finger speeds up, like a real pen.
class SignaturePad extends StatefulWidget {
  const SignaturePad({super.key, required this.color});

  final Color color;

  @override
  State<SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<SignaturePad> {
  final _strokes = <List<(Offset, double)>>[];
  Color _ink = Hue.ink;
  static const _blue = Color(0xFF0B3FA8);

  void _point(Offset p) {
    final s = _strokes.last;
    if (s.isEmpty) {
      s.add((p, 4.5));
    } else {
      final (last, width) = s.last;
      final speed = (p - last).distance;
      if (speed < 1) return;
      // Eased, so the width never jumps between two points.
      s.add((p, width * 0.75 + (6.2 - speed * 0.16).clamp(2.2, 6.2) * 0.25));
    }
    setState(() {});
  }

  Future<void> _finish() async {
    var r = Rect.fromCircle(center: _strokes.first.first.$1, radius: 1);
    for (final s in _strokes) {
      for (final (p, _) in s) {
        r = r.expandToInclude(Rect.fromCircle(center: p, radius: 6));
      }
    }
    const scale = 3.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..translate(-r.left, -r.top);
    _InkPainter(_strokes, _ink).paint(canvas, r.size);
    final image = await recorder.endRecording().toImage((r.width * scale).ceil(), (r.height * scale).ceil());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (mounted) Navigator.pop(context, data!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final empty = _strokes.every((s) => s.length < 3);
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top + 6, 14, 12),
            child: Row(
              children: [
                RoundIcon(icon: Icons.arrow_back_rounded, label: l.back, iconColor: Hue.ink, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 4),
                Expanded(
                  child: capText(Text(l.sgPad, style: context.type.titleLarge!.copyWith(color: Hue.ink))),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Semantics(
                label: l.sgPad,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: ColoredBox(
                    color: Colors.white,
                    // Raw pointer events: a drag recogniser would swallow the first few millimetres.
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) {
                        _strokes.add([]);
                        _point(e.localPosition);
                      },
                      onPointerMove: (e) => _point(e.localPosition),
                      child: CustomPaint(size: Size.infinite, painter: _InkPainter(_strokes, _ink, line: true)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 14 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final (c, label) in [(Hue.ink, l.sgBlack), (_blue, l.sgBlue)])
                      Choice(label: label, selected: _ink == c, color: widget.color, onTap: () => setState(() => _ink = c)),
                    TextButton.icon(
                      onPressed: _strokes.isEmpty ? null : () => setState(_strokes.clear),
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: Text(l.sgClear),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                BigButton(label: l.sgUse, color: widget.color, onTap: empty ? null : _finish),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.strokes, this.ink, {this.line = false});

  final List<List<(Offset, double)>> strokes;
  final Color ink;
  final bool line;

  @override
  void paint(Canvas canvas, Size size) {
    if (line) {
      final y = size.height * 0.68;
      canvas.drawLine(
        Offset(24, y),
        Offset(size.width - 24, y),
        Paint()
          ..color = const Color(0xFFC9D0EA)
          ..strokeWidth = 2,
      );
    }
    final paint = Paint()
      ..color = ink
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      for (var i = 1; i < s.length; i++) {
        final before = s[i > 1 ? i - 2 : 0].$1;
        final a = s[i - 1].$1;
        final b = s[i].$1;
        // Through the midpoints, so corners come out round.
        canvas.drawPath(
          Path()
            ..moveTo((before.dx + a.dx) / 2, (before.dy + a.dy) / 2)
            ..quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2),
          paint..strokeWidth = s[i].$2,
        );
      }
      if (s.length > 1) canvas.drawLine((s[s.length - 2].$1 + s.last.$1) / 2, s.last.$1, paint..strokeWidth = s.last.$2);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => true;
}
