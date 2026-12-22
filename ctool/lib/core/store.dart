import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../registry/tool.dart';
import 'analytics.dart';
import 'engine.dart';
import 'flags.dart';

/// Overridden in main() with the opened instances.
final databaseProvider = Provider<Database>((_) => throw UnimplementedError());
final flagsProvider = Provider<Flags>((_) => const Flags());
final engineProvider = Provider<Engine>((_) => Engine());
final analyticsProvider = Provider<Analytics>((_) => Analytics());

/// PRD 11.7. Metadata only: no contents, no original names, no passwords.
Future<Database> openStore({DatabaseFactory? factory, String? path}) async {
  final f = factory ?? databaseFactory;
  return f.openDatabase(
    path ?? p.join(await f.getDatabasesPath(), 'ctool.db'),
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE history(id TEXT PRIMARY KEY, tool_id TEXT NOT NULL, created_at INTEGER NOT NULL, '
          'input_count INTEGER NOT NULL, output_uri TEXT NOT NULL, output_count INTEGER NOT NULL, '
          'output_size INTEGER NOT NULL, input_size INTEGER NOT NULL, kind TEXT NOT NULL, status TEXT NOT NULL)',
        );
        await db.execute('CREATE TABLE favorites(tool_id TEXT PRIMARY KEY, created_at INTEGER NOT NULL)');
        await db.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      },
    ),
  );
}

enum Keep { week, month, forever, private }

@immutable
class Settings {
  const Settings(this.values);

  final Map<String, String> values;

  bool get onboarded => values['onboarded'] == '1';
  ThemeMode get theme => ThemeMode.values.asNameMap()[values['theme']] ?? ThemeMode.system;
  Locale? get locale => values['locale'] == null || values['locale'] == '' ? null : Locale(values['locale']!);
  Keep get keep => Keep.values.asNameMap()[values['keep']] ?? Keep.month;
  bool get updates => values['updates'] != '0';
  bool get stats => values['stats'] == '1';
  String get pdfQuality => values['pdf_quality'] ?? 'medium';
  String get imageQuality => values['image_quality'] ?? 'medium';
  String? get folderUri => values['folder_uri'] == '' ? null : values['folder_uri'];
  String? get folderName => values['folder_name'] == '' ? null : values['folder_name'];
  List<String> get recent => (values['recent'] ?? '').split(',').where((e) => e.isNotEmpty).toList();
}

class SettingsNotifier extends Notifier<Settings> {
  SettingsNotifier(this.initial);

  final Map<String, String> initial;

  static Future<Map<String, String>> read(Database db) async => {
    for (final row in await db.query('settings')) row['key']! as String: row['value']! as String,
  };

  @override
  Settings build() => Settings(initial);

  Future<void> set(Map<String, String> changes) async {
    state = Settings({...state.values, ...changes});
    final batch = ref.read(databaseProvider).batch();
    for (final e in changes.entries) {
      batch.insert('settings', {'key': e.key, 'value': e.value}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> used(String toolId) {
    final list = [toolId, ...state.recent.where((e) => e != toolId)].take(6);
    return set({'recent': list.join(',')});
  }

  void reset() => state = const Settings({'onboarded': '1'});
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(() => SettingsNotifier(const {}));

class FavoritesNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final rows = await ref.read(databaseProvider).query('favorites', orderBy: 'created_at');
    return {for (final r in rows) r['tool_id']! as String};
  }

  Future<void> toggle(String id) async {
    final db = ref.read(databaseProvider);
    final now = {...?state.value};
    if (now.remove(id)) {
      await db.delete('favorites', where: 'tool_id = ?', whereArgs: [id]);
    } else {
      now.add(id);
      await db.insert('favorites', {'tool_id': id, 'created_at': DateTime.now().millisecondsSinceEpoch});
    }
    state = AsyncData(now);
  }
}

final favoritesProvider = AsyncNotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);

@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.toolId,
    required this.createdAt,
    required this.inputCount,
    required this.dir,
    required this.outputCount,
    required this.outputSize,
    required this.inputSize,
    required this.kind,
    this.files = const [],
  });

  factory HistoryEntry.fromRow(Map<String, Object?> r) {
    final dir = Directory(r['output_uri']! as String);
    return HistoryEntry(
      id: r['id']! as String,
      toolId: r['tool_id']! as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
      inputCount: r['input_count']! as int,
      dir: dir.path,
      outputCount: r['output_count']! as int,
      outputSize: r['output_size']! as int,
      inputSize: r['input_size']! as int,
      kind: FileKind.values.asNameMap()[r['kind']] ?? FileKind.image,
      files: dir.existsSync()
          ? (dir.listSync().whereType<File>().map(OutputFile.fromFile).toList()..sort(naturalOrder))
          : const [],
    );
  }

  final String id, toolId, dir;
  final DateTime createdAt;
  final int inputCount, outputCount, outputSize, inputSize;
  final FileKind kind;
  final List<OutputFile> files;

  /// FR-C11: the user removed the result outside this list.
  bool get missing => files.isEmpty;
}

