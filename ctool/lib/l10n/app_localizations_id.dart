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
  String get searchHint => 'Cari tool, misal gabung pdf';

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
  String get setFolderDefault => 'Download/C-Tool';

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
  String get setWipeTitle => 'Hapus semua data C-Tool?';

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
      'KTP, ijazah, dan slip gaji diproses di HP ini. C-Tool hanya membuka file yang kamu pilih, tanpa meminta akses ke seluruh penyimpanan.';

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
}
