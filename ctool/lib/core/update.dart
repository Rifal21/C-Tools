import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'store.dart';

/// A newer release on GitHub. Copies installed from Google Play never look here: Play forbids
/// updating from anywhere else, and does the job itself.
@immutable
class Release {
  const Release({required this.version, required this.url, this.notes = ''});

  /// The release's own notes, the changelog of that version.
  final String version, url, notes;

  static const _page = 'https://github.com/Rifal21/C-Tools/releases/';

  /// Reads GitHub's "latest release" answer. Null when it is not newer, or not what we expect.
  static Release? parse(String body, {required String current, String? abi}) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?> || json['draft'] == true || json['prerelease'] == true) return null;
    final version = '${json['tag_name']}'.replaceFirst('v', '');
    if (!isNewer(version, current)) return null;
    var url = '${json['html_url']}';
    final wanted = abi == 'arm64-v8a' ? 'arm64.apk' : (abi == 'armeabi-v7a' ? 'armv7.apk' : null);
    for (final a in (json['assets'] as List? ?? const []).whereType<Map<String, Object?>>()) {
      if (wanted != null && '${a['name']}'.endsWith(wanted)) url = '${a['browser_download_url']}';
    }
    // Never send anyone to an address outside our own release pages.
    if (!url.startsWith(_page)) return null;
    return Release(version: version, url: url, notes: json['body'] is String ? json['body']! as String : '');
  }

  static bool isNewer(String a, String b) {
    List<int>? parts(String v) {
      final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(v);
      return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
    }

    final x = parts(a), y = parts(b);
    if (x == null || y == null) return false;
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i] > y[i];
    }
    return false;
  }
}

enum UpdateAnswer { found, latest, failed }

class UpdateNotifier extends Notifier<Release?> {
  /// Filled in at startup from the native side.
  String? abi, installer;

  @override
  Release? build() => null;

  bool get enabled => installer != 'com.android.vending' && ref.read(flagsProvider).updateCheck;

  /// The quiet check: at most once a day, and silent about anything that goes wrong.
  Future<void> daily() async {
    final s = ref.read(settingsProvider);
    if (!enabled || !s.updates) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (s.values['update_checked'] == today) {
      // Already asked today; show what was found unless it was put off.
      final known = s.values['update_version'] ?? '';
      if (Release.isNewer(known, appVersion) && s.values['update_later'] != known) {
        state = Release(version: known, url: s.values['update_url'] ?? '', notes: s.values['update_notes'] ?? '');
      }
      return;
    }
    await check(manual: false);
  }

  Future<UpdateAnswer> check({bool manual = true}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(Uri.parse('https://api.github.com/repos/Rifal21/C-Tools/releases/latest'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'C-Tools')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final answer = await request.close().timeout(const Duration(seconds: 10));
      if (answer.statusCode != 200) return UpdateAnswer.failed;
      final body = await answer.transform(utf8.decoder).join().timeout(const Duration(seconds: 10));
      final found = Release.parse(body, current: appVersion, abi: abi);
      final settings = ref.read(settingsProvider);
      await ref.read(settingsProvider.notifier).set({
        'update_checked': DateTime.now().toIso8601String().substring(0, 10),
        'update_version': found?.version ?? '',
        'update_url': found?.url ?? '',
        'update_notes': found?.notes ?? '',
      });
      if (found == null) {
        state = null;
        return UpdateAnswer.latest;
      }
      if (manual || settings.values['update_later'] != found.version) state = found;
      return UpdateAnswer.found;
    } catch (_) {
      return UpdateAnswer.failed;
    } finally {
      client.close(force: true);
    }
  }

  /// Hides this version for good; the next one shows again.
  Future<void> later() async {
    final version = state?.version;
    state = null;
    if (version != null) await ref.read(settingsProvider.notifier).set({'update_later': version});
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, Release?>(UpdateNotifier.new);
