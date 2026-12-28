import 'package:intl/intl.dart';

/// The everyday letters and the cover page, written in the Indonesian form offices, schools and campuses expect.
/// Everything typed is kept in one map, so it is there again next time.
class Papers {
  static const kinds = ['leave', 'statement', 'proxy', 'resign', 'cover'];
  static const coverKinds = ['makalah', 'laporan', 'proposal', 'skripsi', 'tugas'];

  /// Lines people most often have to declare, offered as one tap each.
  static const statements = [
    'Saya belum pernah menikah.',
    'Saya tidak sedang terikat kontrak kerja dengan perusahaan atau instansi lain.',
    'Saya bersedia ditempatkan di seluruh wilayah kerja perusahaan.',
    'Saya tidak pernah terlibat tindak pidana maupun penyalahgunaan narkoba.',
    'Semua data dan dokumen yang saya serahkan adalah benar dan dapat dipertanggungjawabkan.',
  ];

  Papers([Map<String, Object?>? json]) {
    for (final e in (json ?? const {}).entries) {
      if (e.value case final String v) f[e.key] = v;
    }
  }

  final f = <String, String>{};

  String operator [](String key) => (f[key] ?? '').trim();
  void operator []=(String key, String value) => f[key] = value;

  Map<String, Object?> toJson() => {...f};

  /// Fills what is still empty from the application letter's form.
  void borrow(Map<String, Object?>? profile) {
    for (final k in const ['name', 'birth', 'address', 'phone', 'city']) {
      final v = profile?[k];
      if (this[k].isEmpty && v is String && v.trim().isNotEmpty) f[k] = v;
    }
  }

  bool get forChild => this['lv_who'] == 'child';
  int get days => (int.tryParse(this['lv_days']) ?? 1).clamp(1, 30);
  bool get stamp => this['stamp'] != 'off';

  List<String> get statementLines => [
    for (final l in (f['st_lines'] ?? '').split('\n'))
      if (l.trim().isNotEmpty) l.trim().replaceFirst(RegExp(r'^(\d+[.)]|[-•*])\s*'), ''),
  ];

  /// The keys still empty that [kind] cannot do without.
  List<String> missing(String kind) => [
    if (kind != 'cover' && this['name'].isEmpty) 'name',
    ...switch (kind) {
      'leave' => [
        if (forChild && this['lv_child'].isEmpty) 'lv_child',
        if (this['lv_place'].isEmpty) 'lv_place',
        if (this['lv_reason'] == 'other' && this['lv_other'].isEmpty) 'lv_other',
      ],
      'statement' => [if (statementLines.isEmpty) 'st_lines'],
      'proxy' => [if (this['px_name'].isEmpty) 'px_name', if (this['px_for'].isEmpty) 'px_for'],
      'resign' => [if (this['rs_company'].isEmpty) 'rs_company', if (this['rs_position'].isEmpty) 'rs_position'],
      _ => [if (this['cv_title'].isEmpty) 'cv_title', if (this['cv_by'].isEmpty) 'cv_by'],
    },
  ];

