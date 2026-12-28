import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ctool/app.dart';
import 'package:ctool/core/app_info.dart';
import 'package:ctool/core/flags.dart';
import 'package:ctool/core/store.dart';
import 'package:ctool/core/motion.dart';
import 'package:ctool/core/pro.dart';
import 'package:ctool/core/update.dart';
import 'package:ctool/registry/tools.dart';
import 'package:ctool/core/engine.dart';
import 'package:ctool/features/ads/ad_screen.dart';
import 'package:ctool/features/flow/result_view.dart';
import 'package:ctool/features/feedback/feedback_screen.dart';
import 'package:ctool/features/home/intro.dart';
import 'package:ctool/features/home/whats_new.dart';
import 'package:ctool/features/settings/settings_screen.dart';
import 'package:ctool/features/letter/letter_screen.dart' show FormInput;
import 'package:ctool/features/letter/look_card.dart';
import 'package:ctool/features/links/shorten_screen.dart';
import 'package:ctool/core/links.dart';
import 'package:ctool/features/pro/pro_screen.dart';
import 'package:ctool/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _Settings extends SettingsNotifier {
  _Settings(super.initial);
  @override
  Future<void> set(Map<String, String> changes) async => state = Settings({...state.values, ...changes});
}

class _History extends HistoryNotifier {
  @override
  Future<List<HistoryEntry>> build() async => const [];
  @override
  Future<void> add(toolId, inputs, result) async {}
}

class _Favorites extends FavoritesNotifier {
  @override
  Future<Set<String>> build() async => {'img.remove_bg'};
}

/// Set SHOTS to a folder to keep a picture of every screen.
final _shots = Platform.environment['SHOTS'];

