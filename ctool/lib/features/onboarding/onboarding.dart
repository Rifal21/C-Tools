import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_info.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tools.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../../widgets/glyph.dart';

/// CORE-07. Three pages; the background blends between their colours as you swipe.
class Onboarding extends ConsumerStatefulWidget {
  const Onboarding({super.key});

  @override
  ConsumerState<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<Onboarding> {
  final _pages = PageController();
  int _page = 0;
  bool _asking = false;

  static const _colors = [Hue.sun, Hue.leaf, Hue.sky];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _done({bool notify = false}) async {
    if (_asking) return;
    _asking = true;
    if (notify) await ref.read(engineProvider).askNotifications();
    // Someone new has nothing to compare with, so the notes of this version are not shown to them.
    await ref.read(settingsProvider.notifier).set({'onboarded': '1', 'notes_seen': appVersion});
  }

  void _next() => calm(context)
      ? _pages.jumpToPage(_page + 1)
      : _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubicEmphasized);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final texts = [(l.onbTitle1, l.onbBody1), (l.onbTitle2, l.onbBody2), (l.onbTitle3, l.onbBody3)];
    final last = _page == 2;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _pages,
          builder: (context, child) {
            final at = _pages.hasClients && _pages.position.haveDimensions ? _pages.page! : 0.0;
            final i = at.floor().clamp(0, 1);
            return ColoredBox(color: Color.lerp(_colors[i], _colors[i + 1], (at - i).clamp(0, 1))!, child: child);
          },
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: 3,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) => LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight - 36),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: (box.maxHeight * (largeText(context) ? 0.3 : 0.44)).clamp(110, 330),
                                child: Align(alignment: Alignment.bottomLeft, child: _art(i)),
                              ),
                              const SizedBox(height: 34),
                              capText(Text(texts[i].$1, style: context.type.displayMedium!.copyWith(color: Hue.ink))),
                              const SizedBox(height: 14),
                              Text(texts[i].$2, style: context.type.bodyLarge!.copyWith(color: Hue.ink, fontSize: 17)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  child: Column(
                    children: [
                      BigButton(
                        label: last ? l.onbAllow : l.onbNext,
                        color: Hue.ink,
                        textColor: Colors.white,
                        onTap: last ? () => _done(notify: true) : _next,
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Hue.ink),
                        onPressed: _done,
                        child: Text(last ? l.onbStart : l.onbSkip),
                      ),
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

  Widget _art(int i) => ExcludeSemantics(
    child: FittedBox(
      child: switch (i) {
        0 => SizedBox(
          width: 320,
          height: 300,
          child: Stack(
            children: [
              for (final (id, x, y, s, turn) in const [
                ('doc.merge_pdf', 0.0, 8.0, 132.0, -0.05),
                ('img.remove_bg', 150.0, 0.0, 158.0, 0.04),
                ('doc.compress_pdf', 14.0, 154.0, 142.0, 0.03),
                ('doc.image_to_pdf', 172.0, 172.0, 122.0, -0.04),
              ])
                Positioned(
                  left: x,
                  top: y,
                  child: Transform.rotate(
                    angle: turn,
                    child: Container(
                      width: s,
                      height: s,
                      padding: EdgeInsets.all(s * 0.14),
                      decoration: BoxDecoration(color: toolById(id)!.color, borderRadius: BorderRadius.circular(s * 0.26)),
                      child: ToolGlyph(toolById(id)!, size: s * 0.72, playOnShow: true),
                    ),
                  ),
                ),
            ],
          ),
        ),
        1 => const _PhoneLock(),
        _ => SizedBox(
          width: 260,
          height: 240,
          child: Center(
            child: CRing(size: 220, value: 0.72, child: ToolGlyph(toolById('doc.compress_pdf')!, size: 118, playOnShow: true)),
          ),
        ),
      },
    ),
  );
}

/// A document staying inside the phone: the promise on this page, drawn.
class _PhoneLock extends StatelessWidget {
  const _PhoneLock();

  @override
  Widget build(BuildContext context) => Container(
    width: 190,
    height: 300,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: Hue.ink, borderRadius: BorderRadius.circular(38)),
    child: Container(
      decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(27)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ToolGlyph(toolById('doc.scan')!, size: 132, playOnShow: true),
          const Positioned(bottom: 18, child: CMark(size: 44)),
        ],
      ),
    ),
  );
}
