import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';

/// Mark the card's corners on each photo; the engine straightens it to its real size.
class CardPanel extends StatefulWidget {
  const CardPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<CardPanel> createState() => _CardPanelState();
}

class _CardPanelState extends State<CardPanel> {
  int _side = 0;
  int? _grab;

  FlowController get _flow => widget.flow;
  List<List<double>> get _corners => _flow.options['corners']! as List<List<double>>;

  /// A card-shaped frame in the middle, which is where people aim.
  static List<double> guess(int w, int h) {
    const shape = 85.6 / 53.98;
    var fw = 0.86, fh = fw * w / shape / h;
    if (fh > 0.86) {
      fh = 0.86;
      fw = fh * h * shape / w;
    }
    final l = (1 - fw) / 2, t = (1 - fh) / 2;
    return [l, t, l + fw, t, l + fw, t + fh, l, t + fh];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fill());
  }

  void _fill() {
    if (!mounted || _corners.length == _flow.files.length) return;
    _flow.set('corners', [
      for (final (i, f) in _flow.files.indexed)
        if (i < _corners.length) _corners[i] else guess(f.width ?? 1, f.height ?? 1),
    ]);
  }

  Future<void> _addBack() async {
    final picked = await _flow.collect!();
    if (picked.isEmpty || !mounted) return;
    _flow.addFiles(picked);
    _fill();
    setState(() => _side = 1);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final color = _flow.tool.color;
    final file = _flow.files[_side.clamp(0, _flow.files.length - 1)];
    final ready = _corners.length == _flow.files.length;
    return Column(
      children: [
        Expanded(
          flex: 12,
          child: Padding(
            // Room around the photo, so a corner at its very edge can still be grabbed.
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 18),
            child: Center(
              child: AspectRatio(
                aspectRatio: (file.width ?? 1) / (file.height ?? 1),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = box.biggest;
                    final q = ready ? _corners[_side] : guess(file.width ?? 1, file.height ?? 1);
                    Offset at(int i) => Offset(q[i * 2] * size.width, q[i * 2 + 1] * size.height);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanDown: (d) {
                        var best = 0;
                        for (var i = 1; i < 4; i++) {
                          if ((at(i) - d.localPosition).distance < (at(best) - d.localPosition).distance) best = i;
                        }
                        setState(() => _grab = (at(best) - d.localPosition).distance < 90 ? best : null);
                      },
                      onPanUpdate: (d) {
                        final i = _grab;
                        if (i == null || !ready) return;
                        // Several moves can arrive before the next frame; each must build on the last.
                        final next = [..._corners[_side]];
                        next[i * 2] = (next[i * 2] + d.delta.dx / size.width).clamp(0.0, 1.0);
                        next[i * 2 + 1] = (next[i * 2 + 1] + d.delta.dy / size.height).clamp(0.0, 1.0);
                        _flow.set('corners', [..._corners]..[_side] = next);
                      },
                      onPanEnd: (_) => setState(() => _grab = null),
                      child: Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          Preview(file.path, width: 1200, fit: BoxFit.fill),
                          CustomPaint(painter: _CornerPainter([for (var i = 0; i < 4; i++) at(i)], color, _grab)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 9,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < _flow.files.length; i++)
                        Choice(
                          label: i == 0 ? l.cdFront : l.cdBack,
                          selected: _side == i,
                          color: color,
                          onTap: () => setState(() => _side = i),
                        ),
                      if (_flow.files.length == 1)
                        TextButton.icon(onPressed: _addBack, icon: const Icon(Icons.add_rounded), label: Text(l.cdAddBack)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(l.cdHint, style: context.type.bodyMedium),
                  OptionGroup(
                    label: l.cdCopies,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final n in const [1, 2, 3, 4])
                          Choice(
                            label: '$n',
                            selected: _flow.options['copies'] == n,
                            color: color,
                            onTap: () => _flow.set('copies', n),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: context.tone.card,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      value: _flow.options['gray'] == true,
                      onChanged: (v) => _flow.set('gray', v),
                      contentPadding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
                      title: Text(l.cdGray, style: context.type.titleSmall),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(l.cdPrintNote, style: context.type.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter(this.points, this.color, this.grab);

  final List<Offset> points;
  final Color color;
  final int? grab;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = Path()..addPolygon(points, true);
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), shape),
      Paint()..color = const Color(0x9914183A),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final (i, p) in points.indexed) {
      // A ring while dragging, so the corner underneath stays visible.
      final held = i == grab;
      canvas.drawCircle(
        p,
        held ? 24 : 12,
        Paint()
          ..style = held ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 3
          ..color = color,
      );
      canvas.drawCircle(
        p,
        held ? 26 : 12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Hue.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => true;
}
