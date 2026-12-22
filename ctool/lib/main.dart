import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/analytics.dart';
import 'core/flags.dart';
import 'core/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final (db, flags) = await (openStore(), Flags.load()).wait;
  final settings = await SettingsNotifier.read(db);

  final analytics = Analytics()..allowed = settings['stats'] == '1';
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    analytics.crash(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    analytics.crash(error, stack);
    return true;
  };
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Gabarito', 'gabarito_OFL.txt'),
      ('Plus Jakarta Sans', 'plus_jakarta_sans_OFL.txt'),
      ('PDFBox-Android', 'apache_2.txt'),
      ('U-2-Net (u2netp, silueta)', 'apache_2.txt'),
      ('AndroidX, Media3, CameraX, ML Kit Document Scanner client and Text Recognition', 'apache_2.txt'),
      ('ZXing', 'apache_2.txt'),
      ('ONNX Runtime', 'onnxruntime_MIT.txt'),
      ('Bouncy Castle', 'bouncycastle_MIT.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/licenses/$file'));
    }
  });

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        flagsProvider.overrideWithValue(flags),
        analyticsProvider.overrideWithValue(analytics),
        settingsProvider.overrideWith(() => SettingsNotifier(settings)),
      ],
      child: const CToolApp(intro: true),
    ),
  );
}
