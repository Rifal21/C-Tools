import 'dart:convert';
import 'dart:io';

import 'package:ctool/core/analytics.dart';
import 'package:ctool/core/app_info.dart';
import 'package:ctool/core/engine.dart';
import 'package:ctool/core/flags.dart';
import 'package:ctool/core/format.dart';
import 'package:ctool/core/store.dart';
import 'package:ctool/core/theme.dart';
import 'package:ctool/features/ads/ad_screen.dart';
import 'package:ctool/features/flow/flow_controller.dart';
import 'package:ctool/l10n/app_localizations.dart';
import 'package:ctool/registry/tool.dart';
import 'package:ctool/registry/tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final id = lookupL10n(const Locale('id'));
  final en = lookupL10n(const Locale('en'));

  group('names and ranges', () {
    test('one input keeps its name, several use the tool and time', () {
      final now = DateTime(2026, 12, 5, 9, 7);
      expect(defaultOutputName(inputs: ['Ijazah S1.pdf'], tool: 'Kompres PDF', now: now), 'Ijazah S1_hasil');
      expect(defaultOutputName(inputs: ['Ijazah S1_hasil.pdf'], tool: 'Pisah', now: now), 'Ijazah S1_hasil');
      expect(defaultOutputName(inputs: ['a.pdf', 'b.pdf'], tool: 'Gabung PDF', now: now), 'Gabung_PDF_20261205_0907');
    });

    test('range text', () {
      expect(parseRanges('1-3, 5, 8-10', 10), [(1, 3), (5, 5), (8, 10)]);
      expect(parseRanges(' 2 ; 4 - 4 ,', 4), [(2, 2), (4, 4)]);
      for (final bad in ['', '0', '3-1', '11', 'a', '1-', '1--3', '99999999999']) {
        expect(parseRanges(bad, 10), isNull, reason: bad);
      }
    });

    test('sizes follow the locale', () {
      expect(formatBytes(512, 'id'), '512 B');
      expect(formatBytes(200 * 1024, 'id'), '200 KB');
      expect(formatBytes((1.5 * 1024 * 1024).round(), 'id'), '1,5 MB');
      expect(formatBytes((1.5 * 1024 * 1024).round(), 'en'), '1.5 MB');
    });
  });

  group('registry', () {
    test('PDF to Excel is Pro like PDF to Word, with the longer ad, and makes .xlsx files', () {
      final excel = toolById('doc.pdf_to_excel')!;
      expect([alwaysHeavy(excel), proTool(excel), adSeconds(excel)], [true, true, 30]);
      expect(adSeconds(toolById('doc.compress_pdf')!), 20);
      expect(const OutputFile(path: '/x/laporan.xlsx', name: 'laporan.xlsx', size: 1).kind, FileKind.sheet);
    });

    test('covers every planned tool and every chain leads somewhere that fits', () {
      expect(allTools.length, 30);
      expect(allTools.map((t) => t.id).toSet().length, 30);
      for (final t in allTools) {
        expect(t.title(id), isNotEmpty);
        for (final next in t.chainTo) {
          final n = toolById(next);
          expect(n, isNotNull, reason: next);
          expect(n!.inputs.intersection(t.outputs), isNotEmpty, reason: '${t.id} -> $next');
          expect(n.color, isNot(equals(null)));
        }
      }
    });

    test('search works in both languages and puts title matches first', () {
      List<String> find(String q, [L10n? l]) => [for (final t in searchTools(q, const Flags(), l ?? id)) t.id];
      expect(find('gabung pdf').first, 'doc.merge_pdf');
      expect(find('merge'), ['doc.merge_pdf']);
      expect(find('kompres').take(2), containsAll(['doc.compress_pdf', 'img.compress']));
      expect(find('heic'), contains('img.convert'));
      expect(find('background', en).first, 'img.remove_bg');
      expect(find('xyzzy'), isEmpty);
    });

    test('flags hide and reorder tools', () {
      final flags = Flags.parse('{"hidden_tools":["img.resize"],"home_order":["img.convert"]}');
      final shown = visibleTools(flags);
      expect(shown.first.id, 'img.convert');
      expect(shown.any((t) => t.id == 'img.resize'), isFalse);
    });

    test('the stamp reads purpose first, then date', () {
      expect(id.prSentence('15 Des 2026', id.prJob), 'Hanya untuk lamaran kerja, 15 Des 2026');
    });

    test('every language has the same keys, and no em dash slipped in', () {
      Map<String, dynamic> arb(String l) => jsonDecode(File('lib/l10n/app_$l.arb').readAsStringSync()) as Map<String, dynamic>;
      Set<String> keys(Map<String, dynamic> m) => {
        for (final k in m.keys)
          if (!k.startsWith('@')) k,
      };
      expect(keys(arb('id')), keys(arb('en')));
      for (final l in ['id', 'en']) {
        expect(arb(l).values.whereType<String>().where((v) => v.contains('—')), isEmpty);
      }
    });
  });

  test('ink is readable on every hue, and text on every neutral', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
    }

    for (final hue in Hue.all) {
      expect(ratio(hue, Hue.ink), greaterThan(4.5), reason: '$hue');
    }
    for (final t in [Tone.light, Tone.dark]) {
      for (final back in [t.page, t.card]) {
        for (final front in [t.text, t.muted, t.danger]) {
          expect(ratio(back, front), greaterThan(4.5), reason: '$front on $back');
        }
      }
    }
  });

  test('version shown in the app matches pubspec', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });

  group('flow', () {
    late FakeEngine engine;
    late List<String> events;

    FlowController flow(String tool, {Flags flags = const Flags(), Map<String, String> settings = const {}}) => FlowController(
      tool: toolById(tool)!,
      engine: engine,
      flags: flags,
      analytics: Analytics(sink: (e, p) => events.add('$e $p'))..allowed = true,
      settings: Settings(settings),
      clock: () => DateTime(2026, 12, 5, 9, 7),
    );

    setUp(() {
      engine = FakeEngine();
      events = [];
    });

    test('merge needs two files and respects limits only when a paid plan exists', () {
      final f = flow('doc.merge_pdf');
      f.addFiles([pdf('a.pdf', 3)]);
      expect(f.problem(id, 'id'), id.minFiles(2));
      f.addFiles([pdf('b.pdf', 3)]);
      expect(f.problem(id, 'id'), isNull);
      expect(f.addFiles([for (var i = 0; i < 60; i++) pdf('$i.pdf', 1)]), 12);
      expect(f.files.length, 50);
      final limited = flow('doc.merge_pdf', flags: const Flags(freeLimits: true));
      expect(limited.addFiles([for (var i = 0; i < 12; i++) pdf('$i.pdf', 1)]), 2);
      expect(limited.files.length, 10);
    });

    test('reordering moves exactly one file', () {
      final f = flow('doc.merge_pdf')..addFiles([pdf('a', 1), pdf('b', 1), pdf('c', 1)]);
      f.reorder(0, 2);
      expect([for (final x in f.files) x.name], ['b', 'c', 'a']);
      f.reorder(2, 0);
      expect([for (final x in f.files) x.name], ['a', 'b', 'c']);
    });

    test('split sends ranges, or the chosen pages in order', () {
      final f = flow('doc.split_pdf')..addFiles([pdf('Buku.pdf', 10)]);
      expect(f.problem(id, 'id'), id.rangesInvalid(10));
      f.set('ranges_text', '1-2, 9');
      expect(f.problem(id, 'id'), isNull);
      expect(f.jobOptions(id), {
        'mode': 'ranges',
        'name': 'Buku',
        'ranges': [
          [1, 2],
          [9, 9],
        ],
      });
      f.set('mode', 'pick');
      expect(f.problem(id, 'id'), id.pagesNone);
      f.set('selected', {7, 2});
      expect(f.jobOptions(id), {
        'mode': 'pick',
        'name': 'Buku_hasil',
        'pages': [2, 7],
      });
    });

    test('organize sends every edit', () {
      final f = flow('doc.organize_pdf')..addFiles([pdf('x.pdf', 3)]);
      f.pages = [const PageEdit(3, 3, 1), const PageEdit(1, 1), const PageEdit(99, 3)];
      expect(f.jobOptions(id)['pages'], [
        {'page': 3, 'rotate': 90},
        {'page': 1, 'rotate': 0},
        {'page': 3, 'rotate': 0},
      ]);
    });

    test('target size must be a number above zero', () {
      final f = flow('doc.compress_pdf')..addFiles([pdf('x.pdf', 3)]);
      expect(f.problem(id, 'id'), isNull);
      f
        ..set('mode', 'target')
        ..set('target_kb', null);
      expect(f.problem(id, 'id'), id.targetInvalid);
    });

    test('default quality comes from settings', () {
      expect(flow('doc.compress_pdf', settings: {'pdf_quality': 'low'}).options['mode'], 'strong');
      expect(flow('img.compress', settings: {'image_quality': 'high'}).options['quality'], 90);
      expect(flow('doc.image_to_pdf', settings: {'pdf_quality': 'high'}).options['quality'], 'high');
    });

    test('success, cancel and error end in the right stage, and no file name is logged', () async {
      final f = flow('doc.compress_pdf')..addFiles([pdf('Slip Gaji RAHASIA.pdf', 3)]);
      engine.outcome = null;
      expect(await f.run(id), isTrue);
      expect(f.stage, Stage.success);

      engine.outcome = const EngineError('E_CANCELLED');
      expect(await f.run(id), isFalse);
      expect(f.stage, Stage.configuring);

      engine.outcome = const EngineError('E_INPUT_CORRUPT', 'Slip Gaji RAHASIA.pdf');
      expect(await f.run(id), isTrue);
      expect(f.stage, Stage.error);
      expect(f.error!.message(id), contains('Slip Gaji RAHASIA.pdf'));

      expect(
        events.map((e) => e.split(' ').first),
        containsAll(['process_start', 'process_success', 'process_cancel', 'process_error']),
      );
      expect(events.join(), isNot(contains('RAHASIA')));
    });

    test('new tools explain what is missing, then send it', () {
      final sign = flow('doc.sign_pdf')..addFiles([pdf('Kontrak.pdf', 2)]);
      expect(sign.problem(id, 'id'), id.sgNone);
      sign.set('marks', [
        {'page': 1, 'x': 0.5, 'y': 0.5, 'w': 0.3, 'image': '/s.png'},
      ]);
      expect(sign.problem(id, 'id'), isNull);
      expect(sign.jobOptions(id)['name'], 'Kontrak_hasil');

      final protect = flow('img.protect')..addFiles([photo('KTP.jpg')]);
      expect(protect.problem(id, 'id'), id.prNothing);
      protect.set('boxes', [
        [0.1, 0.1, 0.4, 0.2],
      ]);
      expect(protect.problem(id, 'id'), isNull);

      final passport = flow('img.passport')..addFiles([photo('Saya.jpg')]);
      expect(passport.problem(id, 'id'), id.ppFinding);
      passport
        ..set('mask', '/m.png')
        ..set('view', [0.0, 0.0, 1.0]);
      expect(passport.problem(id, 'id'), isNull);

      final video = flow('med.compress_video')..addFiles([clip('Wisuda.mp4')]);
      expect(video.problem(id, 'id'), isNull);
      expect(video.jobOptions(id)['target_mb'], 16.0);
      video.restart();
      expect(sign.options['marks'], isNotEmpty);
    });

    test('a bundle keeps slots together and needs at least one file', () {
      final f = flow('job.application');
      expect(f.stage, Stage.configuring);
      expect(f.problem(id, 'id'), id.apNone);
      f.options['groups'] = [
        {'name': 'CV', 'count': 1},
      ];
      f.setFiles([pdf('cv.pdf', 2)]);
      expect(f.problem(id, 'id'), isNull);
      expect(f.jobOptions(id)['name'], 'Berkas_lamaran_20261205_0907');
      f.restart();
      expect(f.stage, Stage.configuring);
    });

    test('passwords must match, are never logged, and the second copy is not sent', () async {
      final f = flow('doc.lock_pdf')..addFiles([pdf('Gaji.pdf', 1)]);
      expect(f.problem(id, 'id'), id.lkEmpty);
      f.set('password', 'kucing77');
      expect(f.problem(id, 'id'), id.lkDiffer);
      f.set('password2', 'kucing77');
      expect(f.problem(id, 'id'), isNull);
      expect(f.jobOptions(id).containsKey('password2'), isFalse);
      engine.outcome = null;
      await f.run(id);
      expect(events.join(), isNot(contains('kucing77')));
    });

    test('page numbers start inside the file', () {
      final f = flow('doc.stamp_pdf')..addFiles([pdf('Skripsi.pdf', 80)]);
      expect(f.problem(id, 'id'), isNull);
      f.set('from_page', 81);
      expect(f.problem(id, 'id'), id.stRange(80));
      f
        ..set('numbers', false)
        ..set('from_page', 1);
      expect(f.problem(id, 'id'), id.stNothing);
      f.set('watermark', 'DRAFT');
      expect(f.problem(id, 'id'), isNull);
    });

    test('a single-file tool replaces its file instead of stacking', () {
      final f = flow('doc.split_pdf')
        ..addFiles([photo('a.jpg')])
        ..addFiles([photo('b.jpg')]);
      expect(f.files.single.name, 'b.jpg');
      expect(f.tool.accepts([FileKind.image, FileKind.image]), isFalse);
    });
  });
}
