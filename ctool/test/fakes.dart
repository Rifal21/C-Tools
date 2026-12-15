import 'dart:async';

import 'package:ctool/core/engine.dart';
import 'package:ctool/l10n/app_localizations.dart';
import 'package:ctool/registry/tool.dart';

int _n = 0;
PickedFile pdf(String name, int pages, {int size = 300000}) =>
    PickedFile(path: '/in/${_n++}/$name', name: name, size: size, kind: FileKind.pdf, pages: pages);
PickedFile photo(String name, {int w = 4000, int h = 3000}) =>
    PickedFile(path: '/in/${_n++}/$name', name: name, size: 2400000, kind: FileKind.image, width: w, height: h);

/// Stands in for the native side.
class FakeEngine extends Engine {
  EngineError? outcome;
  List<PickedFile> picks = [];
  Map<String, Object?> extra = {};
  List<OutputFile> outputs = const [OutputFile(path: '/out/x/hasil.pdf', name: 'hasil.pdf', size: 60000)];
  Map<String, Object?>? lastOptions;

  /// When set, a job waits here so the processing screen can be looked at.
  Completer<void>? hold;

  @override
  Stream<Map<Object?, Object?>> get events => const Stream.empty();

  @override
  Future<Map<Object?, Object?>> startup() async => const {};
  @override
  Future<(List<PickedFile>, String)> takeShared() async => (<PickedFile>[], '');
  @override
  Future<List<PickedFile>> pickDocuments({required List<String> types, required bool multiple}) async => picks;
  @override
  Future<List<PickedFile>> pickImages({required bool multiple}) async => picks;
  @override
  Future<String> thumbnail(String path, {int page = 0, int width = 240}) async => '/none';
  @override
  Future<int> cacheSize() async => 2048;
  @override
  Future<void> clearCache() async {}
  @override
  Future<bool> askNotifications() async => true;
  @override
  Future<void> save(List<String> paths, {String? tree}) async {}
  @override
  Future<PickedFile> probe(String path) async => pdf(path.split('/').last, 2);

  @override
  Future<JobResult> run({
    required String tool,
    required List<PickedFile> inputs,
    required Map<String, Object?> options,
    required String notice,
    required L10n l10n,
    void Function(double)? onProgress,
    void Function(String id)? onStarted,
  }) async {
    lastOptions = options;
    onStarted?.call('job');
    onProgress?.call(0.42);
    await hold?.future;
    if (outcome case final e?) throw e;
    return JobResult(id: 'job', dir: '/out/x', outputs: outputs, extra: extra, duration: const Duration(seconds: 1));
  }

  @override
  Future<void> cancel(String id) async {}
}