void main() {
  setUpAll(() async {
    Future<void> load(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
      await loader.load();
    }

    await load('Gabarito', ['assets/fonts/Gabarito-600.ttf', 'assets/fonts/Gabarito-800.ttf']);
    await load('PlusJakartaSans', [
      for (final w in [400, 600, 700]) 'assets/fonts/PlusJakartaSans-$w.ttf',
    ]);
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) await load('MaterialIcons', [icons.path]);
  });

  for (final (label, size, theme, scale, locale) in [
    ('light', const Size(360, 760), 'light', 1.0, 'id'),
    ('dark', const Size(400, 860), 'dark', 1.0, 'en'),
    ('bigtext', const Size(320, 600), 'light', 2.0, 'id'),
    ('tablet', const Size(800, 1180), 'light', 1.0, 'id'),
  ]) {
    group(label, () {
      late FakeEngine engine;
      late FakeShop shop;

      Future<void> open(
        WidgetTester tester, {
        bool onboarded = true,
        String recent = '',
        Map<String, String> extra = const {},
        bool intro = false,
      }) async {
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        engine = FakeEngine();
        shop = FakeShop();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              engineProvider.overrideWithValue(engine),
              proShopProvider.overrideWithValue(shop),
              flagsProvider.overrideWithValue(const Flags(pro: true, ads: true, feedback: true)),
              settingsProvider.overrideWith(
                () => _Settings({if (onboarded) 'onboarded': '1', 'notes_seen': appVersion, 'theme': theme, 'locale': locale, 'recent': recent, ...extra}),
              ),
              historyProvider.overrideWith(_History.new),
              favoritesProvider.overrideWith(_Favorites.new),
            ],
            child: RepaintBoundary(child: CToolApp(intro: intro)),
          ),
        );
        if (intro) return;
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
      }

      Future<void> shot(WidgetTester tester, String name) async {
        expect(tester.takeException(), isNull, reason: name);
        if (_shots == null) return;
        await tester.runAsync(() async {
          final box = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
          final image = await box.toImage(pixelRatio: 1.5);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_shots/$label-$name.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      Future<void> openTool(WidgetTester tester, String id) async {
        final l = toolById(id)!;
        final tile = find.byWidgetPredicate(
          (w) => w.key == null && w.runtimeType.toString() == 'ToolTile' && (w as dynamic).tool == l,
        );
        await tester.scrollUntilVisible(tile, 120, scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }

      Future<void> tapFirst(WidgetTester tester, Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pumpAndSettle();
        await tester.tap(f.first);
      }

      testWidgets('opening', (tester) async {
        await open(tester, intro: true);
        for (final (ms, name) in [
          (16, '00-intro-a'),
          (300, '00-intro-b'),
          (300, '00-intro-c'),
          (330, '00-intro-d'),
          (200, '00-intro-e'),
        ]) {
          await tester.pump(Duration(milliseconds: ms));
          await shot(tester, name);
        }
        await tester.pumpAndSettle();
        // Gone, and the app underneath is ready to use.
        expect(find.byType(Intro), findsOneWidget);
        expect(find.text('by FKStudio IT Solution'), findsOneWidget);
        await shot(tester, '00-intro-f');
      });

      testWidgets('onboarding', (tester) async {
        await open(tester, onboarded: false);
        await shot(tester, '01-onboard1');
        await tester.tap(find.byType(BigButton));
        await tester.pumpAndSettle();
        await shot(tester, '02-onboard2');
        await tester.tap(find.byType(BigButton));
        await tester.pumpAndSettle();
        await shot(tester, '03-onboard3');
        await tester.tap(find.byType(TextButton));
        await tester.pumpAndSettle();
        expect(find.text('by FKStudio IT Solution'), findsWidgets);
      });

      testWidgets('home, search, files and settings', (tester) async {
        await open(tester, recent: 'doc.merge_pdf,doc.compress_pdf');
        await shot(tester, '10-home');
        await tester.drag(find.byType(ListView).first, const Offset(0, -620));
        await tester.pumpAndSettle();
        await shot(tester, '11-home-down');
        await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'jpg');
        await tester.pumpAndSettle();
        await shot(tester, '12-search');
        await tester.enterText(find.byType(TextField).first, 'zzz');
        await tester.pumpAndSettle();
        await shot(tester, '13-search-empty');
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.tap(find.byIcon(Icons.folder_rounded));
        await tester.pumpAndSettle();
        await shot(tester, '14-files');
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await tester.pumpAndSettle();
        await shot(tester, '15-settings');
      });

      testWidgets('merge, from picking to result', (tester) async {
        await open(tester);
        await openTool(tester, 'doc.merge_pdf');
        await shot(tester, '20-start');
        engine.picks = [
          pdf('Surat Lamaran Kerja 2026.pdf', 2),
          pdf('CV.pdf', 3),
          pdf('Ijazah dan transkrip nilai lengkap.pdf', 12),
        ];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        await shot(tester, '21-setup');
        engine.hold = Completer();
        await tester.tap(find.byType(BigButton).last);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 700));
        await shot(tester, '22-busy');
        engine.hold!.complete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
        await shot(tester, '23-done-mid');
        await tester.pumpAndSettle();
        await shot(tester, '24-done');
        expect(find.byType(ResultView), findsOneWidget);
      });

      testWidgets('compress to a target that cannot be reached', (tester) async {
        await open(tester);
        await openTool(tester, 'doc.compress_pdf');
        await shot(tester, '30-start');
        engine.picks = [pdf('Berkas CPNS.pdf', 8, size: 9 << 20)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byType(Choice));
        await tester.pumpAndSettle();
        await shot(tester, '31-setup');
        engine.extra = {'target_missed': true, 'target': 200 * 1024};
        await tester.tap(find.byType(BigButton).last);
        await tester.pumpAndSettle();
        await shot(tester, '32-done');
      });

      testWidgets('split, organize, resize and convert panels', (tester) async {
        for (final (id, n) in [
          ('doc.split_pdf', 40),
          ('doc.organize_pdf', 41),
          ('doc.image_to_pdf', 42),
          ('img.resize', 43),
          ('img.convert', 44),
          ('img.compress', 45),
          ('doc.pdf_to_image', 46),
          ('img.protect', 47),
          ('med.compress_video', 48),
          ('med.video_to_audio', 49),
          ('doc.lock_pdf', 53),
          ('doc.ocr', 54),
          ('img.card', 56),
          ('img.collage', 57),
          ('med.trim_video', 58),
        ]) {
          await open(tester);
          await openTool(tester, id);
          final image = toolById(id)!.inputs.contains(pdf('x', 1).kind) == false;
          engine.picks = [
            if (id.startsWith('med.'))
              clip('Wisuda.mp4')
            else if (id == 'img.collage') ...[
              photo('a.jpg'),
              photo('b.jpg', w: 3000, h: 4000),
              photo('c.jpg'),
            ] else if (image)
              photo('IMG_20261215.jpg')
            else
              pdf('Laporan.pdf', 7),
          ];
          await tapFirst(tester, find.byType(BigButton));
          await tester.pumpAndSettle();
          if (id == 'doc.organize_pdf') {
            await tester.tap(find.text('2'));
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.rotate_90_degrees_cw_rounded));
            await tester.pumpAndSettle();
          }
          await shot(tester, '$n-${id.split('.').last}');
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('QR: camera refused, then make a code', (tester) async {
        await open(tester);
        await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        await shot(tester, '50-qr-denied');
        await tester.tap(find.byType(Choice).at(1));
        await tester.pumpAndSettle();
        await shot(tester, '51-qr-empty');
        await tester.enterText(find.byType(TextField).first, 'contoh.id/daftar');
        await tester.pumpAndSettle();
        await shot(tester, '52-qr-make');
      });

      testWidgets('application bundle, letter form and an update card', (tester) async {
        await open(tester);
        final home = tester.element(find.byType(ListView).first);
        ProviderScope.containerOf(home).read(updateProvider.notifier).state = const Release(
          version: '1.3.0',
          url: 'https://github.com/',
          notes: '**PDF ke Excel** (tool baru)\n- Tabel jadi Excel.\n\n**Surat & sampul**\n- Surat izin.\n\n## Cara memasang\n- arm64',
        );
        await tester.pumpAndSettle();
        await shot(tester, '60-update');
        // The card names what is new; the full list opens with the download button under it.
        expect(find.textContaining('PDF ke Excel · Surat & sampul'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Tabel jadi Excel.'), findsOneWidget);
        expect(find.text('arm64'), findsNothing);
        await shot(tester, '60b-update-notes');
        Navigator.of(tester.element(find.byType(NotesList))).pop();
        await tester.pumpAndSettle();
        await openTool(tester, 'job.application');
        await shot(tester, '61-application');
        engine.picks = [pdf('Surat Lamaran.pdf', 1)];
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await openTool(tester, 'job.letter');
        await shot(tester, '62-letter');
        await tester.tap(find.byType(Choice).at(1));
        await tester.pumpAndSettle();
        await shot(tester, '63-cv');
      });

      testWidgets('PDF to Word: an ad first, unless Pro', (tester) async {
        await open(tester);
        engine.outputs = const [OutputFile(path: '/out/x/skripsi.docx', name: 'skripsi.docx', size: 90000)];
        await openTool(tester, 'doc.pdf_to_word');
        engine.picks = [pdf('skripsi.pdf', 40)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        await shot(tester, '80-word');

        // Two ways in. Choosing neither, or leaving the ad early, starts nothing.
        Future<void> frames([int seconds = 1]) async {
          for (var i = 0; i < seconds * 4; i++) {
            await tester.pump(const Duration(milliseconds: 250));
          }
        }

        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await shot(tester, '81-gate');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AdScreen), findsNothing);

        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byIcon(Icons.play_arrow_rounded));
        await frames(4);
        expect(find.byType(AdScreen), findsOneWidget);
        expect(engine.awake, isTrue);
        await shot(tester, '82-ad-1');
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await frames(2);
        expect(find.byType(AdScreen), findsNothing);
        expect(engine.awake, isFalse);
        expect(engine.lastOptions, isNull);

        // The button waits the full thirty seconds. A failed try is not charged with a second ad.
        engine.outcome = const EngineError('E_UNKNOWN');
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byIcon(Icons.play_arrow_rounded));
        await frames(14);
        await shot(tester, '83-ad-2');
        await frames(10);
        await shot(tester, '84-ad-3');
        final go = find.descendant(of: find.byType(AdScreen), matching: find.byType(BigButton));
        await tester.tap(go.last);
        await frames();
        expect(find.byType(AdScreen), findsOneWidget);
        await tester.tap(go.first);
        expect(engine.opened, [adLink]);
        await frames(7);
        await shot(tester, '85-ad-ready');
        await tester.tap(go.last);
        await tester.pumpAndSettle();
        expect(engine.lastOptions, isNotNull);
        engine.outcome = null;
        await tapFirst(tester, find.byType(BigButton).at(1));
        await tester.pump();
        expect(find.byType(AdScreen), findsNothing);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.byType(ResultView), findsOneWidget);
        await shot(tester, '86-word-done');

        // Pro goes straight to work.
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await ProviderScope.containerOf(
          tester.element(find.byType(ListView).first),
        ).read(proProvider.notifier).restore('a@b.co', 'x');
        await openTool(tester, 'doc.pdf_to_word');
        engine.picks = [pdf('skripsi.pdf', 40)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        expect(find.text('PRO'), findsNothing);
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(engine.lastOptions, isNotNull);
      });

      testWidgets('several files at once, and looks for CVs', (tester) async {
        await open(tester);
        engine.outputs = [
          for (final n in ['a', 'b']) OutputFile(path: '/out/x/${n}_hasil.pdf', name: '${n}_hasil.pdf', size: 90000),
        ];
        engine.extra = {
          'failed': ['rusak.pdf'],
        };
        await openTool(tester, 'doc.compress_pdf');
        engine.picks = [pdf('a.pdf', 2)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(BigButton), matching: find.text('PRO')), findsNothing);
        engine.picks = [pdf('b.pdf', 3), pdf('rusak.pdf', 1)];
        await tapFirst(tester, find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(BigButton), matching: find.text('PRO')), findsOneWidget);
        await shot(tester, '90-batch');
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byIcon(Icons.play_arrow_rounded));
        for (var i = 0; i < 90; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await tester.tap(find.descendant(of: find.byType(AdScreen), matching: find.byType(BigButton)).last);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.byType(ResultView), findsOneWidget);
        // 293 KB each for the two that worked, against 176 KB of results.
        expect(find.textContaining('70%'), findsOneWidget);
        await shot(tester, '91-batch-done');

        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await openTool(tester, 'job.letter');
        await tester.tap(find.byType(Choice).at(1));
        await tester.pumpAndSettle();
        final looks = find.byType(LookCard, skipOffstage: false);
        for (var i = 0; i < 30 && find.byType(LookCard).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -300));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(looks.at(3));
        await tester.pumpAndSettle();
        await tester.tap(looks.at(3));
        await tester.pumpAndSettle();
        await shot(tester, '92-looks');
        expect(find.descendant(of: find.byType(BigButton).last, matching: find.text('PRO')), findsOneWidget);
      });

      testWidgets('rating after a few results, and feedback from Settings', (tester) async {
        await open(tester, extra: {'jobs_done': '5'});
        await openTool(tester, 'doc.compress_pdf');
        engine.picks = [pdf('a.pdf', 2)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.byType(RateCard), findsOneWidget);
        await tester.ensureVisible(find.byType(RateCard));
        await tester.pumpAndSettle();
        await shot(tester, '95-rate-card');
        // Five stars go straight out, with the tool named in Indonesian for the admin.
        await tester.tap(find.byIcon(Icons.star_outline_rounded).last);
        await tester.pumpAndSettle();
        final sent = shop.asked.singleWhere((a) => a.path == '/feedback').body!;
        expect([sent['rating'], sent['tool'], sent['android'], sent['kind']], [5, 'Kompres PDF', '15', 'praise']);
        await shot(tester, '96-rate-thanks');

        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await tester.pumpAndSettle();
        final entry = find.ancestor(of: find.textContaining(RegExp('Rating')), matching: find.byType(ListTile)).hitTestable();
        final list = find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first;
        for (var i = 0; i < 40 && entry.evaluate().isEmpty; i++) {
          await tester.drag(list, const Offset(0, -250));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(entry.first);
        await tester.tap(entry.first);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.star_outline_rounded).at(1));
        await tester.pumpAndSettle();
        final form = find.descendant(of: find.byType(FeedbackScreen), matching: find.byType(Scrollable)).first;
        Future<void> reveal(Finder f) async {
          for (var i = 0; i < 30 && f.hitTestable().evaluate().isEmpty; i++) {
            await tester.drag(form, const Offset(0, -150));
            await tester.pumpAndSettle();
          }
        }

        await reveal(find.byType(TextField));
        await tester.enterText(find.byType(TextField).first, 'Kompres video 1080p keluar sendiri di HP saya.');
        await reveal(find.byType(Switch));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'bukan email');
        await tester.pumpAndSettle();
        await shot(tester, '97-feedback');
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(shop.asked.where((a) => a.path == '/feedback'), isEmpty);
        await tester.enterText(find.byType(TextField).last, '');
        await tapFirst(tester, find.byType(Switch));
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        final body = shop.asked.singleWhere((a) => a.path == '/feedback').body!;
        expect(
          [body['rating'], body['kind'], body.containsKey('device_name'), body.containsKey('email')],
          [2, 'problem', false, false],
        );
        expect(find.byType(FeedbackScreen), findsNothing);
      });

      testWidgets('short links', (tester) async {
        await open(tester);
        await openTool(tester, 'util.shorten');
        await tester.pumpAndSettle();
        // The phone's links come from the server, with their clicks.
        final page = find.descendant(of: find.byType(ShortenScreen), matching: find.byType(Scrollable)).first;
        Future<void> reveal(Finder f, {double step = -150}) async {
          for (var i = 0; i < 40 && f.hitTestable().evaluate().isEmpty; i++) {
            await tester.drag(page, Offset(0, step));
            await tester.pumpAndSettle();
          }
        }

        final container = ProviderScope.containerOf(tester.element(find.byType(ShortenScreen)));
        expect(container.read(linksProvider).single.clicks, 148);
        // Problems come back in words.
        shop.answer = (path) => path == '/links' ? throw const ProError('alias_taken') : null;
        await tester.enterText(find.byType(TextField).first, 'contoh.com');
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await reveal(find.byType(TextField).at(1));
        await tester.enterText(find.byType(TextField).at(1), 'lamaran-rani');
        await reveal(find.byType(BigButton));
        await tester.tap(find.byType(BigButton).hitTestable().first);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
        shop.answer = null;
        shop.asked.clear();
        // An empty address is caught before anything is sent.
        await tester.drag(page, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, '');
        await reveal(find.byType(BigButton));
        await tester.tap(find.byType(BigButton).hitTestable().first);
        await tester.pumpAndSettle();
        expect(shop.asked.where((a) => a.path == '/links'), isEmpty);
        await tester.drag(page, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'https://contoh.com/lowongan/administrasi-2026');
        await reveal(find.byType(TextField).at(1));
        await tester.enterText(find.byType(TextField).at(1), 'lamaran-rani');
        await reveal(find.byType(BigButton));
        await tester.tap(find.byType(BigButton).hitTestable().first);
        await tester.pumpAndSettle();
        final sent = shop.asked.singleWhere((a) => a.path == '/links').body!;
        expect([sent['url'], sent['alias']], ['https://contoh.com/lowongan/administrasi-2026', 'lamaran-rani']);
        await reveal(find.byIcon(Icons.qr_code_rounded));
        expect(find.text('fkstudio.id/s/lamaran-rani', skipOffstage: false), findsWidgets);
        await shot(tester, '93-short');

        await reveal(find.byIcon(Icons.qr_code_rounded));
        await tester.tap(find.byIcon(Icons.qr_code_rounded).hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('https://fkstudio.id/s/lamaran-rani'), findsOneWidget);
        await shot(tester, '94-short-qr');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // The free link of the day is used: the way on is Pro, not an ad.
        expect(container.read(linksProvider.notifier).leftToday, 0);
        await tester.drag(page, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await reveal(find.byIcon(Icons.bolt_rounded));
        expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
        await shot(tester, '94-short-used');
        await tester.tap(find.byIcon(Icons.bolt_rounded).hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(ProScreen), findsOneWidget);
      });

      testWidgets('short links as Pro send the licence', (tester) async {
        await open(tester, extra: {'pro_license': 'asli'});
        final container = ProviderScope.containerOf(tester.element(find.byType(ListView).first));
        await container.read(proProvider.notifier).start();
        await openTool(tester, 'util.shorten');
        await tester.pumpAndSettle();
        expect(shop.asked.firstWhere((a) => a.path.startsWith('/links?')).path, contains('license=asli'));
        expect(find.text('PRO'), findsNothing);
        await tester.enterText(find.byType(TextField).first, 'contoh.com');
        await tester.tap(find.byType(BigButton).hitTestable().first);
        await tester.pumpAndSettle();
        expect(shop.asked.singleWhere((a) => a.path == '/links').body!['license'], 'asli');
        // Pro never sees the unlock button, whatever the count.
        expect(find.byIcon(Icons.bolt_rounded), findsNothing);
      });

      testWidgets('fill and edit a PDF', (tester) async {
        await open(tester);
        engine.fields = [
          {'name': 'nama', 'label': 'Nama lengkap', 'type': 'text', 'value': '', 'page': 1},
          {'name': 'setuju', 'label': 'Saya menyetujui pernyataan ini', 'type': 'check', 'value': false, 'page': 1},
          {
            'name': 'kelamin',
            'label': 'Jenis kelamin',
            'type': 'choice',
            'value': null,
            'options': ['Laki-laki', 'Perempuan'],
            'page': 2,
          },
        ];
        await openTool(tester, 'doc.edit_pdf');
        engine.picks = [pdf('Formulir Pendaftaran.pdf', 2)];
        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        // Nothing to save yet.
        expect(tester.widget<BigButton>(find.byType(BigButton).last).onTap, isNull);

        // Text, typed in a dialog, and a tick.
        await tester.tap(find.byIcon(Icons.title_rounded));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Rani Putri Lestari');
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        // While text is chosen, its look replaces the tools; done brings them back.
        await shot(tester, '87-edit-text');
        await tester.tap(find.byIcon(Icons.check_circle_rounded));
        await tester.pumpAndSettle();
        final tick = find.ancestor(of: find.byIcon(Icons.check_rounded), matching: find.byType(Squish)).last;
        await tester.ensureVisible(tick);
        await tester.pumpAndSettle();
        await tester.tap(tick);
        await tester.pumpAndSettle();
        await shot(tester, '88-edit');

        // The PDF's own fields, as a form.
        await tester.tap(find.byIcon(Icons.edit_note_rounded));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'Rani Putri Lestari');
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();
        await shot(tester, '89-edit-form');
        await tester.scrollUntilVisible(find.text('Perempuan'), 200, scrollable: find.byType(Scrollable).last);
        await tester.tap(find.text('Perempuan'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.byType(BigButton).last, 200, scrollable: find.byType(Scrollable).last);
        await tester.tap(find.byType(BigButton).last);
        await tester.pumpAndSettle();

        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        final options = engine.lastOptions!;
        final marks = (options['marks']! as List).cast<Map<String, Object?>>();
        expect([for (final m in marks) m['kind']], ['text', 'check']);
        expect(marks.first['text'], 'Rani Putri Lestari');
        expect(options['fields'], {'nama': 'Rani Putri Lestari', 'setuju': true, 'kelamin': 'Perempuan'});
        expect(options['flatten'], true);
      });

      testWidgets('after an update, what is new shows once', (tester) async {
        await open(tester, extra: {'notes_seen': '1.6.1'});
        // The changelog is read from the app's own files, which is real work outside the test clock.
        for (var i = 0; i < 20 && find.byType(NotesList).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pumpAndSettle();
        }
        expect(find.byType(NotesList), findsOneWidget);
        expect(find.textContaining(appVersion), findsWidgets);
        await shot(tester, '97-whats-new');
        await tester.tap(find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(find.byType(NotesList), findsNothing);
      });

      testWidgets('letters and a cover page', (tester) async {
        await open(tester, extra: {'letter_profile': '{"name":"Rani Putri Lestari","city":"Tasikmalaya"}'});
        await openTool(tester, 'doc.letters');
        final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
        await shot(tester, '93-papers');
        Future<void> make() async {
          await tapFirst(tester, find.byType(BigButton).last);
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          expect(find.byType(ResultView), findsOneWidget);
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pumpAndSettle();
        }

        // A statement: the name comes from the application form, and one quick line is enough.
        await tester.tap(find.byType(Choice).at(1));
        await tester.pumpAndSettle();
        expect(tester.widget<BigButton>(find.byType(BigButton).last).onTap, isNull);
        final married = find.text('belum pernah menikah');
        await tester.scrollUntilVisible(married, 200, scrollable: list);
        await tester.pumpAndSettle();
        await tester.tap(married);
        await tester.pumpAndSettle();
        await shot(tester, '94-statement');
        await make();
        var o = engine.lastOptions!;
        expect(
          [o['kind_id'], o['title'], (o['blocks']! as List)[3]],
          ['statement', 'SURAT PERNYATAAN', 'Saya belum pernah menikah.'],
        );
        expect(((o['signers']! as List).single as Map)['name'], 'Rani Putri Lestari');

        // A cover page needs a title and who wrote it.
        await tester.fling(list, const Offset(0, 3000), 3000);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Choice).at(4));
        await tester.pumpAndSettle();
        Future<void> type(String key, String text) async {
          final field = find.byWidgetPredicate((w) => w is FormInput && w.key == ValueKey(key));
          await tester.scrollUntilVisible(field, 200, scrollable: list);
          await tester.enterText(find.descendant(of: field, matching: find.byType(TextField)), text);
        }

        await type('cv_title', 'Dampak media sosial');
        await type('cv_by', 'Rani (2205010023)');
        await tester.pumpAndSettle();
        await shot(tester, '95-cover');
        await make();
        o = engine.lastOptions!;
        expect(
          [o['kind_id'], o['kind'], o['title'], o['by']],
          [
            'cover',
            'MAKALAH',
            'DAMPAK MEDIA SOSIAL',
            ['Rani (2205010023)'],
          ],
        );
      });

      testWidgets('Pro: offer, pay, wait and own', (tester) async {
        await open(tester);
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('C-Tools Pro'));
        await tester.pumpAndSettle();
        await shot(tester, '70-pro');

        await tapFirst(tester, find.byType(BigButton));
        await tester.pumpAndSettle();
        await shot(tester, '71-pro-buy');
        // Nothing is sent until the email looks right.
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(shop.asked.where((a) => a.path == '/purchases'), isEmpty);
        await tester.enterText(find.byType(TextField), 'rani@example.com');
        await tapFirst(tester, find.text('DANA'));
        await tester.pumpAndSettle();
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(shop.asked.singleWhere((a) => a.path == '/purchases').body!['method'], 'DA');
        expect(engine.opened, ['https://passport.duitku.com/x']);
        await shot(tester, '72-pro-waiting');

        shop.answer = (path) => path == '/purchases/p1' ? FakeShop.paid : null;
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('CTP-7K2M-Q4TX-9HRB'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await shot(tester, '73-pro-active');
      });

      testWidgets('Pro: restore on another phone', (tester) async {
        await open(tester);
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('C-Tools Pro'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byType(TextButton),
          120,
          scrollable: find.descendant(of: find.byType(ProScreen), matching: find.byType(Scrollable)).first,
        );
        await tapFirst(tester, find.byType(TextButton));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'rani@example.com');
        await tester.enterText(find.byType(TextField).last, 'ctp 7k2m q4tx 9hrb');
        await tester.pumpAndSettle();
        shop.answer = (path) => path == '/restore' ? throw const ProError('not_found') : null;
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        await shot(tester, '74-pro-restore');
        shop.answer = null;
        await tapFirst(tester, find.byType(BigButton).last);
        await tester.pumpAndSettle();
        expect(find.text('CTP-7K2M-Q4TX-9HRB'), findsOneWidget);
      });

      testWidgets('fast drags move corners the whole way', (tester) async {
        if (label != 'light') return;
        for (final (id, name) in [('img.card', 'CardPanel'), ('img.resize', 'ResizePanel')]) {
          await open(tester);
          await openTool(tester, id);
          engine.picks = [photo('a.jpg')];
          await tapFirst(tester, find.byType(BigButton));
          await tester.pumpAndSettle();
          final panel = find.byWidgetPredicate((w) => w.runtimeType.toString() == name);
          final flow = (tester.widget(panel) as dynamic).flow;
          final box = tester.getRect(find.descendant(of: panel, matching: find.byType(AspectRatio)).first);
          double x() => id == 'img.card' ? flow.options['corners'][0][0] as double : (flow.options['crop'] as List)[0] as double;
          final before = x();
          final at =
              box.topLeft +
              Offset(before * box.width, (id == 'img.card' ? flow.options['corners'][0][1] as double : 0) * box.height);
          final finger = await tester.startGesture(at + const Offset(1, 1));
          // Ten moves without a frame in between, as a quick finger does.
          for (var i = 0; i < 10; i++) {
            await finger.moveBy(const Offset(6, 4));
          }
          await finger.up();
          await tester.pumpAndSettle();
          expect((x() - before) * box.width, greaterThan(35), reason: id);
          await tester.pumpWidget(const SizedBox());
        }
      });
    });
  }
}
