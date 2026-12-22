import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';

/// PRD 13.2. Describes what this build really does; review with legal counsel before release and
/// update it together with any analytics, ads or server features.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  static const _id = [
    ('Ringkasnya', 'C-Tools memproses file di HP kamu. File tidak diunggah, dan aplikasi ini tidak butuh akun. Email hanya diminta kalau kamu membeli atau memulihkan Pro.'),
    (
      'File yang kamu buka',
      'C-Tools hanya menerima file yang kamu pilih, potret, scan, atau bagikan ke aplikasi ini. Kami membuat salinan sementara untuk diproses. File asli tidak diubah. Salinan dihapus otomatis setelah paling lama 24 jam, saat aplikasi dibuka lagi.',
    ),
    (
      'Hasil dan riwayat',
      'Hasil disimpan di ruang khusus aplikasi selama 30 hari, atau sesuai pilihanmu di Setelan. Riwayat hanya mencatat nama tool, waktu, jumlah file, dan ukuran. Dalam Mode Privat, tidak ada yang dicatat dan hasil dihapus saat kamu keluar dari layar hasil.',
    ),
    (
      'Kamera dan QR',
      'Kamera dipakai hanya saat layar scan QR terbuka atau saat kamu memotret. Gambar dari scan QR tidak disimpan. Isi kode yang terbaca tidak dicatat. Tautan baru dibuka setelah kamu menekan tombolnya.',
    ),
    (
      'Tanda tangan',
      'Tanda tangan yang kamu buat disimpan di ruang khusus aplikasi supaya bisa dipakai lagi. Tahan gambarnya untuk menghapus, atau hapus semua data dari Setelan.',
    ),
    ('Video', 'Video dibaca langsung dari tempat aslinya tanpa disalin, dan hanya hasilnya yang disimpan.'),
    ('Kata sandi PDF', 'Kata sandi dipakai sekali untuk membuka file, lalu dilupakan. Tidak disimpan dan tidak dicatat.'),
    (
      'Kapan internet dipakai',
      'Saat kamu setuju mengunduh mode HD untuk Hapus background, saat aplikasi mengecek versi baru (paling banyak sekali sehari), dan untuk C-Tools Pro. Dua yang pertama menghubungi GitHub, dan seperti kunjungan web biasa, GitHub dapat melihat alamat IP kamu. Tidak ada file atau isian yang ikut dikirim. Pengecekan versi bisa dimatikan di Setelan.',
    ),
    (
      'Link pendek',
      'Link pendek adalah satu-satunya tool yang mengirim isi ke internet: alamat yang kamu pendekkan, nama link kalau kamu memilihnya, dan kode acak pengenal HP disimpan di fkstudio.id supaya link bisa dibuka orang lain dan jumlah kliknya terhitung. Jangan memendekkan alamat yang berisi data pribadi. Link yang dipakai untuk penipuan dimatikan oleh FKStudio.',
    ),
    (
      'Rating dan masukan',
      'Rating dan masukan hanya dikirim kalau kamu menekan Kirim. Isinya rating, jenis dan isi masukan, email kalau kamu mengisinya, kode acak pengenal HP, dan bila kamu izinkan, tipe HP, versi Android, versi aplikasi, dan tool yang sedang dipakai. Semuanya dikirim ke fkstudio.id dan dipakai untuk memperbaiki aplikasi. File kamu tidak pernah ikut terkirim.',
    ),
    (
      'Iklan',
      'Tanpa Pro, aplikasi menampilkan iklan jasa fkstudio sebelum pekerjaan berat, misalnya PDF ke Word. Iklannya sudah ada di dalam aplikasi: tidak ada jaringan iklan, tidak ada pelacakan, dan tidak ada data yang dikirim. Situs fkstudio.id hanya terbuka kalau kamu menekan tombolnya.',
    ),
    (
      'C-Tools Pro',
      'Saat kamu membeli atau memulihkan Pro, aplikasi mengirim email kamu, nama tipe HP, versi aplikasi, dan kode acak pengenal HP ke server fkstudio.id. Pembayaran diproses oleh Duitku; kami tidak menerima data kartu atau rekening kamu. Data pembelian disimpan sebagai catatan transaksi dan untuk memulihkan Pro. Setelah Pro aktif, aplikasi mengecek statusnya ke fkstudio.id paling banyak sekali seminggu. Hapus semua data di Setelan tidak menghapus Pro yang sudah dibeli.',
    ),
    (
      'Surat dan CV',
      'Isian formulir, seperti nama, alamat, dan riwayat kerja, disimpan di HP ini supaya tidak perlu diketik ulang. Hapus lewat Setelan, Hapus semua data.',
    ),
    (
      'Pemindai dokumen',
      'Scan dokumen memakai pemindai dari layanan Google Play. Pemindaian berjalan di HP. Google dapat mengumpulkan data diagnostik tentang pemakaian layanannya sesuai kebijakan Google.',
    ),
    (
      'Statistik',
      'Versi ini tidak mengirim statistik atau laporan crash ke mana pun. Jika nanti ditambahkan, pengiriman hanya berjalan bila kamu mengizinkannya di Setelan, dan tidak pernah berisi nama atau isi file.',
    ),
    (
      'Kendali kamu',
      'Kamu bisa menghapus satu hasil, membersihkan cache, atau menghapus semua data dari Setelan. Menghapus aplikasi juga menghapus semua datanya, kecuali file yang sudah kamu simpan ke folder HP.',
    ),
  ];

  static const _en = [
    ('In short', 'C-Tools processes files on your phone. Files are not uploaded, and no account is needed. Your email is only asked for when you buy or restore Pro.'),
    (
      'Files you open',
      'C-Tools only receives files you pick, photograph, scan or share to it. We make a temporary copy to work on. Your original is not changed. Copies older than 24 hours are deleted the next time the app opens.',
    ),
    (
      'Results and history',
      'Results are kept in the app\'s private storage for 30 days, or as you choose in Settings. History records only the tool name, time, number of files and size. In Private mode nothing is recorded and results are deleted when you leave the result screen.',
    ),
    (
      'Camera and QR',
      'The camera is used only while the QR scanner is open or when you take a photo. Pictures from QR scanning are not saved, and what a code says is not recorded. A link opens only after you press its button.',
    ),
    (
      'Signatures',
      'Signatures you make are kept in the app\'s private storage so you can use them again. Hold one to delete it, or delete all data in Settings.',
    ),
    ('Videos', 'Videos are read in place without being copied. Only the result is saved.'),
    ('PDF passwords', 'A password is used once to open the file and then forgotten. It is never stored or logged.'),
    (
      'When the internet is used',
      'When you agree to download HD mode for Remove background, when the app checks for a new version (at most once a day), and for C-Tools Pro. The first two contact GitHub and, as with any web visit, GitHub can see your IP address. No files and nothing you typed are sent. You can turn the version check off in Settings.',
    ),
    (
      'Short links',
      'Short links are the one tool that sends content to the internet: the address you shorten, the link name if you choose one, and a random code that identifies the phone are kept on fkstudio.id so others can open the link and its clicks can be counted. Do not shorten addresses that contain personal data. Links used for fraud are switched off by FKStudio.',
    ),
    (
      'Ratings and feedback',
      'Ratings and feedback are only sent when you tap Send. They contain the rating, the kind and text of your message, your email if you give it, a random code that identifies the phone, and if you allow it, the phone model, Android version, app version and the tool in use. Everything goes to fkstudio.id and is used to improve the app. Your files are never sent.',
    ),
    (
      'Ads',
      'Without Pro, the app shows an ad for fkstudio services before heavy work such as PDF to Word. The ad ships inside the app: no ad network, no tracking, and nothing is sent. The fkstudio.id site only opens when you tap its button.',
    ),
    (
      'C-Tools Pro',
      'When you buy or restore Pro, the app sends your email, phone model, app version and a random code that identifies the phone to the fkstudio.id server. Duitku handles the payment; we never receive your card or bank details. The purchase is kept as a transaction record and to restore Pro. Once Pro is active, the app checks its status with fkstudio.id at most once a week. Delete all data in Settings does not remove a Pro you have bought.',
    ),
    (
      'Letters and CVs',
      'What you enter in the form, such as your name, address and work history, is kept on this phone so you need not type it again. Remove it with Delete all data in Settings.',
    ),
    (
      'Document scanner',
      'Scan document uses the scanner from Google Play services. Scanning happens on the phone. Google may collect diagnostic data about the use of its services under its own policy.',
    ),
    (
      'Statistics',
      'This version sends no statistics or crash reports anywhere. If they are added later, they will only be sent if you allow it in Settings, and will never include file names or contents.',
    ),
    (
      'Your control',
      'You can delete a single result, clear the cache, or delete all data in Settings. Uninstalling the app also removes its data, except files you saved to a folder on your phone.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final sections = Localizations.localeOf(context).languageCode == 'id' ? _id : _en;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: const Offset(-12, 0),
                    child: RoundIcon(icon: Icons.arrow_back_rounded, label: l.back, onTap: () => Navigator.pop(context)),
                  ),
                ),
                Text(l.setPolicy, style: context.type.displayMedium),
                for (final (title, body) in sections) ...[
                  const SizedBox(height: 24),
                  Semantics(header: true, child: Text(title, style: context.type.titleLarge)),
                  const SizedBox(height: 6),
                  Text(body, style: context.type.bodyLarge),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
