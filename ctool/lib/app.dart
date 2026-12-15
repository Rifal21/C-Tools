import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'features/home/shell.dart';
import 'features/onboarding/onboarding.dart';
import 'l10n/app_localizations.dart';

class CToolApp extends ConsumerWidget {
  const CToolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'C-Tool',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.theme,
      locale: settings.locale,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: settings.onboarded ? const Shell() : const Onboarding(),
    );
  }
}
