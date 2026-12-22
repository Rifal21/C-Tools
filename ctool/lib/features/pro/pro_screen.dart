import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';

String proErrorText(ProError e, L10n l) => switch (e.reason) {
  'network' => l.proErrNetwork,
  'not_found' => l.proErrNotFound,
  'device_limit' => l.proErrDevices,
  'already_pro' => l.proErrAlready,
  'payment_unavailable' || 'method_unavailable' => l.proErrPay,
  'too_many' => l.proErrMany,
  'invalid' => l.proEmailBad,
  'not_on_sale' => l.proClosed,
  _ => l.proErrServer,
};

/// Looks like an address; whether it exists is for the mail server to say.
bool looksLikeEmail(String s) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]{2,}$').hasMatch(s.trim());

String rupiah(int amount) => 'Rp${NumberFormat('#,##0', 'id').format(amount)}';

/// What Pro is, buying it, waiting for the payment, and the code once it is active.
class ProScreen extends ConsumerStatefulWidget {
  const ProScreen({super.key});

  @override
  ConsumerState<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends ConsumerState<ProScreen> with WidgetsBindingObserver {
  late Future<ProOffer> _offer = _ask();
  Timer? _timer;

  Future<ProOffer> _ask() async {
    final offer = await ref.read(proShopProvider).offer();
    // Remembered so the price can be named elsewhere without asking again.
    if (mounted) await ref.read(settingsProvider.notifier).set({'pro_price': '${offer.price}'});
    return offer;
  }

  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      // Null until the phone first reports it.
      if ((WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) == AppLifecycleState.resumed) _poll();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the payment page is the moment the answer is most likely to have changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _poll();
  }

  Future<void> _poll({bool asked = false}) async {
    if (_asking || !mounted || ref.read(proProvider).pending == null) return;
    _asking = true;
    if (asked) setState(() {});
    final l = L10n.of(context);
    try {
      final answer = await ref.read(proProvider.notifier).poll();
      if (!mounted) return;
      switch (answer) {
        case PollAnswer.paid:
          toast(context, l.proThanks);
        case PollAnswer.closed:
          toast(context, l.proExpired);
        case PollAnswer.waiting:
          if (asked) toast(context, l.proNotYet);
      }
    } on ProError catch (e) {
      if ((asked || e.reason == 'device_limit') && mounted) toast(context, proErrorText(e, l));
    } finally {
      _asking = false;
      if (asked && mounted) setState(() {});
    }
  }

  Future<void> _open(String url) async {
    final l = L10n.of(context);
    if (!await ref.read(engineProvider).openLink(url) && mounted) toast(context, l.noApp);
  }

