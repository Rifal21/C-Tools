import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_info.dart';
import '../../core/engine.dart';
import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/release_notes.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/update.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tools.dart';
import '../../widgets/common.dart';
import '../files/files_screen.dart';
import '../flow/flow_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';
import 'shared_sheet.dart';
import 'whats_new.dart';

/// The three tabs from PRD 6.2, plus everything that can arrive from outside the app.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _tab = 0;
  StreamSubscription<Object?>? _events;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  /// Once after an update: what this version brings, from the changelog that ships inside the app.
  Future<void> _whatsNew() async {
    final settings = ref.read(settingsProvider.notifier);
    if (ref.read(settingsProvider).values['notes_seen'] == appVersion) return;
    await settings.set({'notes_seen': appVersion});
    final String markdown;
    try {
      // Read once per version, so there is nothing to keep in memory afterwards.
      markdown = await rootBundle.loadString('assets/CHANGELOG.md', cache: false);
    } on Object catch (_) {
      return;
    }
    final notes = releaseNotes(markdown, version: appVersion);
    if (notes.isEmpty || !mounted) return;
    final l = L10n.of(context);
    await showNotes(context, title: l.newTitle(appVersion), notes: notes);
  }

  Future<void> _start() async {
    final engine = ref.read(engineProvider);
    _events = engine.events.where((e) => e['type'] == 'shared').listen((_) => _takeShared());
    try {
      final info = await engine.startup();
      if (!mounted) return;
      final updates = ref.read(updateProvider.notifier)
        ..abi = info['abi'] as String?
        ..installer = info['installer'] as String?;
      unawaited(updates.daily());
      unawaited(_whatsNew());
      if (ref.read(flagsProvider).pro) unawaited(ref.read(proProvider.notifier).start());
      final tool = toolById(info['interrupted'] as String? ?? '');
      if (tool != null && mounted) {
        final l = L10n.of(context);
        toast(context, l.interrupted(tool.title(l)));
      }
    } on EngineError catch (_) {
      // Cleanup is best effort; it runs again on the next start.
    }
    final shared = await _takeShared();
    if (!shared && mounted) ref.read(analyticsProvider).log('app_open', {'source': 'launcher'});
  }

  Future<bool> _takeShared() async {
    if (!mounted) return false;
    final (files, source) = await ref.read(engineProvider).takeShared();
    if (files.isEmpty || !mounted) return false;
    ref.read(analyticsProvider).log('app_open', {'source': source});
    final l = L10n.of(context);
    final broken = files.where((f) => f.error != null && f.error != 'E_PASSWORD_REQUIRED');
    if (broken.isNotEmpty) toast(context, EngineError(broken.first.error!, broken.first.name).message(l));
    final usable = files.where((f) => !broken.contains(f)).toList();
    if (usable.isEmpty) return true;
    final tool = await showSharedSheet(context, usable);
    if (tool != null && mounted) {
      await Navigator.push(
        context,
        RevealRoute<void>(
          page: FlowScreen(tool: tool, initial: usable, entry: source),
        ),
      );
    }
    return true;
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
      // Home has a yellow header in both themes, so its status bar icons stay dark.
      value: (dark && _tab != 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              const StatusStrip(color: Hue.sun, child: HomeScreen()),
              FilesScreen(onGoHome: () => setState(() => _tab = 0)),
              const SettingsScreen(),
            ],
          ),
          bottomNavigationBar: _NavBar(
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: [(Icons.handyman_rounded, l.navHome), (Icons.folder_rounded, l.navFiles), (Icons.tune_rounded, l.navSettings)],
          ),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap, required this.items});

  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    final time = calm(context) ? Duration.zero : const Duration(milliseconds: 380);
    return ColoredBox(
      color: tone.card,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / items.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: time,
                    curve: Curves.easeOutBack,
                    left: w * index + 4,
                    width: w - 8,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, (icon, label)) in items.indexed)
                        Expanded(
                          child: Squish(
                            onTap: () => onTap(i),
                            selected: i == index,
                            radius: 18,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedRotation(
                                    turns: i == index && !calm(context) ? 0 : -0.04,
                                    duration: time,
                                    curve: Curves.elasticOut,
                                    child: Icon(icon, size: 25, color: i == index ? Hue.ink : tone.muted),
                                  ),
                                  const SizedBox(height: 2),
                                  capText(
                                    Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.type.labelMedium!.copyWith(
                                        fontSize: 12.5,
                                        height: 1.2,
                                        color: i == index ? Hue.ink : tone.muted,
                                      ),
                                    ),
                                    max: 1.25,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
