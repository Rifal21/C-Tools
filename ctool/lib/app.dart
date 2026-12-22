import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'features/home/intro.dart';
import 'features/home/shell.dart';
import 'features/onboarding/onboarding.dart';
import 'l10n/app_localizations.dart';

class CToolApp extends ConsumerWidget {
  const CToolApp({super.key, this.intro = false});

  /// The opening animation, played on a real launch and left out of tests.
  final bool intro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'C-Tools',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.theme,
      locale: settings.locale,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: settings.onboarded ? const Shell() : const Onboarding(),
      // Above every page, so the opening plays once over whatever comes first.
      builder: (context, child) => intro ? Intro(child: child!) : child!,
    );
  }
}
