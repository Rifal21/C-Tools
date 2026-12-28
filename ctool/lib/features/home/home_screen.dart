import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/release_notes.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/update.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import 'tool_tile.dart';
import 'whats_new.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  String _query = '';
  ToolCategory? _category;

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final flags = ref.watch(flagsProvider);
    final tools = visibleTools(flags);
    final searching = _query.trim().isNotEmpty;

    return PopScope(
      canPop: !searching && _category == null,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        searching ? _clear() : setState(() => _category = null);
      },
      child: ListView(
        controller: _scroll,
        padding: EdgeInsets.zero,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          _Header(
            scroll: _scroll,
            search: _search,
            onChanged: (q) => setState(() => _query = q),
            onClear: _clear,
            onScan: tools.any((t) => t.source == ToolSource.own)
                ? (context) => openTool(context, toolById('util.qr')!, entry: 'scan_button', radius: 27)
                : null,
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                child: searching
                    ? _Results(query: _query.trim(), tools: searchTools(_query, flags, l))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _UpdateCard(),
                          _Categories(chosen: _category, onChoose: (c) => setState(() => _category = c), tools: tools),
                          if (_category == null) _Shortcuts(tools: tools),
                          for (final c in ToolCategory.values)
                            if ((_category == null || _category == c) && tools.any((t) => t.category == c)) ...[
                              _Heading(categoryName(c, l)),
                              _TileWall(
                                key: ValueKey(c),
                                tools: tools.where((t) => t.category == c).toList(),
                                firstOrder: tools.indexWhere((t) => t.category == c),
                              ),
                            ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _clear() {
    _search.clear();
    setState(() => _query = '');
  }
}

String categoryName(ToolCategory c, L10n l) => switch (c) {
  ToolCategory.career => l.catCareer,
  ToolCategory.document => l.catDocument,
  ToolCategory.image => l.catImage,
  ToolCategory.media => l.catMedia,
  ToolCategory.utility => l.catUtility,
};

/// Twenty-five tools are a long scroll; one tap narrows them to a kind.
class _Categories extends StatelessWidget {
  const _Categories({required this.chosen, required this.onChoose, required this.tools});

  final ToolCategory? chosen;
  final ValueChanged<ToolCategory?> onChoose;
  final List<Tool> tools;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: 8,
          children: [
            for (final c in [null, ...ToolCategory.values])
              if (c == null || tools.any((t) => t.category == c))
                Choice(
                  label: c == null ? l.homeAll : categoryName(c, l),
                  selected: chosen == c,
                  color: Hue.sun,
                  onTap: () => onChoose(c),
                ),
          ],
        ),
      ),
    );
  }
}

