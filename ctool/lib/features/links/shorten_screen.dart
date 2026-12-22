import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/links.dart';
import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/common.dart';
import '../flow/flow_screen.dart';
import '../pro/pro_screen.dart';
import '../qr/qr_screen.dart';

/// UTIL-02. Long addresses made short on fkstudio.id, with clicks counted. The one tool that needs internet.
class ShortenScreen extends ConsumerStatefulWidget {
  const ShortenScreen({super.key, this.entry = 'home'});

  final String entry;

  @override
  ConsumerState<ShortenScreen> createState() => _ShortenScreenState();
}

class _ShortenScreenState extends ConsumerState<ShortenScreen> {
  final _url = TextEditingController();
  final _alias = TextEditingController();
  bool _busy = false, _own = false;
  String? _error;
  ShortLink? _made;

  Tool get _tool => toolById('util.shorten')!;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).log('tool_view', {'tool_id': _tool.id, 'entry': widget.entry});
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(linksProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _url.dispose();
    _alias.dispose();
    super.dispose();
  }

  String _error2(ProError e, L10n l) => switch (e.reason) {
    'bad_url' || 'invalid' => l.lnBadUrl,
    'bad_alias' => l.lnBadAlias,
    'alias_taken' => l.lnTaken,
    'blocked' => l.lnBlocked,
    'too_many' => l.lnTooMany,
    'free_limit' => l.lnFreeUsed,
    _ => proErrorText(e, l),
  };

  Future<void> _make() async {
    final l = L10n.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    if (_url.text.trim().isEmpty) return setState(() => _error = l.lnEmpty);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await ref.read(linksProvider.notifier).make(_url.text, alias: _own ? _alias.text : '');
      if (!mounted) return;
      ref.read(analyticsProvider).log('process_success', {'tool_id': _tool.id});
      unawaited(HapticFeedback.mediumImpact());
      setState(() {
        _made = link;
        _busy = false;
      });
      _url.clear();
      _alias.clear();
    } on ProError catch (e) {
      if (e.reason == 'free_limit') ref.read(linksProvider.notifier).leftToday = 0;
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _error2(e, l);
        });
      }
    }
  }

  Future<void> _getPro() async {
    await Navigator.push(context, RevealRoute<void>(page: const ProScreen()));
    if (!mounted) return;
    // Bought or restored: the server now counts this phone as Pro.
    await ref.read(linksProvider.notifier).refresh();
    if (mounted) setState(() => _error = null);
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (text.isNotEmpty) setState(() => _url.text = text);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final links = ref.watch(linksProvider);
    // Without Pro: one link a day, and no ad to get another.
    final free = !ref.watch(proProvider).active;
    final left = ref.read(linksProvider.notifier).leftToday;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: Column(
          children: [
            FlowBar(tool: _tool, title: _tool.title(l)),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: RefreshIndicator(
                    onRefresh: ref.read(linksProvider.notifier).refresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        TextField(
                          controller: _url,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          textInputAction: TextInputAction.go,
                          onSubmitted: (_) => _make(),
                          decoration: InputDecoration(
                            labelText: l.lnUrl,
                            hintText: 'https://',
                            suffixIcon: IconButton(tooltip: l.lnPaste, icon: const Icon(Icons.content_paste_rounded), onPressed: _paste),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          value: _own,
                          onChanged: (v) => setState(() => _own = v),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          title: Text(l.lnOwn, style: context.type.titleSmall),
                          subtitle: Text(l.lnOwnHint, style: context.type.bodySmall),
                        ),
                        AnimatedSize(
                          duration: Duration(milliseconds: calm(context) ? 0 : 220),
                          child: _own
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: TextField(
                                    controller: _alias,
                                    autocorrect: false,
                                    maxLength: 40,
                                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9-]'))],
                                    decoration: InputDecoration(
                                      labelText: l.lnAlias,
                                      prefixText: 'fkstudio.id/s/',
                                      hintText: 'lamaran-rani',
                                    ),
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                        if (_error case final text?) ...[const SizedBox(height: 12), Notice(text, icon: Icons.error_outline_rounded)],
                        const SizedBox(height: 16),
                        if (free && left == 0)
                          BigButton(label: l.lnUnlock, icon: Icons.bolt_rounded, color: Hue.sun, onTap: _getPro)
                        else
                          BigButton(
                            label: l.lnMake,
                            icon: Icons.link_rounded,
                            color: _tool.color,
                            busy: _busy,
                            badge: free ? const ProBadge(padding: EdgeInsets.only(left: 10)) : null,
                            onTap: _make,
                          ),
                        const SizedBox(height: 8),
                        Text(
                          free ? (left == 0 ? l.lnFreeUsed : l.lnFreeLeft) : l.lnNote,
                          style: context.type.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        if (_made case final link?) ...[const SizedBox(height: 20), _Made(link: link, tool: _tool)],
                        if (links.isNotEmpty) ...[
                          OptionGroup(
                            label: l.lnMine,
                            child: Column(children: [for (final link in links) _LinkRow(link: link)]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The new link, large, with what one usually does next.
class _Made extends ConsumerWidget {
  const _Made({required this.link, required this.tool});

  final ShortLink link;
  final Tool tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final engine = ref.read(engineProvider);
    return TweenAnimationBuilder(
      tween: Tween(begin: calm(context) ? 1.0 : 0.85, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(color: tool.color, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.lnReady, style: context.type.titleSmall!.copyWith(color: Hue.ink)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SelectableText(
                link.short.replaceFirst(RegExp('^https?://'), ''),
                style: context.type.headlineMedium!.copyWith(color: Hue.ink),
              ),
            ),
            Text(
              link.url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.bodySmall!.copyWith(color: Hue.ink),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(Icons.copy_rounded, l.qrCopy, () async {
                  await Clipboard.setData(ClipboardData(text: link.short));
                  if (context.mounted) toast(context, l.lnCopied);
                }),
                _Pill(Icons.share_rounded, l.share, () => engine.shareText(link.short)),
                _Pill(
                  Icons.qr_code_rounded,
                  l.lnQr,
                  () => Navigator.push(
                    context,
                    RevealRoute<void>(
                      page: QrScreen(entry: 'chain', link: link.short),
                    ),
                  ),
                ),
                _Pill(Icons.open_in_new_rounded, l.qrOpenLink, () => engine.openLink(link.short)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Squish(
    color: Colors.white,
    radius: 14,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: Hue.ink),
          const SizedBox(width: 6),
          Text(label, style: context.type.labelLarge!.copyWith(color: Hue.ink)),
        ],
      ),
    ),
  );
}

class _LinkRow extends ConsumerWidget {
  const _LinkRow({required this.link});

  final ShortLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.tone.card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: link.short));
            if (context.mounted) toast(context, l.lnCopied);
          },
          title: Text(
            link.short.replaceFirst(RegExp('^https?://'), ''),
            style: context.type.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${l.lnClicks(link.clicks)} · ${DateFormat.yMMMd(locale).format(link.created.toLocal())}\n${link.url}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type.bodySmall,
          ),
          trailing: RoundIcon(
            icon: Icons.delete_outline_rounded,
            label: l.delete,
            onTap: () async {
              if (!await confirm(context, title: l.lnRemoveTitle, body: l.lnRemoveBody, yes: l.delete, no: l.cancel)) return;
              try {
                await ref.read(linksProvider.notifier).remove(link);
              } on ProError catch (e) {
                if (context.mounted) toast(context, proErrorText(e, l));
              }
            },
          ),
        ),
      ),
    );
  }
}
