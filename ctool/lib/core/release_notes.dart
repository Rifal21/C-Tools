/// What changed in a version, read from the changelog's plain markdown: headings, points and sentences.
class NoteLine {
  const NoteLine(this.text, {this.heading = false, this.bullet = false});

  final String text;
  final bool heading, bullet;
}

/// The notes of [version] from the whole changelog, or, without a version, everything before the first `## `
/// heading, which is how a GitHub release body begins.
List<NoteLine> releaseNotes(String markdown, {String? version}) {
  var lines = markdown.replaceAll('\r', '').split('\n');
  if (version != null) {
    final start = lines.indexWhere((l) => l.trim() == '## $version');
    if (start < 0) return const [];
    lines = lines.sublist(start + 1);
  }
  final end = lines.indexWhere((l) => l.startsWith('## '));
  if (end >= 0) lines = lines.sublist(0, end);
  String clean(String s) => s.replaceAll('**', '').replaceAll('`', '').replaceFirst(RegExp(r'^#+\s*'), '').trim();
  return [
    for (final raw in lines)
      if (raw.trim().isNotEmpty)
        if (RegExp(r'^\s*[-*]\s+').hasMatch(raw))
          NoteLine(clean(raw.replaceFirst(RegExp(r'^\s*[-*]\s+'), '')), bullet: true)
        else
          NoteLine(clean(raw), heading: raw.trim().startsWith('**') || raw.trim().startsWith('#')),
  ];
}

/// The names of what is new, for a one-line summary: "Isi & edit PDF · Surat & sampul". A catch-all heading
/// like "Lainnya" stays in the full list but says nothing on its own, so it is left out here.
List<String> headlines(List<NoteLine> notes) => [
  for (final n in notes)
    if (n.heading && !_general.contains(n.text.toLowerCase())) n.text.replaceFirst(RegExp(r'\s*\(.*\)\s*$'), ''),
];

const _general = {'lainnya', 'perbaikan', 'other', 'fixes'};
