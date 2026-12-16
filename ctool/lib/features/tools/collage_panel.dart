import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'collage_layout.dart';
import 'panels.dart';

class CollageSession extends ChangeNotifier {
  /// 'grid', 'down' or 'across'.
  String mode = 'grid';
  int layout = 0;
  double ratio = 1, gap = 0.02, radius = 0.02;
  int color = 0xFFFFFFFF;
  final focus = <String, Offset>{};
}

/// IMG-12.
class CollagePanel extends StatefulWidget {
  const CollagePanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<CollagePanel> createState() => _CollagePanelState();
}

class _CollagePanelState extends State<CollagePanel> {
  late final CollageSession _s;

  FlowController get _flow => widget.flow;

  @override
  void initState() {
    super.initState();
    if (_flow.session case final CollageSession s) {
      _s = s;
    } else {
      _s = CollageSession();
      _flow.session = _s;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _store());
  }

  CollagePlan _plan() {
    final photos = [for (final f in _flow.files) Size((f.width ?? 1).toDouble(), (f.height ?? 1).toDouble())];
    if (_s.mode != 'grid') return strip(photos: photos, down: _s.mode == 'down', gap: _s.gap);
    final rows = collageRows(photos.length);
    return gridCollage(
      photos: photos,
      rows: rows[_s.layout.clamp(0, rows.length - 1)],
      ratio: _s.ratio,
      gap: _s.gap,
      focus: [for (final f in _flow.files) _s.focus[f.path] ?? const Offset(0.5, 0.5)],
    );
  }

  void _store() {
    if (!mounted) return;
    final plan = _plan();
    _flow.edit(() {
      _flow.options.addAll({
        'width': plan.width,
        'height': plan.height,
        'color': _s.color,
        'radius': _s.radius,
        'cells': [for (final c in plan.cells) c.toMap()],
      });
    });
  }

  void _change(VoidCallback edit) {
    setState(edit);
    _store();
  }

  Future<void> _add() async {
    final l = L10n.of(context);
    final picked = await _flow.collect!();
    if (picked.isEmpty || !mounted) return;
    final left = _flow.addFiles(picked);
    _change(() => _s.layout = 0);
    if (left > 0) toast(context, l.maxFiles(_flow.maxFiles), lift: 84);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final color = _flow.tool.color;
    final plan = _plan();
    final rows = collageRows(_flow.files.length);
    final long = _s.mode != 'grid';
    return Column(
      children: [
        Expanded(
          flex: 11,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Center(
              child: AspectRatio(
                aspectRatio: plan.width / plan.height,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = box.biggest;
                    return ColoredBox(
                      color: Color(_s.color),
                      child: Stack(
                        children: [
                          for (final (i, c) in plan.cells.indexed)
                            Positioned(
                              left: c.to.left * size.width,
                              top: c.to.top * size.height,
                              width: c.to.width * size.width,
                              height: c.to.height * size.height,
                              child: _cell(i, c, size),
                            ),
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
          flex: 10,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (m, label) in [('grid', l.clGrid), ('down', l.clDown), ('across', l.clAcross)])
                        Choice(label: label, selected: _s.mode == m, color: color, onTap: () => _change(() => _s.mode = m)),
                      if (_flow.files.length < _flow.maxFiles)
                        TextButton.icon(onPressed: _add, icon: const Icon(Icons.add_rounded), label: Text(l.addMore)),
                    ],
                  ),
                  if (!long) ...[
                    const SizedBox(height: 8),
                    Text(l.clHint, style: context.type.bodySmall),
                    if (rows.length > 1)
                      OptionGroup(
                        label: l.clLayout,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (i, r) in rows.indexed)
                              Swatch(
                                label: l.clOption(i + 1),
                                selected: _s.layout == i,
                                onTap: () => _change(() => _s.layout = i),
                                child: CustomPaint(painter: _RowsPainter(r, color, context.tone.card)),
                              ),
                          ],
                        ),
                      ),
                    OptionGroup(
                      label: l.clShape,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (r, label) in const [
                            (1.0, '1:1'),
                            (0.8, '4:5'),
                            (9 / 16, '9:16'),
                            (16 / 9, '16:9'),
                            (210 / 297, 'A4'),
                          ])
                            Choice(label: label, selected: _s.ratio == r, color: color, onTap: () => _change(() => _s.ratio = r)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final (label, value, max, set) in [
                    (l.clGap, _s.gap, 0.08, (double v) => _s.gap = v),
                    (l.clRound, _s.radius, 0.08, (double v) => _s.radius = v),
                  ])
                    Row(
                      children: [
                        SizedBox(width: 84, child: Text(label, style: context.type.labelMedium)),
                        Expanded(
                          child: Slider(
                            value: value,
                            max: max,
                            semanticFormatterCallback: (v) => '$label ${(v / max * 100).round()}%',
                            onChanged: (v) => _change(() => set(v)),
                          ),
                        ),
                      ],
                    ),
                  OptionGroup(
                    label: l.clColor,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (c, name) in namedColors(l))
                          Swatch(
                            label: l.bgColor(name),
                            selected: _s.color == c.toARGB32(),
                            onTap: () => _change(() => _s.color = c.toARGB32()),
                            child: ColoredBox(color: c),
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

  Widget _cell(int i, CollageCell c, Size area) {
    final file = _flow.files[i];
    final w = c.to.width * area.width, h = c.to.height * area.height;
    // The whole photo at the size where its visible part fills the cell.
    final full = Size(w / c.from.width, h / c.from.height);
    return GestureDetector(
      onPanUpdate: _s.mode != 'grid'
          ? null
          : (d) => setState(() {
              final f = _s.focus[file.path] ?? const Offset(0.5, 0.5);
              final spareX = full.width - w, spareY = full.height - h;
              _s.focus[file.path] = Offset(
                spareX < 1 ? f.dx : (f.dx - d.delta.dx / spareX).clamp(0, 1),
                spareY < 1 ? f.dy : (f.dy - d.delta.dy / spareY).clamp(0, 1),
              );
            }),
      onPanEnd: _s.mode != 'grid' ? null : (_) => _store(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_s.radius * area.width),
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          minHeight: 0,
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(-c.from.left * full.width, -c.from.top * full.height),
            child: SizedBox.fromSize(
              size: full,
              child: Preview(file.path, width: 800, fit: BoxFit.fill),
            ),
          ),
        ),
      ),
    );
  }
}

/// A miniature of the rows, so a layout is chosen by shape rather than by name.
class _RowsPainter extends CustomPainter {
  _RowsPainter(this.rows, this.color, this.back);

  final List<int> rows;
  final Color color, back;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = back);
    const g = 3.0;
    final h = (size.height - g * (rows.length + 1)) / rows.length;
    for (final (r, n) in rows.indexed) {
      final w = (size.width - g * (n + 1)) / n;
      for (var c = 0; c < n; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(g + c * (w + g), g + r * (h + g), w, h), const Radius.circular(3)),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RowsPainter old) => old.color != color || old.back != back;
}
