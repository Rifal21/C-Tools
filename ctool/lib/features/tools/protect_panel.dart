import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';

/// A stamp that says what the copy is for, and solid covers for data nobody needs to see.
class ProtectPanel extends StatefulWidget {
  const ProtectPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<ProtectPanel> createState() => _ProtectPanelState();
}

class _ProtectPanelState extends State<ProtectPanel> {
  late final _text = TextEditingController(text: widget.flow.options['text']! as String);
  bool _covering = false;
  int? _purpose;
  Offset? _from;
  Rect? _draft;

  FlowController get _flow => widget.flow;
  List<List<double>> get _boxes => _flow.options['boxes']! as List<List<double>>;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<String> _purposes(L10n l) => [l.prJob, l.prBank, l.prRent, l.prStay, l.prEvent];

  void _finishBox() {
    final r = _draft;
    setState(() {
      _from = null;
      _draft = null;
    });
    // A tap or a twitch is not a cover.
    if (r == null || r.width < 0.015 || r.height < 0.01) return;
    _flow.set('boxes', [
      ..._boxes,
      [r.left, r.top, r.right, r.bottom],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final o = _flow.options;
    final color = _flow.tool.color;
    final file = _flow.files.single;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      children: [
        if (!typing)
          Expanded(
            flex: 10,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Center(
                child: AspectRatio(
                  aspectRatio: (file.width ?? 1) / (file.height ?? 1),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.biggest;
                      Offset at(Offset p) => Offset((p.dx / size.width).clamp(0, 1), (p.dy / size.height).clamp(0, 1));
                      return GestureDetector(
                        onPanStart: !_covering ? null : (d) => _from = at(d.localPosition),
                        onPanUpdate: !_covering
                            ? null
                            : (d) => setState(() => _draft = Rect.fromPoints(_from ?? at(d.localPosition), at(d.localPosition))),
                        onPanEnd: !_covering ? null : (_) => _finishBox(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Preview(file.path, width: 1200, fit: BoxFit.fill),
                              CustomPaint(
                                painter: StampPainter(
                                  boxes: _boxes,
                                  draft: _draft,
                                  text: (o['text']! as String).trim(),
                                  opacity: o['opacity']! as double,
                                  size: o['size']! as double,
                                ),
                              ),
                            ],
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
                padding: EdgeInsets.fromLTRB(16, typing ? 16 : 0, 16, 22),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (on, label) in [(false, l.prStamp), (true, l.prCover)])
                              Choice(
                                label: label,
                                selected: _covering == on,
                                color: color,
                                onTap: () => setState(() => _covering = on),
                              ),
                          ],
                        ),
                      ),
                      if (_covering)
                        RoundIcon(
                          icon: Icons.undo_rounded,
                          label: l.prUndo,
                          color: context.tone.card,
                          onTap: _boxes.isEmpty ? null : () => _flow.set('boxes', _boxes.sublist(0, _boxes.length - 1)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_covering)
                    Text(l.prCoverHint, style: context.type.bodyMedium)
                  else ...[
                    Text(l.prUseFor, style: context.type.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (i, p) in _purposes(l).indexed)
                          Choice(
                            label: toBeginningOfSentenceCase(p, locale),
                            selected: _purpose == i,
                            color: color,
                            onTap: () {
                              _purpose = i;
                              _text.text = l.prSentence(DateFormat.yMMMd(locale).format(DateTime.now()), p);
                              _flow.set('text', _text.text);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _text,
                      maxLength: 80,
                      onChanged: (v) {
                        _purpose = null;
                        _flow.set('text', v);
                      },
                      decoration: InputDecoration(labelText: l.prText, counterText: ''),
                    ),
                    const SizedBox(height: 10),
                    _slider(l.prOpacity, 'opacity', 0.2, 0.9),
                    _slider(l.prSize, 'size', 0.025, 0.08),
                  ],
                  const SizedBox(height: 10),
                  Text(l.prNote, style: context.type.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _slider(String label, String key, double min, double max) => Row(
    children: [
      SizedBox(width: 108, child: Text(label, style: context.type.labelMedium)),
      Expanded(
        child: Slider(
          value: _flow.options[key]! as double,
          min: min,
          max: max,
          semanticFormatterCallback: (v) => '$label ${((v - min) / (max - min) * 100).round()}%',
          onChanged: (v) => _flow.set(key, v),
        ),
      ),
    ],
  );
}

/// Same rows, angle and spacing as ProtectEngine.stamp on the native side.
class StampPainter extends CustomPainter {
  StampPainter({required this.boxes, required this.text, required this.opacity, required this.size, this.draft});

  final List<List<double>> boxes;
  final Rect? draft;
  final String text;
  final double opacity, size;

  @override
  void paint(Canvas canvas, Size area) {
    Rect place(Rect r) => Rect.fromLTRB(r.left * area.width, r.top * area.height, r.right * area.width, r.bottom * area.height);
    for (final b in boxes) {
      canvas.drawRect(place(Rect.fromLTRB(b[0], b[1], b[2], b[3])), Paint()..color = Colors.black);
    }
    if (draft case final d?) {
      canvas.drawRect(place(d), Paint()..color = Colors.black.withValues(alpha: 0.7));
      canvas.drawRect(
        place(d),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Hue.sun,
      );
    }
    if (text.isEmpty) return;
    final em = size * area.width;
    TextPainter row(Paint paint) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w700, fontSize: em, height: 1, foreground: paint),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final edge = row(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = em * 0.12
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.black.withValues(alpha: opacity),
    );
    final fill = row(Paint()..color = Colors.white.withValues(alpha: opacity));
    final step = fill.width + em * 1.6;
    final reach = math.sqrt(area.width * area.width + area.height * area.height) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & area);
    canvas.translate(area.width / 2, area.height / 2);
    canvas.rotate(-28 * math.pi / 180);
    var line = 0;
    for (var y = -reach; y < reach + em * 3.2; y += em * 3.2) {
      for (var x = -reach - (line.isEven ? 0 : step / 2); x < reach; x += step) {
        edge.paint(canvas, Offset(x, y - em * 0.8));
        fill.paint(canvas, Offset(x, y - em * 0.8));
      }
      line++;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StampPainter old) => true;
}