  static String _date(DateTime d) => DateFormat('d MMMM y', 'id').format(d);
  static String _day(DateTime d) => DateFormat('EEEE, d MMMM y', 'id').format(d);
  static String _sentence(String s) => s.isEmpty || RegExp(r'[.!?]$').hasMatch(s) ? s : '$s.';
  static String _lower(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

  /// In capitals, without the word the cover adds itself, so "Fakultas Teknik" does not become "FAKULTAS FAKULTAS TEKNIK".
  static String _bare(String s, String word) => s.replaceFirst(RegExp('^$word\\s+', caseSensitive: false), '').toUpperCase();

  DateTime? date(String key) => DateTime.tryParse(this[key]);

  String _placeDate(DateTime today) => [if (this['city'].isNotEmpty) this['city'], _date(today)].join(', ');

  List<List<String>> _bio(List<(String, String)> rows) => [
    for (final (k, v) in rows)
      if (v.isNotEmpty) [k, v],
  ];

  /// The paragraphs between the greeting and the closing line, the part people may want to word themselves.
  String body(String kind, DateTime today) {
    switch (kind) {
      case 'leave':
        final start = date('lv_start') ?? today;
        final end = start.add(Duration(days: days - 1));
        final when = days == 1
            ? 'pada hari ${_day(start)}'
            : 'selama $days hari, yaitu tanggal ${_date(start)} sampai ${_date(end)}';
        final why = switch (this['lv_reason']) {
          'family' => 'ada keperluan keluarga yang tidak dapat ditinggalkan',
          'other' => _lower(this['lv_other'].replaceFirst(RegExp(r'[.]+$'), '')),
          _ => 'sedang sakit dan perlu beristirahat',
        };
        return [
          forChild
              ? 'Dengan ini memberitahukan bahwa anak kami tidak dapat mengikuti kegiatan belajar seperti biasa $when, karena $why.'
              : 'Dengan ini saya mohon izin tidak dapat hadir $when, karena $why.',
          if (this['lv_reason'] != 'family' && this['lv_reason'] != 'other')
            forChild
                ? 'Kami akan memastikan anak kami mengejar pelajaran yang tertinggal.'
                : 'Tugas yang tertunda akan segera saya selesaikan setelah saya kembali.',
          'Demikian surat izin ini ${forChild ? 'kami' : 'saya'} buat. Atas perhatian dan izin yang diberikan, ${forChild ? 'kami' : 'saya'} ucapkan terima kasih.',
        ].join('\n\n');
      case 'resign':
        final company = this['rs_company'];
        final last = date('rs_last');
        final reason = this['rs_reason'].replaceFirst(RegExp(r'[.]+$'), '');
        return [
          'Dengan ini saya mengajukan pengunduran diri dari jabatan saya sebagai ${this['rs_position']} di $company'
              '${last == null ? '' : ', dengan hari kerja terakhir pada tanggal ${_date(last)}'}.'
              '${reason.isEmpty ? '' : ' Keputusan ini saya ambil karena ${_lower(reason)}.'}',
          'Saya mengucapkan terima kasih atas kesempatan, bimbingan, dan pengalaman berharga yang saya peroleh selama bekerja di $company. Saya juga memohon maaf apabila selama bekerja terdapat kesalahan yang saya lakukan.',
          'Sebelum hari terakhir, saya akan menyelesaikan tanggung jawab saya dan melakukan serah terima pekerjaan dengan baik.',
          'Demikian surat pengunduran diri ini saya buat. Atas perhatian Bapak/Ibu, saya ucapkan terima kasih.',
        ].join('\n\n');
    }
    return '';
  }

  static List<String> paragraphs(String text) => [
    for (final p in text.split(RegExp(r'\n\s*\n')))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  /// What the engine needs for [kind]. [text] is the body as the person edited it, if they did.
  Map<String, Object?> options(String kind, {required DateTime today, String? text, String? signature, String logo = ''}) {
    final name = this['name'];
    final sign = signature ?? '';
    final self = _bio([
      ('Nama', name),
      ('NIK', this['nik']),
      ('Tempat, tanggal lahir', this['birth']),
      ('Alamat', this['address']),
    ]);
    switch (kind) {
      case 'leave':
        final to = this['lv_to'];
        return {
          'kind_id': kind,
          'name': 'Surat Izin $name',
          'place_date': _placeDate(today),
          'head': [
            ['Perihal', 'Permohonan izin tidak masuk'],
          ],
          'recipient': 'Yth. ${to.isEmpty ? 'Bapak/Ibu' : to}\n${this['lv_place']}\ndi tempat',
          'blocks': [
            'Dengan hormat,',
            if (forChild) ...[
              'Saya yang bertanda tangan di bawah ini, orang tua/wali dari:',
              _bio([('Nama', this['lv_child']), ('Kelas', this['lv_class'])]),
            ] else ...[
              'Saya yang bertanda tangan di bawah ini:',
              _bio([('Nama', name), ('Kelas / jabatan', this['lv_class'])]),
            ],
            ...paragraphs(text ?? body(kind, today)),
          ],
          'closing': forChild ? 'Hormat kami,\nOrang tua/wali' : 'Hormat saya,',
          'sender': name,
          'signature': sign,
        };
      case 'statement':
        final lines = statementLines;
        return {
          'kind_id': kind,
          'name': 'Surat Pernyataan $name',
          'title': 'SURAT PERNYATAAN',
          'date_bottom': true,
          'place_date': _placeDate(today),
          'blocks': [
            'Saya yang bertanda tangan di bawah ini:',
            _bio([
              ('Nama', name),
              ('NIK', this['nik']),
              ('Tempat, tanggal lahir', this['birth']),
              ('Alamat', this['address']),
              ('Nomor HP', this['phone']),
            ]),
            'Dengan ini menyatakan bahwa:',
            if (lines.length == 1) _sentence(lines.single) else {'items': lines.map(_sentence).toList()},
            'Demikian surat pernyataan ini saya buat dengan sebenar-benarnya, dalam keadaan sadar dan tanpa paksaan dari pihak mana pun, untuk dipergunakan sebagaimana mestinya.',
          ],
          'signers': [
            {'role': 'Yang menyatakan,', 'name': name, 'signature': sign, 'stamp': stamp},
          ],
        };
      case 'proxy':
        final purpose = _lower(this['px_for']).replaceFirst(RegExp(r'^untuk\s+', caseSensitive: false), '');
        return {
          'kind_id': kind,
          'name': 'Surat Kuasa $name',
          'title': 'SURAT KUASA',
          'date_bottom': true,
          'place_date': _placeDate(today),
          'blocks': [
            'Yang bertanda tangan di bawah ini:',
            self,
            'Selanjutnya disebut sebagai Pemberi Kuasa.',
            'Dengan ini memberikan kuasa kepada:',
            _bio([('Nama', this['px_name']), ('NIK', this['px_nik']), ('Alamat', this['px_address'])]),
            'Selanjutnya disebut sebagai Penerima Kuasa.',
            'Untuk ${_sentence(purpose)}',
            'Demikian surat kuasa ini dibuat untuk dipergunakan sebagaimana mestinya. Segala akibat yang timbul dari pemberian kuasa ini menjadi tanggung jawab Pemberi Kuasa.',
          ],
          'signers': [
            {'role': 'Penerima Kuasa,', 'name': this['px_name']},
            {'role': 'Pemberi Kuasa,', 'name': name, 'signature': sign, 'stamp': stamp},
          ],
        };
      case 'resign':
        final city = this['rs_city'];
        return {
          'kind_id': kind,
          'name': 'Surat Pengunduran Diri $name',
          'place_date': _placeDate(today),
          'head': [
            ['Perihal', 'Pengunduran diri'],
          ],
          'recipient': 'Yth. Bapak/Ibu Pimpinan\n${this['rs_company']}\n${city.isEmpty ? 'di tempat' : 'di $city'}',
          'blocks': [
            'Dengan hormat,',
            'Saya yang bertanda tangan di bawah ini:',
            _bio([('Nama', name), ('Jabatan', this['rs_position'])]),
            ...paragraphs(text ?? body(kind, today)),
          ],
          'closing': 'Hormat saya,',
          'sender': name,
          'signature': sign,
        };
    }
    final type = coverKinds.contains(this['cv_kind']) ? this['cv_kind'] : 'makalah';
    final course = this['cv_course'];
    final lecturer = this['cv_lecturer'];
    final note = this['cv_note'].isNotEmpty
        ? this['cv_note']
        : switch (type) {
            'skripsi' => 'Diajukan untuk memenuhi salah satu syarat memperoleh gelar Sarjana',
            'proposal' => course.isEmpty ? '' : 'Diajukan untuk memenuhi tugas mata kuliah $course',
            _ => course.isEmpty ? '' : 'Disusun untuk memenuhi tugas mata kuliah $course',
          };
    return {
      'kind_id': 'cover',
      'name': 'Sampul ${type[0].toUpperCase()}${type.substring(1)} ${this['cv_title']}'.trim(),
      'kind': type.toUpperCase(),
      'title': this['cv_title'].toUpperCase(),
      'note': [note, if (lecturer.isNotEmpty) '${type == 'skripsi' ? 'Pembimbing' : 'Dosen Pengampu'}: $lecturer'],
      'by_label': 'Disusun oleh:',
      'by': [
        for (final l in (f['cv_by'] ?? '').split('\n'))
          if (l.trim().isNotEmpty) l.trim(),
      ],
      'logo': logo,
      'foot': [
        if (_bare(this['cv_prodi'], r'(program studi|prodi|jurusan)') case final p when p.isNotEmpty) 'PROGRAM STUDI $p',
        if (_bare(this['cv_faculty'], r'fakultas') case final p when p.isNotEmpty) 'FAKULTAS $p',
        this['cv_school'].toUpperCase(),
        this['cv_city'].toUpperCase(),
        this['cv_year'].isEmpty ? '${today.year}' : this['cv_year'],
      ],
    };
  }
}
