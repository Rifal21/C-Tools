/// Everything the form remembers, and the letters written from it.
class LetterProfile {
  static const templates = ['plain', 'side', 'band', 'timeline', 'classic'];

  /// Looks that wear the PRO badge.
  static const proLooks = {'band', 'timeline', 'classic', 'modern'};

  LetterProfile([Map<String, Object?>? json]) {
    if (json == null) return;
    for (final k in fields.keys.toList()) {
      if (json[k] case final String v) fields[k] = v;
    }
    work = _entries(json['work']);
    school = _entries(json['school']);
    skilled = json['skilled'] == true;
    template = templates.contains(json['template']) ? json['template']! as String : 'plain';
    style = json['style'] == 'modern' ? 'modern' : 'plain';
    accent = (json['accent'] as num?)?.toInt() ?? accent;
    attachments = [if (json['attachments'] case final List<Object?> a) ...a.whereType<String>()];
  }

  final fields = <String, String>{
    for (final k in const [
      'name', 'birth', 'address', 'phone', 'email', 'education', 'city', //
      'headline', 'summary', 'skills', 'languages', 'certificates',
    ])
      k: '',
  };

  /// Each entry: title, place, period, lines.
  List<Map<String, String>> work = [], school = [];
  bool skilled = false;
  String template = 'plain', style = 'plain';
  int accent = 0xFF6BA6FF;
  List<String> attachments = [];

  static List<Map<String, String>> _entries(Object? v) => [
    for (final e in (v is List ? v : const <Object?>[]).whereType<Map<Object?, Object?>>())
      {
        for (final k in const ['title', 'place', 'period', 'lines']) k: '${e[k] ?? ''}',
      },
  ];

  Map<String, Object?> toJson() => {
    ...fields,
    'work': work,
    'school': school,
    'skilled': skilled,
    'template': template,
    'style': style,
    'accent': accent,
    'attachments': attachments,
  };

  String operator [](String key) => fields[key]!.trim();
}

/// The vacancy. Not remembered, since it differs every time.
class Vacancy {
  String company = '', city = '', position = '', source = '';
}

/// Polite, plain and short, in the form Indonesian companies expect. [english] for the other one.
({String opening, String body}) writeLetter(LetterProfile p, Vacancy v, {required bool english}) {
  final company = v.company.trim(), position = v.position.trim(), source = v.source.trim();
  final major = p['headline'];
  if (english) {
    return (
      opening:
          'Dear Sir or Madam,\n'
          '${source.isEmpty ? 'I am writing' : 'Having seen the vacancy on $source, I am writing'} to apply for the position of $position at $company. My details are as follows:',
      body: [
        if (p.skilled)
          'I have work experience${major.isEmpty ? '' : ' as ${_article(major)} $major'} and am used to meeting deadlines, keeping orderly records and working with others. My CV describes what I was responsible for and what came of it.'
        else
          'I have recently graduated${major.isEmpty ? '' : ' in $major'}. Through my studies and activities I learned to work carefully, manage my time and work in a team, and I am ready to learn what this position requires.',
        'I have enclosed the supporting documents for your consideration. I would be glad to have the chance to speak with you and explain how I can contribute to $company.',
        'Thank you for your time and attention.',
      ].join('\n\n'),
    );
  }
  return (
    opening:
        'Dengan hormat,\n'
        '${source.isEmpty ? '' : 'Berdasarkan informasi lowongan kerja yang saya peroleh dari $source, '}${source.isEmpty ? 'Saya' : 'saya'} bermaksud melamar pekerjaan di $company untuk posisi $position. Berikut data diri saya:',
    body: [
      if (p.skilled)
        'Saya memiliki pengalaman kerja${major.isEmpty ? '' : ' sebagai $major'}, terbiasa menyelesaikan tugas tepat waktu, bekerja dengan rapi, dan bekerja sama dalam tim. Rincian tanggung jawab dan hasil kerja saya tercantum dalam daftar riwayat hidup.'
      else
        'Saya baru menyelesaikan pendidikan${major.isEmpty ? '' : ' di bidang $major'}. Selama belajar dan berkegiatan, saya terbiasa bekerja teliti, mengatur waktu, dan bekerja sama dalam tim. Saya siap belajar dan menyesuaikan diri dengan kebutuhan pekerjaan ini.',
      'Sebagai bahan pertimbangan, saya lampirkan berkas pendukung. Besar harapan saya untuk diberi kesempatan wawancara agar dapat menjelaskan lebih lanjut mengenai diri saya.',
      'Demikian surat lamaran ini saya buat. Atas perhatian Bapak/Ibu, saya ucapkan terima kasih.',
    ].join('\n\n'),
  );
}

String _article(String word) => RegExp('^[aeiouAEIOU]').hasMatch(word) ? 'an' : 'a';

List<String> splitLines(String s) => [
  for (final l in s.split('\n'))
    if (l.trim().isNotEmpty) l.trim().replaceFirst(RegExp(r'^[-•*]\s*'), ''),
];
