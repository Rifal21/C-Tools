import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import '../flow/flow_screen.dart';

/// Opens the page grid and shows what is chosen so far.
class PagePickButton extends StatelessWidget {
  const PagePickButton({super.key, required this.flow});

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final chosen = flow.get<Set<int>>('selected').toList()..sort();
    return Squish(
      color: context.tone.card,
      radius: 16,
      onTap: () async {
        final pages = await Navigator.push(
          context,
          MaterialPageRoute<Set<int>>(
            builder: (_) => PagePicker(flow: flow, initial: {...chosen}),
          ),
        );
        if (pages != null) flow.set('selected', pages);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Icon(Icons.grid_view_rounded, color: context.tone.text),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(chosen.isEmpty ? l.optSomePages : l.pagesSelected(chosen.length), style: context.type.titleSmall),
                  if (chosen.isNotEmpty)
                    Text(chosen.join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: context.type.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: context.tone.muted),
          ],
        ),
      ),
    );
  }
}

class PagePicker extends StatefulWidget {
  const PagePicker({super.key, required this.flow, required this.initial});

  final FlowController flow;
  final Set<int> initial;

  @override
  State<PagePicker> createState() => _PagePickerState();
}

class _PagePickerState extends State<PagePicker> {
  late final _chosen = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tool = widget.flow.tool;
    final file = widget.flow.files.single;
    final count = file.pages ?? 0;
    final all = _chosen.length == count;
    return Scaffold(
      body: Column(
        children: [
          FlowBar(
            tool: tool,
            title: l.pagesSelected(_chosen.length),
            trailing: TextButton(
              style: TextButton.styleFrom(foregroundColor: Hue.ink),
              onPressed: () => setState(() {
                _chosen.clear();
                if (!all) _chosen.addAll([for (var i = 1; i <= count; i++) i]);
              }),
              child: Text(all ? l.selectNone : l.selectAll),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 130,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.66,
              ),
              itemCount: count,
              itemBuilder: (context, i) {
                final n = i + 1;
                final on = _chosen.contains(n);
                return PageCard(
                  path: file.path,
                  page: i,
                  label: l.pageN(n),
                  caption: '$n',
                  selected: on,
                  color: tool.color,
                  check: true,
                  onTap: () => setState(() => on ? _chosen.remove(n) : _chosen.add(n)),
                );
              },
            ),
          ),
          Container(
            color: context.tone.card,
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
            child: BigButton(label: l.ok, color: tool.color, onTap: () => Navigator.pop(context, _chosen)),
          ),
        ],
      ),
    );
  }
}

/// One page in a grid. Fills with the tool's colour when chosen.
class PageCard extends StatelessWidget {
  const PageCard({
    super.key,
    required this.path,
    required this.page,
    required this.label,
    required this.caption,
    required this.selected,
    required this.color,
    this.onTap,
    this.turns = 0,
    this.check = false,
  });

  final String path, label, caption;
  final int page, turns;
  final bool selected, check;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Squish(
    onTap: onTap,
    selected: selected,
    label: label,
    radius: 14,
    color: selected ? color : context.tone.card,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ColoredBox(
                color: Colors.white,
                child: AnimatedRotation(
                  turns: turns / 4,
                  duration: Duration(milliseconds: calm(context) ? 0 : 260),
                  curve: Curves.easeOutBack,
                  // A quarter turn swaps the sides, so the page shrinks to stay inside its card.
                  child: AnimatedScale(
                    scale: turns.isOdd ? 0.72 : 1,
                    duration: Duration(milliseconds: calm(context) ? 0 : 260),
                    child: SizedBox.expand(
                      child: Preview(path, page: page, width: 260, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (check && selected)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(Icons.check_circle_rounded, size: 17, color: Hue.ink),
                  ),
                Flexible(
                  child: FittedBox(
                    child: Text(
                      caption,
                      style: context.type.labelMedium!.copyWith(color: selected ? Hue.ink : context.tone.text, height: 1.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
