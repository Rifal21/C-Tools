import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'store.dart';

/// Why the shop said no. [reason] is the server's code, or 'network' when it could not be reached.
class ProError implements Exception {
  const ProError(this.reason);

  final String reason;

  @override
  String toString() => 'ProError($reason)';
}

@immutable
class PayMethod {
  const PayMethod({required this.code, required this.name, required this.group});

  final String code, name;

  /// qris, ewallet, va or retail.
  final String group;
}

@immutable
class ProOffer {
  const ProOffer({required this.onSale, required this.price, required this.maxDevices, required this.methods});

  factory ProOffer.fromJson(Map<String, Object?> m) => ProOffer(
    onSale: m['on_sale'] == true,
    price: (m['price']! as num).toInt(),
    maxDevices: (m['max_devices']! as num).toInt(),
    methods: [
      for (final e in (m['methods']! as List).cast<Map<String, Object?>>())
        PayMethod(code: '${e['code']}', name: '${e['name']}', group: '${e['group']}'),
    ],
  );

  final bool onSale;
  final int price, maxDevices;
  final List<PayMethod> methods;
}

/// Talks to fkstudio.id. Only an email, the chosen method and an anonymous phone code ever leave the phone.
class ProShop {
  ProShop({this.base = const String.fromEnvironment('CTOOL_API', defaultValue: 'https://fkstudio.id/api/ctool')});

  final String base;

  Future<ProOffer> offer() async => ProOffer.fromJson(await send('GET', '/pro'));

  Future<Map<String, Object?>> send(String method, String path, {Map<String, Object?>? body, String? token}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.openUrl(method, Uri.parse('$base$path'));
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'C-Tools/$appVersion')
        ..set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      // Creating an invoice waits for Duitku, so this is more patient than an ordinary request.
      final answer = await request.close().timeout(const Duration(seconds: 40));
      final text = await answer.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      final json = jsonDecode(text);
      if (json is! Map<String, Object?>) throw const ProError('server');
      if (answer.statusCode ~/ 100 == 2) return json;
      throw ProError(switch (answer.statusCode) {
        _ when json['reason'] is String => json['reason']! as String,
        404 => 'not_found',
        422 => 'invalid',
        429 => 'too_many',
        _ => 'server',
      });
    } on ProError {
      rethrow;
    } on FormatException {
      throw const ProError('server');
    } catch (_) {
      throw const ProError('network');
    } finally {
      client.close(force: true);
    }
  }
}

/// A payment that was started but not seen as paid yet. Kept so closing the app loses nothing.
@immutable
class PendingPayment {
  const PendingPayment({required this.id, required this.token, required this.url, required this.method, required this.until});

  static PendingPayment? parse(String? source) {
    if (source == null || source.isEmpty) return null;
    try {
      final m = jsonDecode(source) as Map<String, Object?>;
      return PendingPayment(
        id: m['id']! as String,
        token: m['token']! as String,
        url: m['url']! as String,
        method: m['method']! as String,
        until: DateTime.parse(m['until']! as String),
      );
    } catch (_) {
      return null;
    }
  }

  final String id, token, url, method;
  final DateTime until;

  String toJson() => jsonEncode({'id': id, 'token': token, 'url': url, 'method': method, 'until': until.toIso8601String()});
}

@immutable
class ProState {
  const ProState({this.active = false, this.code = '', this.email = '', this.pending});

  final bool active;
  final String code, email;
  final PendingPayment? pending;
}

enum PollAnswer { waiting, paid, closed }

final proShopProvider = Provider<ProShop>((_) => ProShop());

/// Pro lives on the phone as a licence signed by fkstudio for this phone only. It is verified without
/// internet, so Pro keeps working offline and even if the server ever goes away.
class ProNotifier extends Notifier<ProState> {
  @override
  ProState build() => const ProState();

  Map<String, String> get _saved => ref.read(settingsProvider).values;
  ProShop get _shop => ref.read(proShopProvider);

  Future<void> _save(Map<String, String> changes) => ref.read(settingsProvider.notifier).set(changes);

