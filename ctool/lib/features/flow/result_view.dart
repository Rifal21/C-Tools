import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../feedback/feedback_screen.dart';
import '../home/tool_tile.dart';
import '../viewer/viewer_screen.dart';
import 'flow_screen.dart';

/// CORE-04. Shown after a job and again from File Saya, where it skips the celebration.
class ResultView extends ConsumerStatefulWidget {
  const ResultView({
    super.key,
    required this.tool,
    required this.outputs,
    required this.dir,
    required this.inputSize,
    required this.onDelete,
    this.extra = const {},
    this.compareWith,
    this.private = false,
    this.celebrate = false,
    this.onAgain,
    this.onRasterize,
  });

  final Tool tool;
  final List<OutputFile> outputs;
  final String dir;
  final int inputSize;
  final Map<String, Object?> extra;
  final String? compareWith;
  final bool private, celebrate;
  final VoidCallback onDelete;
  final VoidCallback? onAgain, onRasterize;

  @override
  ConsumerState<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends ConsumerState<ResultView> with SingleTickerProviderStateMixin {
  late final _show = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late List<OutputFile> _files = [...widget.outputs];
  bool _saving = false;
  String? _savedIn;

  bool _flag(String key) => widget.extra[key] == true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_show.value > 0 || _show.isAnimating) return;
    if (widget.celebrate && !calm(context)) {
      _show.forward();
    } else {
      _show.value = 1;
    }
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  void _log(String action) => ref.read(analyticsProvider).log('result_action', {'tool_id': widget.tool.id, 'action': action});

