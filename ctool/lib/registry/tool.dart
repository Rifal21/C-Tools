import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

enum FileKind { pdf, image, video, audio, text, word, sheet }

enum ToolCategory { career, document, image, media, utility }

/// Where the files come from on the first screen of a tool.
/// [guided] tools open on their setup and collect files there. [own] tools bring their own screen.
enum ToolSource { files, scanner, guided, own }

/// How much room a tool gets on Home. Tall and wide tiles are the ones people look for most.
enum TileSize { small, tall, wide, third }

enum GlyphKind {
  merge,
  split,
  imageToPdf,
  compressPdf,
  pdfToImage,
  organize,
  scan,
  removeBg,
  compressImage,
  resize,
  convert,
  sign,
  passport,
  protect,
  compressVideo,
  videoToAudio,
  qr,
  apply,
  letter,
  card,
  stamp,
  lock,
  ocr,
  word,
  link,
  edit,
  cover,
  excel,
  collage,
  trim,
}

typedef Label = String Function(L10n l);

/// One row of buttons in the options panel. Tools that need more supply their own panel.
class ChoiceOption {
  const ChoiceOption({required this.key, required this.label, required this.values, required this.initial, this.visible});

  final String key;
  final Label label;
  final List<(String, Label)> values;
  final String initial;
  final bool Function(Map<String, Object?> options)? visible;
}

/// The manifest from PRD 11.2. Home, search, limits, sharing and analytics all read from this.
class Tool {
  const Tool({
    required this.id,
    required this.category,
    required this.glyph,
    required this.color,
    required this.tile,
    required this.title,
    required this.tagline,
    required this.busy,
    required this.action,
    required this.keywords,
    required this.inputs,
    required this.outputs,
    this.min = 1,
    this.maxFree = 1,
    this.maxPro = 1,
    this.maxBytesFree = 100 << 20,
    this.maxBytesPro = 500 << 20,
    this.source = ToolSource.files,
    this.options = const [],
    this.multipleOutputs = false,
    this.batch = false,
    this.chainTo = const [],
  });

  final String id;
  final ToolCategory category;
  final GlyphKind glyph;
  final Color color;
  final TileSize tile;
  final Label title, tagline, busy;

  /// The button that starts the job, named after what it does.
  final String Function(L10n l, int files, Map<String, Object?> options) action;
  final List<String> keywords;
  final Set<FileKind> inputs, outputs;
  final int min, maxFree, maxPro, maxBytesFree, maxBytesPro;
  final ToolSource source;
  final List<ChoiceOption> options;

  /// The tool may write several files, named after the page they came from.
  final bool multipleOutputs;

  /// Takes several files and treats each on its own, as if run once per file.
  final bool batch;
  final List<String> chainTo;

  bool get multiple => maxPro > 1;
  String get analyticsName => id.split('.').last;

  bool accepts(Iterable<FileKind> kinds) => kinds.isNotEmpty && kinds.length <= maxPro && kinds.every(inputs.contains);
}
