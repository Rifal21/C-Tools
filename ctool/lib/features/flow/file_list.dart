import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import '../viewer/viewer_screen.dart';
import 'flow_controller.dart';

/// Picked files: drag to sort, swipe or tap the cross to remove. Returns a sliver.
class FileList extends StatelessWidget {
  const FileList({super.key, required this.flow, required this.onAdd});

  final FlowController flow;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final many = flow.tool.multiple;
    // The order of a batch changes nothing.
    final sortable = many && !flow.tool.batch && flow.files.length > 1;
    return SliverMainAxisGroup(
      slivers: [
        if (many)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.filesCount(flow.files.length), style: context.type.titleLarge),
                        if (sortable && !largeText(context)) Text(l.dragHint, style: context.type.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (flow.files.length < flow.maxFiles)
                    Squish(
                      color: flow.tool.color,
                      radius: 14,
                      onTap: onAdd,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 13, 16, 13),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded, color: Hue.ink, size: 22),
                            const SizedBox(width: 5),
                            Text(l.addMore, style: context.type.labelLarge!.copyWith(color: Hue.ink, height: 1.3)),
                            if (flow.tool.batch) const ProBadge(padding: EdgeInsets.only(left: 8)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        SliverReorderableList(
          itemCount: flow.files.length,
          onReorderItem: flow.reorder,
          proxyDecorator: (child, _, animation) => ScaleTransition(
            scale: Tween(begin: 1.0, end: 1.03).animate(animation),
            child: Material(color: Colors.transparent, child: child),
          ),
          itemBuilder: (context, i) {
            final file = flow.files[i];
            Widget row = _FileRow(file: file, flow: flow, index: i, sortable: sortable);
            if (many) {
              row = Dismissible(
                key: ValueKey('swipe-${file.path}'),
                onDismissed: (_) => flow.removeFile(file),
                background: const SizedBox.shrink(),
                child: row,
              );
            }
            return KeyedSubtree(
              key: ValueKey(file.path),
              child: _Enter(
                index: i,
                child: sortable ? ReorderableDelayedDragStartListener(index: i, child: row) : row,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// New rows drop in one after another, so it is clear what was added.
class _Enter extends StatelessWidget {
  const _Enter({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (calm(context)) return child;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + index.clamp(0, 8) * 55),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(
        scale: 0.86 + 0.14 * v,
        child: Opacity(opacity: v.clamp(0, 1), child: child),
      ),
      child: child,
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.file, required this.flow, required this.index, required this.sortable});

  final PickedFile file;
  final FlowController flow;
  final int index;
  final bool sortable;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final size = formatBytes(file.size, locale);
    final detail = switch (file.kind) {
      FileKind.pdf => l.donePages(file.pages ?? 0, size),
      FileKind.video => '${formatSeconds(file.seconds ?? 0)}, ${file.width} x ${file.height}, $size',
      _ => '${file.width} x ${file.height}, $size',
    };
    final turnable = flow.tool.id == 'doc.image_to_pdf' || flow.tool.id == 'doc.scan';
    final turns = flow.turns[file.path] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        container: true,
        // Dragging is not possible with a screen reader, so moving is offered as actions.
        customSemanticsActions: {
          if (sortable && index > 0) CustomSemanticsAction(label: l.orgLeft): () => flow.reorder(index, index - 1),
          if (sortable && index < flow.files.length - 1)
            CustomSemanticsAction(label: l.orgRight): () => flow.reorder(index, index + 1),
        },
        child: Squish(
          color: context.tone.card,
          // Videos have no built-in viewer; their first frame is already in the row.
          onTap: file.kind == FileKind.video
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ViewerScreen(path: file.path, name: file.name, pages: file.pages),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 54,
                    height: 64,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: SizedBox.expand(
                        key: ValueKey(turns),
                        child: Preview(file.path, width: 180, turns: turns),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.type.titleSmall),
                      const SizedBox(height: 2),
                      Text(detail, style: context.type.bodySmall),
                    ],
                  ),
                ),
                if (turnable)
                  RoundIcon(
                    icon: Icons.rotate_90_degrees_cw_rounded,
                    label: l.rotateFile(file.name),
                    onTap: () => flow.edit(() => flow.turns[file.path] = (turns + 1) % 4),
                  ),
                if (flow.tool.multiple)
                  RoundIcon(icon: Icons.close_rounded, label: l.removeFile(file.name), onTap: () => flow.removeFile(file)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
