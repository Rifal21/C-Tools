import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';

/// MED-03. The picture follows whichever handle moved last, so the cut is made by sight.
class TrimPanel extends StatefulWidget {
  const TrimPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<TrimPanel> createState() => _TrimPanelState();
}

class _TrimPanelState extends State<TrimPanel> {
  late final double _length = widget.flow.files.single.seconds ?? 1;
  late RangeValues _range = RangeValues(
    (widget.flow.options['start'] as double?) ?? 0,
    (widget.flow.options['end'] as double?) ?? _length,
  );

  /// Where the big picture is taken from; changes when a handle is let go.
  late double _shown = _range.start;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _store());
  }

  void _store() {
    if (!mounted) return;
    widget.flow.edit(() {
      widget.flow.options['start'] = _range.start;
      widget.flow.options['end'] = _range.end;
    });
  }

  void _move(RangeValues v) {
    const least = 0.5;
    if (v.end - v.start < least && _length > least) return;
    setState(() {
      _shown = (v.start - _range.start).abs() > (v.end - _range.end).abs() ? v.start : v.end;
      _range = v;
    });
  }

  /// Fine steps for places a thumb cannot hit, and for screen readers.
  void _nudge({double start = 0, double end = 0}) {
    _move(RangeValues((_range.start + start).clamp(0, _range.end), (_range.end + end).clamp(_range.start, _length)));
    _store();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final flow = widget.flow;
    final file = flow.files.single;
    final color = flow.tool.color;
    // Rounded, so dragging does not ask for hundreds of different frames.
    final ms = ((_shown * 4).round() * 250).clamp(1, (_length * 1000).round());
    Widget end(String label, double at, void Function(double) step) => Expanded(
      child: Column(
        children: [
          capText(Text(label, style: context.type.bodySmall)),
          capText(
            Text(formatSeconds(at), style: context.type.titleLarge!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              RoundIcon(icon: Icons.remove_rounded, label: '$label -1', color: context.tone.card, onTap: () => step(-1)),
              RoundIcon(icon: Icons.add_rounded, label: '$label +1', color: context.tone.card, onTap: () => step(1)),
            ],
          ),
        ],
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: (file.width ?? 16) / (file.height ?? 9),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Preview(file.path, page: ms, width: 900, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: SizedBox(
                height: 56,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        Row(
                          children: [
                            for (var i = 0; i < 8; i++)
                              Expanded(
                                child: SizedBox.expand(
                                  child: Preview(file.path, page: 1 + (_length * 1000 * (i + 0.5) / 8).round(), width: 160),
                                ),
                              ),
                          ],
                        ),
                        for (final (from, to) in [(0.0, _range.start), (_range.end, _length)])
                          Positioned(
                            left: box.maxWidth * from / _length,
                            width: box.maxWidth * (to - from) / _length,
                            top: 0,
                            bottom: 0,
                            child: const ColoredBox(color: Color(0xB314183A)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RangeSlider(
              values: _range,
              max: _length,
              activeColor: color,
              inactiveColor: context.tone.line,
              labels: RangeLabels(formatSeconds(_range.start), formatSeconds(_range.end)),
              semanticFormatterCallback: (v) => '${l.trRange} ${formatSeconds(v)}',
              onChanged: _move,
              onChangeEnd: (_) => _store(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  end(l.trStart, _range.start, (s) => _nudge(start: s)),
                  // The two times already say it when there is no room for a third.
                  if (!largeText(context))
                    Expanded(
                      child: Text(
                        l.trLength(formatSeconds(_range.end - _range.start)),
                        textAlign: TextAlign.center,
                        style: context.type.labelLarge,
                      ),
                    ),
                  end(l.trEnd, _range.end, (s) => _nudge(end: s)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Material(
                color: context.tone.card,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: flow.options['mute'] == true,
                  onChanged: (v) => flow.set('mute', v),
                  contentPadding: const EdgeInsets.fromLTRB(16, 2, 12, 2),
                  title: Text(l.trMute, style: context.type.titleSmall),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
