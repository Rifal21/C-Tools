import 'package:intl/intl.dart';

/// 1 KB = 1024 bytes, because that is how upload portals count.
String formatBytes(int bytes, String locale) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1000) return '${NumberFormat('#,##0', locale).format(kb)} KB';
  final mb = kb / 1024;
  return '${NumberFormat(mb < 10 ? '0.0#' : '#,##0.#', locale).format(mb)} MB';
}

/// 75 becomes "1:15".
String formatSeconds(double seconds) {
  final s = seconds.round();
  final rest = (s % 60).toString().padLeft(2, '0');
  final m = s ~/ 60;
  return m < 60 ? '$m:$rest' : '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}:$rest';
}

String baseName(String name) {
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

String extension(String name) {
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(dot) : '';
}

String cleanName(String name) => name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();

/// FR-C07: `NamaAsli_hasil` for one input, `NamaTool_YYYYMMDD_HHmm` for several.
String defaultOutputName({required List<String> inputs, required String tool, required DateTime now}) {
  // A result passed on to the next tool keeps one suffix, however long the chain.
  if (inputs.length == 1) return '${baseName(inputs.single).replaceFirst(RegExp(r'_hasil$'), '')}_hasil';
  return '${cleanName(tool).replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmm').format(now)}';
}

/// Reads "1-3, 5, 8-10". Returns null when anything in it is not a page of the file.
List<(int, int)>? parseRanges(String text, int pages) {
  final out = <(int, int)>[];
  for (final part in text.split(RegExp(r'[,;]'))) {
    if (part.trim().isEmpty) continue;
    final m = RegExp(r'^\s*(\d{1,6})\s*(?:[-–]\s*(\d{1,6}))?\s*$').firstMatch(part);
    if (m == null) return null;
    final a = int.parse(m[1]!);
    final b = int.parse(m[2] ?? m[1]!);
    if (a < 1 || b > pages || a > b) return null;
    out.add((a, b));
  }
  return out.isEmpty ? null : out;
}
