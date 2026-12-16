import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../ads/ad_screen.dart';
import '../../widgets/glyph.dart';
import '../tools/panels.dart';
import 'file_list.dart';
import 'flow_controller.dart';
import 'result_view.dart';

/// The frame every tool runs in: pick, set up, process, result.
class FlowScreen extends ConsumerStatefulWidget {
  const FlowScreen({super.key, required this.tool, this.initial = const [], this.entry = 'home'});

  final Tool tool;
  final List<PickedFile> initial;
  final String entry;

  @override
  ConsumerState<FlowScreen> createState() => _FlowScreenState();
}

class _FlowScreenState extends ConsumerState<FlowScreen> {
  late final FlowController _flow;
  late final bool _private;

  Tool get tool => widget.tool;
  late final Engine _engine;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(engineProvider);
    _private = ref.read(settingsProvider).keep == Keep.private;
    final settings = ref.read(settingsProvider.notifier);
    final history = ref.read(historyProvider.notifier);
    _flow = FlowController(
      tool: tool,
      engine: _engine,
      flags: ref.read(flagsProvider),
      analytics: ref.read(analyticsProvider),
      settings: ref.read(settingsProvider),
      onSuccess: (files, result) async {
        if (_private) return;
        await settings.used(tool.id);
        await history.add(tool.id, files, result);
      },
    );
    _flow.collect = _collect;
    ref.read(analyticsProvider).log('tool_view', {'tool_id': tool.id, 'entry': widget.entry});
    if (widget.initial.isNotEmpty) {
      _flow.stage = Stage.selecting;
      WidgetsBinding.instance.addPostFrameCallback((_) => _accept(widget.initial));
    }
  }

  @override
  void dispose() {
    if (_private) _flow.discardResult();
    _flow.dispose();
    super.dispose();
  }

  Future<void> _pick(Future<List<PickedFile>> Function() from) async {
    _flow.beginSelecting();
    try {
      await _accept(await from());
    } on EngineError catch (e) {
      _flow.cancelSelecting();
      if (mounted) toast(context, e.message(L10n.of(context)));
    }
  }

  /// Asks for passwords, reports unreadable files by name, and keeps the rest.
  Future<void> _accept(List<PickedFile> picked) async {
    final ready = await _vet(picked);
    if (!mounted) return;
    final left = _flow.addFiles(ready);
    if (left > 0) toast(context, L10n.of(context).maxFiles(_flow.maxFiles), lift: 84);
  }

  /// The readable ones, with passwords taken off. Says which file was left out and why.
  Future<List<PickedFile>> _vet(List<PickedFile> picked) async {
    final l = L10n.of(context);
    final ready = <PickedFile>[];
    EngineError? bad;
    for (final f in picked) {
      if (f.error == 'E_PASSWORD_REQUIRED') {
        if (!mounted) return ready;
        final open = await showDialog<PickedFile>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _PasswordDialog(f, _engine),
        );
        if (open != null) ready.add(open);
      } else if (f.error != null) {
        bad = EngineError(f.error!, f.name);
      } else if (!tool.inputs.contains(f.kind)) {
        bad = const EngineError('E_INPUT_UNSUPPORTED');
      } else {
        ready.add(f);
      }
    }
    if (bad != null && mounted) toast(context, bad.message(l), lift: 84);
    return ready;
  }

  /// For panels: asks where from, picks, vets. Empty when the user backs out.
  Future<List<PickedFile>> _collect() async {
    final from = await _chooseSource();
    if (from == null || !mounted) return const [];
    try {
      return await _vet(await from());
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(L10n.of(context)), lift: 84);
      return const [];
    }
  }

  bool _adSeen = false;

  Future<void> _run() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l = L10n.of(context);
    unawaited(HapticFeedback.lightImpact());
    if (!_adSeen && heavyWork(tool, _flow.files, _flow.options)) {
      if (!await passAd(context, ref, tool) || !mounted) return;
      _adSeen = true;
    }
    final finished = await _flow.run(l);
    if (!mounted) return;
    // A failed or cancelled job may be tried again without another ad; the next conversion may not.
    if (_flow.stage == Stage.success) _adSeen = false;
    if (!finished) toast(context, l.cancelled, lift: 84);
    if (_flow.stage == Stage.success) {
      unawaited(HapticFeedback.mediumImpact());
      unawaited(SemanticsService.sendAnnouncement(View.of(context), l.doneTitle, TextDirection.ltr));
    }
  }

  Future<void> _onBack(bool popped) async {
    if (popped) return;
    if (_flow.stage == Stage.processing) {
      final l = L10n.of(context);
      final stop = await confirm(context, title: l.leaveTitle, body: l.leaveBody, yes: l.leaveStop, no: l.leaveStay);
      if (stop && _flow.stage == Stage.processing) _flow.cancel();
    } else if (_flow.stage == Stage.error) {
      _flow.backToOptions();
    }
  }

  List<(String, IconData, Future<List<PickedFile>> Function())> _sources(L10n l) {
    final many = tool.multiple;
    if (tool.source == ToolSource.scanner) {
      return [
        (l.startScan, Icons.document_scanner_rounded, _engine.scan),
        // Works on phones whose Play services have no scanner.
        (l.takePhoto, Icons.photo_camera_rounded, _engine.takePhoto),
      ];
    }
    final both = tool.inputs.length > 1;
    const pdf = ['application/pdf'];
    if (tool.inputs.contains(FileKind.pdf)) {
      return [
        (many ? l.pickPdfs : l.pickPdf, Icons.upload_file_rounded, () => _engine.pickDocuments(types: pdf, multiple: many)),
        if (both) (l.pickPhotos, Icons.photo_library_rounded, () => _engine.pickImages(multiple: many)),
        if (both && tool.id != 'doc.merge_pdf') (l.takePhoto, Icons.photo_camera_rounded, _engine.takePhoto),
      ];
    }
    if (tool.inputs.contains(FileKind.video)) {
      return [
        (l.pickVideo, Icons.video_library_rounded, _engine.pickVideo),
        (l.pickFromFiles, Icons.folder_open_rounded, () => _engine.pickDocuments(types: ['video/*'], multiple: false)),
      ];
    }
    return [
      (many ? l.pickPhotos : l.pickPhoto, Icons.photo_library_rounded, () => _engine.pickImages(multiple: many)),
      (l.takePhoto, Icons.photo_camera_rounded, _engine.takePhoto),
      (l.pickFromFiles, Icons.folder_open_rounded, () => _engine.pickDocuments(types: ['image/*'], multiple: many)),
    ];
  }

  Future<void> _addMore() async {
    final from = await _chooseSource();
    if (from != null) await _pick(from);
  }

  Future<Future<List<PickedFile>> Function()?> _chooseSource() async {
    final sources = _sources(L10n.of(context));
    if (sources.length == 1) return sources.single.$3;
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, (label, icon, _)) in sources.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BigButton(label: label, icon: icon, color: tool.color, onTap: () => Navigator.pop(context, i)),
                ),
            ],
          ),
        ),
      ),
    );
    return choice == null ? null : sources[choice].$3;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _flow,
    builder: (context, _) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      final l = L10n.of(context);
      return AnnotatedRegion(
        // Every stage has the tool's colour behind the status bar.
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
        child: PopScope(
          canPop: _flow.stage != Stage.processing && _flow.stage != Stage.error,
          onPopInvokedWithResult: (popped, _) => _onBack(popped),
          child: Scaffold(
            body: AnimatedSwitcher(
              duration: Duration(milliseconds: calm(context) ? 0 : 260),
              layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
              child: KeyedSubtree(
                key: ValueKey(switch (_flow.stage) {
                  Stage.configuring => 'set',
                  Stage.success => 'done',
                  Stage.processing => 'busy',
                  Stage.error => 'error',
                  _ => 'idle',
                }),
                child: switch (_flow.stage) {
                  Stage.idle || Stage.selecting => _Start(
                    tool: tool,
                    busy: _flow.stage == Stage.selecting,
                    sources: [for (final (label, icon, from) in _sources(l)) (label, icon, () => _pick(from))],
                  ),
                  Stage.configuring => _Setup(flow: _flow, onAdd: _addMore, onRun: _run),
                  Stage.processing => _Busy(flow: _flow),
                  Stage.error => _Failed(flow: _flow, onRetry: _run),
                  Stage.success => ResultView(
                    tool: tool,
                    outputs: _flow.result!.outputs,
                    dir: _flow.result!.dir,
                    // Files that failed have no result to compare with.
                    inputSize: _flow.files
                        .where((f) => !((_flow.result!.extra['failed'] as List?)?.contains(f.name) ?? false))
                        .fold(0, (a, f) => a + f.size),
                    extra: _flow.result!.extra,
                    compareWith: tool.id == 'img.compress' && _flow.files.length == 1 ? _flow.files.single.path : null,
                    private: _private,
                    celebrate: true,
                    onAgain: _flow.restart,
                    onRasterize: tool.id == 'doc.compress_pdf' && _flow.files.length == 1 && _flow.options['rasterize'] != true
                        ? () {
                            _flow.options['rasterize'] = true;
                            _run();
                          }
                        : null,
                    onDelete: () async {
                      final r = _flow.result!;
                      await ref.read(historyProvider.notifier).remove(r.id, r.dir);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Start extends StatelessWidget {
  const _Start({required this.tool, required this.busy, required this.sources});

  final Tool tool;
  final bool busy;
  final List<(String, IconData, VoidCallback)> sources;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return ColoredBox(
      color: tool.color,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 26, maxWidth: 560),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Transform.translate(
                        offset: const Offset(-12, 0),
                        child: RoundIcon(
                          icon: Icons.arrow_back_rounded,
                          label: l.back,
                          iconColor: Hue.ink,
                          onTap: () => Navigator.maybePop(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Align(
                          alignment: const Alignment(-1, 0.2),
                          child: busy
                              ? CRing(size: 150, child: ToolGlyph(tool, size: 78, loop: true))
                              : ToolGlyph(tool, size: (box.maxHeight * 0.3).clamp(120, 230), playOnShow: true),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        child: capText(Text(tool.title(l), style: context.type.displayMedium!.copyWith(color: Hue.ink))),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        busy ? l.opening : tool.tagline(l),
                        style: context.type.bodyLarge!.copyWith(color: Hue.ink, fontSize: 17),
                      ),
                      const SizedBox(height: 26),
                      AnimatedOpacity(
                        opacity: busy ? 0 : 1,
                        duration: const Duration(milliseconds: 150),
                        child: IgnorePointer(
                          ignoring: busy,
                          child: Column(
                            children: [
                              for (final (i, (label, icon, go)) in sources.indexed)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: BigButton(
                                    label: label,
                                    icon: icon,
                                    onTap: go,
                                    color: i == 0 ? Hue.ink : Colors.white.withValues(alpha: 0.55),
                                    textColor: i == 0 ? Colors.white : Hue.ink,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.lock_rounded, size: 18, color: Hue.ink),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(l.onDevice, style: context.type.labelMedium!.copyWith(color: Hue.ink)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The coloured bar that keeps the tool's identity on top of the neutral screens.
class FlowBar extends StatelessWidget {
  const FlowBar({super.key, required this.tool, required this.title, this.trailing});

  final Tool tool;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: tool.color,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
    ),
    padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top + 6, 14, 12),
    child: Row(
      children: [
        RoundIcon(
          icon: Icons.arrow_back_rounded,
          label: L10n.of(context).back,
          iconColor: Hue.ink,
          onTap: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Semantics(
            header: true,
            child: capText(Text(title, style: context.type.titleLarge!.copyWith(color: Hue.ink))),
          ),
        ),
        trailing ?? ToolGlyph(tool, size: 42),
      ],
    ),
  );
}

class _Setup extends StatelessWidget {
  const _Setup({required this.flow, required this.onAdd, required this.onRun});

  final FlowController flow;
  final VoidCallback onAdd, onRun;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tool = flow.tool;
    final locale = Localizations.localeOf(context).languageCode;
    final problem = flow.problem(l, locale);
    final full = fullScreenPanel(flow);
    return Column(
      children: [
        FlowBar(tool: tool, title: tool.title(l)),
        Expanded(
          child:
              full ??
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: CustomScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                        sliver: FileList(flow: flow, onAdd: onAdd),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverToBoxAdapter(child: OptionsPanel(flow: flow)),
                      ),
                    ],
                  ),
                ),
              ),
        ),
        Container(
          color: context.tone.card,
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 608),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    child: problem == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(problem, textAlign: TextAlign.center, style: context.type.labelMedium),
                            ),
                          ),
                  ),
                  BigButton(
                    label: tool.action(l, flow.files.length, flow.options),
                    color: tool.color,
                    badge: heavyWork(tool, flow.files, flow.options) ? const ProBadge(padding: EdgeInsets.only(left: 10)) : null,
                    onTap: problem == null ? onRun : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy({required this.flow});

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final percent = (flow.progress * 100).round();
    return ColoredBox(
      color: flow.tool.color,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CRing(size: 232, value: flow.progress, child: ToolGlyph(flow.tool, size: 122, loop: true)),
                const SizedBox(height: 34),
                Semantics(
                  label: '${flow.tool.busy(l)}, $percent%',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        '$percent%',
                        style: context.type.displayLarge!.copyWith(
                          color: Hue.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        flow.tool.busy(l),
                        textAlign: TextAlign.center,
                        style: context.type.bodyLarge!.copyWith(color: Hue.ink, fontSize: 17),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 200,
                  child: BigButton(
                    label: l.cancel,
                    color: Colors.white.withValues(alpha: 0.55),
                    textColor: Hue.ink,
                    onTap: flow.cancel,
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

class _Failed extends StatelessWidget {
  const _Failed({required this.flow, required this.onRetry});

  final FlowController flow;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      children: [
        FlowBar(tool: flow.tool, title: flow.tool.title(l)),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The jaw is open: the job never closed.
                    CMark(size: 84, color: context.tone.danger, angle: 20),
                    const SizedBox(height: 22),
                    Text(l.errTitle, style: context.type.displaySmall),
                    const SizedBox(height: 10),
                    Semantics(liveRegion: true, child: Text(flow.error!.message(l), style: context.type.bodyLarge)),
                    const SizedBox(height: 28),
                    BigButton(label: l.errBack, color: flow.tool.color, onTap: flow.backToOptions),
                    const SizedBox(height: 10),
                    BigButton(label: l.errRetry, color: context.tone.card, textColor: context.tone.text, onTap: onRetry),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog(this.file, this.engine);

  final PickedFile file;
  final Engine engine;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _text = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final l = L10n.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final open = await widget.engine.unlock(widget.file, _text.text);
      if (mounted) Navigator.pop(context, open);
    } on EngineError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.code == 'E_PASSWORD_REQUIRED' ? l.passwordWrong : e.message(l);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.passwordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.passwordBody(widget.file.name)),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            obscureText: true,
            autofocus: true,
            enableSuggestions: false,
            autocorrect: false,
            onSubmitted: (_) => _open(),
            decoration: InputDecoration(labelText: l.passwordLabel, errorText: _error),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l.passwordSkip)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _busy ? null : _open,
          child: Text(l.passwordOpen),
        ),
      ],
    );
  }
}
