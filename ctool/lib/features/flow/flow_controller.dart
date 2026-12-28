import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/analytics.dart';
import '../../core/engine.dart';
import '../../core/flags.dart';
import '../../core/format.dart';
import '../../core/store.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';

/// PRD 6.3. A cancelled job returns to [configuring] with everything as it was.
enum Stage { idle, selecting, configuring, processing, success, error }

/// One page in the "organize" panel.
@immutable
class PageEdit {
  const PageEdit(this.key, this.page, [this.rotate = 0]);

  final int key, page, rotate;
}

/// State shared by every tool: files, options, the running job and its outcome.
class FlowController extends ChangeNotifier {
  FlowController({
    required this.tool,
    required this.engine,
    required this.flags,
    required this.analytics,
    required Settings settings,
    this.onSuccess,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now {
    for (final o in tool.options) {
      options[o.key] = o.initial;
    }
    if (tool.source == ToolSource.guided) stage = Stage.configuring;
    switch (tool.id) {
      case 'job.application':
        options.addAll({'output': 'one', 'target_kb': 1024.0});
      case 'doc.stamp_pdf':
        options.addAll({
          'numbers': true,
          'format': 'plain',
          'position': 'bottom_center',
          'from_page': 1,
          'first_number': 1,
          'watermark': '',
          'direction': 'diagonal',
          'opacity': 0.16,
        });
      case 'doc.lock_pdf':
        options.addAll({'mode': 'lock', 'password': '', 'password2': ''});
      case 'img.card':
        options.addAll({'copies': 1, 'gray': false, 'corners': <List<double>>[]});
      case 'img.collage':
        options['cells'] = null;
      case 'med.trim_video':
        options.addAll({'start': null, 'end': null, 'mute': false});
      case 'doc.compress_pdf':
        options.addAll({
          'mode': switch (settings.pdfQuality) {
            'high' => 'light',
            'low' => 'strong',
            _ => 'medium',
          },
          'target_kb': 200.0,
          'rasterize': false,
        });
      case 'med.compress_video':
        options.addAll({'mode': 'target', 'target_mb': 16.0});
      case 'img.passport':
        options.addAll({
          'width_mm': 30.0,
          'height_mm': 40.0,
          'color': 0xFFDB1514,
          'output': 'both',
          'paper': '4r',
          'target_kb': 200.0,
        });
      case 'img.protect':
        options.addAll({'text': '', 'opacity': 0.5, 'size': 0.04, 'boxes': <List<double>>[]});
      case 'doc.sign_pdf':
        options['marks'] = <Map<String, Object?>>[];
      case 'doc.edit_pdf':
        options.addAll({'marks': <Map<String, Object?>>[], 'fields': <String, Object?>{}, 'flatten': true});
      case 'img.compress':
        options.addAll({
          'mode': 'target',
          'target_kb': 200.0,
          'quality': switch (settings.imageQuality) {
            'high' => 90,
            'low' => 55,
            _ => 75,
          },
        });
      case 'doc.split_pdf':
        options.addAll({'mode': 'ranges', 'ranges_text': '', 'selected': <int>{}});
      case 'doc.pdf_to_image':
        options.addAll({'pages_mode': 'all', 'selected': <int>{}});
      case 'img.convert':
        options['background'] = 0xFFFFFFFF;
      case 'doc.image_to_pdf' || 'doc.scan':
        options['quality'] = settings.pdfQuality;
    }
  }

  final Tool tool;
  final Engine engine;
  final Flags flags;
  final Analytics analytics;
  final Future<void> Function(List<PickedFile> files, JobResult result)? onSuccess;
  final DateTime Function() _now;

  Stage stage = Stage.idle;
  final List<PickedFile> files = [];
  final Map<String, Object?> options = {};

  /// Quarter turns per input path, for image to PDF.
  final Map<String, int> turns = {};
  List<PageEdit> pages = [];
  String? customName;

  /// Lets a panel ask for more files. Passwords and unreadable files are dealt with before they return.
  Future<List<PickedFile>> Function()? collect;

  /// Work a full-screen editor wants back after a cancelled or failed job.
  ChangeNotifier? session;
  double progress = 0;
  JobResult? result;
  EngineError? error;
  String? _jobId;
  bool _disposed = false;

  int get maxFiles => flags.freeLimits ? tool.maxFree : tool.maxPro;
  int get maxBytes => flags.freeLimits ? tool.maxBytesFree : tool.maxBytesPro;
  int get totalBytes => files.fold(0, (a, f) => a + f.size);

  T get<T>(String key) => options[key] as T;

  void set(String key, Object? value) {
    options[key] = value;
    notifyListeners();
  }

  void edit(VoidCallback change) {
    change();
    notifyListeners();
  }

  void beginSelecting() {
    stage = Stage.selecting;
    notifyListeners();
  }

  void cancelSelecting() {
    stage = files.isEmpty ? Stage.idle : Stage.configuring;
    notifyListeners();
  }

  /// Adds readable files up to the limit. Returns how many did not fit.
  int addFiles(List<PickedFile> picked) {
    if (!tool.multiple && picked.isNotEmpty) files.clear();
    final room = maxFiles - files.length;
    files.addAll(picked.take(room));
    if (picked.isNotEmpty) {
      analytics.log('files_selected', {
        'tool_id': tool.id,
        'count': files.length,
        'size': Analytics.sizeBucket(totalBytes),
        'types': files.map((f) => f.kind.name).toSet().join('+'),
      });
    }
    if (tool.id == 'doc.organize_pdf' && files.isNotEmpty) {
      pages = [for (var i = 1; i <= (files.single.pages ?? 0); i++) PageEdit(i, i)];
    }
    if (tool.id == 'doc.lock_pdf' && files.isNotEmpty) {
      // Opened with its password a moment ago, so taking the password off is the likely wish.
      options['mode'] = files.single.path.endsWith('/unlocked.pdf') ? 'unlock' : 'lock';
    }
    stage = files.isEmpty && tool.source != ToolSource.guided ? Stage.idle : Stage.configuring;
    notifyListeners();
    return picked.length > room ? picked.length - room : 0;
  }

  /// Replaces the list wholesale, for panels that sort files into places of their own.
  void setFiles(List<PickedFile> next) {
    files
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  void removeFile(PickedFile file) {
    files.remove(file);
    if (files.isEmpty) stage = Stage.idle;
    notifyListeners();
  }

  /// [to] is the position in the list once the file has been lifted out.
  void reorder(int from, int to) {
    files.insert(to, files.removeAt(from));
    notifyListeners();
  }

  /// Why the job cannot start yet, in words, or null when it can.
  String? problem(L10n l, String locale) {
    if (tool.source == ToolSource.guided && files.isEmpty) return l.apNone;
    if (files.length < tool.min) return l.minFiles(tool.min);
    if (totalBytes > maxBytes) return l.maxBytes(formatBytes(maxBytes, locale));
    final count = files.first.pages ?? 0;
    switch (tool.id) {
      case 'doc.split_pdf':
        if (options['mode'] == 'ranges' && parseRanges(get('ranges_text'), count) == null) return l.rangesInvalid(count);
        if (options['mode'] == 'pick' && get<Set<int>>('selected').isEmpty) return l.pagesNone;
      case 'doc.pdf_to_image':
        if (options['pages_mode'] == 'some' && get<Set<int>>('selected').isEmpty) return l.pagesNone;
      case 'doc.organize_pdf':
        if (pages.isEmpty) return l.pagesNone;
      case 'doc.compress_pdf' || 'img.compress':
        if (options['mode'] == 'target' && ((options['target_kb'] as double?) ?? 0) <= 0) return l.targetInvalid;
      case 'doc.stamp_pdf':
        final marked = (options['watermark']! as String).trim().isNotEmpty;
        if (options['numbers'] != true && !marked) return l.stNothing;
        final from = options['from_page'] as int? ?? 0;
        if (options['numbers'] == true && (from < 1 || from > count)) return l.stRange(count);
      case 'doc.lock_pdf':
        if (options['mode'] == 'lock') {
          if ((options['password']! as String).isEmpty) return l.lkEmpty;
          if (options['password'] != options['password2']) return l.lkDiffer;
        }
      case 'img.remove_bg':
        if (options['mask'] == null) return l.bgFinding;
      case 'img.passport':
        if (options['mask'] == null || options['view'] == null) return l.ppFinding;
      case 'img.protect':
        if ((options['text']! as String).trim().isEmpty && (options['boxes']! as List).isEmpty) return l.prNothing;
      case 'doc.sign_pdf':
        if ((options['marks']! as List).isEmpty) return l.sgNone;
      case 'doc.edit_pdf':
        if ((options['marks']! as List).isEmpty && (options['fields']! as Map).isEmpty) return l.edNone;
      case 'med.compress_video':
        if (options['mode'] == 'target' && ((options['target_mb'] as double?) ?? 0) <= 0) return l.targetInvalid;
      case 'img.resize':
        for (final k in ['width', 'height']) {
          final v = options[k] as int?;
          if (v == null || v < 1 || v > 12000) return l.resizeInvalid;
        }
    }
    return null;
  }

  /// What the native engine receives: the panel state, reduced to what the job needs.
  Map<String, Object?> jobOptions(L10n l) {
    final out = {...options}
      ..removeWhere((k, v) => v is Set || k == 'ranges_text' || k == 'pages_mode' || k == 'password2' || v == null);
    final names = [for (final f in files) f.name];
    final plain = tool.multipleOutputs && options['mode'] != 'pick' && names.isNotEmpty && tool.source != ToolSource.guided;
    final chosen = cleanName(customName ?? '');
    out['name'] = chosen.isNotEmpty
        ? chosen
        : plain
        ? baseName(names.first)
        : defaultOutputName(inputs: tool.source == ToolSource.guided ? const [] : names, tool: tool.title(l), now: _now());
    List<int> selected() => get<Set<int>>('selected').toList()..sort();
    switch (tool.id) {
      case 'doc.pdf_to_excel':
        out.addAll({'page_label': l.xlPage, 'sheet_name': l.xlSheet});
      case 'doc.split_pdf':
        if (options['mode'] == 'ranges') {
          out['ranges'] = [
            for (final (a, b) in parseRanges(get('ranges_text'), files.first.pages!)!) [a, b],
          ];
        }
        if (options['mode'] == 'pick') out['pages'] = selected();
      case 'doc.pdf_to_image':
        out['pages'] = options['pages_mode'] == 'some' ? selected() : const <int>[];
      case 'doc.organize_pdf':
        out['pages'] = [
          for (final p in pages) {'page': p.page, 'rotate': p.rotate * 90},
        ];
      case 'doc.image_to_pdf' || 'doc.scan':
        out['rotations'] = [for (final f in files) (turns[f.path] ?? 0) * 90];
    }
    return out;
  }

  /// Runs the job. Returns false when the user cancelled it.
  Future<bool> run(L10n l) async {
    stage = Stage.processing;
    progress = 0;
    error = null;
    notifyListeners();
    final props = {'tool_id': tool.id, if (options['mode'] case final String m) 'mode': m};
    analytics.log('process_start', props);
    try {
      final done = await engine.run(
        tool: tool.id,
        inputs: files,
        options: jobOptions(l),
        notice: tool.busy(l),
        l10n: l,
        onStarted: (id) => _jobId = id,
        onProgress: (v) {
          progress = v;
          notifyListeners();
        },
      );
      if (_disposed) return true;
      result = done;
      analytics.log('process_success', {
        ...props,
        'ms': done.duration.inMilliseconds,
        'in': Analytics.sizeBucket(totalBytes),
        'out': Analytics.sizeBucket(done.outputs.fold(0, (a, f) => a + f.size)),
        'engine': 'L',
      });
      await onSuccess?.call(files, done);
      stage = Stage.success;
    } on EngineError catch (e) {
      if (e.code == 'E_CANCELLED') {
        analytics.log('process_cancel', {'tool_id': tool.id});
        stage = Stage.configuring;
        notifyListeners();
        return false;
      }
      analytics.log('process_error', {'tool_id': tool.id, 'code': e.code});
      error = e;
      stage = Stage.error;
    } finally {
      _jobId = null;
    }
    notifyListeners();
    return true;
  }

  void cancel() {
    if (_jobId case final id?) engine.cancel(id);
  }

  void backToOptions() {
    stage = Stage.configuring;
    notifyListeners();
  }

  void restart() {
    files.clear();
    turns.clear();
    pages = [];
    customName = null;
    result = null;
    session?.dispose();
    session = null;
    for (final k in [
      'selected',
      'ranges_text',
      'width',
      'height',
      'crop',
      'rotate',
      'strokes',
      'mask',
      'view',
      'text',
      'boxes',
      'marks',
      'fields',
      'corners',
      'cells',
      'start',
      'end',
      'password',
      'password2',
      'watermark',
    ]) {
      if (options.containsKey(k)) {
        options[k] = switch (k) {
          'selected' => <int>{},
          'ranges_text' || 'text' || 'password' || 'password2' || 'watermark' => '',
          'boxes' || 'corners' => <List<double>>[],
          'marks' => <Map<String, Object?>>[],
          'fields' => <String, Object?>{},
          _ => null,
        };
      }
    }
    stage = tool.source == ToolSource.guided ? Stage.configuring : Stage.idle;
    notifyListeners();
  }

  /// Private mode: the result goes as soon as the user leaves.
  void discardResult() {
    final dir = result?.dir;
    if (dir != null && Directory(dir).existsSync()) Directory(dir).deleteSync(recursive: true);
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    session?.dispose();
    super.dispose();
  }
}
