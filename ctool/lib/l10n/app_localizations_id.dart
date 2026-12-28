// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class L10nId extends L10n {
  L10nId([String locale = 'id']) : super(locale);

  @override
  String get navHome => 'Beranda';

  @override
  String get navFiles => 'File Saya';

  @override
  String get navSettings => 'Setelan';

  @override
  String get searchHint => 'Cari tool';

  @override
  String get searchClear => 'Hapus pencarian';

  @override
  String get recent => 'Terakhir dipakai';

  @override
  String get favorites => 'Favorit';

  @override
  String get favAdd => 'Tambah ke favorit';

  @override
  String get favRemove => 'Hapus dari favorit';

  @override
  String get catDocument => 'Dokumen & PDF';

  @override
  String get catImage => 'Foto & Gambar';

  @override
  String searchEmpty(String query) {
    return 'Belum ada tool untuk \"$query\"';
  }

  @override
  String get searchEmptyHint =>
      'Coba kata lain, misal kompres, jpg, atau halaman.';

  @override
  String get back => 'Kembali';

  @override
  String get close => 'Tutup';

  @override
  String get cancel => 'Batal';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Hapus';

  @override
  String get toolMerge => 'Gabung PDF';

  @override
  String get toolMergeTag =>
      'Satukan beberapa PDF dan foto jadi satu file, urut sesuai maumu.';

  @override
  String toolMergeDo(int count) {
    return 'Gabung $count file';
  }

  @override
  String get toolMergeBusy => 'Menggabungkan halaman';

  @override
  String get toolSplit => 'Pisah PDF';

  @override
  String get toolSplitTag =>
      'Ambil halaman yang perlu saja, atau pecah jadi beberapa file.';

  @override
  String get toolSplitDo => 'Pisahkan PDF';

  @override
  String get toolSplitBusy => 'Memisahkan halaman';

  @override
  String get toolImg2Pdf => 'Gambar ke PDF';

  @override
  String get toolImg2PdfTag =>
      'Foto berkas jadi PDF rapi ukuran A4, F4, atau Letter.';

  @override
  String toolImg2PdfDo(int count) {
    return 'Buat PDF $count halaman';
  }

  @override
  String get toolImg2PdfBusy => 'Menyusun foto jadi halaman';

  @override
  String get toolCompressPdf => 'Kompres PDF';

  @override
  String get toolCompressPdfTag =>
      'Kecilkan sampai muat batas upload, misal 200 KB.';

  @override
  String get toolCompressPdfDo => 'Kompres PDF';

  @override
  String get toolCompressPdfBusy => 'Mengecilkan gambar di dalam PDF';

  @override
  String get toolPdf2Img => 'PDF ke gambar';

  @override
  String get toolPdf2ImgTag => 'Simpan tiap halaman sebagai JPG atau PNG.';

  @override
  String get toolPdf2ImgDo => 'Ubah jadi gambar';

  @override
  String get toolPdf2ImgBusy => 'Menggambar halaman';

  @override
  String get toolOrganize => 'Atur halaman';

  @override
  String get toolOrganizeTag =>
      'Putar, pindahkan, gandakan, atau buang halaman.';

  @override
  String get toolOrganizeDo => 'Simpan susunan';

  @override
  String get toolOrganizeBusy => 'Menyusun ulang halaman';

  @override
  String get toolScan => 'Scan dokumen';

  @override
  String get toolScanTag =>
      'Foto kertas, tepinya dirapikan otomatis, langsung jadi PDF.';

  @override
  String toolScanDo(int count) {
    return 'Buat PDF $count halaman';
  }

  @override
  String get toolScanBusy => 'Menyusun hasil scan';

  @override
  String get toolRemoveBg => 'Hapus background';

  @override
  String get toolRemoveBgTag =>
      'Potong objek dari latarnya, lalu ganti dengan warna atau foto lain.';

  @override
  String get toolRemoveBgDo => 'Buat gambar';

  @override
  String get toolRemoveBgBusy => 'Memasang latar pada foto asli';

  @override
  String get toolCompressImg => 'Kompres gambar';

  @override
  String get toolCompressImgTag => 'Kecilkan foto ke ukuran KB yang diminta.';

  @override
  String get toolCompressImgDo => 'Kompres gambar';

  @override
  String get toolCompressImgBusy => 'Mencari kualitas terbaik';

  @override
  String get toolResize => 'Resize & potong';

  @override
  String get toolResizeTag =>
      'Atur piksel, potong rasio, atau pakai ukuran siap pakai.';

  @override
  String get toolResizeDo => 'Ubah ukuran';

  @override
  String get toolResizeBusy => 'Memotong dan mengubah ukuran';

  @override
  String get toolConvert => 'Konversi format';

  @override
  String get toolConvertTag => 'Ubah ke JPG, PNG, WebP, HEIC, BMP, atau GIF.';

  @override
  String toolConvertDo(String format) {
    return 'Ubah ke $format';
  }

  @override
  String get toolConvertBusy => 'Menulis format baru';

  @override
  String get onDevice => 'Diproses di HP ini. File tidak diunggah.';

  @override
  String get pickPdf => 'Pilih PDF';

  @override
  String get pickPdfs => 'Pilih file PDF';

  @override
  String get pickPhotos => 'Pilih foto';

  @override
  String get pickPhoto => 'Pilih foto';

  @override
  String get pickFromFiles => 'Ambil dari File';

  @override
  String get takePhoto => 'Ambil dengan kamera';

  @override
  String get startScan => 'Mulai scan';

  @override
  String get opening => 'Membuka file';

  @override
  String get addMore => 'Tambah';

  @override
  String filesCount(int count) {
    return '$count file';
  }

  @override
  String pagesCount(int count) {
    return '$count halaman';
  }

  @override
  String get dragHint => 'Tahan dan geser untuk mengurutkan';

  @override
  String removeFile(String name) {
    return 'Keluarkan $name';
  }

  @override
  String rotateFile(String name) {
    return 'Putar $name';
  }

  @override
  String minFiles(int count) {
    return 'Tambah minimal $count file';
  }

  @override
  String maxFiles(int count) {
    return 'Maksimal $count file per proses. Sisanya tidak ditambahkan.';
  }

  @override
  String maxBytes(String size) {
    return 'Total file melebihi $size. Kurangi beberapa file.';
  }

  @override
  String get passwordTitle => 'PDF ini dikunci';

  @override
  String passwordBody(String name) {
    return 'Masukkan kata sandi untuk $name. Sandi tidak disimpan.';
  }

  @override
  String get passwordLabel => 'Kata sandi';

  @override
  String get passwordWrong => 'Kata sandi salah. Coba lagi.';

  @override
  String get passwordOpen => 'Buka kunci';

  @override
  String get passwordSkip => 'Lewati file ini';

  @override
  String get optName => 'Nama file hasil';

  @override
  String get optMore => 'Atur lainnya';

  @override
  String get optPageSize => 'Ukuran halaman';

  @override
  String get optFit => 'Sesuai gambar';

  @override
  String get optOrientation => 'Orientasi';

  @override
  String get optAuto => 'Otomatis';

  @override
  String get optPortrait => 'Potret';

  @override
  String get optLandscape => 'Lanskap';

  @override
  String get optMargin => 'Margin';

  @override
  String get optNone => 'Tanpa';

  @override
  String get optSmall => 'Kecil';

  @override
  String get optLarge => 'Besar';

  @override
  String get optQuality => 'Kualitas';

  @override
  String get optHigh => 'Tinggi';

  @override
  String get optMedium => 'Sedang';

  @override
  String get optLow => 'Rendah';

  @override
  String get optFormat => 'Format';

  @override
  String get optDpi => 'Ketajaman';

  @override
  String get optDpiScreen => 'Layar, 96 DPI';

  @override
  String get optDpiNormal => 'Umum, 150 DPI';

  @override
  String get optDpiPrint => 'Cetak, 300 DPI';

  @override
  String get optPages => 'Halaman';

  @override
  String get optAllPages => 'Semua halaman';

  @override
  String get optSomePages => 'Pilih halaman';

  @override
  String get optBackground => 'Warna pengganti area transparan';

  @override
  String get modeTarget => 'Target ukuran';

  @override
  String get modeTargetHint => 'Cocok untuk portal yang membatasi ukuran';

  @override
  String get modeLight => 'Ringan';

  @override
  String get modeLightHint => 'Gambar tetap tajam';

  @override
  String get modeMedium => 'Sedang';

  @override
  String get modeMediumHint => 'Pas untuk dikirim dan dibaca di layar';

  @override
  String get modeStrong => 'Tinggi';

  @override
  String get modeStrongHint => 'Paling kecil, gambar terlihat turun';

  @override
  String get modeQuality => 'Atur kualitas';

  @override
  String get targetMax => 'Maksimal';

  @override
  String get targetInvalid => 'Isi angka lebih dari 0.';

  @override
  String get rasterize => 'Ubah halaman jadi gambar';

  @override
  String get rasterizeHint =>
      'Bisa jauh lebih kecil, tetapi teks tidak bisa dipilih atau dicari lagi.';

  @override
  String get splitEach => 'Per halaman';

  @override
  String splitEachHint(int count) {
    return '$count halaman jadi $count file';
  }

  @override
  String get splitRanges => 'Per rentang';

  @override
  String get splitPick => 'Pilih halaman';

  @override
  String get splitPickHint => 'Halaman terpilih jadi satu PDF';

  @override
  String get rangesLabel => 'Rentang halaman';

  @override
  String get rangesHelp => 'Contoh 1-3, 5, 8-10. Tiap bagian jadi satu file.';

  @override
  String rangesInvalid(int count) {
    return 'Tulis seperti 1-3, 5. Halaman yang ada: 1 sampai $count.';
  }

  @override
  String pagesSelected(int count) {
    return '$count halaman dipilih';
  }

  @override
  String get pagesNone => 'Pilih minimal satu halaman';

  @override
  String get selectAll => 'Pilih semua';

  @override
  String get selectNone => 'Kosongkan';

  @override
  String pageN(int number) {
    return 'Halaman $number';
  }

  @override
  String get pageSelected => 'dipilih';

  @override
  String get orgHint =>
      'Ketuk halaman untuk mengubahnya. Tahan dan geser untuk memindah.';

  @override
  String get orgRotate => 'Putar';

  @override
  String get orgDuplicate => 'Gandakan';

  @override
  String get orgLeft => 'Geser maju';

  @override
  String get orgRight => 'Geser mundur';

  @override
  String get orgUndo => 'Urungkan';

  @override
  String get resizePixels => 'Piksel';

  @override
  String get resizePercent => 'Persen';

  @override
  String get resizePreset => 'Siap pakai';

  @override
  String get resizeWidth => 'Lebar';

  @override
  String get resizeHeight => 'Tinggi';

  @override
  String get resizeLock => 'Kunci rasio';

  @override
  String get resizeInvalid => 'Isi 1 sampai 12000 piksel.';

  @override
  String resizeOut(int height, int width) {
    return 'Hasil $width x $height piksel';
  }

  @override
  String get cropRatio => 'Rasio potong';

  @override
  String get cropFree => 'Bebas';

  @override
  String get cropRotate => 'Putar 90 derajat';

  @override
  String get cropArea => 'Area potong';

  @override
  String get presetSquare => 'Persegi';

  @override
  String get presetFeed => 'Feed potret';

  @override
  String get presetStory => 'Story';

  @override
  String get presetMarket => 'Marketplace';

  @override
  String get presetWide => 'Layar lebar';

  @override
  String get bgFinding => 'Mencari objek utama';

  @override
  String get bgWeak =>
      'Objek di foto ini kurang jelas. Rapikan dengan kuas di bawah.';

  @override
  String get bgReduced => 'Foto di atas 12 MP diperkecil ke 12 MP.';

  @override
  String get bgTabBackdrop => 'Latar';

  @override
  String get bgTabBrush => 'Kuas';

  @override
  String get bgTabEdge => 'Tepi';

  @override
  String get bgTransparent => 'Transparan';

  @override
  String get bgBlur => 'Blur latar asli';

  @override
  String get bgPhoto => 'Foto dari galeri';

  @override
  String bgColor(String name) {
    return 'Warna $name';
  }

  @override
  String bgGradient(String name) {
    return 'Gradien $name';
  }

  @override
  String get bgErase => 'Hapus';

  @override
  String get bgRestore => 'Pulihkan';

  @override
  String get bgMove => 'Geser & zoom';

  @override
  String get bgBrushSize => 'Ukuran kuas';

  @override
  String get bgBrushHint => 'Dua jari untuk zoom';

  @override
  String get bgUndo => 'Urungkan';

  @override
  String get bgRedo => 'Ulangi';

  @override
  String get bgSoftness => 'Kehalusan tepi';

  @override
  String get bgModel => 'Mode';

  @override
  String get bgFast => 'Cepat';

  @override
  String get bgHd => 'HD';

  @override
  String get bgHdTitle => 'Unduh mode HD?';

  @override
  String bgHdBody(String size) {
    return 'Ukuran $size, cukup sekali. Setelah itu tetap bekerja tanpa internet. Fotomu tidak ikut dikirim.';
  }

  @override
  String bgHdDownload(String size) {
    return 'Unduh $size';
  }

  @override
  String get bgHdDownloading => 'Mengunduh mode HD';

  @override
  String get bgDownloadPaused =>
      'Unduhan berhenti. Ketuk HD lagi untuk melanjutkan.';

  @override
  String get colorWhite => 'putih';

  @override
  String get colorBlack => 'hitam';

  @override
  String get colorRed => 'merah';

  @override
  String get colorBlue => 'biru';

  @override
  String get colorYellow => 'kuning';

  @override
  String get colorGreen => 'hijau';

  @override
  String get colorPink => 'merah muda';

  @override
  String get colorGrey => 'abu-abu';

  @override
  String get gradSunset => 'senja';

  @override
  String get gradSea => 'laut';

  @override
  String get gradMint => 'mint';

  @override
  String get cancelled => 'Proses dibatalkan. Tidak ada file yang tersisa.';

  @override
  String get leaveTitle => 'Batalkan proses?';

  @override
  String get leaveBody =>
      'File aslimu tetap aman, tetapi hasilnya tidak jadi dibuat.';

  @override
  String get leaveStay => 'Lanjutkan proses';

  @override
  String get leaveStop => 'Batalkan proses';

  @override
  String get doneTitle => 'Selesai';

  @override
  String doneSaved(int percent) {
    return 'Hemat $percent%';
  }

  @override
  String doneFiles(int count) {
    return 'Jadi $count file';
  }

  @override
  String donePages(int count, String size) {
    return '$count halaman, $size';
  }

  @override
  String get before => 'Sebelum';

  @override
  String get after => 'Sesudah';

  @override
  String get compareHint => 'Geser untuk membandingkan';

  @override
  String get keptOriginal =>
      'File ini sudah sekecil mungkin. Versi kompres malah lebih besar, jadi kami berikan file aslinya.';

  @override
  String alreadySmall(String size) {
    return 'File ini sudah di bawah $size, jadi tidak diubah.';
  }

  @override
  String targetMissed(String size) {
    return 'Target $size belum tercapai. Ini ukuran terkecil yang bisa dibuat.';
  }

  @override
  String get tryRaster => 'Coba ubah halaman jadi gambar';

  @override
  String get rasterized =>
      'Teks di hasil ini tidak bisa dipilih karena halaman diubah jadi gambar.';

  @override
  String get reduced => 'Gambar diperkecil supaya muat di memori HP.';

  @override
  String get save => 'Simpan';

  @override
  String get saving => 'Menyimpan';

  @override
  String get saved => 'Tersimpan';

  @override
  String savedTo(String folder) {
    return 'Tersimpan di $folder';
  }

  @override
  String get share => 'Bagikan';

  @override
  String get openWith => 'Buka dengan';

  @override
  String get rename => 'Ganti nama';

  @override
  String get renameInvalid => 'Nama tidak boleh kosong.';

  @override
  String get preview => 'Lihat';

  @override
  String get noApp => 'Tidak ada aplikasi yang bisa membuka file ini.';

  @override
  String get continueWith => 'Lanjutkan dengan';

  @override
  String get deleteResultTitle => 'Hapus hasil ini?';

  @override
  String get deleteResultBody =>
      'File yang sudah kamu simpan ke HP tidak ikut terhapus.';

  @override
  String get again => 'Proses file lain';

  @override
  String get privateNote =>
      'Mode Privat aktif. Hasil dihapus saat kamu keluar dari layar ini.';

  @override
  String get keptNote => 'Hasil juga ada di File Saya.';

  @override
  String get errTitle => 'Belum berhasil';

  @override
  String get errUnsupported => 'Format file ini belum didukung.';

  @override
  String errCorrupt(String name) {
    return '\"$name\" tidak bisa dibaca. Coba file lain.';
  }

  @override
  String errPassword(String name) {
    return '\"$name\" dikunci kata sandi.';
  }

  @override
  String get errStorage =>
      'Ruang penyimpanan tidak cukup. Kosongkan sedikit ruang lalu coba lagi.';

  @override
  String get errOom =>
      'File terlalu besar untuk HP ini. Coba kualitas lebih rendah.';

  @override
  String get errNetwork =>
      'Internet terputus. Sambungkan lagi lalu coba ulang.';

  @override
  String get errOutput =>
      'HP ini tidak bisa membuat format itu. Pilih format lain.';

  @override
  String get errScanner =>
      'Pemindai butuh layanan Google Play versi terbaru. Kamu tetap bisa memotret dengan kamera.';

  @override
  String get errUnknown =>
      'Ada yang gagal saat memproses. Coba lagi, atau pakai file lain.';

  @override
  String get errBack => 'Ubah pengaturan';

  @override
  String get errRetry => 'Coba lagi';

  @override
  String get sharedTitle => 'Mau diapakan file ini?';

  @override
  String get sharedNone => 'Belum ada tool yang cocok untuk gabungan file ini.';

  @override
  String interrupted(String tool) {
    return '$tool terhenti karena aplikasi ditutup. File aslimu aman.';
  }

  @override
  String get filesAll => 'Semua';

  @override
  String get filesPdf => 'PDF';

  @override
  String get filesImage => 'Gambar';

  @override
  String get filesEmpty => 'Hasil pertamamu akan muncul di sini';

  @override
  String get filesEmptyHint => 'Pilih satu tool di Beranda untuk memulai.';

  @override
  String get filesEmptyFilter => 'Belum ada hasil jenis ini';

  @override
  String get filesPrivate => 'Mode Privat aktif, jadi hasil tidak dicatat.';

  @override
  String get filesGoHome => 'Buka Beranda';

  @override
  String get filesMissing => 'File tidak ditemukan';

  @override
  String get filesClean => 'Bersihkan yang hilang';

  @override
  String get filesLoadError => 'Riwayat tidak bisa dibuka.';

  @override
  String get today => 'Hari ini';

  @override
  String get yesterday => 'Kemarin';

  @override
  String get setAppearance => 'Tampilan';

  @override
  String get setTheme => 'Tema';

  @override
  String get themeSystem => 'Ikuti HP';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get setLanguage => 'Bahasa';

  @override
  String get langSystem => 'Ikuti HP';

  @override
  String get setResults => 'Hasil';

  @override
  String get setFolder => 'Folder simpan';

  @override
  String get setFolderDefault => 'Download/C-Tools';

  @override
  String get setFolderAsk => 'Pilih folder dulu';

  @override
  String get setFolderReset => 'Kembalikan ke bawaan';

  @override
  String get setPdfQuality => 'Kualitas awal dokumen';

  @override
  String get setImageQuality => 'Kualitas awal gambar';

  @override
  String get setRetention => 'Simpan riwayat';

  @override
  String get keep7 => '7 hari';

  @override
  String get keep30 => '30 hari';

  @override
  String get keepForever => 'Selamanya';

  @override
  String get keepPrivate => 'Mode Privat';

  @override
  String get keepPrivateHint =>
      'Hasil tidak dicatat dan langsung dihapus setelah kamu selesai.';

  @override
  String get setPrivacy => 'Privasi & penyimpanan';

  @override
  String get setNotify => 'Notifikasi progres';

  @override
  String get setNotifyHint => 'Tampil saat proses lama berjalan di belakang';

  @override
  String get setNotifyOn => 'Aktif';

  @override
  String get setNotifyOff => 'Belum diizinkan. Ketuk untuk mengizinkan.';

  @override
  String get setStats => 'Izinkan statistik anonim';

  @override
  String get setStatsHint =>
      'Hanya nama tool dan kode error, tanpa nama atau isi file. Versi ini belum mengirim data ke mana pun.';

  @override
  String get setCache => 'Bersihkan cache';

  @override
  String setCacheSize(String size) {
    return '$size file sementara';
  }

  @override
  String get setCacheDone => 'Cache dibersihkan';

  @override
  String get setWipe => 'Hapus semua data';

  @override
  String get setWipeHint => 'Riwayat, hasil, favorit, dan setelan';

  @override
  String get setWipeTitle => 'Hapus semua data C-Tools?';

  @override
  String get setWipeBody =>
      'Riwayat dan hasil yang belum disimpan ke HP akan hilang. File asli dan yang sudah disimpan tetap ada.';

  @override
  String get setWipeDone => 'Semua data sudah dihapus';

  @override
  String get setAbout => 'Tentang';

  @override
  String get setPolicy => 'Kebijakan privasi';

  @override
  String get setLicenses => 'Lisensi open source';

  @override
  String get setSupport => 'Hubungi dukungan';

  @override
  String setVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get onbTitle1 => 'Urusan file, beres di HP';

  @override
  String get onbBody1 =>
      'Gabung, kompres, scan, dan hapus background. Pilih tool, pilih file, selesai.';

  @override
  String get onbTitle2 => 'Dokumenmu tidak diunggah';

  @override
  String get onbBody2 =>
      'KTP, ijazah, dan slip gaji diproses di HP ini. C-Tools hanya membuka file yang kamu pilih, tanpa meminta akses ke seluruh penyimpanan.';

  @override
  String get onbTitle3 => 'Boleh beri kabar?';

  @override
  String get onbBody3 =>
      'Untuk file besar, progresnya bisa tampil di notifikasi, jadi kamu bebas pindah aplikasi. Boleh dilewati.';

  @override
  String get onbNext => 'Lanjut';

  @override
  String get onbSkip => 'Lewati';

  @override
  String get onbAllow => 'Izinkan notifikasi';

  @override
  String get onbStart => 'Masuk tanpa notifikasi';

  @override
  String get viewerError => 'Halaman tidak bisa ditampilkan.';

  @override
  String get catMedia => 'Video & Audio';

  @override
  String get catUtility => 'Alat harian';

  @override
  String get toolSign => 'Tanda tangan PDF';

  @override
  String get toolSignTag => 'Bubuhkan tanda tanganmu langsung di halaman.';

  @override
  String get toolSignDo => 'Simpan PDF';

  @override
  String get toolSignBusy => 'Menempelkan tanda tangan';

  @override
  String get toolPassport => 'Pas foto';

  @override
  String get toolPassportTag => 'Latar merah atau biru, siap upload dan cetak.';

  @override
  String get toolPassportDo => 'Buat pas foto';

  @override
  String get toolPassportBusy => 'Menyiapkan pas foto';

  @override
  String get toolProtect => 'Lindungi KTP';

  @override
  String get toolProtectTag =>
      'Beri cap tujuan dan tutup data sebelum dikirim.';

  @override
  String get toolProtectDo => 'Simpan versi aman';

  @override
  String get toolProtectBusy => 'Memberi cap pada foto';

  @override
  String get toolVideo => 'Kompres video';

  @override
  String get toolVideoTag => 'Kecilkan video supaya cepat dikirim.';

  @override
  String get toolVideoDo => 'Kompres video';

  @override
  String get toolVideoBusy => 'Mengecilkan video';

  @override
  String get toolAudio => 'Video ke audio';

  @override
  String get toolAudioTag => 'Ambil suaranya saja dari rekaman atau kuliah.';

  @override
  String get toolAudioDo => 'Ambil suara';

  @override
  String get toolAudioBusy => 'Mengambil suara dari video';

  @override
  String get toolAudioNote =>
      'Hasilnya M4A, bisa diputar di semua HP dan WhatsApp.';

  @override
  String get toolQr => 'Scan & buat QR';

  @override
  String get toolQrTag => 'Baca QR dan barcode, atau buat sendiri.';

  @override
  String get toolQrBusy => 'Menggambar kode QR';

  @override
  String get pickVideo => 'Pilih video';

  @override
  String get videoQualityHint => 'Pilih ketajaman';

  @override
  String get videoTargetHint => 'Cocok untuk WhatsApp dan email';

  @override
  String get video1080 => '1080p';

  @override
  String get video1080Hint => 'Tajam untuk layar besar';

  @override
  String get video720 => '720p';

  @override
  String get video720Hint => 'Pas untuk HP';

  @override
  String get video480 => '480p';

  @override
  String get video480Hint => 'Paling kecil';

  @override
  String get errNoAudio => 'Video ini tidak punya suara.';

  @override
  String get errCamera =>
      'Kamera tidak bisa dibuka. Tutup aplikasi lain yang memakai kamera.';

  @override
  String get errCameraDenied =>
      'Izin kamera belum diberikan. Aktifkan di pengaturan aplikasi HP.';

  @override
  String get errQrLong => 'Isinya terlalu panjang untuk satu QR.';

  @override
  String get errNoInk =>
      'Tanda tangan tidak terlihat. Pakai kertas putih dan pulpen gelap.';

  @override
  String get qrScanTab => 'Scan';

  @override
  String get qrMakeTab => 'Buat';

  @override
  String get qrAim => 'Arahkan ke QR atau barcode';

  @override
  String get qrOpening => 'Membuka kamera';

  @override
  String get qrTorchOn => 'Nyalakan senter';

  @override
  String get qrTorchOff => 'Matikan senter';

  @override
  String get qrFromPhoto => 'Baca dari foto';

  @override
  String get qrNone => 'Tidak ada kode yang terbaca di foto ini.';

  @override
  String get qrAllowBody =>
      'Kamera hanya dipakai saat layar ini terbuka. Gambarnya tidak disimpan.';

  @override
  String get qrAllow => 'Buka kamera';

  @override
  String get qrAgain => 'Scan lagi';

  @override
  String get qrOpenLink => 'Buka tautan';

  @override
  String get qrCopy => 'Salin';

  @override
  String get qrCopied => 'Disalin';

  @override
  String get qrCopyPassword => 'Salin sandi';

  @override
  String get qrKindUrl => 'Tautan';

  @override
  String get qrKindText => 'Teks';

  @override
  String get qrKindWifi => 'Wi-Fi';

  @override
  String get qrKindWhatsapp => 'WhatsApp';

  @override
  String get qrKindPhone => 'Nomor telepon';

  @override
  String get qrKindEmail => 'Email';

  @override
  String get qrKindContact => 'Kontak';

  @override
  String get qrKindQris => 'QRIS pembayaran';

  @override
  String get qrKindProduct => 'Kode produk';

  @override
  String get qrCall => 'Telepon';

  @override
  String get qrQrisNote =>
      'Ini kode pembayaran. Bayar lewat aplikasi bank atau dompet digital, dan cocokkan nama penerimanya.';

  @override
  String get qrLinkCare =>
      'Periksa alamatnya dulu. Jangan isi sandi atau OTP bila situsnya asing.';

  @override
  String get qrWifiName => 'Nama Wi-Fi';

  @override
  String get qrWifiPassword => 'Kata sandi';

  @override
  String get qrWifiOpen => 'Tanpa kata sandi';

  @override
  String get qrFieldLink => 'Alamat tautan';

  @override
  String get qrFieldText => 'Teks';

  @override
  String get qrFieldWa => 'Nomor WhatsApp';

  @override
  String get qrFieldWaHint => 'Contoh 0812 3456 7890';

  @override
  String get qrFieldMessage => 'Pesan pembuka (boleh kosong)';

  @override
  String get qrFieldName => 'Nama';

  @override
  String get qrFieldPhone => 'Nomor telepon';

  @override
  String get qrFieldEmail => 'Email (boleh kosong)';

  @override
  String get qrColor => 'Warna kode';

  @override
  String get qrFill => 'Isi dulu supaya kodenya muncul';

  @override
  String get qrSave => 'Simpan QR';

  @override
  String get ppFinding => 'Memisahkan orang dari latar';

  @override
  String get ppWeak =>
      'Orangnya kurang jelas. Pakai foto yang lebih terang, atau rapikan dulu lewat Hapus background.';

  @override
  String get ppHint => 'Geser dan cubit untuk mengatur posisi wajah';

  @override
  String get ppSize => 'Ukuran';

  @override
  String get ppBackdrop => 'Latar';

  @override
  String get srMake => 'Buat PDF';

  @override
  String get ppMake => 'Yang dibuat';

  @override
  String get ppDigital => 'File upload';

  @override
  String get ppPrint => 'Lembar cetak';

  @override
  String get ppBoth => 'Keduanya';

  @override
  String get ppPaper => 'Kertas cetak';

  @override
  String get ppLimit => 'Batas ukuran file';

  @override
  String get ppNoLimit => 'Tanpa batas';

  @override
  String get ppRules =>
      'Cek syarat warna dan ukuran di pengumuman resmi instansi yang kamu tuju.';

  @override
  String get ppReset => 'Atur ulang posisi';

  @override
  String get prStamp => 'Cap tujuan';

  @override
  String get prCover => 'Tutup data';

  @override
  String get prText => 'Tulisan cap';

  @override
  String get prUseFor => 'Dipakai untuk';

  @override
  String get prJob => 'lamaran kerja';

  @override
  String get prBank => 'verifikasi bank';

  @override
  String get prRent => 'sewa kendaraan';

  @override
  String get prStay => 'sewa kos';

  @override
  String get prEvent => 'pendaftaran';

  @override
  String prSentence(String date, String purpose) {
    return 'Hanya untuk $purpose, $date';
  }

  @override
  String get prOpacity => 'Kejelasan';

  @override
  String get prSize => 'Ukuran tulisan';

  @override
  String get prCoverHint =>
      'Geser di atas foto untuk menutup NIK, alamat, atau wajah. Penutupnya hitam penuh, karena blur masih bisa dibaca ulang.';

  @override
  String get prUndo => 'Urungkan';

  @override
  String get prNothing => 'Isi tulisan cap atau tutup sebagian data.';

  @override
  String get prNote =>
      'Cap membantu melacak penyalahgunaan, tetapi tidak menjamin mencegahnya.';

  @override
  String get sgNone => 'Pilih tanda tangan, lalu taruh di halaman.';

  @override
  String get sgDraw => 'Gambar baru';

  @override
  String get sgPhoto => 'Dari foto kertas';

  @override
  String get sgPad => 'Tanda tangan di sini';

  @override
  String get sgClear => 'Ulangi';

  @override
  String get sgUse => 'Pakai tanda tangan';

  @override
  String get sgBlack => 'Hitam';

  @override
  String get sgBlue => 'Biru';

  @override
  String get sgSaved => 'Tanda tangan tersimpan';

  @override
  String sgAdd(int number) {
    return 'Pasang tanda tangan $number';
  }

  @override
  String get sgDeleteTitle => 'Hapus tanda tangan ini?';

  @override
  String get sgDeleteBody => 'PDF yang sudah ditandatangani tidak berubah.';

  @override
  String get sgPrev => 'Halaman sebelumnya';

  @override
  String get sgNext => 'Halaman berikutnya';

  @override
  String sgPageOf(int count, int number) {
    return '$number dari $count';
  }

  @override
  String get sgMark => 'Tanda tangan di halaman';

  @override
  String get sgRemove => 'Lepas dari halaman';

  @override
  String get sgBigger => 'Perbesar';

  @override
  String get sgSmaller => 'Perkecil';

  @override
  String get sgNote =>
      'Ini gambar tanda tangan, bukan tanda tangan elektronik tersertifikasi.';

  @override
  String get certBroken =>
      'PDF ini tadinya punya tanda tangan elektronik. Karena isinya berubah, tanda tangan itu tidak berlaku lagi.';

  @override
  String get filesMedia => 'Video & audio';

  @override
  String get errVideo =>
      'HP ini tidak bisa mengolah video ini. Coba ukuran 480p.';

  @override
  String get qrChat => 'Chat di WhatsApp';

  @override
  String get qrMail => 'Tulis email';

  @override
  String get catCareer => 'Lamaran & berkas';

  @override
  String get homeAll => 'Semua';

  @override
  String get toolApply => 'Berkas lamaran';

  @override
  String get toolApplyTag =>
      'Susun surat, CV, ijazah, dan KTP jadi satu PDF yang muat di portal.';

  @override
  String get toolApplyDo => 'Buat berkas lamaran';

  @override
  String get toolApplyBusy => 'Menyusun berkas lamaran';

  @override
  String get toolLetter => 'Surat lamaran & CV';

  @override
  String get toolLetterTag => 'Isi formulir, pilih tampilan, jadi PDF.';

  @override
  String get toolLetterBusy => 'Mengetik suratmu';

  @override
  String get toolCard => 'Cetak kartu';

  @override
  String get toolCardTag =>
      'KTP atau SIM ukuran asli di A4, depan dan belakang.';

  @override
  String get toolCardDo => 'Buat lembar cetak';

  @override
  String get toolCardBusy => 'Meluruskan kartu';

  @override
  String get toolStamp => 'Nomor & watermark';

  @override
  String get toolStampTag =>
      'Nomor halaman dan cap seperti DRAFT di tiap halaman.';

  @override
  String get toolStampDo => 'Terapkan ke PDF';

  @override
  String get toolStampBusy => 'Menulis di tiap halaman';

  @override
  String get toolLock => 'Kunci PDF';

  @override
  String get toolLockTag =>
      'Pasang kata sandi, atau lepas bila kamu tahu sandinya.';

  @override
  String get toolLockDo => 'Kunci PDF';

  @override
  String get toolUnlockDo => 'Simpan tanpa sandi';

  @override
  String get toolLockBusy => 'Mengatur kata sandi';

  @override
  String get toolOcr => 'Foto ke teks';

  @override
  String get toolOcrTag =>
      'Salin tulisan dari foto, buku, atau PDF hasil scan.';

  @override
  String get toolOcrDo => 'Ambil teksnya';

  @override
  String get toolOcrBusy => 'Membaca tulisan';

  @override
  String get toolCollage => 'Kolase foto';

  @override
  String get toolCollageTag => 'Gabung beberapa foto jadi satu gambar.';

  @override
  String toolCollageDo(int count) {
    return 'Gabung $count foto';
  }

  @override
  String get toolCollageBusy => 'Menata foto';

  @override
  String get toolTrim => 'Potong video';

  @override
  String get toolTrimTag => 'Ambil bagian yang perlu saja.';

  @override
  String get toolTrimDo => 'Potong video';

  @override
  String get toolTrimBusy => 'Memotong video';

  @override
  String get errNoText =>
      'Tidak ada tulisan yang terbaca. Coba foto yang lebih terang dan lurus.';

  @override
  String get apLetter => 'Surat lamaran';

  @override
  String get apCv => 'CV';

  @override
  String get apDiploma => 'Ijazah';

  @override
  String get apGrades => 'Transkrip nilai';

  @override
  String get apId => 'KTP';

  @override
  String get apPhoto => 'Pas foto';

  @override
  String get apPolice => 'SKCK';

  @override
  String get apCerts => 'Sertifikat';

  @override
  String get apOther => 'Berkas lain';

  @override
  String get apAdd => 'Tambah berkas lain';

  @override
  String get apName => 'Nama berkas';

  @override
  String get apHint =>
      'Isi yang diminta saja. Tahan dan geser untuk mengurutkan.';

  @override
  String get apEmpty => 'Belum diisi';

  @override
  String apPick(String name) {
    return 'Isi $name';
  }

  @override
  String get apNone => 'Isi minimal satu berkas.';

  @override
  String get apOutput => 'Hasilnya';

  @override
  String get apOne => 'Satu PDF';

  @override
  String get apEach => 'PDF per berkas';

  @override
  String get apEachHint => 'Batas ukuran berlaku untuk tiap berkas';

  @override
  String get apLimit => 'Batas ukuran';

  @override
  String get apPickPdf => 'PDF';

  @override
  String get apRaster =>
      'Sebagian halaman diubah jadi gambar supaya muat. Teksnya tidak bisa dipilih lagi.';

  @override
  String get ltLetterTab => 'Surat';

  @override
  String get ltCvTab => 'CV';

  @override
  String get ltSelf => 'Tentang kamu';

  @override
  String get ltName => 'Nama lengkap';

  @override
  String get ltBirth => 'Tempat, tanggal lahir';

  @override
  String get ltAddress => 'Alamat';

  @override
  String get ltPhone => 'Nomor HP';

  @override
  String get ltEmail => 'Email';

  @override
  String get ltEducation => 'Pendidikan terakhir';

  @override
  String get ltJob => 'Lowongannya';

  @override
  String get ltCompany => 'Nama perusahaan';

  @override
  String get ltCompanyCity => 'Kota perusahaan';

  @override
  String get ltPosition => 'Posisi yang dilamar';

  @override
  String get ltSource => 'Info lowongan dari';

  @override
  String get ltSourceHint => 'Misal Instagram perusahaan';

  @override
  String get ltCity => 'Kota kamu saat ini';

  @override
  String get ltTone => 'Pengalaman';

  @override
  String get ltFresh => 'Baru lulus';

  @override
  String get ltSkilled => 'Sudah pernah kerja';

  @override
  String get ltAttach => 'Lampiran';

  @override
  String get ltText => 'Isi surat';

  @override
  String get ltOpening => 'Paragraf pembuka';

  @override
  String get ltBody => 'Paragraf berikutnya';

  @override
  String get ltRewrite => 'Tulis ulang otomatis';

  @override
  String get ltSign => 'Tanda tangan';

  @override
  String get ltSignNone => 'Tanpa';

  @override
  String get ltSignHint =>
      'Buat tanda tangan lewat tool Tanda tangan PDF, lalu pakai di sini.';

  @override
  String get ltMakeLetter => 'Buat surat';

  @override
  String get ltMakeCv => 'Buat CV';

  @override
  String ltNeed(String fields) {
    return 'Lengkapi $fields dulu.';
  }

  @override
  String get ltHeadline => 'Profesi atau jurusan';

  @override
  String get ltSummary => 'Ringkasan diri';

  @override
  String get ltSummaryHint =>
      'Dua atau tiga kalimat tentang keahlian dan tujuanmu';

  @override
  String get ltWork => 'Pengalaman kerja';

  @override
  String get ltRole => 'Jabatan';

  @override
  String get ltPlace => 'Perusahaan atau organisasi';

  @override
  String get ltPeriod => 'Periode';

  @override
  String get ltPeriodHint => '2023 - sekarang';

  @override
  String get ltDuties => 'Tugas dan hasil, satu per baris';

  @override
  String get ltSchool => 'Pendidikan';

  @override
  String get ltSchoolName => 'Sekolah atau kampus';

  @override
  String get ltMajor => 'Jurusan';

  @override
  String get ltNotes => 'Catatan, satu per baris';

  @override
  String get ltSkills => 'Keahlian';

  @override
  String get ltSkillsHint => 'Pisahkan dengan koma';

  @override
  String get ltLanguages => 'Bahasa';

  @override
  String get ltCertificates => 'Sertifikat & pelatihan, satu per baris';

  @override
  String get ltAddItem => 'Tambah';

  @override
  String get ltRemoveItem => 'Hapus bagian ini';

  @override
  String get ltLook => 'Tampilan';

  @override
  String get ltPlain => 'Rapi satu kolom';

  @override
  String get ltPlainHint => 'Paling aman untuk portal yang membaca CV otomatis';

  @override
  String get ltSide => 'Dua kolom berwarna';

  @override
  String get ltSideHint => 'Cocok dikirim langsung ke orangnya';

  @override
  String get ltAccent => 'Warna';

  @override
  String get ltPhoto => 'Foto di CV';

  @override
  String get ltPhotoAdd => 'Pilih foto';

  @override
  String get ltPhotoRemove => 'Lepas foto';

  @override
  String get ltSaved =>
      'Isianmu disimpan di HP ini supaya tidak mengetik ulang.';

  @override
  String get ltContact => 'Kontak';

  @override
  String get stNumbers => 'Nomor halaman';

  @override
  String get stFormat => 'Bentuk nomor';

  @override
  String get stPageWord => 'Halaman 1';

  @override
  String get stPosition => 'Letak';

  @override
  String get stBottomCenter => 'Bawah tengah';

  @override
  String get stBottomRight => 'Bawah kanan';

  @override
  String get stTopRight => 'Atas kanan';

  @override
  String get stFrom => 'Mulai dari halaman';

  @override
  String get stFirst => 'Angka pertama';

  @override
  String get stMark => 'Watermark';

  @override
  String get stMarkHint => 'Misal DRAFT atau nama kamu';

  @override
  String get stDiagonal => 'Miring';

  @override
  String get stFlat => 'Datar';

  @override
  String get stStrength => 'Kejelasan';

  @override
  String get stNothing => 'Nyalakan nomor halaman atau isi watermark.';

  @override
  String stRange(int count) {
    return 'Isi halaman 1 sampai $count.';
  }

  @override
  String get lkNew => 'Kata sandi baru';

  @override
  String get lkAgain => 'Ulangi kata sandi';

  @override
  String get lkEmpty => 'Isi kata sandinya.';

  @override
  String get lkDiffer => 'Kedua kata sandi belum sama.';

  @override
  String get lkWarn =>
      'Catat kata sandinya. Kami tidak menyimpannya, jadi tidak bisa dipulihkan kalau lupa.';

  @override
  String get lkModeLock => 'Pasang sandi';

  @override
  String get lkModeUnlock => 'Lepas sandi';

  @override
  String get lkUnlockNote =>
      'Hasilnya bisa dibuka siapa saja tanpa kata sandi.';

  @override
  String get cdFront => 'Depan';

  @override
  String get cdBack => 'Belakang';

  @override
  String get cdHint => 'Geser keempat titik ke sudut kartu.';

  @override
  String get cdCopies => 'Jumlah rangkap';

  @override
  String get cdGray => 'Hitam putih seperti fotokopi';

  @override
  String get cdAddBack => 'Tambah sisi belakang';

  @override
  String get cdPrintNote =>
      'Saat mencetak, pilih ukuran 100% atau \"Actual size\" supaya ukurannya pas.';

  @override
  String cdCorner(int number) {
    return 'Titik sudut $number';
  }

  @override
  String get clLayout => 'Susunan';

  @override
  String get clGrid => 'Kotak';

  @override
  String get clDown => 'Memanjang ke bawah';

  @override
  String get clAcross => 'Menyamping';

  @override
  String get clShape => 'Bentuk';

  @override
  String get clGap => 'Jarak';

  @override
  String get clRound => 'Sudut';

  @override
  String get clColor => 'Warna sela';

  @override
  String get clHint =>
      'Geser foto di dalam kotaknya untuk mengatur bagian yang terlihat.';

  @override
  String clOption(int number) {
    return 'Susunan $number';
  }

  @override
  String get trStart => 'Mulai';

  @override
  String get trEnd => 'Selesai';

  @override
  String trLength(String time) {
    return 'Panjang $time';
  }

  @override
  String get trMute => 'Hilangkan suara';

  @override
  String get trRange => 'Bagian yang diambil';

  @override
  String get txCopy => 'Salin semua';

  @override
  String get txEdit => 'Teksnya bisa kamu perbaiki di sini sebelum disimpan.';

  @override
  String upTitle(String version) {
    return 'Versi $version sudah ada';
  }

  @override
  String get upBody =>
      'Unduh, lalu pasang. Isi File Saya dan setelanmu tetap ada.';

  @override
  String get upGet => 'Unduh';

  @override
  String get upLater => 'Nanti';

  @override
  String get upSetting => 'Kabari kalau ada versi baru';

  @override
  String get upSettingHint =>
      'Mengecek halaman rilis di GitHub paling banyak sekali sehari';

  @override
  String get upCheck => 'Cek versi baru';

  @override
  String get upLatest => 'Kamu sudah memakai versi terbaru.';

  @override
  String get upFailed => 'Belum bisa mengecek. Periksa internetmu.';

  @override
  String get proTagline => 'Sekali bayar, dipakai selamanya.';

  @override
  String get proActiveShort => 'Aktif di HP ini. Terima kasih!';

  @override
  String get proOnce => 'tanpa tagihan bulanan';

  @override
  String get proNoAds => 'Tanpa iklan';

  @override
  String get proNoAdsHint => 'Semua tool langsung jalan, tidak perlu menunggu.';

  @override
  String get proWord => 'PDF ke Word & Excel';

  @override
  String get proWordHint => 'Ubah sebanyak yang kamu perlu, tanpa iklan.';

  @override
  String get proQuality => 'Kualitas tinggi';

  @override
  String get proQualityHint =>
      'Background HD, video 1080p, dan gambar 300 DPI tanpa iklan.';

  @override
  String get proMany => 'Banyak file sekaligus';

  @override
  String get proManyHint => 'Sampai 20 PDF atau foto dalam sekali proses.';

  @override
  String proPhones(int count) {
    return 'Bisa dipakai di $count HP milikmu.';
  }

  @override
  String get proBuy => 'Beli Pro';

  @override
  String get proRestore => 'Sudah pernah beli? Pulihkan';

  @override
  String get proClosed =>
      'Pembelian Pro belum dibuka. Kalau sudah punya kode, kamu tetap bisa memulihkannya.';

  @override
  String get proRetry => 'Coba lagi';

  @override
  String get proEmail => 'Email';

  @override
  String get proEmailHint =>
      'Kode Pro dikirim ke sini. Dipakai kalau kamu ganti HP.';

  @override
  String get proEmailBad => 'Periksa lagi alamat emailnya.';

  @override
  String get proPayWith => 'Bayar pakai';

  @override
  String get proGroupQris => 'QRIS';

  @override
  String get proQrisHint => 'Dari aplikasi bank atau e-wallet mana pun';

  @override
  String get proGroupWallet => 'E-wallet';

  @override
  String get proGroupVa => 'Transfer virtual account';

  @override
  String get proGroupRetail => 'Bayar di gerai';

  @override
  String proPay(String price) {
    return 'Bayar $price';
  }

  @override
  String get proPickMethod => 'Pilih cara bayar dulu.';

  @override
  String get proWaitingTitle => 'Menunggu pembayaran';

  @override
  String proWaitingBody(String method, String time) {
    return 'Selesaikan pembayaran lewat $method sebelum $time. Pro aktif sendiri begitu uangnya masuk.';
  }

  @override
  String get proOpenPay => 'Buka halaman bayar';

  @override
  String get proCheck => 'Saya sudah bayar';

  @override
  String get proNotYet =>
      'Pembayarannya belum masuk. Tunggu sebentar, lalu cek lagi.';

  @override
  String get proChange => 'Ganti cara bayar';

  @override
  String get proExpired =>
      'Pembayaran tadi sudah ditutup. Kamu bisa mulai lagi.';

  @override
  String get proThanks => 'Pro sudah aktif. Terima kasih!';

  @override
  String get proCode => 'Kode Pro kamu';

  @override
  String proCodeHint(String email) {
    return 'Simpan kode ini. Di HP lain, pilih Pulihkan lalu masukkan $email dan kodenya.';
  }

  @override
  String get proCopied => 'Kode disalin.';

  @override
  String get proRestoreTitle => 'Pulihkan Pro';

  @override
  String get proRestoreBody =>
      'Masukkan email yang dipakai saat membeli dan kode Pro kamu.';

  @override
  String get proCodeField => 'Kode Pro, contoh CTP-XXXX-XXXX-XXXX';

  @override
  String get proRestoreDo => 'Pulihkan';

  @override
  String get proSendCode => 'Lupa kode? Kirim ke email';

  @override
  String get proCodeSent =>
      'Kalau email itu pernah membeli Pro, kodenya sudah dikirim.';

  @override
  String get proErrNetwork =>
      'Belum terhubung ke fkstudio. Periksa internetmu.';

  @override
  String get proErrNotFound =>
      'Email atau kodenya tidak cocok. Periksa lagi keduanya.';

  @override
  String get proErrDevices =>
      'Pro ini sudah aktif di HP lain sampai batasnya. Hubungi fkstudio untuk memindahkannya.';

  @override
  String get proErrAlready =>
      'Email ini sudah punya Pro. Pulihkan saja, tidak perlu bayar lagi.';

  @override
  String get proErrPay =>
      'Pembayaran belum bisa dibuat. Coba lagi atau pilih cara lain.';

  @override
  String get proErrMany => 'Terlalu sering mencoba. Tunggu satu menit.';

  @override
  String get proErrServer =>
      'Server fkstudio sedang bermasalah. Coba lagi nanti.';

  @override
  String get toolWord => 'PDF ke Word';

  @override
  String get toolWordTag =>
      'Jadikan PDF bisa diedit lagi, lengkap dengan tabel dan gambarnya.';

  @override
  String get toolWordDo => 'Ubah ke Word';

  @override
  String get toolWordBusy => 'Menyusun dokumen Word';

  @override
  String get filesWord => 'Word';

  @override
  String get wordScanned =>
      'PDF ini hasil scan, jadi tulisannya dibaca dari gambar. Periksa lagi ejaan, angka, dan susunannya.';

  @override
  String get adLabel => 'Iklan';

  @override
  String get adTitle => 'Usahamu belum punya website?';

  @override
  String get adBody =>
      'Kami merancang dan membangun website yang rapi dibuka di HP maupun laptop. Harga tertera di tiap paket, dan bisa bayar DP dulu.';

  @override
  String get adOpen => 'Lihat paket website';

  @override
  String get adContinue => 'Lanjutkan';

  @override
  String adWait(int seconds) {
    return 'Lanjut dalam $seconds';
  }

  @override
  String get adPro => 'Hilangkan iklan dengan Pro';

  @override
  String get gateTitle => 'Ini fitur Pro';

  @override
  String get gateBody =>
      'Dengan Pro langsung jalan, selamanya. Atau tonton iklan dulu untuk memakainya sekali.';

  @override
  String get gatePro => 'Pakai Pro';

  @override
  String gateProHint(String price) {
    return 'Sekali bayar $price, tanpa iklan selamanya';
  }

  @override
  String get gateProHintPlain => 'Sekali bayar, tanpa iklan selamanya';

  @override
  String get gateAd => 'Tonton iklan';

  @override
  String gateAdHint(int seconds) {
    return '$seconds detik, untuk sekali pakai';
  }

  @override
  String get ad2Title => 'Pesannya mudah, dari HP juga bisa';

  @override
  String get ad2Step1 => 'Pilih paket yang cocok';

  @override
  String get ad2Step2 => 'Isi nama website dan jenis usaha';

  @override
  String get ad2Step3 => 'Bayar DP dulu atau langsung lunas';

  @override
  String get ad2Step4 => 'Pantau pengerjaannya dari akunmu';

  @override
  String get ad3Title => 'Butuh yang lebih khusus?';

  @override
  String get ad3Body =>
      'Sistem untuk usaha, aplikasi HP, atau website dengan fitur khusus. Ceritakan kebutuhanmu, kami bantu rancang.';

  @override
  String batchDo(String action, int count) {
    return '$action, $count file';
  }

  @override
  String batchFailed(int count, String names) {
    return '$count file tidak bisa diproses: $names';
  }

  @override
  String get ltBand => 'Pita warna';

  @override
  String get ltBandHint => 'Nama dan foto menonjol di bagian atas.';

  @override
  String get ltTimeline => 'Garis waktu';

  @override
  String get ltTimelineHint =>
      'Tahun di kiri, jadi perjalanan kariermu mudah diikuti.';

  @override
  String get ltClassic => 'Klasik formal';

  @override
  String get ltClassicHint =>
      'Hitam putih dan huruf resmi, cocok untuk instansi dan perbankan.';

  @override
  String get ltLetterPlain => 'Resmi biasa';

  @override
  String get ltLetterPlainHint =>
      'Bentuk yang paling umum diterima perusahaan.';

  @override
  String get ltModern => 'Modern';

  @override
  String get ltModernHint =>
      'Nama dan kontakmu jadi kop surat, dengan garis warna pilihanmu.';

  @override
  String get proLooks => 'Tampilan CV dan surat khusus';

  @override
  String get proLooksHint =>
      'Pita warna, Garis waktu, Klasik formal, dan surat Modern.';

  @override
  String get fbTitle => 'Rating & masukan';

  @override
  String get fbSettingHint => 'Ceritakan yang kurang atau yang kamu suka';

  @override
  String get fbAsk => 'Seberapa puas kamu dengan C-⁠Tools?';

  @override
  String get fbStarsHint => 'Ketuk bintangnya';

  @override
  String fbStar(int count) {
    return '$count dari 5 bintang';
  }

  @override
  String get fbRate1 => 'Mengecewakan';

  @override
  String get fbRate2 => 'Kurang';

  @override
  String get fbRate3 => 'Lumayan';

  @override
  String get fbRate4 => 'Bagus';

  @override
  String get fbRate5 => 'Suka sekali!';

  @override
  String get fbKind => 'Tentang apa?';

  @override
  String get fbProblem => 'Ada masalah';

  @override
  String get fbIdea => 'Ide fitur';

  @override
  String get fbPraise => 'Pujian';

  @override
  String get fbOther => 'Lainnya';

  @override
  String get fbMessage => 'Masukan kamu';

  @override
  String get fbMessageHint => 'Tulis apa saja. Kami baca semuanya.';

  @override
  String get fbMessageProblem =>
      'Apa yang terjadi, di tool apa, dan apa yang kamu harapkan?';

  @override
  String get fbEmail => 'Email (opsional)';

  @override
  String get fbEmailHint => 'Isi kalau kamu ingin dibalas.';

  @override
  String get fbDetails => 'Sertakan info HP';

  @override
  String get fbDetailsHint =>
      'Tipe HP, versi Android dan aplikasi. Membantu kami mencari masalahnya. Tidak ada file yang dikirim.';

  @override
  String get fbSend => 'Kirim';

  @override
  String get fbEmpty => 'Pilih bintang atau tulis masukannya dulu.';

  @override
  String get fbThanks => 'Terima kasih! Masukanmu sudah kami terima.';

  @override
  String get fbTooMany =>
      'Masukan dari HP ini sudah banyak hari ini. Coba lagi besok.';

  @override
  String get fbCardTitle => 'Suka C-⁠Tools?';

  @override
  String get fbThanksShort => 'Terima kasih atas ratingnya!';

  @override
  String get fbWriteMore => 'Tulis masukan';

  @override
  String get toolShorten => 'Link pendek';

  @override
  String get toolShortenTag =>
      'Pendekkan link panjang dan lihat berapa kali diklik.';

  @override
  String get lnUrl => 'Link panjang';

  @override
  String get lnPaste => 'Tempel';

  @override
  String get lnOwn => 'Pakai nama sendiri';

  @override
  String get lnOwnHint =>
      'Misalnya fkstudio.id/s/lamaran-rani, mudah diingat dan diketik.';

  @override
  String get lnAlias => 'Nama link';

  @override
  String get lnMake => 'Pendekkan link';

  @override
  String get lnNote =>
      'Butuh internet. Link disimpan di fkstudio.id supaya bisa dibuka siapa saja.';

  @override
  String get lnReady => 'Link pendekmu sudah jadi';

  @override
  String get lnCopied => 'Link disalin.';

  @override
  String get lnQr => 'Jadikan QR';

  @override
  String get lnMine => 'Link kamu';

  @override
  String lnClicks(int count) {
    return '$count klik';
  }

  @override
  String get lnRemoveTitle => 'Matikan link ini?';

  @override
  String get lnRemoveBody =>
      'Siapa pun yang membukanya akan melihat bahwa link sudah tidak aktif.';

  @override
  String get lnEmpty => 'Tempel atau ketik link-nya dulu.';

  @override
  String get lnBadUrl =>
      'Alamatnya belum benar. Contoh: https://contoh.com/halaman';

  @override
  String get lnBadAlias =>
      'Nama link 3 sampai 40 huruf, angka, atau tanda hubung.';

  @override
  String get lnTaken => 'Nama itu sudah dipakai. Coba nama lain.';

  @override
  String get lnBlocked => 'Alamat ini tidak bisa dipendekkan.';

  @override
  String get lnTooMany =>
      'Link dari HP ini sudah banyak hari ini. Coba lagi besok.';

  @override
  String get lnFreeLeft =>
      'Tanpa Pro: 1 link pendek per hari. Jatah hari ini masih ada.';

  @override
  String get lnFreeUsed =>
      'Jatah link pendek gratis hari ini sudah terpakai. Pakai Pro untuk membuat lebih banyak, atau coba lagi besok.';

  @override
  String get lnUnlock => 'Buat lebih banyak dengan Pro';

  @override
  String get proLinks => 'Link pendek';

  @override
  String get proLinksHint => 'Sampai 100 link sehari. Tanpa Pro hanya 1.';

  @override
  String get toolEdit => 'Isi & edit PDF';

  @override
  String get toolEditTag =>
      'Tulis, centang, beri tanggal, atau isi formulir PDF langsung di HP.';

  @override
  String get toolEditBusy => 'Menulis di PDF';

  @override
  String get toolEditDo => 'Simpan PDF';

  @override
  String get edText => 'Teks';

  @override
  String get edTextHint => 'Ketik di sini';

  @override
  String get edPut => 'Taruh';

  @override
  String get edDate => 'Tanggal';

  @override
  String get edCheck => 'Centang';

  @override
  String get edCross => 'Silang';

  @override
  String get edCover => 'Tutup';

  @override
  String get edHighlight => 'Stabilo';

  @override
  String get edEdit => 'Ubah teks';

  @override
  String get edBold => 'Tebal';

  @override
  String get edSans => 'Biasa';

  @override
  String get edSerif => 'Formal';

  @override
  String get edNote =>
      'Ketuk alat di bawah, lalu geser ke tempatnya. Tarik titik biru untuk mengubah ukuran. Tutup = kotak putih untuk menutupi tulisan lama.';

  @override
  String get edNone => 'Tambahkan tulisan, tanda, atau isi formulirnya dulu.';

  @override
  String edFormFound(int count) {
    return 'PDF ini punya $count kolom isian.';
  }

  @override
  String get edFormFill => 'Isi formulir';

  @override
  String edFormFilled(int count) {
    return '$count kolom terisi';
  }

  @override
  String get edFormTitle => 'Isi formulir';

  @override
  String edFormPage(int page) {
    return 'Halaman $page';
  }

  @override
  String get edFormDone => 'Selesai';

  @override
  String get edFlatten => 'Kunci isian';

  @override
  String get edFlattenHint =>
      'Isian jadi bagian halaman, sama di semua aplikasi PDF dan tidak terubah tanpa sengaja.';

  @override
  String get edUnfilled =>
      'Ada kolom formulir yang menolak isiannya. Periksa lagi hasilnya.';

  @override
  String get toolPapers => 'Surat & sampul';

  @override
  String get toolPapersTag => 'Izin, pernyataan, kuasa, resign, sampul makalah';

  @override
  String get toolPapersBusy => 'Menyusun dokumen';

  @override
  String get srLeave => 'Surat izin';

  @override
  String get srStatement => 'Pernyataan';

  @override
  String get srProxy => 'Surat kuasa';

  @override
  String get srResign => 'Pengunduran diri';

  @override
  String get srCover => 'Sampul';

  @override
  String get srLeaveHint => 'Izin tidak masuk sekolah, kuliah, atau kerja.';

  @override
  String get srStatementHint =>
      'Pernyataan bermeterai untuk melamar kerja, beasiswa, dan lainnya.';

  @override
  String get srProxyHint => 'Minta orang lain mengurus sesuatu atas namamu.';

  @override
  String get srResignHint => 'Mengundurkan diri dari pekerjaan dengan sopan.';

  @override
  String get srCoverHint =>
      'Halaman depan makalah, laporan, proposal, atau skripsi.';

  @override
  String get srIndonesian => 'Isi dokumen ditulis dalam bahasa Indonesia.';

  @override
  String get srNik => 'NIK (nomor KTP)';

  @override
  String get srLvWho => 'Yang izin';

  @override
  String get srLvSelf => 'Saya sendiri';

  @override
  String get srLvChild => 'Anak saya';

  @override
  String get srLvChildName => 'Nama anak';

  @override
  String get srLvClass => 'Kelas / jabatan';

  @override
  String get srLvTo => 'Ditujukan kepada';

  @override
  String get srLvToHint => 'Wali kelas XI IPA 2, atau Bapak/Ibu HRD';

  @override
  String get srLvPlace => 'Nama sekolah / kampus / kantor';

  @override
  String get srLvReason => 'Alasan';

  @override
  String get srLvSick => 'Sakit';

  @override
  String get srLvFamily => 'Keperluan keluarga';

  @override
  String get srLvOther => 'Lainnya';

  @override
  String get srLvOtherHint => 'Tuliskan alasannya';

  @override
  String get srLvStart => 'Mulai tanggal';

  @override
  String get srLvDays => 'Lama izin';

  @override
  String get srStLines => 'Isi pernyataan';

  @override
  String get srStLinesHint => 'Satu pernyataan per baris';

  @override
  String get srStQuick => 'Tambah cepat';

  @override
  String get srStamp => 'Kotak meterai';

  @override
  String get srStampHint =>
      'Tempel meterai 10.000 di kotak itu, lalu tanda tangan di atasnya.';

  @override
  String get srPxWho => 'Penerima kuasa';

  @override
  String get srPxFor => 'Keperluan';

  @override
  String get srPxForHint =>
      'Mengambil ijazah atas nama saya di SMA Negeri 1 Tasikmalaya';

  @override
  String get srRsCompany => 'Nama perusahaan';

  @override
  String get srRsCity => 'Kota perusahaan';

  @override
  String get srRsPosition => 'Jabatan';

  @override
  String get srRsLast => 'Hari kerja terakhir';

  @override
  String get srRsReason => 'Alasan (boleh kosong)';

  @override
  String get srPickDate => 'Pilih tanggal';

  @override
  String get srCvKind => 'Jenis';

  @override
  String get srMakalah => 'Makalah';

  @override
  String get srLaporan => 'Laporan';

  @override
  String get srProposal => 'Proposal';

  @override
  String get srSkripsi => 'Skripsi';

  @override
  String get srTugas => 'Tugas';

  @override
  String get srCvContent => 'Isi sampul';

  @override
  String get srCvTitle => 'Judul';

  @override
  String get srCvCourse => 'Mata kuliah';

  @override
  String get srCvLecturer => 'Dosen pengampu / pembimbing';

  @override
  String get srCvNote => 'Keterangan di bawah judul (boleh kosong)';

  @override
  String get srCvBy => 'Disusun oleh';

  @override
  String get srCvByHint =>
      'Satu orang per baris, misalnya Rani Putri (2205010023)';

  @override
  String get srCvCampus => 'Kampus';

  @override
  String get srCvLogo => 'Logo';

  @override
  String get srCvLogoAdd => 'Pilih logo';

  @override
  String get srCvLogoRemove => 'Hapus logo';

  @override
  String get srCvProdi => 'Program studi';

  @override
  String get srCvFaculty => 'Fakultas';

  @override
  String get srCvSchool => 'Nama kampus / sekolah';

  @override
  String get srCvCity => 'Kota';

  @override
  String get srCvYear => 'Tahun';

  @override
  String srDays(int count) {
    return '$count hari';
  }

  @override
  String get toolExcel => 'PDF ke Excel';

  @override
  String get toolExcelTag =>
      'Ambil tabel dari PDF jadi file Excel yang angkanya bisa dihitung.';

  @override
  String get toolExcelDo => 'Ubah ke Excel';

  @override
  String get toolExcelBusy => 'Menyusun tabel Excel';

  @override
  String get xlSheets => 'Susunan sheet';

  @override
  String get xlOne => 'Semua dalam 1 sheet';

  @override
  String get xlPages => '1 sheet per halaman';

  @override
  String get xlPage => 'Halaman';

  @override
  String get xlSheet => 'Tabel';

  @override
  String get filesExcel => 'Excel';

  @override
  String get upWhatsNew => 'Lihat yang baru';

  @override
  String get newOk => 'Oke, mengerti';

  @override
  String upNew(String names) {
    return 'Baru: $names';
  }

  @override
  String upNotesTitle(String version) {
    return 'Isi versi $version';
  }

  @override
  String newTitle(String version) {
    return 'Yang baru di versi $version';
  }
}
