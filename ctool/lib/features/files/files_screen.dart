import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../flow/result_view.dart';
import '../home/tool_tile.dart';

/// CORE-05. Results by day, filtered by kind.
class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({super.key, required this.onGoHome});

  final VoidCallback onGoHome;

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  FileKind? _kind;

  String _day(DateTime d, L10n l, String locale) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days == 0) return l.today;
    if (days == 1) return l.yesterday;
    return DateFormat.yMMMMd(locale).format(d);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final history = ref.watch(historyProvider);
    final private = ref.watch(settingsProvider.select((s) => s.keep)) == Keep.private;
    final all = history.value ?? const <HistoryEntry>[];
    final shown = [
      for (final e in all)
        if (_kind == null || e.kind == _kind || (_kind == FileKind.video && e.kind == FileKind.audio)) e,
    ];
    final missing = all.any((e) => e.missing);

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: Text(l.navFiles, style: context.type.displayMedium)),
                      if (private)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Notice(l.filesPrivate, icon: Icons.visibility_off_rounded),
                        ),
                      if (all.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (kind, label) in [
                              (null, l.filesAll),
                              (FileKind.pdf, l.filesPdf),
                              (FileKind.word, l.filesWord),
                              (FileKind.sheet, l.filesExcel),
                              (FileKind.image, l.filesImage),
                              (FileKind.video, l.filesMedia),
                            ])
                              Choice(
                                label: label,
                                selected: _kind == kind,
                                color: Hue.sun,
                                onTap: () => setState(() => _kind = kind),
                              ),
                          ],
                        ),
                      ],
                      if (missing)
                        TextButton.icon(
                          onPressed: () => ref.read(historyProvider.notifier).clearMissing(),
                          icon: const Icon(Icons.cleaning_services_rounded, size: 20),
                          label: Text(l.filesClean),
                        ),
                    ],
                  ),
                ),
              ),
              if (history.hasError && all.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverToBoxAdapter(
                    child: Notice(
                      l.filesLoadError,
                      icon: Icons.warning_amber_rounded,
                      action: BigButton(label: l.errRetry, onTap: () => ref.invalidate(historyProvider)),
                    ),
                  ),
                )
              else if (history.isLoading && all.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CRing(size: 64, color: context.tone.text, track: context.tone.line),
                  ),
                )
              else if (shown.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _Empty(filtered: all.isNotEmpty, onGoHome: widget.onGoHome),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final e = shown[i];
                      final day = _day(e.createdAt, l, locale);
                      final first = i == 0 || _day(shown[i - 1].createdAt, l, locale) != day;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (first)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
                              child: Semantics(header: true, child: Text(day, style: context.type.titleMedium)),
                            ),
                          _Row(entry: e),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filtered, required this.onGoHome});

  final bool filtered;
  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 132,
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(38)),
            child: const CMark(size: 82),
          ),
          const SizedBox(height: 22),
          Text(filtered ? l.filesEmptyFilter : l.filesEmpty, style: context.type.displaySmall),
          const SizedBox(height: 8),
          if (!filtered) ...[
            Text(l.filesEmptyHint, style: context.type.bodyLarge!.copyWith(color: context.tone.muted)),
            const SizedBox(height: 22),
            BigButton(label: l.filesGoHome, onTap: onGoHome),
          ],
        ],
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final tool = toolById(entry.toolId);
    if (tool == null) return const SizedBox.shrink();
    final size = formatBytes(entry.outputSize, locale);
    final title = entry.missing
        ? tool.title(l)
        : entry.files.length == 1
        ? entry.files.single.name
        : l.doneFiles(entry.files.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Builder(
        builder: (context) => Squish(
          color: context.tone.card,
          onTap: entry.missing
              ? () => toast(context, l.filesMissing)
              : () => Navigator.push(
                  context,
                  RevealRoute<void>(
                    page: _Detail(entry: entry, tool: tool),
                    from: globalRect(context),
                    radius: 20,
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Opacity(opacity: entry.missing ? 0.45 : 1, child: GlyphBox(tool, size: 58)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.type.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        entry.missing
                            ? l.filesMissing
                            : '${tool.title(l)}, $size, ${DateFormat.Hm(locale).format(entry.createdAt)}',
                        style: context.type.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!entry.missing)
                  RoundIcon(
                    icon: Icons.share_rounded,
                    label: '${l.share} $title',
                    onTap: () async {
                      final ok = await ref.read(engineProvider).share([for (final f in entry.files) f.path]);
                      if (!ok && context.mounted) toast(context, l.noApp);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.entry, required this.tool});

  final HistoryEntry entry;
  final Tool tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ResultView(
      tool: tool,
      outputs: entry.files,
      dir: entry.dir,
      inputSize: entry.inputSize,
      onDelete: () async {
        await ref.read(historyProvider.notifier).remove(entry.id, entry.dir);
        if (context.mounted) Navigator.pop(context);
      },
    ),
  );
}