  Future<void> _save() async {
    final l = L10n.of(context);
    final engine = ref.read(engineProvider);
    final settings = ref.read(settingsProvider.notifier);
    var tree = ref.read(settingsProvider).folderUri;
    var folder = ref.read(settingsProvider).folderName ?? l.setFolderDefault;
    setState(() => _saving = true);
    final paths = [for (final f in _files) f.path];
    try {
      try {
        await engine.save(paths, tree: tree);
      } on EngineError {
        // Android 8 and 9 need a folder first, and a chosen folder can be deleted or revoked.
        final picked = await engine.pickFolder();
        if (picked == null) return;
        await settings.set({'folder_uri': picked.uri, 'folder_name': picked.name});
        tree = picked.uri;
        folder = picked.name;
        await engine.save(paths, tree: tree);
      }
      _log('save');
      if (!mounted) return;
      setState(() => _savedIn = folder);
      toast(context, l.savedTo(folder));
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(l));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _share() async {
    _log('share');
    final ok = await ref.read(engineProvider).share([for (final f in _files) f.path]);
    if (!ok && mounted) toast(context, L10n.of(context).noApp);
  }

  Future<void> _open() async {
    _log('open');
    final ok = await ref.read(engineProvider).openWith(_files.single.path);
    if (!ok && mounted) toast(context, L10n.of(context).noApp);
  }

  Future<void> _rename(OutputFile file) async {
    final name = await showDialog<String>(context: context, builder: (_) => _RenameDialog(baseName(file.name)));
    if (name == null || name == baseName(file.name)) return;
    final ext = extension(file.name);
    var path = '${widget.dir}/$name$ext';
    for (var i = 1; File(path).existsSync(); i++) {
      path = '${widget.dir}/$name ($i)$ext';
    }
    final moved = await File(file.path).rename(path);
    if (!mounted) return;
    setState(() {
      _files = [for (final f in _files) f == file ? OutputFile.fromFile(moved) : f];
      _savedIn = null;
    });
    if (!widget.private) await ref.read(historyProvider.notifier).refresh();
  }

  Future<void> _delete() async {
    final l = L10n.of(context);
    if (await confirm(context, title: l.deleteResultTitle, body: l.deleteResultBody, yes: l.delete, no: l.cancel)) {
      widget.onDelete();
    }
  }

  Future<void> _continue(BuildContext context, Tool next) async {
    final engine = ref.read(engineProvider);
    final from = globalRect(context);
    final navigator = Navigator.of(context);
    ref.read(analyticsProvider).log('result_action', {'tool_id': widget.tool.id, 'action': 'chain_to:${next.id}'});
    final files = await Future.wait([for (final f in _files) engine.probe(f.path)]);
    await navigator.push(
      RevealRoute<void>(
        page: FlowScreen(tool: next, initial: files, entry: 'chain'),
        from: from,
        radius: 20,
      ),
    );
  }

  void _view(OutputFile f) {
    if (const {FileKind.video, FileKind.audio, FileKind.text, FileKind.word, FileKind.sheet}.contains(f.kind)) {
      ref.read(engineProvider).openWith(f.path);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ViewerScreen(path: f.path, name: f.name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final tool = widget.tool;
    final outputSize = _files.fold(0, (a, f) => a + f.size);
    final compressed = const {'doc.compress_pdf', 'img.compress', 'med.compress_video'}.contains(tool.id);
    final target = (widget.extra['target'] as num?)?.toInt() ?? 0;
    final next = [
      for (final id in tool.chainTo)
        if (toolById(id) case final t?
            when t.accepts(_files.map((f) => f.kind)) && visibleTools(ref.watch(flagsProvider)).contains(t))
          t,
    ];

    return StatusStrip(
      color: tool.color,
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _Hero(
                  tool: tool,
                  show: _show,
                  celebrate: widget.celebrate && !calm(context),
                  before: compressed ? widget.inputSize : null,
                  after: outputSize,
                  count: _files.length,
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 18, 16, 28 + MediaQuery.paddingOf(context).bottom),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    _box([
                      for (final (on, text) in [
                        (_flag('already_small'), l.alreadySmall(formatBytes(target, locale))),
                        (_flag('kept_original') && !_flag('target_missed'), l.keptOriginal),
                        (_flag('rasterized'), tool.id == 'job.application' ? l.apRaster : l.rasterized),
                        (_flag('reduced'), l.reduced),
                        (_flag('certificate_broken'), l.certBroken),
                        (_flag('scanned'), l.wordScanned),
                        ((widget.extra['unfilled'] as num? ?? 0) > 0, l.edUnfilled),
                      ])
                        if (on) Padding(padding: const EdgeInsets.only(bottom: 12), child: Notice(text)),
                      if (widget.extra['failed'] case final List<Object?> names when names.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Notice(l.batchFailed(names.length, names.join(', ')), icon: Icons.warning_amber_rounded),
                        ),
                      if (_flag('target_missed'))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Notice(
                            l.targetMissed(formatBytes(target, locale)),
                            icon: Icons.warning_amber_rounded,
                            action: widget.onRasterize == null
                                ? null
                                : BigButton(label: l.tryRaster, color: tool.color, onTap: widget.onRasterize),
                          ),
                        ),
                      ..._actions(l),
                      if (widget.celebrate && ref.watch(flagsProvider).feedback && shouldAskRating(ref.read(settingsProvider)))
                        Padding(padding: const EdgeInsets.only(top: 14), child: RateCard(tool: tool.title(lookupL10n(const Locale('id'))))),
                      const SizedBox(height: 18),
                      if (_files.length == 1 && _files.single.kind == FileKind.text)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _TextCard(key: ValueKey(_files.single.path), path: _files.single.path, color: tool.color),
                        ),
                      if (widget.compareWith != null && !_flag('kept_original'))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _Compare(before: widget.compareWith!, after: _files.single.path),
                        ),
                    ]),
                    SliverList.builder(
                      itemCount: _files.length,
                      itemBuilder: (context, i) =>
                          _width(_OutputRow(file: _files[i], onView: () => _view(_files[i]), onRename: () => _rename(_files[i]))),
                    ),
                    _box([
                      Text(widget.private ? l.privateNote : (widget.celebrate ? l.keptNote : ''), style: context.type.bodySmall),
                      Wrap(
                        spacing: 4,
                        children: [
                          if (_files.length == 1)
                            TextButton.icon(
                              onPressed: _open,
                              icon: const Icon(Icons.open_in_new_rounded, size: 20),
                              label: Text(l.openWith),
                            ),
                          TextButton.icon(
                            onPressed: _delete,
                            style: TextButton.styleFrom(foregroundColor: context.tone.danger),
                            icon: const Icon(Icons.delete_outline_rounded, size: 20),
                            label: Text(l.delete),
                          ),
                        ],
                      ),
                      if (next.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Semantics(header: true, child: Text(l.continueWith, style: context.type.titleLarge)),
                        const SizedBox(height: 12),
                        for (final t in next)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Builder(
                              builder: (context) => Squish(
                                color: t.color,
                                onTap: () => _continue(context, t),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
                                  child: Row(
                                    children: [
                                      GlyphBox(t, size: 50),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(t.title(l), style: context.type.titleMedium!.copyWith(color: Hue.ink)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (widget.onAgain != null) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton(onPressed: widget.onAgain, child: Text(l.again)),
                        ),
                      ],
                    ]),
                  ],
                ),
              ),
            ],
          ),
          if (widget.celebrate && !calm(context))
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 460,
              child: Scraps(animation: _show, avoid: tool.color),
            ),
        ],
      ),
    );
  }

  List<Widget> _actions(L10n l) {
    final save = BigButton(
      label: _saving ? l.saving : (_savedIn != null ? l.saved : l.save),
      icon: _savedIn != null ? Icons.check_rounded : Icons.download_rounded,
      busy: _saving,
      color: _savedIn != null ? Hue.leaf : null,
      onTap: _save,
    );
    final share = BigButton(
      label: l.share,
      icon: Icons.share_rounded,
      color: context.tone.card,
      textColor: context.tone.text,
      onTap: _share,
    );
    if (largeText(context)) return [save, const SizedBox(height: 10), share];
    return [
      Row(
        children: [
          Expanded(flex: 5, child: save),
          const SizedBox(width: 10),
          Expanded(flex: 4, child: share),
        ],
      ),
    ];
  }

  Widget _width(Widget child) => Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 608), child: child),
  );

  Widget _box(List<Widget> children) => SliverToBoxAdapter(
    child: _width(
      SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    ),
  );
}

