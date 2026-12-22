import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/feedback.dart';
import '../../core/motion.dart';
import '../../core/pro.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../pro/pro_screen.dart';

/// Five stars that pop when chosen. Read out as "3 of 5" and changeable with a screen reader.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, required this.onPick, this.size = 46, this.color = Hue.ink});

  final int value;
  final ValueChanged<int> onPick;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            button: true,
            selected: i <= value,
            label: l.fbStar(i),
            excludeSemantics: true,
            onTap: () => onPick(i),
            child: InkResponse(
              onTap: () {
                HapticFeedback.selectionClick();
                onPick(i);
              },
              radius: size * 0.6,
              child: Padding(
                padding: EdgeInsets.all(size * 0.08),
                child: AnimatedScale(
                  scale: i <= value ? 1.12 : 1,
                  duration: Duration(milliseconds: calm(context) ? 0 : 260),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: size,
                    color: i <= value ? Hue.sun : color,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Rating and a message for fkstudio, from Settings or from the rating card.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, this.rating = 0, this.tool});

  final int rating;

  /// The tool whose result was on screen, in Indonesian, so the admin reads it the same whatever the app language.
  final String? tool;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  late int _rating = widget.rating;
  late String _kind = widget.rating > 0 && widget.rating <= 3 ? 'problem' : (widget.rating >= 4 ? 'praise' : 'idea');
  final _message = TextEditingController();
  late final _email = TextEditingController(text: ref.read(proProvider).email);
  bool _details = true, _busy = false;

  /// Once chosen by hand, the kind no longer follows the stars.
  bool _kindChosen = false;
  String? _error, _emailError;

  @override
  void dispose() {
    _message.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = L10n.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    final email = _email.text.trim();
    setState(() {
      _emailError = email.isEmpty || looksLikeEmail(email) ? null : l.proEmailBad;
      _error = _rating == 0 && _message.text.trim().isEmpty ? l.fbEmpty : null;
    });
    if (_emailError != null || _error != null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(feedbackProvider)
          .send(
            rating: _rating == 0 ? null : _rating,
            kind: _kind,
            message: _message.text,
            email: email,
            tool: widget.tool,
            details: _details,
          );
      if (!mounted) return;
      toast(context, l.fbThanks);
      Navigator.pop(context);
    } on ProError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.reason == 'too_many' ? l.fbTooMany : proErrorText(e, l);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final kinds = {'problem': l.fbProblem, 'idea': l.fbIdea, 'praise': l.fbPraise, 'other': l.fbOther};
    return Scaffold(
      appBar: AppBar(title: Text(l.fbTitle)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                        decoration: BoxDecoration(color: Hue.sun.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(26)),
                        child: Column(
                          children: [
                            Text(l.fbAsk, textAlign: TextAlign.center, style: context.type.titleLarge),
                            const SizedBox(height: 10),
                            FittedBox(
                              child: StarRow(
                                value: _rating,
                                color: context.tone.text,
                                onPick: (v) => setState(() {
                                  _rating = v;
                                  if (!_kindChosen) _kind = v <= 3 ? 'problem' : 'praise';
                                }),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _rating == 0 ? l.fbStarsHint : [l.fbRate1, l.fbRate2, l.fbRate3, l.fbRate4, l.fbRate5][_rating - 1],
                              style: context.type.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      OptionGroup(
                        label: l.fbKind,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final e in kinds.entries)
                              Choice(
                                label: e.value,
                                selected: _kind == e.key,
                                color: Hue.sky,
                                onTap: () => setState(() {
                                  _kind = e.key;
                                  _kindChosen = true;
                                }),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _message,
                        minLines: 4,
                        maxLines: 10,
                        maxLength: 4000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l.fbMessage,
                          hintText: _kind == 'problem' ? l.fbMessageProblem : l.fbMessageHint,
                          hintMaxLines: 3,
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: l.fbEmail,
                          helperText: l.fbEmailHint,
                          helperMaxLines: 3,
                          errorText: _emailError,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        value: _details,
                        onChanged: (v) => setState(() => _details = v),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(l.fbDetails, style: context.type.titleSmall),
                        subtitle: Text(l.fbDetailsHint, style: context.type.bodySmall),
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
                      if (_error case final text?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(text, textAlign: TextAlign.center, style: context.type.labelMedium),
                          ),
                        ),
                      BigButton(label: l.fbSend, icon: Icons.send_rounded, busy: _busy, onTap: _send),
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
}

/// Asked now and then on a result screen. Good ratings are sent at once; low ones ask what went wrong.
class RateCard extends ConsumerStatefulWidget {
  const RateCard({super.key, this.tool});

  final String? tool;

  @override
  ConsumerState<RateCard> createState() => _RateCardState();
}

class _RateCardState extends ConsumerState<RateCard> {
  int _rating = 0;
  bool _sent = false, _gone = false;

  Future<void> _pick(int v) async {
    setState(() => _rating = v);
    if (v <= 3) {
      await Navigator.push(
        context,
        RevealRoute<void>(
          page: FeedbackScreen(rating: v, tool: widget.tool),
        ),
      );
      if (mounted && ref.read(settingsProvider).values['rate_state'] == 'sent') setState(() => _gone = true);
      return;
    }
    try {
      await ref.read(feedbackProvider).send(rating: v, kind: 'praise', tool: widget.tool);
      if (mounted) setState(() => _sent = true);
    } on ProError catch (_) {
      // Offline: the card simply stays, and it can be tried again.
      if (mounted) toast(context, L10n.of(context).proErrNetwork);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AnimatedSize(
      duration: Duration(milliseconds: calm(context) ? 0 : 280),
      curve: Curves.easeOutCubic,
      child: _gone
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
              decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(24)),
              child: _sent
                  ? Row(
                      children: [
                        const Icon(Icons.favorite_rounded, color: Hue.ink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(l.fbThanksShort, style: context.type.titleMedium!.copyWith(color: Hue.ink)),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: Hue.ink),
                          onPressed: () => Navigator.push(
                            context,
                            RevealRoute<void>(
                              page: FeedbackScreen(rating: _rating, tool: widget.tool),
                            ),
                          ),
                          child: Text(l.fbWriteMore),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(l.fbCardTitle, style: context.type.titleLarge!.copyWith(color: Hue.ink)),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(foregroundColor: Hue.ink),
                              onPressed: () async {
                                setState(() => _gone = true);
                                await ref.read(feedbackProvider).later();
                              },
                              child: Text(l.upLater),
                            ),
                          ],
                        ),
                        FittedBox(
                          child: StarRow(value: _rating, size: 40, onPick: _pick),
                        ),
                      ],
                    ),
            ),
    );
  }
}
