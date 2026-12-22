import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_info.dart';
import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/update.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../pro/pro_screen.dart';
import '../feedback/feedback_screen.dart';
import 'policy_screen.dart';

/// CORE-06.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(settingsProvider);
    final set = ref.read(settingsProvider.notifier).set;
    final quality = {'high': l.optHigh, 'medium': l.optMedium, 'low': l.optLow};
    final keep = {
      Keep.week.name: l.keep7,
      Keep.month.name: l.keep30,
      Keep.forever.name: l.keepForever,
      Keep.private.name: l.keepPrivate,
    };

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 32),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Semantics(header: true, child: Text(l.navSettings, style: context.type.displayMedium)),
              ),
              if (ref.watch(flagsProvider).pro) const _Pro(),
              _Group(l.setAppearance, [
                _Pick(
                  title: l.setTheme,
                  values: {'system': l.themeSystem, 'light': l.themeLight, 'dark': l.themeDark},
                  value: s.theme.name,
                  onPick: (v) => set({'theme': v}),
                ),
                _Pick(
                  title: l.setLanguage,
                  values: {'': l.langSystem, 'id': 'Bahasa Indonesia', 'en': 'English'},
                  value: s.locale?.languageCode ?? '',
                  onPick: (v) => set({'locale': v}),
                ),
              ]),
              _Group(l.setResults, [
                _Folder(settings: s),
                _Pick(title: l.setPdfQuality, values: quality, value: s.pdfQuality, onPick: (v) => set({'pdf_quality': v})),
                _Pick(title: l.setImageQuality, values: quality, value: s.imageQuality, onPick: (v) => set({'image_quality': v})),
                _Pick(
                  title: l.setRetention,
                  values: keep,
                  hints: {Keep.private.name: l.keepPrivateHint},
                  value: s.keep.name,
                  onPick: (v) async {
                    await set({'keep': v});
                    await ref.read(historyProvider.notifier).applyRetention();
                  },
                ),
              ]),
              _Group(l.setPrivacy, [
                const _Notifications(),
                SwitchListTile(
                  value: s.stats,
                  onChanged: (v) {
                    ref.read(analyticsProvider).allowed = v;
                    set({'stats': v ? '1' : '0'});
                  },
                  contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
                  title: Text(l.setStats, style: context.type.titleSmall),
                  subtitle: Text(l.setStatsHint, style: context.type.bodySmall),
                ),
                const _Cache(),
                _Item(
                  title: l.setWipe,
                  detail: l.setWipeHint,
                  danger: true,
                  onTap: () async {
                    if (!await confirm(context, title: l.setWipeTitle, body: l.setWipeBody, yes: l.delete, no: l.cancel)) return;
                    ref.read(analyticsProvider).allowed = false;
                    await ref.read(historyProvider.notifier).wipe();
                    if (context.mounted) toast(context, l.setWipeDone);
                  },
                ),
              ]),
              _Group(l.setAbout, [
                if (ref.watch(flagsProvider).feedback)
                  _Item(
                    title: l.fbTitle,
                    detail: l.fbSettingHint,
                    onTap: () => Navigator.push(context, RevealRoute<void>(page: const FeedbackScreen())),
                  ),
                if (ref.watch(updateProvider.notifier).enabled) ...[
                  SwitchListTile(
                    value: s.updates,
                    onChanged: (v) => set({'updates': v ? '1' : '0'}),
                    contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
                    title: Text(l.upSetting, style: context.type.titleSmall),
                    subtitle: Text(l.upSettingHint, style: context.type.bodySmall),
                  ),
                  _Item(
                    title: l.upCheck,
                    detail: l.setVersion(appVersion),
                    onTap: () async {
                      final answer = await ref.read(updateProvider.notifier).check();
                      if (!context.mounted) return;
                      final found = ref.read(updateProvider);
                      toast(context, switch (answer) {
                        UpdateAnswer.found when found != null => l.upTitle(found.version),
                        UpdateAnswer.failed => l.upFailed,
                        _ => l.upLatest,
                      });
                    },
                  ),
                ],
                _Item(
                  title: l.setPolicy,
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PolicyScreen())),
                ),
                _Item(
                  title: l.setLicenses,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'C-Tools',
                    applicationVersion: appVersion,
                    applicationLegalese: 'FKStudio IT Solution',
                  ),
                ),
                if (supportEmail.isNotEmpty) _Item(title: l.setSupport, detail: supportEmail, onTap: null),
              ]),
              const SizedBox(height: 30),
              Row(
                children: [
                  const SizedBox(width: 4),
                  CMark(size: 40, color: context.tone.text),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('C-Tools', style: context.type.titleMedium),
                        Text('by FKStudio IT Solution', style: context.type.bodySmall),
                        Text(l.setVersion(appVersion), style: context.type.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The way in to C-Tools Pro, and where an owner sees that it is active.
class _Pro extends ConsumerWidget {
  const _Pro();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final pro = ref.watch(proProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Squish(
        color: pro.active ? Hue.leaf : Hue.sun,
        radius: 26,
        onTap: () => Navigator.push(context, RevealRoute<void>(page: const ProScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('C-Tools Pro', style: context.type.titleLarge!.copyWith(color: Hue.ink)),
                    const SizedBox(height: 2),
                    Text(
                      pro.active
                          ? l.proActiveShort
                          : pro.pending != null
                          ? l.proWaitingTitle
                          : l.proTagline,
                      style: context.type.bodyMedium!.copyWith(color: Hue.ink),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Hue.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Semantics(header: true, child: Text(title, style: context.type.titleLarge)),
        ),
        Material(
          color: context.tone.card,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: context.tone.line),
                child,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({required this.title, required this.onTap, this.detail, this.danger = false});

  final String title;
  final String? detail;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minTileHeight: 62,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    title: Text(title, style: context.type.titleSmall!.copyWith(color: danger ? context.tone.danger : null)),
    subtitle: detail == null ? null : Text(detail!, style: context.type.bodySmall),
  );
}

class _Pick extends StatelessWidget {
  const _Pick({required this.title, required this.values, required this.value, required this.onPick, this.hints = const {}});

  final String title, value;
  final Map<String, String> values, hints;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => _Item(
    title: title,
    detail: values[value],
    onTap: () async {
      final picked = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: context.type.headlineMedium),
                const SizedBox(height: 16),
                for (final e in values.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Choice(
                      label: e.value,
                      hint: hints[e.key],
                      selected: e.key == value,
                      color: Hue.sun,
                      onTap: () => Navigator.pop(context, e.key),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      if (picked != null && picked != value) onPick(picked);
    },
  );
}

class _Folder extends ConsumerWidget {
  const _Folder({required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final set = ref.read(settingsProvider.notifier).set;
    return Row(
      children: [
        Expanded(
          child: _Item(
            title: l.setFolder,
            detail: settings.folderName ?? l.setFolderDefault,
            onTap: () async {
              try {
                final f = await ref.read(engineProvider).pickFolder();
                if (f != null) await set({'folder_uri': f.uri, 'folder_name': f.name});
              } on EngineError catch (e) {
                if (context.mounted) toast(context, e.message(l));
              }
            },
          ),
        ),
        if (settings.folderUri != null)
          RoundIcon(
            icon: Icons.restart_alt_rounded,
            label: l.setFolderReset,
            onTap: () => set({'folder_uri': '', 'folder_name': ''}),
          ),
      ],
    );
  }
}

class _Notifications extends ConsumerStatefulWidget {
  const _Notifications();

  @override
  ConsumerState<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<_Notifications> {
  bool? _on;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return _Item(
      title: l.setNotify,
      detail: switch (_on) {
        true => l.setNotifyOn,
        false => l.setNotifyOff,
        null => l.setNotifyHint,
      },
      onTap: () async {
        final on = await ref.read(engineProvider).askNotifications();
        if (mounted) setState(() => _on = on);
      },
    );
  }
}

class _Cache extends ConsumerStatefulWidget {
  const _Cache();

  @override
  ConsumerState<_Cache> createState() => _CacheState();
}

class _CacheState extends ConsumerState<_Cache> {
  Future<int>? _size;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    // Asked again whenever a new result lands, since that is when the cache grows.
    ref.listen(historyProvider, (_, _) {
      setState(() {
        _size = ref.read(engineProvider).cacheSize();
      });
    });
    _size ??= ref.read(engineProvider).cacheSize();
    return FutureBuilder(
      future: _size,
      builder: (context, snap) => _Item(
        title: l.setCache,
        detail: snap.hasData ? l.setCacheSize(formatBytes(snap.data!, locale)) : '',
        onTap: () async {
          final engine = ref.read(engineProvider);
          await engine.clearCache();
          if (!context.mounted) return;
          setState(() {
            _size = engine.cacheSize();
          });
          toast(context, l.setCacheDone);
        },
      ),
    );
  }
}
