import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../registry/tool.dart';

/// A file in our sandbox. The original is never touched.
class PickedFile {
  const PickedFile({
    required this.path,
    required this.name,
    required this.size,
    required this.kind,
    this.pages,
    this.width,
    this.height,
    this.seconds,
    this.error,
  });

  factory PickedFile.fromMap(Map<Object?, Object?> m) => PickedFile(
    path: m['path'] as String? ?? '',
    name: m['name'] as String? ?? '',
    size: (m['size'] as num?)?.toInt() ?? 0,
    kind: FileKind.values.asNameMap()[m['kind']] ?? FileKind.image,
    pages: (m['pages'] as num?)?.toInt(),
    width: (m['width'] as num?)?.toInt(),
    height: (m['height'] as num?)?.toInt(),
    seconds: (m['seconds'] as num?)?.toDouble(),
    error: m['error'] as String?,
  );

  final String path, name;
  final int size;
  final FileKind kind;
  final int? pages, width, height;
  final double? seconds;
  final String? error;
}

class OutputFile {
  const OutputFile({required this.path, required this.name, required this.size});

  factory OutputFile.fromFile(File f) => OutputFile(path: f.path, name: f.uri.pathSegments.last, size: f.lengthSync());

  final String path, name;
  final int size;

  FileKind get kind => switch (name.toLowerCase().split('.').last) {
    'pdf' => FileKind.pdf,
    'mp4' => FileKind.video,
    'm4a' => FileKind.audio,
    'txt' => FileKind.text,
    'docx' => FileKind.word,
    'xlsx' => FileKind.sheet,
    _ => FileKind.image,
  };
}

/// An error from the taxonomy in PRD 6.3.
class EngineError implements Exception {
  const EngineError(this.code, [this.file]);

  final String code;
  final String? file;

  String message(L10n l) => switch (code) {
    'E_INPUT_UNSUPPORTED' => l.errUnsupported,
    'E_INPUT_CORRUPT' => l.errCorrupt(file ?? 'File'),
    'E_PASSWORD_REQUIRED' => l.errPassword(file ?? 'File'),
    'E_STORAGE_FULL' => l.errStorage,
    'E_OOM' => l.errOom,
    'E_NETWORK' => l.errNetwork,
    'E_OUTPUT_UNSUPPORTED' => l.errOutput,
    'E_SCANNER_UNAVAILABLE' => l.errScanner,
    'E_NO_AUDIO' => l.errNoAudio,
    'E_VIDEO_ENCODER' => l.errVideo,
    'E_CAMERA' => l.errCamera,
    'E_CAMERA_DENIED' => l.errCameraDenied,
    'E_QR_TOO_LONG' => l.errQrLong,
    'E_NO_INK' => l.errNoInk,
    'E_NO_TEXT' => l.errNoText,
    _ => l.errUnknown,
  };

  @override
  String toString() => 'EngineError($code)';
}

class JobResult {
  const JobResult({required this.id, required this.dir, required this.outputs, required this.extra, required this.duration});

  final String id, dir;
  final List<OutputFile> outputs;
  final Map<String, Object?> extra;
  final Duration duration;

  bool flag(String key) => extra[key] == true;
}

/// Thin wrapper over the native side. Faked in tests.
class Engine {
  static const _channel = MethodChannel('ctool/engine');
  static const _events = EventChannel('ctool/events');

