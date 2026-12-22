import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pro.dart';
import 'store.dart';

@immutable
class ShortLink {
  const ShortLink({required this.code, required this.short, required this.url, this.clicks = 0, required this.created});

  factory ShortLink.fromJson(Map<String, Object?> m) => ShortLink(
    code: '${m['code']}',
    short: '${m['short_url']}',
    url: '${m['url']}',
    clicks: (m['clicks'] as num?)?.toInt() ?? 0,
    created: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
  );

  final String code, short, url;
  final int clicks;
  final DateTime created;

  Map<String, Object?> toJson() => {
    'code': code,
    'short_url': short,
    'url': url,
    'clicks': clicks,
    'created_at': created.toIso8601String(),
  };
}

/// Links made on this phone. Kept here too, so the list shows without internet; clicks come from the server.
class LinksNotifier extends Notifier<List<ShortLink>> {
  /// Links this phone may still make today, as the server last said. Null until it has said.
  int? leftToday;

  @override
  List<ShortLink> build() {
    try {
      return [
        for (final m in (jsonDecode(ref.read(settingsProvider).values['my_links'] ?? '[]') as List).cast<Map<String, Object?>>())
          ShortLink.fromJson(m),
      ];
    } catch (_) {
      return const [];
    }
  }

  ProShop get _shop => ref.read(proShopProvider);
  Future<String> _device() async => (await ref.read(engineProvider).device()).id;

  /// The server decides what Pro allows, so it is shown the licence instead of being told.
  String? get _license => ref.read(proProvider).active ? ref.read(settingsProvider).values['pro_license'] : null;

  Future<void> _keep(List<ShortLink> list) async {
    state = list;
    await ref.read(settingsProvider.notifier).set({
      'my_links': jsonEncode([for (final l in list.take(200)) l.toJson()]),
    });
  }

  Future<ShortLink> make(String url, {String alias = ''}) async {
    final m = await _shop.send(
      'POST',
      '/links',
      body: {'device': await _device(), 'url': url.trim(), if (alias.trim().isNotEmpty) 'alias': alias.trim(), 'license': ?_license},
    );
    leftToday = (m['left_today'] as num?)?.toInt();
    final link = ShortLink.fromJson(m);
    await _keep([link, ...state.where((l) => l.code != link.code)]);
    return link;
  }

  /// Fresh click counts. Silent when offline: the saved list stays as it was.
  Future<void> refresh() async {
    try {
      final license = _license;
      final m = await _shop.send(
        'GET',
        '/links?device=${await _device()}${license == null ? '' : '&license=${Uri.encodeQueryComponent(license)}'}',
      );
      leftToday = (m['left_today'] as num?)?.toInt();
      await _keep([for (final e in (m['links']! as List).cast<Map<String, Object?>>()) ShortLink.fromJson(e)]);
    } on ProError catch (_) {}
  }

  Future<void> remove(ShortLink link) async {
    try {
      await _shop.send('DELETE', '/links/${link.code}', body: {'device': await _device()});
    } on ProError catch (e) {
      // Already gone on the server is as good as removed.
      if (e.reason != 'not_found') rethrow;
    }
    await _keep(state.where((l) => l.code != link.code).toList());
  }
}

final linksProvider = NotifierProvider<LinksNotifier, List<ShortLink>>(LinksNotifier.new);
