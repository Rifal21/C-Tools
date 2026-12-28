import 'package:ctool/features/letter/papers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id'));
  final today = DateTime(2027, 1, 4);

  Papers rani([Map<String, String> more = const {}]) => Papers({
    'name': 'Rani Putri Lestari',
    'nik': '3278014507020003',
    'city': 'Tasikmalaya',
    'address': 'Jl. Mawar No. 5',
    ...more,
  });

  test('what is still needed, per paper', () {
    expect(Papers().missing('leave'), ['name', 'lv_place']);
    expect(rani({'lv_who': 'child'}).missing('leave'), ['lv_child', 'lv_place']);
    expect(rani({'lv_place': 'SMA Negeri 1', 'lv_reason': 'other'}).missing('leave'), ['lv_other']);
    expect(rani().missing('statement'), ['st_lines']);
    expect(rani().missing('proxy'), ['px_name', 'px_for']);
    expect(rani().missing('resign'), ['rs_company', 'rs_position']);
    // A cover needs no name of its own; whoever wrote it is listed instead.
    expect(Papers().missing('cover'), ['cv_title', 'cv_by']);
  });

  test('the application form fills what is empty, and nothing else', () {
    final p = Papers({'city': 'Bandung'})..borrow({'name': 'Rani', 'city': 'Jakarta', 'phone': ' ', 'email': 'x@y.z'});
    expect(p.f, {'city': 'Bandung', 'name': 'Rani'});
  });

  test('leave for two days because of illness', () {
    final p = rani({
      'lv_to': 'Bapak/Ibu HRD',
      'lv_place': 'PT Maju Jaya',
      'lv_class': 'Staf Admin',
      'lv_days': '2',
      'lv_start': '2027-01-05',
    });
    final o = p.options('leave', today: today);
    expect(o['place_date'], 'Tasikmalaya, 4 Januari 2027');
    expect(o['recipient'], 'Yth. Bapak/Ibu HRD\nPT Maju Jaya\ndi tempat');
    final blocks = o['blocks']! as List;
    expect(blocks[2], [
      ['Nama', 'Rani Putri Lestari'],
      ['Kelas / jabatan', 'Staf Admin'],
    ]);
    expect(blocks[3], contains('selama 2 hari, yaitu tanggal 5 Januari 2027 sampai 6 Januari 2027, karena sedang sakit'));
    expect(o['closing'], 'Hormat saya,');
  });

  test('a parent writes for their child, for one day, with their own words', () {
    final p = rani({
      'lv_who': 'child',
      'lv_child': 'Dimas',
      'lv_class': 'VII B',
      'lv_place': 'SMP Negeri 2',
      'lv_reason': 'other',
      'lv_other': 'Menghadiri pernikahan kakaknya.',
    });
    expect(
      p.body('leave', today),
      contains(
        'anak kami tidak dapat mengikuti kegiatan belajar seperti biasa pada hari Senin, 4 Januari 2027, karena menghadiri pernikahan kakaknya.',
      ),
    );
    final o = p.options('leave', today: today, text: 'Paragraf satu.\n\n  \n\nParagraf dua.');
    expect((o['blocks']! as List).skip(3), ['Paragraf satu.', 'Paragraf dua.']);
    expect(o['closing'], 'Hormat kami,\nOrang tua/wali');
  });

  test('a statement numbers its points, unless there is only one', () {
    final p = rani({'st_lines': '1. Saya belum pernah menikah\n\n- Saya bersedia ditempatkan di mana saja.'});
    final o = p.options('statement', today: today, signature: '/s/1.png');
    expect(o['title'], 'SURAT PERNYATAAN');
    expect(o['date_bottom'], true);
    expect((o['blocks']! as List)[3], {
      'items': ['Saya belum pernah menikah.', 'Saya bersedia ditempatkan di mana saja.'],
    });
    expect(o['signers'], [
      {'role': 'Yang menyatakan,', 'name': 'Rani Putri Lestari', 'signature': '/s/1.png', 'stamp': true},
    ]);
    final one = rani({'st_lines': 'Saya belum pernah menikah', 'stamp': 'off'}).options('statement', today: today);
    expect((one['blocks']! as List)[3], 'Saya belum pernah menikah.');
    expect(((one['signers']! as List).single as Map)['stamp'], false);
  });

  test('a power of attorney is signed by both, the giver over the stamp', () {
    final p = rani({'px_name': 'Budi Santoso', 'px_for': 'Untuk mengambil ijazah atas nama saya'});
    final o = p.options('proxy', today: today);
    expect((o['blocks']! as List)[6], 'Untuk mengambil ijazah atas nama saya.');
    final signers = (o['signers']! as List).cast<Map<String, Object?>>();
    expect([for (final s in signers) s['role']], ['Penerima Kuasa,', 'Pemberi Kuasa,']);
    expect(signers.last['stamp'], true);
  });

  test('resignation with a last day and a reason', () {
    final p = rani({
      'rs_company': 'PT Maju Jaya',
      'rs_city': 'Bandung',
      'rs_position': 'Staf Admin',
      'rs_last': '2027-01-31',
      'rs_reason': 'Saya akan melanjutkan kuliah.',
    });
    final text = p.body('resign', today);
    expect(
      text,
      startsWith(
        'Dengan ini saya mengajukan pengunduran diri dari jabatan saya sebagai Staf Admin di PT Maju Jaya, dengan hari kerja terakhir pada tanggal 31 Januari 2027. Keputusan ini saya ambil karena saya akan melanjutkan kuliah.',
      ),
    );
    expect(p.options('resign', today: today)['recipient'], 'Yth. Bapak/Ibu Pimpinan\nPT Maju Jaya\ndi Bandung');
  });

  test('a cover page, without saying faculty twice', () {
    final p = Papers({
      'cv_kind': 'makalah',
      'cv_title': 'Dampak media sosial pada remaja',
      'cv_course': 'Sosiologi',
      'cv_lecturer': 'Dr. Ani',
      'cv_by': 'Rani (2205010023)\n\nDimas (2205010031)',
      'cv_prodi': 'Prodi Informatika',
      'cv_faculty': 'Fakultas Teknik',
      'cv_school': 'Universitas Perjuangan',
      'cv_city': 'Tasikmalaya',
    });
    final o = p.options('cover', today: today, logo: '/l.png');
    expect(o['kind_id'], 'cover');
    expect(o['kind'], 'MAKALAH');
    expect(o['title'], 'DAMPAK MEDIA SOSIAL PADA REMAJA');
    expect(o['note'], ['Disusun untuk memenuhi tugas mata kuliah Sosiologi', 'Dosen Pengampu: Dr. Ani']);
    expect(o['by'], ['Rani (2205010023)', 'Dimas (2205010031)']);
    expect(o['foot'], ['PROGRAM STUDI INFORMATIKA', 'FAKULTAS TEKNIK', 'UNIVERSITAS PERJUANGAN', 'TASIKMALAYA', '2027']);
    final thesis = Papers({'cv_kind': 'skripsi', 'cv_title': 'X', 'cv_lecturer': 'Dr. Ani'}).options('cover', today: today);
    expect(thesis['note'], ['Diajukan untuk memenuhi salah satu syarat memperoleh gelar Sarjana', 'Pembimbing: Dr. Ani']);
  });
}