  Future<void> _sheet(Widget child) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => child,
  );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final pro = ref.watch(proProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('C-Tools Pro')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (pro.active)
                  _Owned(pro)
                else if (pro.pending case final pending?)
                  _Waiting(
                    pending: pending,
                    busy: _asking,
                    onOpen: () => _open(pending.url),
                    onCheck: () => _poll(asked: true),
                    onChange: ref.read(proProvider.notifier).forget,
                  )
                else
                  FutureBuilder(
                    future: _offer,
                    builder: (context, snap) => _Offer(
                      offer: snap.data,
                      error: snap.hasError && snap.connectionState == ConnectionState.done
                          ? proErrorText(snap.error is ProError ? snap.error! as ProError : const ProError('server'), l)
                          : null,
                      onRetry: () => setState(() {
                        _offer = _ask();
                      }),
                      onBuy: (offer) => _sheet(_BuySheet(offer: offer, onPay: _open, onRestore: () => _sheet(const _RestoreSheet()))),
                    ),
                  ),
                if (!pro.active) ...[
                  const SizedBox(height: 10),
                  TextButton(onPressed: () => _sheet(const _RestoreSheet()), child: Text(l.proRestore)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Offer extends StatelessWidget {
  const _Offer({required this.offer, required this.error, required this.onRetry, required this.onBuy});

  final ProOffer? offer;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<ProOffer> onBuy;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final offer = this.offer;
    final open = offer != null && offer.onSale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
          decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(30)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              capText(Text(l.proTagline, style: context.type.headlineMedium!.copyWith(color: Hue.ink))),
              if (open) ...[
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: capText(Text(rupiah(offer.price), style: context.type.displayMedium!.copyWith(color: Hue.ink, fontSize: 44))),
                ),
                Text(l.proOnce, style: context.type.bodyMedium!.copyWith(color: Hue.ink)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        _Benefit(Icons.block_rounded, Hue.tomato, l.proNoAds, l.proNoAdsHint),
        _Benefit(Icons.description_rounded, Hue.sky, l.proWord, l.proWordHint),
        _Benefit(Icons.hd_rounded, Hue.leaf, l.proQuality, l.proQualityHint),
        _Benefit(Icons.filter_none_rounded, Hue.pink, l.proMany, l.proManyHint),
        _Benefit(Icons.badge_rounded, Hue.aqua, l.proLooks, l.proLooksHint),
        _Benefit(Icons.link_rounded, Hue.sky, l.proLinks, l.proLinksHint),
        const SizedBox(height: 8),
        if (error case final text?)
          Notice(
            text,
            icon: Icons.wifi_off_rounded,
            action: TextButton(onPressed: onRetry, child: Text(l.proRetry)),
          )
        else if (offer != null && !open)
          Notice(l.proClosed)
        else ...[
          BigButton(label: l.proBuy, busy: offer == null, onTap: open ? () => onBuy(offer) : null),
          if (open) ...[
            const SizedBox(height: 12),
            Text(l.proPhones(offer.maxDevices), textAlign: TextAlign.center, style: context.type.bodySmall),
          ],
        ],
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.color, this.title, this.hint);

  final IconData icon;
  final Color color;
  final String title, hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, color: Hue.ink),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.type.titleMedium),
              Text(hint, style: context.type.bodyMedium!.copyWith(color: context.tone.muted)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting({
    required this.pending,
    required this.busy,
    required this.onOpen,
    required this.onCheck,
    required this.onChange,
  });

  final PendingPayment pending;
  final bool busy;
  final VoidCallback onOpen, onCheck, onChange;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(pending.until.toLocal()), alwaysUse24HourFormat: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
          decoration: BoxDecoration(color: Hue.aqua, borderRadius: BorderRadius.circular(30)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.hourglass_top_rounded, color: Hue.ink, size: 34),
              const SizedBox(height: 12),
              Text(l.proWaitingTitle, style: context.type.headlineMedium!.copyWith(color: Hue.ink)),
              const SizedBox(height: 6),
              Text(l.proWaitingBody(pending.method, time), style: context.type.bodyLarge!.copyWith(color: Hue.ink)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        BigButton(label: l.proOpenPay, icon: Icons.open_in_new_rounded, onTap: onOpen),
        const SizedBox(height: 10),
        BigButton(
          label: l.proCheck,
          busy: busy,
          color: context.tone.card,
          textColor: context.tone.text,
          onTap: onCheck,
        ),
        const SizedBox(height: 10),
        TextButton(onPressed: onChange, child: Text(l.proChange)),
      ],
    );
  }
}

class _Owned extends StatelessWidget {
  const _Owned(this.pro);

  final ProState pro;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(color: Hue.leaf, borderRadius: BorderRadius.circular(30)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder(
            tween: Tween(begin: calm(context) ? 1.0 : 0.4, end: 1.0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: const Icon(Icons.verified_rounded, color: Hue.ink, size: 44),
          ),
          const SizedBox(height: 12),
          Text(l.proActiveShort, style: context.type.headlineMedium!.copyWith(color: Hue.ink)),
          if (pro.code.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(l.proCode, style: context.type.titleSmall!.copyWith(color: Hue.ink)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: SelectableText(pro.code, maxLines: 1, style: context.type.titleLarge!.copyWith(color: Hue.ink, letterSpacing: 0.5)),
                  ),
                ),
                RoundIcon(
                  icon: Icons.copy_rounded,
                  label: l.qrCopy,
                  iconColor: Hue.ink,
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: pro.code));
                    if (context.mounted) toast(context, l.proCopied);
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(l.proCodeHint(pro.email), style: context.type.bodyMedium!.copyWith(color: Hue.ink)),
          ],
        ],
      ),
    );
  }
}

/// Leaves room for the keyboard.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.type.headlineMedium),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );
}

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller, this.error, this.hint});

  final TextEditingController controller;
  final String? error, hint;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.emailAddress,
    autofillHints: const [AutofillHints.email],
    autocorrect: false,
    textInputAction: TextInputAction.done,
    decoration: InputDecoration(labelText: L10n.of(context).proEmail, helperText: hint, helperMaxLines: 6, errorText: error, errorMaxLines: 3),
  );
}

class _BuySheet extends ConsumerStatefulWidget {
  const _BuySheet({required this.offer, required this.onPay, required this.onRestore});

  final ProOffer offer;
  final ValueChanged<String> onPay;
  final VoidCallback onRestore;