/// Only there when a newer release exists and the user has not put it off.
class _UpdateCard extends ConsumerWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final release = ref.watch(updateProvider);
    final notes = release == null ? const <NoteLine>[] : releaseNotes(release.notes);
    return AnimatedSize(
      duration: Duration(milliseconds: calm(context) ? 0 : 320),
      curve: Curves.easeOutCubic,
      child: release == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              decoration: BoxDecoration(color: Hue.leaf, borderRadius: BorderRadius.circular(26)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.upTitle(release.version), style: context.type.titleLarge!.copyWith(color: Hue.ink)),
                  const SizedBox(height: 4),
                  if (headlines(notes) case final names when names.isNotEmpty)
                    Text(l.upNew(names.join(' · ')), style: context.type.titleSmall!.copyWith(color: Hue.ink))
                  else
                    Text(l.upBody, style: context.type.bodyMedium!.copyWith(color: Hue.ink)),
                  if (notes.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: Hue.ink, padding: EdgeInsets.zero),
                        onPressed: () => showNotes(
                          context,
                          title: l.upNotesTitle(release.version),
                          notes: notes,
                          action: BigButton(
                            label: l.upGet,
                            icon: Icons.download_rounded,
                            color: Hue.ink,
                            textColor: Colors.white,
                            onTap: () async {
                              Navigator.pop(context);
                              if (!await ref.read(engineProvider).openLink(release.url) && context.mounted) toast(context, l.noApp);
                            },
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                        label: Text(l.upWhatsNew),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: BigButton(
                          label: l.upGet,
                          icon: Icons.download_rounded,
                          color: Hue.ink,
                          textColor: Colors.white,
                          onTap: () async {
                            if (!await ref.read(engineProvider).openLink(release.url) && context.mounted) toast(context, l.noApp);
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Hue.ink),
                        onPressed: ref.read(updateProvider.notifier).later,
                        child: Text(l.upLater),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 26, 4, 12),
    child: Semantics(header: true, child: capText(Text(text, style: context.type.headlineMedium))),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.scroll, required this.search, required this.onChanged, required this.onClear, this.onScan});

  final ScrollController scroll;
  final TextEditingController search;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Null when the QR tool is switched off.
  final void Function(BuildContext context)? onScan;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: ColoredBox(
        color: Hue.sun,
        child: Stack(
          children: [
            // The wrench turns as the page scrolls.
            Positioned(
              right: -46,
              top: top - 34,
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: scroll,
                    builder: (_, child) =>
                        Transform.rotate(angle: calm(context) || !scroll.hasClients ? 0 : -scroll.offset * 0.006, child: child),
                    child: const CMark(size: 196, color: Color(0xFFF2A900), angle: 152),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 20, 20, 22),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        label: 'C-Tools',
                        excludeSemantics: true,
                        child: Row(
                          children: [
                            const CMark(size: 42),
                            const SizedBox(width: 7),
                            capText(
                              Text('Tools', style: context.type.displayMedium!.copyWith(color: Hue.ink, fontSize: 43, height: 1)),
                              max: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('by FKStudio IT Solution', style: context.type.labelMedium!.copyWith(color: Hue.ink)),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: search,
                              onChanged: onChanged,
                              textInputAction: TextInputAction.search,
                              style: context.type.bodyLarge!.copyWith(color: Hue.ink),
                              cursorColor: Hue.ink,
                              decoration: InputDecoration(
                                hintText: l.searchHint,
                                hintStyle: context.type.bodyLarge!.copyWith(color: Tone.light.muted),
                                fillColor: Colors.white,
                                prefixIcon: const Icon(Icons.search_rounded, color: Hue.ink),
                                suffixIcon: search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l.searchClear,
                                        icon: const Icon(Icons.close_rounded, color: Hue.ink),
                                        onPressed: onClear,
                                      ),
                                border: _edge(Colors.white, 2),
                                enabledBorder: _edge(Colors.white, 2),
                                focusedBorder: _edge(Hue.ink, 2.5),
                              ),
                            ),
                          ),
                          if (onScan != null) ...[
                            const SizedBox(width: 10),
                            // One tap from Home, because scanning is what people do standing up.
                            Builder(
                              builder: (context) => RoundIcon(
                                icon: Icons.qr_code_scanner_rounded,
                                label: l.toolQr,
                                color: Hue.ink,
                                iconColor: Colors.white,
                                size: 54,
                                onTap: () => onScan!(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static OutlineInputBorder _edge(Color c, double w) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );
}

/// Favourites first, then recent tools. Hidden until there is something to show.
class _Shortcuts extends ConsumerWidget {
  const _Shortcuts({required this.tools});

  final List<Tool> tools;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final favorites = ref.watch(favoritesProvider).value ?? const <String>{};
    final recent = ref.watch(settingsProvider.select((s) => s.recent.join(','))).split(',');
    List<Tool> pick(Iterable<String> ids) => [
      for (final id in ids)
        for (final t in tools)
          if (t.id == id) t,
    ];
    final rows = [(l.favorites, pick(favorites)), (l.recent, pick(recent))];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, list) in rows)
          if (list.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
              child: Semantics(header: true, child: Text(label, style: context.type.titleMedium)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final t in list)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Builder(
                        builder: (context) => Squish(
                          color: context.tone.card,
                          radius: 18,
                          onTap: () => openTool(context, t, entry: label == l.favorites ? 'favorite' : 'recent', radius: 18),
                          onLongPress: () => favoriteMenu(context, ref, t),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                            child: Row(
                              children: [
                                GlyphBox(t, size: 38),
                                const SizedBox(width: 10),
                                Text(t.title(l), style: context.type.labelLarge),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

/// Two columns of uneven tiles, broken up by full-width ones. The tall and wide tiles are the
/// tools people look for most (PRD 2.4), so size carries the priority.
class _TileWall extends StatelessWidget {
  const _TileWall({super.key, required this.tools, required this.firstOrder});

  final List<Tool> tools;
  final int firstOrder;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    // Tiles grow with the reader's font size so labels are never cut.
    final grow = math.min(1.9, math.max(1.0, MediaQuery.textScalerOf(context).scale(16) / 16));
    if (largeText(context) && MediaQuery.sizeOf(context).width < 600) {
      return Column(
        children: [
          for (final (n, t) in tools.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: ToolTile(t, order: firstOrder + n, row: true),
            ),
        ],
      );
    }
    final sections = <Widget>[];
    var i = 0;
    while (i < tools.length) {
      final group = tools.skip(i).takeWhile((t) => _kind(t) == _kind(tools[i])).toList();
      final start = firstOrder + i;
      i += group.length;
      if (sections.isNotEmpty) sections.add(const SizedBox(height: _gap));
      switch (_kind(group.first)) {
        case 0:
          sections.add(_columns(group, start, grow));
        case 1:
          for (final (n, t) in group.indexed) {
            if (n > 0) sections.add(const SizedBox(height: _gap));
            sections.add(
              SizedBox(
                height: 132 * grow,
                child: ToolTile(t, order: start + n),
              ),
            );
          }
        case 2:
          sections.add(
            LayoutBuilder(
              builder: (context, box) {
                final perRow = grow > 1.3 && box.maxWidth < 500 ? 2 : 3;
                final w = (box.maxWidth - _gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    for (final (n, t) in group.indexed)
                      SizedBox(
                        width: w - 0.01,
                        height: 136 * grow,
                        child: ToolTile(t, order: start + n),
                      ),
                  ],
                );
              },
            ),
          );
      }
    }
    return Column(children: sections);
  }

  int _kind(Tool t) => switch (t.tile) {
    TileSize.small || TileSize.tall => 0,
    TileSize.wide => 1,
    TileSize.third => 2,
  };

  Widget _columns(List<Tool> group, int start, double grow) {
    final sides = [<Widget>[], <Widget>[]];
    final heights = [0.0, 0.0];
    for (final (n, t) in group.indexed) {
      final side = heights[0] <= heights[1] ? 0 : 1;
      final h = (t.tile == TileSize.tall ? 226.0 : 128.0) * grow;
      if (sides[side].isNotEmpty) sides[side].add(const SizedBox(height: _gap));
      sides[side].add(
        SizedBox(
          height: h,
          width: double.infinity,
          child: ToolTile(t, order: start + n),
        ),
      );
      heights[side] += h + _gap;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: sides[0])),
        const SizedBox(width: _gap),
        Expanded(child: Column(children: sides[1])),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.query, required this.tools});

  final String query;
  final List<Tool> tools;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (tools.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 36, 4, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.searchEmpty(query), style: context.type.headlineMedium),
            const SizedBox(height: 8),
            Text(l.searchEmptyHint, style: context.type.bodyLarge!.copyWith(color: context.tone.muted)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [for (final t in tools) ToolRow(t, onTap: (context) => openTool(context, t, entry: 'search', radius: 20))],
      ),
    );
  }
}