/// Puts "hal-2" before "hal-10".
int naturalOrder(OutputFile a, OutputFile b) {
  String key(String s) => s.toLowerCase().replaceAllMapped(RegExp(r'\d+'), (m) => m[0]!.padLeft(12, '0'));
  return key(a.name).compareTo(key(b.name));
}

class HistoryNotifier extends AsyncNotifier<List<HistoryEntry>> {
  Database get _db => ref.read(databaseProvider);

  @override
  Future<List<HistoryEntry>> build() async {
    await _expire();
    return _load();
  }

  Future<List<HistoryEntry>> _load() async => [
    for (final r in await _db.query('history', orderBy: 'created_at DESC')) HistoryEntry.fromRow(r),
  ];

  Future<void> _expire() async {
    final keep = ref.read(settingsProvider).keep;
    if (keep == Keep.forever) return;
    final limit = switch (keep) {
      Keep.week => DateTime.now().subtract(const Duration(days: 7)),
      // Private mode stops new entries; older ones keep their usual 30 days.
      _ => DateTime.now().subtract(const Duration(days: 30)),
    };
    final args = [limit.millisecondsSinceEpoch];
    for (final r in await _db.query('history', where: 'created_at < ?', whereArgs: args)) {
      _deleteDir(r['output_uri']! as String);
    }
    await _db.delete('history', where: 'created_at < ?', whereArgs: args);
  }

  Future<void> add(String toolId, List<PickedFile> inputs, JobResult result) async {
    await _db.insert('history', {
      'id': result.id,
      'tool_id': toolId,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'input_count': inputs.length,
      'output_uri': result.dir,
      'output_count': result.outputs.length,
      'output_size': result.outputs.fold<int>(0, (a, f) => a + f.size),
      'input_size': inputs.fold<int>(0, (a, f) => a + f.size),
      'kind': result.outputs.first.kind.name,
      'status': 'success',
    });
    // Counted for the rating card, which waits until the app has been useful a few times.
    final done = int.tryParse(ref.read(settingsProvider).values['jobs_done'] ?? '') ?? 0;
    await ref.read(settingsProvider.notifier).set({'jobs_done': '${done + 1}'});
    await refresh();
  }

  /// Keeps the current list on screen while reading, so nothing flickers.
  Future<void> refresh() async => state = await AsyncValue.guard(_load);

  Future<void> remove(String id, String dir) async {
    _deleteDir(dir);
    await _db.delete('history', where: 'id = ?', whereArgs: [id]);
    await refresh();
  }

  Future<void> clearMissing() async {
    for (final e in state.value ?? const <HistoryEntry>[]) {
      if (e.missing) await _db.delete('history', where: 'id = ?', whereArgs: [e.id]);
    }
    await refresh();
  }

  Future<void> applyRetention() async {
    await _expire();
    await refresh();
  }

  /// Everything the app stored: history, results, favorites and settings. A bought Pro stays: it is a
  /// purchase, not data about how the app was used.
  Future<void> wipe() async {
    for (final r in await _db.query('history')) {
      _deleteDir(r['output_uri']! as String);
    }
    for (final table in ['history', 'favorites', 'settings']) {
      await _db.delete(table);
    }
    final pro = {
      for (final e in ref.read(settingsProvider).values.entries)
        if (e.key.startsWith('pro_') || e.key == 'rate_state') e.key: e.value,
    };
    ref.read(settingsProvider.notifier).reset();
    await ref.read(settingsProvider.notifier).set({'onboarded': '1', ...pro});
    ref.invalidate(favoritesProvider);
    final engine = ref.read(engineProvider);
    _deleteDir((await engine.signatures()).dir);
    await engine.clearCache();
    await refresh();
  }
}

void _deleteDir(String path) {
  final dir = Directory(path);
  if (dir.existsSync()) dir.deleteSync(recursive: true);
}

final historyProvider = AsyncNotifierProvider<HistoryNotifier, List<HistoryEntry>>(HistoryNotifier.new);
