import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import '../../widgets/glyph.dart';
import '../ads/ad_screen.dart';
import '../flow/flow_screen.dart';
import '../letter/letter_screen.dart';
import '../letter/papers_screen.dart';
import '../links/shorten_screen.dart';
import '../qr/qr_screen.dart';

void openTool(BuildContext context, Tool tool, {required String entry, double radius = 26}) => Navigator.push(
  context,
  RevealRoute<void>(
    page: switch (tool.id) {
      'util.qr' => QrScreen(entry: entry),
      'util.shorten' => ShortenScreen(entry: entry),
      'job.letter' => LetterScreen(entry: entry),
      'doc.letters' => PapersScreen(entry: entry),
      _ => FlowScreen(tool: tool, entry: entry),
    },
    from: globalRect(context),
    radius: radius,
  ),
);

/// Long press adds or removes a favourite, with the same choice offered to screen readers.
Future<void> favoriteMenu(BuildContext context, WidgetRef ref, Tool tool) async {
  final l = L10n.of(context);
  final has = ref.read(favoritesProvider).value?.contains(tool.id) ?? false;
  final yes = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                GlyphBox(tool, size: 56),
                const SizedBox(width: 14),
                Expanded(child: Text(tool.title(l), style: context.type.headlineMedium)),
              ],
            ),
            const SizedBox(height: 18),
            BigButton(
              label: has ? l.favRemove : l.favAdd,
              icon: has ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded,
              color: tool.color,
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ),
  );
  if (yes == true) await ref.read(favoritesProvider.notifier).toggle(tool.id);
}

class GlyphBox extends StatelessWidget {
  const GlyphBox(this.tool, {super.key, required this.size});

  final Tool tool;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: tool.color, borderRadius: BorderRadius.circular(size * 0.28)),
    padding: EdgeInsets.all(size * 0.13),
    child: ToolGlyph(tool, size: size * 0.74),
  );
}

/// A tile that pops in once, acts out its tool, and replays that act when pressed.
class ToolTile extends ConsumerStatefulWidget {
  const ToolTile(this.tool, {super.key, required this.order, this.row = false});

  final Tool tool;

  /// Position in the entrance sequence.
  final int order;

  /// Lays the tile out as a full-width row that grows with its text.
  final bool row;

  @override
  ConsumerState<ToolTile> createState() => _ToolTileState();
}

class _ToolTileState extends ConsumerState<ToolTile> with TickerProviderStateMixin {
  /// The entrance belongs to the app launch, not to every rebuild of Home.
  static final _seen = <String>{};

  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final _act = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calm(context) || _seen.contains(widget.tool.id)) {
      _pop.value = 1;
    } else if (_seen.add(widget.tool.id)) {
      Future<void>.delayed(Duration(milliseconds: 60 + widget.order * 55), () async {
        if (!mounted) return;
        _act.forward(from: 0);
        await _pop.forward().orCancel.catchError((_) {});
      });
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    _act.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tool = widget.tool;
    final l = L10n.of(context);
    final big = tool.tile == TileSize.tall || tool.tile == TileSize.wide;
    final glyph = RepaintBoundary(
      child: CustomPaint(painter: GlyphPainter(tool.glyph, glyphAccent(tool.color), animation: _act)),
    );
    final name = Text(
      tool.title(l),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: (big ? context.type.titleLarge! : context.type.titleMedium!).copyWith(
        color: Hue.ink,
        fontSize: tool.tile == TileSize.third ? 15.5 : null,
      ),
    );
    final title = proTool(tool)
        ? Row(children: [Flexible(child: name), const ProBadge(padding: EdgeInsets.only(left: 9))])
        : name;
    final tagline = Text(
      tool.tagline(l),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: context.type.bodySmall!.copyWith(color: Hue.ink, height: 1.35),
    );

    return ScaleTransition(
      scale: CurvedAnimation(parent: _pop, curve: Curves.easeOutBack),
      child: Squish(
        color: tool.color,
        radius: 26,
        onPressed: () {
          if (!calm(context)) _act.forward(from: 0);
        },
        onTap: () => openTool(context, tool, entry: 'home'),
        onLongPress: () => favoriteMenu(context, ref, tool),
        child: Padding(
          padding: EdgeInsets.all(tool.tile == TileSize.third ? 12 : 16),
          child: widget.row
              ? Row(
                  children: [
                    SizedBox.square(dimension: 64, child: glyph),
                    const SizedBox(width: 14),
                    Expanded(child: capText(title)),
                  ],
                )
              : switch (tool.tile) {
                  TileSize.wide => Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [title, const SizedBox(height: 4), tagline],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox.square(dimension: 96, child: glyph),
                    ],
                  ),
                  TileSize.tall => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: AspectRatio(aspectRatio: 1, child: glyph),
                        ),
                      ),
                      const SizedBox(height: 10),
                      title,
                      const SizedBox(height: 3),
                      tagline,
                    ],
                  ),
                  _ => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: AspectRatio(aspectRatio: 1, child: glyph),
                        ),
                      ),
                      const SizedBox(height: 8),
                      title,
                    ],
                  ),
                },
        ),
      ),
    );
  }
}

/// The compact form used in search results and the share sheet.
class ToolRow extends StatelessWidget {
  const ToolRow(this.tool, {super.key, required this.onTap});

  final Tool tool;
  final void Function(BuildContext context) onTap;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Builder(
        builder: (context) => Squish(
          color: context.tone.card,
          onTap: () => onTap(context),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                GlyphBox(tool, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(tool.title(l), style: context.type.titleMedium)),
                          if (proTool(tool)) const ProBadge(padding: EdgeInsets.only(left: 9)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(tool.tagline(l), style: context.type.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
