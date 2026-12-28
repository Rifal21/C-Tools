import 'dart:async';
import 'dart:typed_data';

import 'package:ctool/core/engine.dart';
import 'package:ctool/core/pro.dart';
import 'package:ctool/l10n/app_localizations.dart';
import 'package:ctool/registry/tool.dart';

int _n = 0;
PickedFile pdf(String name, int pages, {int size = 300000}) =>
    PickedFile(path: '/in/${_n++}/$name', name: name, size: size, kind: FileKind.pdf, pages: pages);
PickedFile photo(String name, {int w = 4000, int h = 3000}) =>
    PickedFile(path: '/in/${_n++}/$name', name: name, size: 2400000, kind: FileKind.image, width: w, height: h);

PickedFile clip(String name) => PickedFile(
  path: 'content://media/${_n++}',
  name: name,
  size: 90 << 20,
  kind: FileKind.video,
  width: 1080,
  height: 1920,
  seconds: 75,
);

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
  Future<List<PickedFile>> pickVideo() async => picks;
  @override
  Future<Map<Object?, Object?>?> qrStart() async => throw const EngineError('E_CAMERA_DENIED');
  @override
  Future<void> qrStop() async {}
  @override
  Future<(int, Uint8List)> qrMatrix(String text) async =>
      (25, Uint8List.fromList([for (var i = 0; i < 625; i++) (i * 7 + i ~/ 25) % 3 == 0 ? 1 : 0]));
  @override
  Future<({String dir, List<String> files})> signatures() async => (dir: '/none', files: const <String>[]);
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

  @override
  Future<({String id, String name, String? android})> device() async => (id: 'a' * 64, name: 'Redmi Note 17 Pro 5G', android: '15');
  @override
  Future<bool> verifyLicense(String license) async => license == 'asli';
  List<Map<Object?, Object?>> fields = const [];
  @override
  Future<List<Map<Object?, Object?>>> pdfFieldsRaw(String path) async => fields;
  bool awake = false;
  @override
  Future<void> keepAwake(bool on) async => awake = on;
  List<String> opened = [];
  @override
  Future<bool> openLink(String url) async {
    opened.add(url);
    return true;
  }
}

/// Stands in for fkstudio.id. [answer] decides what each request gets; every request is kept in [asked].
class FakeShop extends ProShop {
  FakeShop([this.answer]) : super(base: 'http://none');

  static const paid = <String, Object?>{'status': 'paid', 'license': 'asli', 'code': 'CTP-7K2M-Q4TX-9HRB', 'email': 'rani@example.com'};

  static const offerJson = <String, Object?>{
    'on_sale': true,
    'price': 29000,
    'max_devices': 2,
    'methods': [
      {'code': 'SP', 'name': 'QRIS', 'group': 'qris'},
      {'code': 'DA', 'name': 'DANA', 'group': 'ewallet'},
      {'code': 'OV', 'name': 'OVO', 'group': 'ewallet'},
      {'code': 'BC', 'name': 'BCA', 'group': 'va'},
      {'code': 'BR', 'name': 'BRI', 'group': 'va'},
      {'code': 'NC', 'name': 'Bank Neo Commerce', 'group': 'va'},
      {'code': 'FT', 'name': 'Alfamart, Pegadaian, Kantor Pos', 'group': 'retail'},
    ],
  };

  static Map<String, Object?> get invoice => {
    'id': 'p1',
    'token': 'rahasia',
    'payment_url': 'https://passport.duitku.com/x',
    'expires_at': DateTime.now().add(const Duration(hours: 2)).toUtc().toIso8601String(),
  };

  /// Null falls through to the usual answer.
  Map<String, Object?>? Function(String path)? answer;
  final asked = <({String path, Map<String, Object?>? body, String? token})>[];

  @override
  Future<Map<String, Object?>> send(String method, String path, {Map<String, Object?>? body, String? token}) async {
    asked.add((path: path, body: body, token: token));
    if (answer?.call(path) case final m?) return m;
    return switch (path) {
      '/pro' => offerJson,
      '/purchases' => invoice,
      _ when path.startsWith('/purchases/') => {'status': 'pending'},
      '/license/check' => {'active': true},
      '/links' => {'code': 'lamaran-rani', 'short_url': 'https://fkstudio.id/s/lamaran-rani', 'url': '${body?['url']}', 'clicks': 0, 'created_at': '2026-12-23T08:00:00Z', 'left_today': 0},
      // Like the server: the free link of the day is gone once one was made.
      _ when path.startsWith('/links?') => {
        'left_today': asked.any((a) => a.path == '/links') ? 0 : 1,
        'links': [
          {'code': 'k7m2qa', 'short_url': 'https://fkstudio.id/s/k7m2qa', 'url': 'https://drive.google.com/file/d/portofolio-desain', 'clicks': 148, 'created_at': '2026-12-20T08:00:00Z'},
        ],
      },
      '/restore' => paid,
      _ => const {},
    };
  }
}