/// The coloured panel: ring closes, check draws, then the numbers settle.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.tool,
    required this.show,
    required this.celebrate,
    required this.before,
    required this.after,
    required this.count,
  });

  final Tool tool;
  final Animation<double> show;
  final bool celebrate;
  final int? before;
  final int after, count;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final top = MediaQuery.paddingOf(context).top;
    final saved = before != null && before! > after ? ((1 - after / before!) * 100).round() : 0;
    final numbers = CurvedAnimation(
      parent: show,
      curve: const Interval(0.3, 0.85, curve: Curves.easeOutCubic),
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tool.color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      padding: EdgeInsets.fromLTRB(8, top + 6, 20, 24),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RoundIcon(
                icon: Icons.arrow_back_rounded,
                label: l.back,
                iconColor: Hue.ink,
                onTap: () => Navigator.maybePop(context),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DoneRing(size: 74, animation: show),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Semantics(
                            header: true,
                            label: saved > 0 ? l.doneSaved(saved) : null,
                            child: AnimatedBuilder(
                              animation: numbers,
                              builder: (context, _) => capText(
                                Text(
                                  saved > 0
                                      ? l.doneSaved((saved * numbers.value).round())
                                      : count > 1
                                      ? l.doneFiles(count)
                                      : l.doneTitle,
                                  style: context.type.displayMedium!.copyWith(color: Hue.ink),
                                ),
                                max: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (before != null) ...[
                      const SizedBox(height: 22),
                      _SizeBar(label: l.before, value: formatBytes(before!, locale), share: 1, color: const Color(0x4014183A)),
                      const SizedBox(height: 10),
                      AnimatedBuilder(
                        animation: numbers,
                        builder: (_, _) => _SizeBar(
                          label: l.after,
                          value: formatBytes((before! + (after - before!) * numbers.value).round(), locale),
                          share: 1 + (after / before! - 1) * numbers.value,
                          color: Hue.ink,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      Text(
                        '${tool.title(l)}, ${formatBytes(after, locale)}',
                        style: context.type.bodyLarge!.copyWith(color: Hue.ink),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SizeBar extends StatelessWidget {
  const _SizeBar({required this.label, required this.value, required this.share, required this.color});

  final String label, value;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: context.type.labelMedium!.copyWith(color: Hue.ink)),
            ),
            Text(
              value,
              style: context.type.titleMedium!.copyWith(color: Hue.ink, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FractionallySizedBox(
          widthFactor: share.clamp(0.02, 1),
          child: Container(
            height: 16,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ],
    ),
  );
}

class _OutputRow extends StatelessWidget {
  const _OutputRow({required this.file, required this.onView, required this.onRename});

  final OutputFile file;
  final VoidCallback onView, onRename;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Squish(
        color: context.tone.card,
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 62, height: 74, child: Preview(file.path, width: 200)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: context.type.titleSmall),
                    const SizedBox(height: 2),
                    Text(formatBytes(file.size, locale), style: context.type.bodySmall),
                  ],
                ),
              ),
              RoundIcon(icon: Icons.edit_rounded, label: '${l.rename} ${file.name}', onTap: onRename),
            ],
          ),
        ),
      ),
    );
  }
}

