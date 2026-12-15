import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'page_picker.dart';

/// DOC-06. Tap a page for its actions, hold and drag to move it.
class OrganizePanel extends StatefulWidget {
  const OrganizePanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<OrganizePanel> createState() => _OrganizePanelState();
}

class _OrganizePanelState extends State<OrganizePanel> {
  final _scroll = ScrollController();
  final _undo = <List<PageEdit>>[];
  int? _selected;
  int _nextKey = 1 << 20;

  FlowController get _flow => widget.flow;
  List<PageEdit> get _pages => _flow.pages;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _change(List<PageEdit> Function(List<PageEdit> pages) edit) {
    _undo.add([..._pages]);
    if (_undo.length > 50) _undo.removeAt(0);
    _flow.edit(() => _flow.pages = edit([..._pages]));
  }

  void _move(int from, int to) {
    if (from == to) return;
    _change((p) => p..insert(to, p.removeAt(from)));
  }

  /// Dragging near an edge scrolls, so long documents can be sorted too.
  void _autoScroll(DragUpdateDetails d) {
    final box = context.findRenderObject()! as RenderBox;
    final y = box.globalToLocal(d.globalPosition).dy;
    final step = y < 90 ? -14.0 : (y > box.size.height - 150 ? 14.0 : 0.0);
    if (step != 0 && _scroll.hasClients) {
      _scroll.jumpTo((_scroll.offset + step).clamp(0, _scroll.position.maxScrollExtent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final file = _flow.files.single;
    final at = _pages.indexWhere((p) => p.key == _selected);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final columns = (box.maxWidth / 130).ceil().clamp(2, 8);
              final w = (box.maxWidth - 32 - 12 * (columns - 1)) / columns;
              final h = w / 0.66;
              return CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    sliver: SliverToBoxAdapter(child: Text(l.orgHint, style: context.type.bodySmall)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: h,
                      ),
                      itemCount: _pages.length,
                      itemBuilder: (context, i) {
                        final p = _pages[i];
                        Widget card({bool lifted = false}) => PageCard(
                          path: file.path,
                          page: p.page - 1,
                          turns: p.rotate,
                          label: l.pageN(p.page),
                          caption: p.page == i + 1 ? '${i + 1}' : '${i + 1} (${p.page})',
                          selected: lifted || p.key == _selected,
                          color: _flow.tool.color,
                          onTap: () => setState(() => _selected = p.key == _selected ? null : p.key),
                        );
                        return DragTarget<int>(
                          key: ValueKey(p.key),
                          onWillAcceptWithDetails: (d) => d.data != p.key,
                          onAcceptWithDetails: (d) => _move(_pages.indexWhere((e) => e.key == d.data), i),
                          builder: (context, over, _) => AnimatedScale(
                            scale: over.isEmpty || calm(context) ? 1 : 0.9,
                            duration: const Duration(milliseconds: 160),
                            child: LongPressDraggable<int>(
                              data: p.key,
                              onDragUpdate: _autoScroll,
                              feedback: SizedBox(
                                width: w,
                                height: h,
                                child: Transform.rotate(angle: 0.05, child: card(lifted: true)),
                              ),
                              childWhenDragging: Opacity(opacity: 0.25, child: card()),
                              child: card(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: at < 0 && _undo.isEmpty
              ? const SizedBox(width: double.infinity)
              : Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      RoundIcon(
                        size: 44,
                        icon: Icons.undo_rounded,
                        label: l.orgUndo,
                        onTap: _undo.isEmpty ? null : () => _flow.edit(() => _flow.pages = _undo.removeLast()),
                      ),
                      RoundIcon(
                        size: 44,
                        icon: Icons.arrow_back_rounded,
                        label: l.orgLeft,
                        onTap: at > 0 ? () => _move(at, at - 1) : null,
                      ),
                      RoundIcon(
                        size: 44,
                        icon: Icons.rotate_90_degrees_cw_rounded,
                        label: l.orgRotate,
                        onTap: at < 0 ? null : () => _change((p) => p..[at] = PageEdit(p[at].key, p[at].page, p[at].rotate + 1)),
                      ),
                      RoundIcon(
                        size: 44,
                        icon: Icons.copy_rounded,
                        label: l.orgDuplicate,
                        onTap: at < 0
                            ? null
                            : () => _change((p) => p..insert(at + 1, PageEdit(_nextKey++, p[at].page, p[at].rotate))),
                      ),
                      RoundIcon(
                        size: 44,
                        icon: Icons.delete_outline_rounded,
                        label: l.delete,
                        iconColor: context.tone.danger,
                        onTap: at < 0
                            ? null
                            : () {
                                _change((p) => p..removeAt(at));
                                setState(() => _selected = null);
                              },
                      ),
                      RoundIcon(
                        size: 44,
                        icon: Icons.arrow_forward_rounded,
                        label: l.orgRight,
                        onTap: at >= 0 && at < _pages.length - 1 ? () => _move(at, at + 1) : null,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