  @override
  ConsumerState<_BuySheet> createState() => _BuySheetState();
}

class _BuySheetState extends ConsumerState<_BuySheet> {
  late final _email = TextEditingController(text: ref.read(proProvider).email);
  // QRIS comes first from the server and suits most people.
  late PayMethod? _method = widget.offer.methods.firstOrNull;
  bool _busy = false, _already = false;
  String? _emailError, _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final l = L10n.of(context);
    final method = _method;
    setState(() {
      _already = false;
      _emailError = looksLikeEmail(_email.text) ? null : l.proEmailBad;
      _error = method == null ? l.proPickMethod : null;
    });
    if (_emailError != null || method == null) return;
    setState(() => _busy = true);
    try {
      final url = await ref.read(proProvider.notifier).buy(_email.text, method);
      if (!mounted) return;
      Navigator.pop(context);
      widget.onPay(url);
    } on ProError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _already = e.reason == 'already_pro';
        e.reason == 'invalid' ? _emailError = l.proEmailBad : _error = proErrorText(e, l);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final groups = {'qris': l.proGroupQris, 'ewallet': l.proGroupWallet, 'va': l.proGroupVa, 'retail': l.proGroupRetail};
    Widget choice(PayMethod m, {String? hint}) => Choice(
      label: m.name,
      hint: hint,
      selected: _method == m,
      color: Hue.sun,
      onTap: () => setState(() => _method = m),
    );
    return _SheetBody(
      title: l.proBuy,
      children: [
        _EmailField(controller: _email, error: _emailError, hint: l.proEmailHint),
        const SizedBox(height: 4),
        for (final g in groups.entries)
          if (widget.offer.methods.where((m) => m.group == g.key).toList() case final list when list.isNotEmpty)
            OptionGroup(
              label: g.key == 'qris' ? l.proPayWith : g.value,
              child: g.key == 'qris'
                  ? choice(list.first, hint: l.proQrisHint)
                  : Wrap(spacing: 8, runSpacing: 8, children: [for (final m in list) choice(m)]),
            ),
        const SizedBox(height: 22),
        if (_error case final text?) ...[
          Notice(
            text,
            icon: Icons.error_outline_rounded,
            action: _already
                ? TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onRestore();
                    },
                    child: Text(l.proRestoreDo),
                  )
                : null,
          ),
          const SizedBox(height: 12),
        ],
        BigButton(label: l.proPay(rupiah(widget.offer.price)), busy: _busy, onTap: _pay),
      ],
    );
  }
}

class _RestoreSheet extends ConsumerStatefulWidget {
  const _RestoreSheet();

  @override
  ConsumerState<_RestoreSheet> createState() => _RestoreSheetState();
}

class _RestoreSheetState extends ConsumerState<_RestoreSheet> {
  late final _email = TextEditingController(text: ref.read(proProvider).email);
  late final _code = TextEditingController(text: ref.read(proProvider).code);
  bool _busy = false;
  String? _emailError, _note;
  bool _bad = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _say(String text, {required bool bad}) => setState(() {
    _note = text;
    _bad = bad;
  });

  Future<void> _run(Future<void> Function() work, {required VoidCallback done}) async {
    final l = L10n.of(context);
    setState(() {
      _note = null;
      _emailError = looksLikeEmail(_email.text) ? null : l.proEmailBad;
    });
    if (_emailError != null) return;
    setState(() => _busy = true);
    try {
      await work();
      if (mounted) done();
    } on ProError catch (e) {
      if (mounted) _say(proErrorText(e, l), bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final pro = ref.read(proProvider.notifier);
    return _SheetBody(
      title: l.proRestoreTitle,
      children: [
        Text(l.proRestoreBody, style: context.type.bodyMedium),
        const SizedBox(height: 16),
        _EmailField(controller: _email, error: _emailError),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: l.proCodeField),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        if (_note case final text?) ...[
          Notice(text, icon: _bad ? Icons.error_outline_rounded : Icons.mark_email_read_rounded),
          const SizedBox(height: 12),
        ],
        BigButton(
          label: l.proRestoreDo,
          busy: _busy,
          onTap: _code.text.trim().isEmpty
              ? null
              : () => _run(
                  () => pro.restore(_email.text, _code.text),
                  done: () {
                    toast(context, l.proThanks);
                    Navigator.pop(context);
                  },
                ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: _busy
              ? null
              : () => _run(() => pro.remind(_email.text), done: () => _say(l.proCodeSent, bad: false)),
          child: Text(l.proSendCode),
        ),
      ],
    );
  }
}