  late final Stream<Map<Object?, Object?>> events = _events
      .receiveBroadcastStream()
      .map((e) => e as Map<Object?, Object?>)
      .asBroadcastStream();

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw EngineError(e.code, e.message);
    }
  }

  Future<List<PickedFile>> _files(String method, [Map<String, Object?>? args]) async {
    final list = await _call<List<Object?>>(method, args);
    return [for (final m in list ?? const []) PickedFile.fromMap(m as Map<Object?, Object?>)];
  }

  Future<Map<Object?, Object?>> startup() async => await _call<Map<Object?, Object?>>('startup') ?? const {};

  Future<(List<PickedFile>, String)> takeShared() async {
    final list = await _call<List<Object?>>('takeShared') ?? const [];
    final source = list.isEmpty ? '' : (list.first as Map)['source'] as String? ?? 'share';
    return ([for (final m in list) PickedFile.fromMap(m as Map<Object?, Object?>)], source);
  }

  Future<List<PickedFile>> pickImages({required bool multiple}) => _files('pickImages', {'multiple': multiple});

  Future<List<PickedFile>> pickDocuments({required List<String> types, required bool multiple}) =>
      _files('pickDocuments', {'types': types, 'multiple': multiple});

  Future<List<PickedFile>> pickVideo() => _files('pickVideo');

  Future<Map<Object?, Object?>?> qrStart() => _call<Map<Object?, Object?>>('qrStart');
  Future<void> qrStop() => _call<void>('qrStop');
  Future<void> qrTorch(bool on) => _call<void>('qrTorch', {'on': on});

  /// Side length and dark modules, row by row.
  Future<(int, Uint8List)> qrMatrix(String text) async {
    final m = (await _call<Map<Object?, Object?>>('qrMatrix', {'text': text}))!;
    return (m['size']! as int, m['data']! as Uint8List);
  }

  Future<({String text, String format})?> qrImage(String path) async {
    final m = await _call<Map<Object?, Object?>>('qrImage', {'path': path});
    return m == null ? null : (text: m['text']! as String, format: m['format']! as String);
  }

  Future<bool> openLink(String url) async => await _call<bool>('openLink', {'url': url}) ?? false;

  /// An anonymous code for this phone, and the name its owner would recognise.
  Future<({String id, String name, String? android})> device() async {
    final m = (await _call<Map<Object?, Object?>>('device'))!;
    return (id: m['id']! as String, name: m['name']! as String, android: m['android'] as String?);
  }

  /// Whether a Pro licence is genuine and made for this phone.
  Future<bool> verifyLicense(String license) async => await _call<bool>('verifyLicense', {'license': license}) ?? false;

  /// Stops the screen from going dark on its own.
  Future<void> keepAwake(bool on) => _call<void>('keepAwake', {'on': on});
  /// The fill-in fields of a PDF, if it has any.
  Future<List<Map<Object?, Object?>>> pdfFieldsRaw(String path) async =>
      [for (final m in await _call<List<Object?>>('pdfFields', {'path': path}) ?? const []) (m! as Map).cast<Object?, Object?>()];
  Future<bool> shareText(String text) async => await _call<bool>('shareText', {'text': text}) ?? false;

  Future<({String dir, List<String> files})> signatures() async {
    final m = (await _call<Map<Object?, Object?>>('signatures'))!;
    return (dir: m['dir']! as String, files: (m['files']! as List).cast<String>());
  }

  Future<String> signaturePhoto(String path) async => (await _call<String>('signaturePhoto', {'path': path}))!;

  Future<List<PickedFile>> takePhoto() => _files('takePhoto');
  Future<List<PickedFile>> scan() => _files('scan');

  Future<({String uri, String name})?> pickFolder() async {
    final m = await _call<Map<Object?, Object?>>('pickFolder');
    return m == null ? null : (uri: m['uri']! as String, name: m['name']! as String);
  }

  Future<bool> askNotifications() async => await _call<bool>('askNotifications') ?? false;

  Future<String> thumbnail(String path, {int page = 0, int width = 240}) async =>
      (await _call<String>('thumbnail', {'path': path, 'page': page, 'width': width}))!;

  Future<PickedFile> probe(String path) async =>
      PickedFile.fromMap((await _call<Map<Object?, Object?>>('probe', {'path': path}))!);

  Future<PickedFile> unlock(PickedFile file, String password) async => PickedFile.fromMap(
    (await _call<Map<Object?, Object?>>('unlock', {'path': file.path, 'name': file.name, 'password': password}))!,
  );

  Future<String> refineMask(String raw, double softness) async =>
      (await _call<String>('refineMask', {'raw': raw, 'softness': softness}))!;

  Future<({bool ready, int size})> modelInfo() async {
    final m = (await _call<Map<Object?, Object?>>('modelInfo'))!;
    return (ready: m['ready']! as bool, size: (m['size']! as num).toInt());
  }

  Future<void> save(List<String> paths, {String? tree}) => _call<int>('save', {'paths': paths, 'tree': tree});
  Future<bool> share(List<String> paths) async => await _call<bool>('share', {'paths': paths}) ?? false;
  Future<bool> openWith(String path) async => await _call<bool>('openWith', {'path': path}) ?? false;
  Future<int> cacheSize() async => await _call<int>('cacheSize') ?? 0;
  Future<void> clearCache() => _call<void>('clearCache');

  static int _serial = 0;

  /// Runs a job and completes with its result, or throws [EngineError] ('E_CANCELLED' when stopped).
  Future<JobResult> run({
    required String tool,
    required List<PickedFile> inputs,
    required Map<String, Object?> options,
    required String notice,
    required L10n l10n,
    void Function(double)? onProgress,
    void Function(String id)? onStarted,
  }) async {
    final id = '${DateTime.now().millisecondsSinceEpoch}-${_serial++}';
    final done = Completer<JobResult>();
    final sub = events.where((e) => e['id'] == id).listen((e) {
      switch (e['type']) {
        case 'progress':
          onProgress?.call((e['value']! as num).toDouble());
        case 'success':
          done.complete(
            JobResult(
              id: id,
              dir: e['dir']! as String,
              outputs: [
                for (final o in e['outputs']! as List)
                  OutputFile(path: o['path'] as String, name: o['name'] as String, size: (o['size'] as num).toInt()),
              ],
              extra: (e['extra']! as Map).cast<String, Object?>(),
              duration: Duration(milliseconds: (e['ms']! as num).toInt()),
            ),
          );
        case 'cancelled':
          done.completeError(const EngineError('E_CANCELLED'));
        case 'error':
          done.completeError(EngineError(e['code']! as String, e['file'] as String?));
      }
    });
    onStarted?.call(id);
    try {
      await _call<void>('start', {
        'id': id,
        'tool': tool,
        'inputs': [
          for (final f in inputs) {'path': f.path, 'name': f.name},
        ],
        'options': options,
        'title': notice,
        'cancel': l10n.cancel,
        'channel': l10n.setNotify,
      });
      return await done.future;
    } finally {
      await sub.cancel();
    }
  }

  Future<void> cancel(String id) => _call<void>('cancel', {'id': id});
}
