import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:ctool/core/app_info.dart';
import 'package:ctool/core/release_notes.dart';
import 'package:ctool/core/update.dart';
import 'package:ctool/features/letter/letter_text.dart';
import 'package:ctool/features/tools/application_panel.dart';
import 'package:ctool/features/tools/collage_layout.dart';
import 'package:ctool/features/tools/stamp_panel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('new versions', () {
    String answer(String tag, {String host = 'https://github.com/Rifal21/C-Tools/releases', bool pre = false}) => jsonEncode({
      'tag_name': tag,
      'html_url': '$host/tag/$tag',
      'prerelease': pre,
      'assets': [
        for (final f in ['arm64.apk', 'armv7.apk', 'aab'])
          {'name': 'C-Tools-$f', 'browser_download_url': '$host/download/$tag/C-Tools-$f'},
      ],
    });

    test('compares numbers, not letters', () {
      expect(Release.isNewer('1.10.0', '1.9.9'), isTrue);
      expect(Release.isNewer('1.2.0', '1.2.0'), isFalse);
      expect(Release.isNewer('1.1.9', '1.2.0'), isFalse);
      expect(Release.isNewer('abc', '1.2.0'), isFalse);
    });

    test('offers the file for this phone, or the page when unsure', () {
      expect(Release.parse(answer('v1.3.0'), current: '1.2.0', abi: 'arm64-v8a')!.url, endsWith('/v1.3.0/C-Tools-arm64.apk'));
      expect(Release.parse(answer('v1.3.0'), current: '1.2.0', abi: 'x86_64')!.url, endsWith('/tag/v1.3.0'));
    });

    test('carries its notes, and the notes stop before the install instructions', () {
      final body = jsonEncode({'tag_name': 'v1.8.0', 'html_url': 'https://github.com/Rifal21/C-Tools/releases/tag/v1.8.0', 'body': '**Baru**\n- Satu\n\n## Cara memasang\n- x'});
      final r = Release.parse(body, current: '1.7.0')!;
      final notes = releaseNotes(r.notes);
      expect([for (final n in notes) (n.text, n.heading, n.bullet)], [('Baru', true, false), ('Satu', false, true)]);
    });

    test('every version has its notes in the changelog that ships with the app', () {
      final notes = releaseNotes(File('assets/CHANGELOG.md').readAsStringSync(), version: appVersion);
      expect(notes, isNotEmpty);
      expect(headlines(notes), ['Isi & edit PDF', 'Surat & sampul', 'PDF ke Excel']);
      expect(notes.every((n) => !n.text.contains('**') && !n.text.contains('`')), isTrue);
    });

    test('ignores older, unfinished and foreign answers', () {
      expect(Release.parse(answer('v1.2.0'), current: '1.2.0'), isNull);
      expect(Release.parse(answer('v1.3.0', pre: true), current: '1.2.0'), isNull);
      expect(Release.parse(answer('v1.3.0', host: 'https://jahat.example/x'), current: '1.2.0'), isNull);
      expect(Release.parse('<html>', current: '1.2.0'), isNull);
    });
  });

  group('collage', () {
    const photos = [Size(4000, 3000), Size(3000, 4000), Size(1000, 1000), Size(900, 2000), Size(1600, 900)];

    test('every layout uses every photo', () {
      for (var n = 2; n <= 9; n++) {
        final rows = collageRows(n);
        expect(rows, isNotEmpty);
        for (final r in rows) {
          expect(r.fold(0, (a, b) => a + b), n);
        }
      }
      expect(collageRows(4).first, [2, 2]);
    });

    test('cells stay inside, do not overlap, and never stretch a photo', () {
      for (final rows in collageRows(5)) {
        final p = gridCollage(photos: photos, rows: rows, ratio: 0.8, gap: 0.02, focus: List.filled(5, const Offset(0.2, 0.9)));
        for (final (i, c) in p.cells.indexed) {
          expect(const Rect.fromLTWH(-0.001, -0.001, 1.002, 1.002).contains(c.to.topLeft), isTrue);
          expect(c.from.right, lessThanOrEqualTo(1.0001));
          expect(c.from.bottom, lessThanOrEqualTo(1.0001));
          final shown = (c.from.width * photos[i].width) / (c.from.height * photos[i].height);
          final cell = (c.to.width * p.width) / (c.to.height * p.height);
          expect(shown, closeTo(cell, 0.01));
          for (final o in p.cells.skip(i + 1)) {
            expect(c.to.deflate(0.001).overlaps(o.to.deflate(0.001)), isFalse);
          }
        }
      }
    });

    test('strips crop nothing and stay within a sane length', () {
      final long = strip(photos: List.filled(9, const Size(1000, 4000)), down: true, gap: 0.02);
      expect(long.height, lessThanOrEqualTo(14001));
      for (final c in [...long.cells, ...strip(photos: photos, down: false, gap: 0).cells]) {
        expect(c.from, const Rect.fromLTWH(0, 0, 1, 1));
      }
      final c = long.cells.first;
      expect((c.to.width * long.width) / (c.to.height * long.height), closeTo(0.25, 0.01));
    });
  });

  test('files find their place in an application', () {
    const expected = {
      'CV_Rina.pdf': 'cv',
      'Surat Lamaran Rina.pdf': 'letter',
      'ijazah-s1.jpg': 'diploma',
      'Transkrip Nilai.pdf': 'grades',
      'foto ktp.jpg': 'id',
      'orang_pas foto.jpg': 'photo',
      'SKCK 2026.pdf': 'police',
      'Sertifikat TOEFL.pdf': 'certs',
      'IMG_2031.jpg': 'other',
      'pcvx.pdf': 'other',
    };
    expected.forEach((name, slot) => expect(ApplicationSession.guess(name), slot, reason: name));
  });

  test('roman numerals', () {
    expect(
      [
        for (final n in [1, 4, 9, 14, 40, 99]) roman(n),
      ],
      ['i', 'iv', 'ix', 'xiv', 'xl', 'xcix'],
    );
  });

  group('letters', () {
    final v = Vacancy()
      ..company = 'PT Maju'
      ..position = 'Admin';

    test('read well with and without the optional parts', () {
      final p = LetterProfile()..fields['headline'] = 'Akuntansi';
      final plain = writeLetter(p, v, english: false);
      expect(plain.opening, contains('Saya bermaksud melamar pekerjaan di PT Maju untuk posisi Admin.'));
      v.source = 'Instagram';
      expect(writeLetter(p, v, english: false).opening, contains('dari Instagram, saya bermaksud'));
      expect(plain.body, contains('di bidang Akuntansi'));
      p.skilled = true;
      expect(writeLetter(p..fields['headline'] = 'accountant', v, english: true).body, contains('as an accountant'));
    });

    test('the form survives being saved, and junk does not break it', () {
      final p = LetterProfile()
        ..fields['name'] = 'Rina'
        ..work.add({'title': 'Kasir', 'place': 'Toko', 'period': '2024', 'lines': '- Melayani\n- Mencatat'})
        ..template = 'side';
      final back = LetterProfile(jsonDecode(jsonEncode(p.toJson())) as Map<String, Object?>);
      expect((back['name'], back.work.single['title'], back.template), ('Rina', 'Kasir', 'side'));
      expect(splitLines(back.work.single['lines']!), ['Melayani', 'Mencatat']);
      expect(
        LetterProfile({
          'work': 'x',
          'name': 3,
          'school': [1],
        }).work,
        isEmpty,
      );
    });
  });
}
