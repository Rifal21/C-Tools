import 'dart:convert';
import 'dart:io';

import 'package:ctool/core/feedback.dart';
import 'package:ctool/core/pro.dart';
import 'package:ctool/core/store.dart';
import 'package:ctool/features/ads/ad_screen.dart';
import 'package:ctool/features/pro/pro_screen.dart';
import 'package:ctool/registry/tools.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _Settings extends SettingsNotifier {
  _Settings(super.initial);
  @override
  Future<void> set(Map<String, String> changes) async => state = Settings({...state.values, ...changes});
}

void main() {
  late FakeShop shop;

  ProviderContainer make([Map<String, String> saved = const {}]) {
    shop = FakeShop();
    final c = ProviderContainer(
      overrides: [
        engineProvider.overrideWithValue(FakeEngine()),
        proShopProvider.overrideWithValue(shop),
        settingsProvider.overrideWith(() => _Settings(saved)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  const method = PayMethod(code: 'SP', name: 'QRIS', group: 'qris');

  test('a payment survives closing the app and then turns Pro on', () async {
    final first = make();
    expect(await first.read(proProvider.notifier).buy(' rani@example.com ', method), 'https://passport.duitku.com/x');
    expect(shop.asked.single.body!['email'], 'rani@example.com');
    expect(await first.read(proProvider.notifier).poll(), PollAnswer.waiting);

    final second = make(first.read(settingsProvider).values);
    shop.answer = (_) => FakeShop.paid;
    await second.read(proProvider.notifier).start();
    expect(shop.asked.single, (path: '/purchases/p1', body: null, token: 'rahasia'));
    expect(second.read(proProvider).active, isTrue);

    // And the licence alone is enough from then on, with no internet.
    final third = make(second.read(settingsProvider).values);
    shop.answer = (_) => throw const ProError('network');
    await third.read(proProvider.notifier).start();
    expect(third.read(proProvider).active, isTrue);
    expect(third.read(proProvider).code, 'CTP-7K2M-Q4TX-9HRB');
  });

  test('a licence that is forged or from another phone does nothing', () async {
    final saved = make({'pro_license': 'palsu'});
    await saved.read(proProvider.notifier).start();
    expect(saved.read(proProvider).active, isFalse);

    final bought = make();
    shop.answer = (_) => {...FakeShop.paid, 'license': 'palsu'};
    await expectLater(bought.read(proProvider.notifier).restore('a@b.co', 'x'), throwsA(isA<ProError>()));
    expect(bought.read(proProvider).active, isFalse);
  });

  test('the weekly check ends a refunded Pro, but silence never does', () async {
    final old = DateTime.now().subtract(const Duration(days: 8)).toIso8601String();
    final offline = make({'pro_license': 'asli', 'pro_checked': old});
    shop.answer = (_) => throw const ProError('network');
    await offline.read(proProvider.notifier).start();
    expect(offline.read(proProvider).active, isTrue);

    final refunded = make({'pro_license': 'asli', 'pro_checked': old});
    shop.answer = (_) => {'active': false};
    await refunded.read(proProvider.notifier).start();
    expect(refunded.read(proProvider).active, isFalse);
    expect(refunded.read(settingsProvider).values['pro_license'], '');

    final recent = make({'pro_license': 'asli', 'pro_checked': DateTime.now().toIso8601String()});
    await recent.read(proProvider.notifier).start();
    expect(shop.asked, isEmpty);
  });

  test('a failed or expired payment is cleared', () async {
    for (final status in ['failed', 'expired', 'refunded']) {
      final c = make();
      await c.read(proProvider.notifier).buy('rani@example.com', method);
      shop.answer = (_) => {'status': status};
      expect(await c.read(proProvider.notifier).poll(), PollAnswer.closed);
      expect(c.read(proProvider).pending, isNull);
    }
  });

  test('losing the connection keeps the payment', () async {
    final c = make();
    await c.read(proProvider.notifier).buy('rani@example.com', method);
    shop.answer = (_) => throw const ProError('network');
    await expectLater(c.read(proProvider.notifier).poll(), throwsA(isA<ProError>()));
    expect(c.read(proProvider).pending, isNotNull);
  });

  test('only heavy work asks for an ad', () {
    bool heavy(String id, {int files = 1, Map<String, Object?> options = const {}}) =>
        heavyWork(toolById(id)!, [for (var i = 0; i < files; i++) photo('$i.jpg')], options);

    expect(heavy('doc.pdf_to_word'), isTrue);
    expect(heavy('doc.pdf_to_image', options: {'dpi': '300'}), isTrue);
    expect(heavy('doc.pdf_to_image', options: {'dpi': '150'}), isFalse);
    expect(heavy('med.compress_video', options: {'mode': '1080'}), isTrue);
    expect(heavy('med.compress_video', options: {'mode': 'target'}), isFalse);
    expect(heavy('doc.image_to_pdf', files: 11), isTrue);
    expect(heavy('doc.image_to_pdf', files: 10), isFalse);
    expect(heavy('doc.scan', files: 30), isFalse);
    expect(heavy('doc.compress_pdf', options: {'mode': 'target'}), isFalse);
    // One at a time stays free; several in one go is the Pro part.
    for (final id in ['doc.compress_pdf', 'img.compress', 'img.convert']) {
      expect(heavy(id), isFalse, reason: id);
      expect(heavy(id, files: 2), isTrue, reason: id);
    }
  });

  test('asks for a rating rarely, and never again once given', () {
    bool ask(Map<String, String> v) => shouldAskRating(Settings(v));
    expect(ask({}), isFalse);
    expect(ask({'jobs_done': '4'}), isFalse);
    expect(ask({'jobs_done': '5'}), isTrue);
    expect(ask({'jobs_done': '9', 'rate_state': 'later:5'}), isFalse);
    expect(ask({'jobs_done': '20', 'rate_state': 'later:5'}), isTrue);
    expect(ask({'jobs_done': '500', 'rate_state': 'sent'}), isFalse);
  });

  test('checks emails and writes rupiah', () {
    expect(looksLikeEmail('rani@example.com'), isTrue);
    for (final bad in ['', 'rani', 'rani@gmail', 'ra ni@gmail.com', '@gmail.com']) {
      expect(looksLikeEmail(bad), isFalse, reason: bad);
    }
    expect(rupiah(29000), 'Rp29.000');
  });

  test('reads real answers from a server, good and bad', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      final (status, body) = switch (r.uri.path) {
        '/pro' => (200, jsonEncode(FakeShop.offerJson)),
        '/purchases' => (409, jsonEncode({'message': '', 'reason': 'already_pro'})),
        '/purchases/x' => (200, jsonEncode({'token': r.headers.value('authorization')})),
        '/limit' => (429, '{}'),
        _ => (502, '<html>'),
      };
      r.response
        ..statusCode = status
        ..write(body);
      await r.response.close();
    });
    final real = ProShop(base: 'http://127.0.0.1:${server.port}');
    Future<String> reason(String path) async {
      try {
        await real.send('POST', path, body: const {});
        return 'ok';
      } on ProError catch (e) {
        return e.reason;
      }
    }

    expect((await real.offer()).methods.first.group, 'qris');
    expect((await real.send('GET', '/purchases/x', token: 't'))['token'], 'Bearer t');
    expect(await reason('/purchases'), 'already_pro');
    expect(await reason('/limit'), 'too_many');
    expect(await reason('/lain'), 'server');
    await server.close(force: true);
    expect(await reason('/pro'), 'network');
  });
}