/// What OCR read, ready to correct and copy. Edits go back into the file being saved or shared.
class _TextCard extends StatefulWidget {
  const _TextCard({super.key, required this.path, required this.color});

  final String path;
  final Color color;

  @override
  State<_TextCard> createState() => _TextCardState();
}

class _TextCardState extends State<_TextCard> {
  late final _text = TextEditingController(text: File(widget.path).readAsStringSync());

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          minLines: 6,
          maxLines: 16,
          onChanged: (v) => File(widget.path).writeAsStringSync(v),
          style: context.type.bodyLarge,
        ),
        const SizedBox(height: 6),
        Text(l.txEdit, style: context.type.bodySmall),
        const SizedBox(height: 12),
        BigButton(
          label: l.txCopy,
          icon: Icons.copy_rounded,
          color: widget.color,
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: _text.text));
            if (context.mounted) toast(context, l.qrCopied);
          },
        ),
      ],
    );
  }
}

/// IMG-02: drag the divider to see what compression changed.
class _Compare extends StatefulWidget {
  const _Compare({required this.before, required this.after});

  final String before, after;

  @override
  State<_Compare> createState() => _CompareState();
}

class _CompareState extends State<_Compare> {
  double _at = 0.5;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    Widget tag(String text) => Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Hue.ink, borderRadius: BorderRadius.circular(9)),
      child: Text(text, style: context.type.labelMedium!.copyWith(color: Colors.white, height: 1.2)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          slider: true,
          label: l.compareHint,
          value: '${(_at * 100).round()}%',
          increasedValue: '${((_at + 0.1).clamp(0, 1) * 100).round()}%',
          decreasedValue: '${((_at - 0.1).clamp(0, 1) * 100).round()}%',
          onIncrease: () => setState(() => _at = (_at + 0.1).clamp(0, 1)),
          onDecrease: () => setState(() => _at = (_at - 0.1).clamp(0, 1)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 300,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, box) => GestureDetector(
                  onHorizontalDragUpdate: (d) => setState(() => _at = (d.localPosition.dx / box.maxWidth).clamp(0, 1)),
                  onTapDown: (d) => setState(() => _at = (d.localPosition.dx / box.maxWidth).clamp(0, 1)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Preview(widget.after, width: 1200),
                      ClipRect(clipper: _LeftPart(_at), child: Preview(widget.before, width: 1200)),
                      Align(alignment: Alignment.topLeft, child: tag(l.before)),
                      Align(alignment: Alignment.topRight, child: tag(l.after)),
                      Positioned(
                        left: box.maxWidth * _at - 22,
                        top: 0,
                        bottom: 0,
                        width: 44,
                        child: const Stack(
                          alignment: Alignment.center,
                          children: [
                            VerticalDivider(color: Colors.white, thickness: 4, width: 4),
                            DecoratedBox(
                              decoration: BoxDecoration(color: Hue.sun, shape: BoxShape.circle),
                              child: SizedBox.square(dimension: 44, child: Icon(Icons.swap_horiz_rounded, color: Hue.ink)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(l.compareHint, style: context.type.bodySmall),
      ],
    );
  }
}

class _LeftPart extends CustomClipper<Rect> {
  _LeftPart(this.at);

  final double at;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * at, size.height);

  @override
  bool shouldReclip(_LeftPart old) => old.at != at;
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog(this.name);

  final String name;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _text = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final name = cleanName(_text.text);
    if (name.isEmpty) {
      setState(() => _error = L10n.of(context).renameInvalid);
    } else {
      Navigator.pop(context, name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AlertDialog(
      title: Text(l.rename),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 100,
        onSubmitted: (_) => _done(),
        decoration: InputDecoration(errorText: _error, counterText: ''),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _done,
          child: Text(l.rename),
        ),
      ],
    );
  }
}
