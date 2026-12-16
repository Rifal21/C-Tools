import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'bg_editor.dart';

/// DOC-09 and DOC-10, with the first affected page as a live preview.
class StampPanel extends ConsumerStatefulWidget {
  const StampPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  ConsumerState<StampPanel> createState() => _StampPanelState();
}

class _StampPanelState extends ConsumerState<StampPanel> {
  late final _mark = TextEditingController(text: widget.flow.options['watermark']! as String);
  late final _from = TextEditingController(text: '${widget.flow.options['from_page'] ?? 1}');
  late final _first = TextEditingController(text: '${widget.flow.options['first_number'] ?? 1}');
  double _ratio = 1.414;
  int _measured = 0;

  FlowController get _flow => widget.flow;
  int get _count => _flow.files.single.pages ?? 1;
  int get _page => ((_flow.options['from_page'] as int?) ?? 1).clamp(1, _count);

  @override
  void dispose() {
    _mark.dispose();
    _from.dispose();
    _first.dispose();
    super.dispose();
  }

  Future<void> _measure(int page) async {
    _measured = page;
    try {
      final image = await loadImage(
        await ref.read(engineProvider).thumbnail(_flow.files.single.path, page: page - 1, width: 900),
      );
      final ratio = image.height / image.width;
      image.dispose();
      if (mounted && page == _measured) setState(() => _ratio = ratio);
    } on EngineError catch (_) {
      // The preview keeps the usual A4 shape.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final o = _flow.options;
    final color = _flow.tool.color;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final page = _page;
    if (_measured != page) WidgetsBinding.instance.addPostFrameCallback((_) => _measure(page));
    final numbers = o['numbers'] == true;
    Widget chips(String key, List<(String, String)> values) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label) in values)
          Choice(label: label, selected: o[key] == v, color: color, onTap: () => _flow.set(key, v)),
      ],
    );
    Widget number(TextEditingController c, String key, String label) => Expanded(
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
        decoration: InputDecoration(labelText: label),
        onChanged: (v) => _flow.set(key, int.tryParse(v)),
      ),
    );
    return Column(
      children: [
        if (!typing)
          Expanded(
            flex: 10,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1 / _ratio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Colors.white,
                        child: Preview(_flow.files.single.path, page: page - 1, width: 900, fit: BoxFit.fill),
                      ),
                      CustomPaint(
                        painter: PageStampPainter(
                          watermark: (o['watermark']! as String).trim(),
                          diagonal: o['direction'] == 'diagonal',
                          opacity: o['opacity']! as double,
                          number: numbers
                              ? pageNumber(
                                  o['format']! as String,
                                  o['first_number'] as int? ?? 1,
                                  _count - page + (o['first_number'] as int? ?? 1),
                                )
                              : null,
                          position: o['position']! as String,
                        ),
                      ),
                    ],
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
                padding: EdgeInsets.fromLTRB(16, typing ? 16 : 0, 16, 24),
                children: [
                  Material(
                    color: context.tone.card,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      value: numbers,
                      onChanged: (v) => _flow.set('numbers', v),
                      contentPadding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
                      title: Text(l.stNumbers, style: context.type.titleSmall),
                    ),
                  ),
                  if (numbers) ...[
                    OptionGroup(
                      label: l.stFormat,
                      child: chips('format', [
                        ('plain', '1'),
                        ('of', '1 / $_count'),
                        ('page', l.stPageWord),
                        ('roman', 'i, ii, iii'),
                      ]),
                    ),
                    OptionGroup(
                      label: l.stPosition,
                      child: chips('position', [
                        ('bottom_center', l.stBottomCenter),
                        ('bottom_right', l.stBottomRight),
                        ('top_right', l.stTopRight),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        number(_from, 'from_page', l.stFrom),
                        const SizedBox(width: 10),
                        number(_first, 'first_number', l.stFirst),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    controller: _mark,
                    maxLength: 40,
                    onChanged: (v) => _flow.set('watermark', v),
                    decoration: InputDecoration(labelText: l.stMark, hintText: l.stMarkHint, counterText: ''),
                  ),
                  if ((o['watermark']! as String).trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    chips('direction', [('diagonal', l.stDiagonal), ('flat', l.stFlat)]),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(l.stStrength, style: context.type.labelMedium),
                        Expanded(
                          child: Slider(
                            value: o['opacity']! as double,
                            min: 0.06,
                            max: 0.5,
                            semanticFormatterCallback: (v) => '${l.stStrength} ${(v * 100).round()}%',
                            onChanged: (v) => _flow.set('opacity', v),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Mirrors StampEngine.number on the native side.
String pageNumber(String format, int n, int last) => switch (format) {
  'of' => '$n / $last',
  'page' => 'Halaman $n',
  'roman' => roman(n),
  _ => '$n',
};

String roman(int n) {
  const steps = [
    (1000, 'm'),
    (900, 'cm'),
    (500, 'd'),
    (400, 'cd'),
    (100, 'c'),
    (90, 'xc'),
    (50, 'l'),
    (40, 'xl'),
    (10, 'x'),
    (9, 'ix'),
    (5, 'v'),
    (4, 'iv'),
    (1, 'i'),
  ];
  final out = StringBuffer();
  for (final (v, s) in steps) {
    while (n >= v) {
      out.write(s);
      n -= v;
    }
  }
  return '$out';
}

/// Same font, sizes and margins as StampEngine, all as fractions of the page width.
class PageStampPainter extends CustomPainter {
  PageStampPainter({
    required this.watermark,
    required this.diagonal,
    required this.opacity,
    required this.number,
    required this.position,
  });

  final String watermark, position;
  final bool diagonal;
  final double opacity;
  final String? number;

  TextPainter _text(String s, double size, Color color) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700, fontSize: size, height: 1, color: color),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (watermark.isNotEmpty) {
      final probe = _text(watermark, 100, Hue.ink);
      final room = diagonal ? math.min(size.width, size.height) * 1.12 : size.width * 0.86;
      final em = math.min(room / (probe.width / 100), size.width * 0.2);
      final t = _text(watermark, em, Hue.ink.withValues(alpha: opacity));
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      if (diagonal) canvas.rotate(-math.pi / 4);
      t.paint(canvas, Offset(-t.width / 2, -t.height / 2));
      canvas.restore();
    }
    if (number case final n?) {
      final em = size.width * 0.0195;
      final t = _text(n, em, Hue.ink);
      final edge = size.width * 0.07;
      final x = position.endsWith('right') ? size.width - edge - t.width : (size.width - t.width) / 2;
      final y = position.startsWith('top') ? size.width * 0.055 : size.height - size.width * 0.055 - em;
      t.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(PageStampPainter old) => true;
}