  /// Called once at startup.
  Future<void> start() async {
    final license = _saved['pro_license'] ?? '';
    final active = license.isNotEmpty && await ref.read(engineProvider).verifyLicense(license);
    state = ProState(
      active: active,
      code: _saved['pro_code'] ?? '',
      email: _saved['pro_email'] ?? '',
      pending: active ? null : PendingPayment.parse(_saved['pro_pending']),
    );
    if (active) {
      await _recheck(license);
    } else if (state.pending != null) {
      try {
        await poll();
      } on ProError catch (_) {
        // Asked again when the Pro screen opens.
      }
    }
  }

  /// Once a week at most, learns whether the purchase was refunded or moved to another phone.
  /// No answer means nothing changes.
  Future<void> _recheck(String license) async {
    final last = DateTime.tryParse(_saved['pro_checked'] ?? '');
    if (last != null && DateTime.now().difference(last).abs() < const Duration(days: 7)) return;
    try {
      final answer = await _shop.send('POST', '/license/check', body: {'license': license});
      if (answer['active'] == false) {
        await _save({'pro_license': '', 'pro_checked': ''});
        state = ProState(code: state.code, email: state.email);
      } else {
        await _save({'pro_checked': DateTime.now().toIso8601String()});
      }
    } on ProError catch (_) {}
  }

  Future<Map<String, Object?>> _device() async {
    final d = await ref.read(engineProvider).device();
    return {'device': d.id, 'device_name': d.name};
  }

  /// Starts a payment and returns the page where it is paid.
  Future<String> buy(String email, PayMethod method) async {
    final m = await _shop.send('POST', '/purchases', body: {
      ...await _device(),
      'email': email.trim(),
      'method': method.code,
      'app_version': appVersion,
    });
    final pending = PendingPayment(
      id: m['id']! as String,
      token: m['token']! as String,
      url: m['payment_url']! as String,
      method: method.name,
      until: DateTime.parse(m['expires_at']! as String),
    );
    await _save({'pro_pending': pending.toJson(), 'pro_email': email.trim()});
    state = ProState(email: email.trim(), pending: pending);
    return pending.url;
  }

  Future<PollAnswer> poll() async {
    final p = state.pending;
    if (p == null) return state.active ? PollAnswer.paid : PollAnswer.closed;
    final Map<String, Object?> m;
    try {
      m = await _shop.send('GET', '/purchases/${p.id}', token: p.token);
    } on ProError catch (e) {
      if (e.reason != 'not_found') rethrow;
      await forget();
      return PollAnswer.closed;
    }
    // Forgotten or replaced while the question was on its way.
    if (state.pending?.id != p.id) return PollAnswer.waiting;
    switch (m['status']) {
      case 'paid':
        await _activate(m);
        return PollAnswer.paid;
      case 'pending':
        return PollAnswer.waiting;
      default:
        await forget();
        return PollAnswer.closed;
    }
  }

  Future<void> restore(String email, String code) async =>
      _activate(await _shop.send('POST', '/restore', body: {...await _device(), 'email': email.trim(), 'code': code}));

  Future<void> remind(String email) => _shop.send('POST', '/restore/code', body: {'email': email.trim()});

  /// Drops a payment that will not be finished. One paid later anyway is mailed its code by the server.
  Future<void> forget() async {
    await _save({'pro_pending': ''});
    state = ProState(active: state.active, code: state.code, email: state.email);
  }

  Future<void> _activate(Map<String, Object?> m) async {
    final license = '${m['license']}';
    if (!await ref.read(engineProvider).verifyLicense(license)) throw const ProError('server');
    final code = '${m['code']}', email = '${m['email']}';
    await _save({
      'pro_license': license,
      'pro_code': code,
      'pro_email': email,
      'pro_pending': '',
      'pro_checked': DateTime.now().toIso8601String(),
    });
    state = ProState(active: true, code: code, email: email);
  }
}

final proProvider = NotifierProvider<ProNotifier, ProState>(ProNotifier.new);
