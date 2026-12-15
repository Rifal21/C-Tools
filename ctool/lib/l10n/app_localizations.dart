import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navFiles.
  ///
  /// In id, this message translates to:
  /// **'File Saya'**
  String get navFiles;

  /// No description provided for @navSettings.
  ///
  /// In id, this message translates to:
  /// **'Setelan'**
  String get navSettings;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari tool, misal gabung pdf'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In id, this message translates to:
  /// **'Hapus pencarian'**
  String get searchClear;

  /// No description provided for @recent.
  ///
  /// In id, this message translates to:
  /// **'Terakhir dipakai'**
  String get recent;

  /// No description provided for @favorites.
  ///
  /// In id, this message translates to:
  /// **'Favorit'**
  String get favorites;

  /// No description provided for @favAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah ke favorit'**
  String get favAdd;

  /// No description provided for @favRemove.
  ///
  /// In id, this message translates to:
  /// **'Hapus dari favorit'**
  String get favRemove;

  /// No description provided for @catDocument.
  ///
  /// In id, this message translates to:
  /// **'Dokumen & PDF'**
  String get catDocument;

  /// No description provided for @catImage.
  ///
  /// In id, this message translates to:
  /// **'Foto & Gambar'**
  String get catImage;

  /// No description provided for @searchEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada tool untuk \"{query}\"'**
  String searchEmpty(String query);

  /// No description provided for @searchEmptyHint.
  ///
  /// In id, this message translates to:
  /// **'Coba kata lain, misal kompres, jpg, atau halaman.'**
  String get searchEmptyHint;

  /// No description provided for @back.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get back;

  /// No description provided for @close.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In id, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @delete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get delete;

  /// No description provided for @toolMerge.
  ///
  /// In id, this message translates to:
  /// **'Gabung PDF'**
  String get toolMerge;

  /// No description provided for @toolMergeTag.
  ///
  /// In id, this message translates to:
  /// **'Satukan beberapa PDF dan foto jadi satu file, urut sesuai maumu.'**
  String get toolMergeTag;

  /// No description provided for @toolMergeDo.
  ///
  /// In id, this message translates to:
  /// **'Gabung {count} file'**
  String toolMergeDo(int count);

  /// No description provided for @toolMergeBusy.
  ///
  /// In id, this message translates to:
  /// **'Menggabungkan halaman'**
  String get toolMergeBusy;

  /// No description provided for @toolSplit.
  ///
  /// In id, this message translates to:
  /// **'Pisah PDF'**
  String get toolSplit;

  /// No description provided for @toolSplitTag.
  ///
  /// In id, this message translates to:
  /// **'Ambil halaman yang perlu saja, atau pecah jadi beberapa file.'**
  String get toolSplitTag;

  /// No description provided for @toolSplitDo.
  ///
  /// In id, this message translates to:
  /// **'Pisahkan PDF'**
  String get toolSplitDo;

  /// No description provided for @toolSplitBusy.
  ///
  /// In id, this message translates to:
  /// **'Memisahkan halaman'**
  String get toolSplitBusy;

  /// No description provided for @toolImg2Pdf.
  ///
  /// In id, this message translates to:
  /// **'Gambar ke PDF'**
  String get toolImg2Pdf;

  /// No description provided for @toolImg2PdfTag.
  ///
  /// In id, this message translates to:
  /// **'Foto berkas jadi PDF rapi ukuran A4, F4, atau Letter.'**
  String get toolImg2PdfTag;

  /// No description provided for @toolImg2PdfDo.
  ///
  /// In id, this message translates to:
  /// **'Buat PDF {count} halaman'**
  String toolImg2PdfDo(int count);

  /// No description provided for @toolImg2PdfBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun foto jadi halaman'**
  String get toolImg2PdfBusy;

  /// No description provided for @toolCompressPdf.
  ///
  /// In id, this message translates to:
  /// **'Kompres PDF'**
  String get toolCompressPdf;

  /// No description provided for @toolCompressPdfTag.
  ///
  /// In id, this message translates to:
  /// **'Kecilkan sampai muat batas upload, misal 200 KB.'**
  String get toolCompressPdfTag;

  /// No description provided for @toolCompressPdfDo.
  ///
  /// In id, this message translates to:
  /// **'Kompres PDF'**
  String get toolCompressPdfDo;

  /// No description provided for @toolCompressPdfBusy.
  ///
  /// In id, this message translates to:
  /// **'Mengecilkan gambar di dalam PDF'**
  String get toolCompressPdfBusy;

  /// No description provided for @toolPdf2Img.
  ///
  /// In id, this message translates to:
  /// **'PDF ke gambar'**
  String get toolPdf2Img;

  /// No description provided for @toolPdf2ImgTag.
  ///
  /// In id, this message translates to:
  /// **'Simpan tiap halaman sebagai JPG atau PNG.'**
  String get toolPdf2ImgTag;

  /// No description provided for @toolPdf2ImgDo.
  ///
  /// In id, this message translates to:
  /// **'Ubah jadi gambar'**
  String get toolPdf2ImgDo;

  /// No description provided for @toolPdf2ImgBusy.
  ///
  /// In id, this message translates to:
  /// **'Menggambar halaman'**
  String get toolPdf2ImgBusy;

  /// No description provided for @toolOrganize.
  ///
  /// In id, this message translates to:
  /// **'Atur halaman'**
  String get toolOrganize;

  /// No description provided for @toolOrganizeTag.
  ///
  /// In id, this message translates to:
  /// **'Putar, pindahkan, gandakan, atau buang halaman.'**
  String get toolOrganizeTag;

  /// No description provided for @toolOrganizeDo.
  ///
  /// In id, this message translates to:
  /// **'Simpan susunan'**
  String get toolOrganizeDo;

  /// No description provided for @toolOrganizeBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun ulang halaman'**
  String get toolOrganizeBusy;

  /// No description provided for @toolScan.
  ///
  /// In id, this message translates to:
  /// **'Scan dokumen'**
  String get toolScan;

  /// No description provided for @toolScanTag.
  ///
  /// In id, this message translates to:
  /// **'Foto kertas, tepinya dirapikan otomatis, langsung jadi PDF.'**
  String get toolScanTag;

  /// No description provided for @toolScanDo.
  ///
  /// In id, this message translates to:
  /// **'Buat PDF {count} halaman'**
  String toolScanDo(int count);

  /// No description provided for @toolScanBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun hasil scan'**
  String get toolScanBusy;

  /// No description provided for @toolRemoveBg.
  ///
  /// In id, this message translates to:
  /// **'Hapus background'**
  String get toolRemoveBg;

  /// No description provided for @toolRemoveBgTag.
  ///
  /// In id, this message translates to:
  /// **'Potong objek dari latarnya, lalu ganti dengan warna atau foto lain.'**
  String get toolRemoveBgTag;

  /// No description provided for @toolRemoveBgDo.
  ///
  /// In id, this message translates to:
  /// **'Buat gambar'**
  String get toolRemoveBgDo;

  /// No description provided for @toolRemoveBgBusy.
  ///
  /// In id, this message translates to:
  /// **'Memasang latar pada foto asli'**
  String get toolRemoveBgBusy;

  /// No description provided for @toolCompressImg.
  ///
  /// In id, this message translates to:
  /// **'Kompres gambar'**
  String get toolCompressImg;

  /// No description provided for @toolCompressImgTag.
  ///
  /// In id, this message translates to:
  /// **'Kecilkan foto ke ukuran KB yang diminta.'**
  String get toolCompressImgTag;

  /// No description provided for @toolCompressImgDo.
  ///
  /// In id, this message translates to:
  /// **'Kompres gambar'**
  String get toolCompressImgDo;

  /// No description provided for @toolCompressImgBusy.
  ///
  /// In id, this message translates to:
  /// **'Mencari kualitas terbaik'**
  String get toolCompressImgBusy;

  /// No description provided for @toolResize.
  ///
  /// In id, this message translates to:
  /// **'Resize & potong'**
  String get toolResize;

  /// No description provided for @toolResizeTag.
  ///
  /// In id, this message translates to:
  /// **'Atur piksel, potong rasio, atau pakai ukuran siap pakai.'**
  String get toolResizeTag;

  /// No description provided for @toolResizeDo.
  ///
  /// In id, this message translates to:
  /// **'Ubah ukuran'**
  String get toolResizeDo;

  /// No description provided for @toolResizeBusy.
  ///
  /// In id, this message translates to:
  /// **'Memotong dan mengubah ukuran'**
  String get toolResizeBusy;

  /// No description provided for @toolConvert.
  ///
  /// In id, this message translates to:
  /// **'Konversi format'**
  String get toolConvert;

  /// No description provided for @toolConvertTag.
  ///
  /// In id, this message translates to:
  /// **'Ubah ke JPG, PNG, WebP, HEIC, BMP, atau GIF.'**
  String get toolConvertTag;

  /// No description provided for @toolConvertDo.
  ///
  /// In id, this message translates to:
  /// **'Ubah ke {format}'**
  String toolConvertDo(String format);

  /// No description provided for @toolConvertBusy.
  ///
  /// In id, this message translates to:
  /// **'Menulis format baru'**
  String get toolConvertBusy;

  /// No description provided for @onDevice.
  ///
  /// In id, this message translates to:
  /// **'Diproses di HP ini. File tidak diunggah.'**
  String get onDevice;

  /// No description provided for @pickPdf.
  ///
  /// In id, this message translates to:
  /// **'Pilih PDF'**
  String get pickPdf;

  /// No description provided for @pickPdfs.
  ///
  /// In id, this message translates to:
  /// **'Pilih file PDF'**
  String get pickPdfs;

  /// No description provided for @pickPhotos.
  ///
  /// In id, this message translates to:
  /// **'Pilih foto'**
  String get pickPhotos;

  /// No description provided for @pickPhoto.
  ///
  /// In id, this message translates to:
  /// **'Pilih foto'**
  String get pickPhoto;

  /// No description provided for @pickFromFiles.
  ///
  /// In id, this message translates to:
  /// **'Ambil dari File'**
  String get pickFromFiles;

  /// No description provided for @takePhoto.
  ///
  /// In id, this message translates to:
  /// **'Ambil dengan kamera'**
  String get takePhoto;

  /// No description provided for @startScan.
  ///
  /// In id, this message translates to:
  /// **'Mulai scan'**
  String get startScan;

  /// No description provided for @opening.
  ///
  /// In id, this message translates to:
  /// **'Membuka file'**
  String get opening;

  /// No description provided for @addMore.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get addMore;

  /// No description provided for @filesCount.
  ///
  /// In id, this message translates to:
  /// **'{count} file'**
  String filesCount(int count);

  /// No description provided for @pagesCount.
  ///
  /// In id, this message translates to:
  /// **'{count} halaman'**
  String pagesCount(int count);

  /// No description provided for @dragHint.
  ///
  /// In id, this message translates to:
  /// **'Tahan dan geser untuk mengurutkan'**
  String get dragHint;

  /// No description provided for @removeFile.
  ///
  /// In id, this message translates to:
  /// **'Keluarkan {name}'**
  String removeFile(String name);

  /// No description provided for @rotateFile.
  ///
  /// In id, this message translates to:
  /// **'Putar {name}'**
  String rotateFile(String name);

  /// No description provided for @minFiles.
  ///
  /// In id, this message translates to:
  /// **'Tambah minimal {count} file'**
  String minFiles(int count);

  /// No description provided for @maxFiles.
  ///
  /// In id, this message translates to:
  /// **'Maksimal {count} file per proses. Sisanya tidak ditambahkan.'**
  String maxFiles(int count);

  /// No description provided for @maxBytes.
  ///
  /// In id, this message translates to:
  /// **'Total file melebihi {size}. Kurangi beberapa file.'**
  String maxBytes(String size);

  /// No description provided for @passwordTitle.
  ///
  /// In id, this message translates to:
  /// **'PDF ini dikunci'**
  String get passwordTitle;

  /// No description provided for @passwordBody.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kata sandi untuk {name}. Sandi tidak disimpan.'**
  String passwordBody(String name);

  /// No description provided for @passwordLabel.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get passwordLabel;

  /// No description provided for @passwordWrong.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi salah. Coba lagi.'**
  String get passwordWrong;

  /// No description provided for @passwordOpen.
  ///
  /// In id, this message translates to:
  /// **'Buka kunci'**
  String get passwordOpen;

  /// No description provided for @passwordSkip.
  ///
  /// In id, this message translates to:
  /// **'Lewati file ini'**
  String get passwordSkip;

  /// No description provided for @optName.
  ///
  /// In id, this message translates to:
  /// **'Nama file hasil'**
  String get optName;

  /// No description provided for @optMore.
  ///
  /// In id, this message translates to:
  /// **'Atur lainnya'**
  String get optMore;

  /// No description provided for @optPageSize.
  ///
  /// In id, this message translates to:
  /// **'Ukuran halaman'**
  String get optPageSize;

  /// No description provided for @optFit.
  ///
  /// In id, this message translates to:
  /// **'Sesuai gambar'**
  String get optFit;

  /// No description provided for @optOrientation.
  ///
  /// In id, this message translates to:
  /// **'Orientasi'**
  String get optOrientation;

  /// No description provided for @optAuto.
  ///
  /// In id, this message translates to:
  /// **'Otomatis'**
  String get optAuto;

  /// No description provided for @optPortrait.
  ///
  /// In id, this message translates to:
  /// **'Potret'**
  String get optPortrait;

  /// No description provided for @optLandscape.
  ///
  /// In id, this message translates to:
  /// **'Lanskap'**
  String get optLandscape;

  /// No description provided for @optMargin.
  ///
  /// In id, this message translates to:
  /// **'Margin'**
  String get optMargin;

  /// No description provided for @optNone.
  ///
  /// In id, this message translates to:
  /// **'Tanpa'**
  String get optNone;

  /// No description provided for @optSmall.
  ///
  /// In id, this message translates to:
  /// **'Kecil'**
  String get optSmall;

  /// No description provided for @optLarge.
  ///
  /// In id, this message translates to:
  /// **'Besar'**
  String get optLarge;

  /// No description provided for @optQuality.
  ///
  /// In id, this message translates to:
  /// **'Kualitas'**
  String get optQuality;

  /// No description provided for @optHigh.
  ///
  /// In id, this message translates to:
  /// **'Tinggi'**
  String get optHigh;

  /// No description provided for @optMedium.
  ///
  /// In id, this message translates to:
  /// **'Sedang'**
  String get optMedium;

  /// No description provided for @optLow.
  ///
  /// In id, this message translates to:
  /// **'Rendah'**
  String get optLow;

  /// No description provided for @optFormat.
  ///
  /// In id, this message translates to:
  /// **'Format'**
  String get optFormat;

  /// No description provided for @optDpi.
  ///
  /// In id, this message translates to:
  /// **'Ketajaman'**
  String get optDpi;

  /// No description provided for @optDpiScreen.
  ///
  /// In id, this message translates to:
  /// **'Layar, 96 DPI'**
  String get optDpiScreen;

  /// No description provided for @optDpiNormal.
  ///
  /// In id, this message translates to:
  /// **'Umum, 150 DPI'**
  String get optDpiNormal;

  /// No description provided for @optDpiPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak, 300 DPI'**
  String get optDpiPrint;

  /// No description provided for @optPages.
  ///
  /// In id, this message translates to:
  /// **'Halaman'**
  String get optPages;

  /// No description provided for @optAllPages.
  ///
  /// In id, this message translates to:
  /// **'Semua halaman'**
  String get optAllPages;

  /// No description provided for @optSomePages.
  ///
  /// In id, this message translates to:
  /// **'Pilih halaman'**
  String get optSomePages;

  /// No description provided for @optBackground.
  ///
  /// In id, this message translates to:
  /// **'Warna pengganti area transparan'**
  String get optBackground;

  /// No description provided for @modeTarget.
  ///
  /// In id, this message translates to:
  /// **'Target ukuran'**
  String get modeTarget;

  /// No description provided for @modeTargetHint.
  ///
  /// In id, this message translates to:
  /// **'Cocok untuk portal yang membatasi ukuran'**
  String get modeTargetHint;

  /// No description provided for @modeLight.
  ///
  /// In id, this message translates to:
  /// **'Ringan'**
  String get modeLight;

  /// No description provided for @modeLightHint.
  ///
  /// In id, this message translates to:
  /// **'Gambar tetap tajam'**
  String get modeLightHint;

  /// No description provided for @modeMedium.
  ///
  /// In id, this message translates to:
  /// **'Sedang'**
  String get modeMedium;

  /// No description provided for @modeMediumHint.
  ///
  /// In id, this message translates to:
  /// **'Pas untuk dikirim dan dibaca di layar'**
  String get modeMediumHint;

  /// No description provided for @modeStrong.
  ///
  /// In id, this message translates to:
  /// **'Tinggi'**
  String get modeStrong;

  /// No description provided for @modeStrongHint.
  ///
  /// In id, this message translates to:
  /// **'Paling kecil, gambar terlihat turun'**
  String get modeStrongHint;

  /// No description provided for @modeQuality.
  ///
  /// In id, this message translates to:
  /// **'Atur kualitas'**
  String get modeQuality;

  /// No description provided for @targetMax.
  ///
  /// In id, this message translates to:
  /// **'Maksimal'**
  String get targetMax;

  /// No description provided for @targetInvalid.
  ///
  /// In id, this message translates to:
  /// **'Isi angka lebih dari 0.'**
  String get targetInvalid;

  /// No description provided for @rasterize.
  ///
  /// In id, this message translates to:
  /// **'Ubah halaman jadi gambar'**
  String get rasterize;

  /// No description provided for @rasterizeHint.
  ///
  /// In id, this message translates to:
  /// **'Bisa jauh lebih kecil, tetapi teks tidak bisa dipilih atau dicari lagi.'**
  String get rasterizeHint;

  /// No description provided for @splitEach.
  ///
  /// In id, this message translates to:
  /// **'Per halaman'**
  String get splitEach;

  /// No description provided for @splitEachHint.
  ///
  /// In id, this message translates to:
  /// **'{count} halaman jadi {count} file'**
  String splitEachHint(int count);

  /// No description provided for @splitRanges.
  ///
  /// In id, this message translates to:
  /// **'Per rentang'**
  String get splitRanges;

  /// No description provided for @splitPick.
  ///
  /// In id, this message translates to:
  /// **'Pilih halaman'**
  String get splitPick;

  /// No description provided for @splitPickHint.
  ///
  /// In id, this message translates to:
  /// **'Halaman terpilih jadi satu PDF'**
  String get splitPickHint;

  /// No description provided for @rangesLabel.
  ///
  /// In id, this message translates to:
  /// **'Rentang halaman'**
  String get rangesLabel;

  /// No description provided for @rangesHelp.
  ///
  /// In id, this message translates to:
  /// **'Contoh 1-3, 5, 8-10. Tiap bagian jadi satu file.'**
  String get rangesHelp;

  /// No description provided for @rangesInvalid.
  ///
  /// In id, this message translates to:
  /// **'Tulis seperti 1-3, 5. Halaman yang ada: 1 sampai {count}.'**
  String rangesInvalid(int count);

  /// No description provided for @pagesSelected.
  ///
  /// In id, this message translates to:
  /// **'{count} halaman dipilih'**
  String pagesSelected(int count);

  /// No description provided for @pagesNone.
  ///
  /// In id, this message translates to:
  /// **'Pilih minimal satu halaman'**
  String get pagesNone;

  /// No description provided for @selectAll.
  ///
  /// In id, this message translates to:
  /// **'Pilih semua'**
  String get selectAll;

  /// No description provided for @selectNone.
  ///
  /// In id, this message translates to:
  /// **'Kosongkan'**
  String get selectNone;

  /// No description provided for @pageN.
  ///
  /// In id, this message translates to:
  /// **'Halaman {number}'**
  String pageN(int number);

  /// No description provided for @pageSelected.
  ///
  /// In id, this message translates to:
  /// **'dipilih'**
  String get pageSelected;

  /// No description provided for @orgHint.
  ///
  /// In id, this message translates to:
  /// **'Ketuk halaman untuk mengubahnya. Tahan dan geser untuk memindah.'**
  String get orgHint;

  /// No description provided for @orgRotate.
  ///
  /// In id, this message translates to:
  /// **'Putar'**
  String get orgRotate;

  /// No description provided for @orgDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Gandakan'**
  String get orgDuplicate;

  /// No description provided for @orgLeft.
  ///
  /// In id, this message translates to:
  /// **'Geser maju'**
  String get orgLeft;

  /// No description provided for @orgRight.
  ///
  /// In id, this message translates to:
  /// **'Geser mundur'**
  String get orgRight;

  /// No description provided for @orgUndo.
  ///
  /// In id, this message translates to:
  /// **'Urungkan'**
  String get orgUndo;

  /// No description provided for @resizePixels.
  ///
  /// In id, this message translates to:
  /// **'Piksel'**
  String get resizePixels;

  /// No description provided for @resizePercent.
  ///
  /// In id, this message translates to:
  /// **'Persen'**
  String get resizePercent;

  /// No description provided for @resizePreset.
  ///
  /// In id, this message translates to:
  /// **'Siap pakai'**
  String get resizePreset;

  /// No description provided for @resizeWidth.
  ///
  /// In id, this message translates to:
  /// **'Lebar'**
  String get resizeWidth;

  /// No description provided for @resizeHeight.
  ///
  /// In id, this message translates to:
  /// **'Tinggi'**
  String get resizeHeight;

  /// No description provided for @resizeLock.
  ///
  /// In id, this message translates to:
  /// **'Kunci rasio'**
  String get resizeLock;

  /// No description provided for @resizeInvalid.
  ///
  /// In id, this message translates to:
  /// **'Isi 1 sampai 12000 piksel.'**
  String get resizeInvalid;

  /// No description provided for @resizeOut.
  ///
  /// In id, this message translates to:
  /// **'Hasil {width} x {height} piksel'**
  String resizeOut(int height, int width);

  /// No description provided for @cropRatio.
  ///
  /// In id, this message translates to:
  /// **'Rasio potong'**
  String get cropRatio;

  /// No description provided for @cropFree.
  ///
  /// In id, this message translates to:
  /// **'Bebas'**
  String get cropFree;

  /// No description provided for @cropRotate.
  ///
  /// In id, this message translates to:
  /// **'Putar 90 derajat'**
  String get cropRotate;

  /// No description provided for @cropArea.
  ///
  /// In id, this message translates to:
  /// **'Area potong'**
  String get cropArea;

  /// No description provided for @presetSquare.
  ///
  /// In id, this message translates to:
  /// **'Persegi'**
  String get presetSquare;

  /// No description provided for @presetFeed.
  ///
  /// In id, this message translates to:
  /// **'Feed potret'**
  String get presetFeed;

  /// No description provided for @presetStory.
  ///
  /// In id, this message translates to:
  /// **'Story'**
  String get presetStory;

  /// No description provided for @presetMarket.
  ///
  /// In id, this message translates to:
  /// **'Marketplace'**
  String get presetMarket;

  /// No description provided for @presetWide.
  ///
  /// In id, this message translates to:
  /// **'Layar lebar'**
  String get presetWide;

  /// No description provided for @bgFinding.
  ///
  /// In id, this message translates to:
  /// **'Mencari objek utama'**
  String get bgFinding;

  /// No description provided for @bgWeak.
  ///
  /// In id, this message translates to:
  /// **'Objek di foto ini kurang jelas. Rapikan dengan kuas di bawah.'**
  String get bgWeak;

  /// No description provided for @bgReduced.
  ///
  /// In id, this message translates to:
  /// **'Foto di atas 12 MP diperkecil ke 12 MP.'**
  String get bgReduced;

  /// No description provided for @bgTabBackdrop.
  ///
  /// In id, this message translates to:
  /// **'Latar'**
  String get bgTabBackdrop;

  /// No description provided for @bgTabBrush.
  ///
  /// In id, this message translates to:
  /// **'Kuas'**
  String get bgTabBrush;

  /// No description provided for @bgTabEdge.
  ///
  /// In id, this message translates to:
  /// **'Tepi'**
  String get bgTabEdge;

  /// No description provided for @bgTransparent.
  ///
  /// In id, this message translates to:
  /// **'Transparan'**
  String get bgTransparent;

  /// No description provided for @bgBlur.
  ///
  /// In id, this message translates to:
  /// **'Blur latar asli'**
  String get bgBlur;

  /// No description provided for @bgPhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto dari galeri'**
  String get bgPhoto;

  /// No description provided for @bgColor.
  ///
  /// In id, this message translates to:
  /// **'Warna {name}'**
  String bgColor(String name);

  /// No description provided for @bgGradient.
  ///
  /// In id, this message translates to:
  /// **'Gradien {name}'**
  String bgGradient(String name);

  /// No description provided for @bgErase.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get bgErase;

  /// No description provided for @bgRestore.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan'**
  String get bgRestore;

  /// No description provided for @bgMove.
  ///
  /// In id, this message translates to:
  /// **'Geser & zoom'**
  String get bgMove;

  /// No description provided for @bgBrushSize.
  ///
  /// In id, this message translates to:
  /// **'Ukuran kuas'**
  String get bgBrushSize;

  /// No description provided for @bgBrushHint.
  ///
  /// In id, this message translates to:
  /// **'Dua jari untuk zoom'**
  String get bgBrushHint;

  /// No description provided for @bgUndo.
  ///
  /// In id, this message translates to:
  /// **'Urungkan'**
  String get bgUndo;

  /// No description provided for @bgRedo.
  ///
  /// In id, this message translates to:
  /// **'Ulangi'**
  String get bgRedo;

  /// No description provided for @bgSoftness.
  ///
  /// In id, this message translates to:
  /// **'Kehalusan tepi'**
  String get bgSoftness;

  /// No description provided for @bgModel.
  ///
  /// In id, this message translates to:
  /// **'Mode'**
  String get bgModel;

  /// No description provided for @bgFast.
  ///
  /// In id, this message translates to:
  /// **'Cepat'**
  String get bgFast;

  /// No description provided for @bgHd.
  ///
  /// In id, this message translates to:
  /// **'HD'**
  String get bgHd;

  /// No description provided for @bgHdTitle.
  ///
  /// In id, this message translates to:
  /// **'Unduh mode HD?'**
  String get bgHdTitle;

  /// No description provided for @bgHdBody.
  ///
  /// In id, this message translates to:
  /// **'Ukuran {size}, cukup sekali. Setelah itu tetap bekerja tanpa internet. Fotomu tidak ikut dikirim.'**
  String bgHdBody(String size);

  /// No description provided for @bgHdDownload.
  ///
  /// In id, this message translates to:
  /// **'Unduh {size}'**
  String bgHdDownload(String size);

  /// No description provided for @bgHdDownloading.
  ///
  /// In id, this message translates to:
  /// **'Mengunduh mode HD'**
  String get bgHdDownloading;

  /// No description provided for @bgDownloadPaused.
  ///
  /// In id, this message translates to:
  /// **'Unduhan berhenti. Ketuk HD lagi untuk melanjutkan.'**
  String get bgDownloadPaused;

  /// No description provided for @colorWhite.
  ///
  /// In id, this message translates to:
  /// **'putih'**
  String get colorWhite;

  /// No description provided for @colorBlack.
  ///
  /// In id, this message translates to:
  /// **'hitam'**
  String get colorBlack;

  /// No description provided for @colorRed.
  ///
  /// In id, this message translates to:
  /// **'merah'**
  String get colorRed;

  /// No description provided for @colorBlue.
  ///
  /// In id, this message translates to:
  /// **'biru'**
  String get colorBlue;

  /// No description provided for @colorYellow.
  ///
  /// In id, this message translates to:
  /// **'kuning'**
  String get colorYellow;

  /// No description provided for @colorGreen.
  ///
  /// In id, this message translates to:
  /// **'hijau'**
  String get colorGreen;

  /// No description provided for @colorPink.
  ///
  /// In id, this message translates to:
  /// **'merah muda'**
  String get colorPink;

  /// No description provided for @colorGrey.
  ///
  /// In id, this message translates to:
  /// **'abu-abu'**
  String get colorGrey;

  /// No description provided for @gradSunset.
  ///
  /// In id, this message translates to:
  /// **'senja'**
  String get gradSunset;

  /// No description provided for @gradSea.
  ///
  /// In id, this message translates to:
  /// **'laut'**
  String get gradSea;

  /// No description provided for @gradMint.
  ///
  /// In id, this message translates to:
  /// **'mint'**
  String get gradMint;

  /// No description provided for @cancelled.
  ///
  /// In id, this message translates to:
  /// **'Proses dibatalkan. Tidak ada file yang tersisa.'**
  String get cancelled;

  /// No description provided for @leaveTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan proses?'**
  String get leaveTitle;

  /// No description provided for @leaveBody.
  ///
  /// In id, this message translates to:
  /// **'File aslimu tetap aman, tetapi hasilnya tidak jadi dibuat.'**
  String get leaveBody;

  /// No description provided for @leaveStay.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan proses'**
  String get leaveStay;

  /// No description provided for @leaveStop.
  ///
  /// In id, this message translates to:
  /// **'Batalkan proses'**
  String get leaveStop;

  /// No description provided for @doneTitle.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get doneTitle;

  /// No description provided for @doneSaved.
  ///
  /// In id, this message translates to:
  /// **'Hemat {percent}%'**
  String doneSaved(int percent);

  /// No description provided for @doneFiles.
  ///
  /// In id, this message translates to:
  /// **'Jadi {count} file'**
  String doneFiles(int count);

  /// No description provided for @donePages.
  ///
  /// In id, this message translates to:
  /// **'{count} halaman, {size}'**
  String donePages(int count, String size);

  /// No description provided for @before.
  ///
  /// In id, this message translates to:
  /// **'Sebelum'**
  String get before;

  /// No description provided for @after.
  ///
  /// In id, this message translates to:
  /// **'Sesudah'**
  String get after;

  /// No description provided for @compareHint.
  ///
  /// In id, this message translates to:
  /// **'Geser untuk membandingkan'**
  String get compareHint;

  /// No description provided for @keptOriginal.
  ///
  /// In id, this message translates to:
  /// **'File ini sudah sekecil mungkin. Versi kompres malah lebih besar, jadi kami berikan file aslinya.'**
  String get keptOriginal;

  /// No description provided for @alreadySmall.
  ///
  /// In id, this message translates to:
  /// **'File ini sudah di bawah {size}, jadi tidak diubah.'**
  String alreadySmall(String size);

  /// No description provided for @targetMissed.
  ///
  /// In id, this message translates to:
  /// **'Target {size} belum tercapai. Ini ukuran terkecil yang bisa dibuat.'**
  String targetMissed(String size);

  /// No description provided for @tryRaster.
  ///
  /// In id, this message translates to:
  /// **'Coba ubah halaman jadi gambar'**
  String get tryRaster;

  /// No description provided for @rasterized.
  ///
  /// In id, this message translates to:
  /// **'Teks di hasil ini tidak bisa dipilih karena halaman diubah jadi gambar.'**
  String get rasterized;

  /// No description provided for @reduced.
  ///
  /// In id, this message translates to:
  /// **'Gambar diperkecil supaya muat di memori HP.'**
  String get reduced;

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In id, this message translates to:
  /// **'Menyimpan'**
  String get saving;

  /// No description provided for @saved.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan'**
  String get saved;

  /// No description provided for @savedTo.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan di {folder}'**
  String savedTo(String folder);

  /// No description provided for @share.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get share;

  /// No description provided for @openWith.
  ///
  /// In id, this message translates to:
  /// **'Buka dengan'**
  String get openWith;

  /// No description provided for @rename.
  ///
  /// In id, this message translates to:
  /// **'Ganti nama'**
  String get rename;

  /// No description provided for @renameInvalid.
  ///
  /// In id, this message translates to:
  /// **'Nama tidak boleh kosong.'**
  String get renameInvalid;

  /// No description provided for @preview.
  ///
  /// In id, this message translates to:
  /// **'Lihat'**
  String get preview;

  /// No description provided for @noApp.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada aplikasi yang bisa membuka file ini.'**
  String get noApp;

  /// No description provided for @continueWith.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan dengan'**
  String get continueWith;

  /// No description provided for @deleteResultTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus hasil ini?'**
  String get deleteResultTitle;

  /// No description provided for @deleteResultBody.
  ///
  /// In id, this message translates to:
  /// **'File yang sudah kamu simpan ke HP tidak ikut terhapus.'**
  String get deleteResultBody;

  /// No description provided for @again.
  ///
  /// In id, this message translates to:
  /// **'Proses file lain'**
  String get again;

  /// No description provided for @privateNote.
  ///
  /// In id, this message translates to:
  /// **'Mode Privat aktif. Hasil dihapus saat kamu keluar dari layar ini.'**
  String get privateNote;

  /// No description provided for @keptNote.
  ///
  /// In id, this message translates to:
  /// **'Hasil juga ada di File Saya.'**
  String get keptNote;

  /// No description provided for @errTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum berhasil'**
  String get errTitle;

  /// No description provided for @errUnsupported.
  ///
  /// In id, this message translates to:
  /// **'Format file ini belum didukung.'**
  String get errUnsupported;

  /// No description provided for @errCorrupt.
  ///
  /// In id, this message translates to:
  /// **'\"{name}\" tidak bisa dibaca. Coba file lain.'**
  String errCorrupt(String name);

  /// No description provided for @errPassword.
  ///
  /// In id, this message translates to:
  /// **'\"{name}\" dikunci kata sandi.'**
  String errPassword(String name);

  /// No description provided for @errStorage.
  ///
  /// In id, this message translates to:
  /// **'Ruang penyimpanan tidak cukup. Kosongkan sedikit ruang lalu coba lagi.'**
  String get errStorage;

  /// No description provided for @errOom.
  ///
  /// In id, this message translates to:
  /// **'File terlalu besar untuk HP ini. Coba kualitas lebih rendah.'**
  String get errOom;

  /// No description provided for @errNetwork.
  ///
  /// In id, this message translates to:
  /// **'Internet terputus. Sambungkan lagi lalu coba ulang.'**
  String get errNetwork;

  /// No description provided for @errOutput.
  ///
  /// In id, this message translates to:
  /// **'HP ini tidak bisa membuat format itu. Pilih format lain.'**
  String get errOutput;

  /// No description provided for @errScanner.
  ///
  /// In id, this message translates to:
  /// **'Pemindai butuh layanan Google Play versi terbaru. Kamu tetap bisa memotret dengan kamera.'**
  String get errScanner;

  /// No description provided for @errUnknown.
  ///
  /// In id, this message translates to:
  /// **'Ada yang gagal saat memproses. Coba lagi, atau pakai file lain.'**
  String get errUnknown;

  /// No description provided for @errBack.
  ///
  /// In id, this message translates to:
  /// **'Ubah pengaturan'**
  String get errBack;

  /// No description provided for @errRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get errRetry;

  /// No description provided for @sharedTitle.
  ///
  /// In id, this message translates to:
  /// **'Mau diapakan file ini?'**
  String get sharedTitle;

  /// No description provided for @sharedNone.
  ///
  /// In id, this message translates to:
  /// **'Belum ada tool yang cocok untuk gabungan file ini.'**
  String get sharedNone;

  /// No description provided for @interrupted.
  ///
  /// In id, this message translates to:
  /// **'{tool} terhenti karena aplikasi ditutup. File aslimu aman.'**
  String interrupted(String tool);

  /// No description provided for @filesAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filesAll;

  /// No description provided for @filesPdf.
  ///
  /// In id, this message translates to:
  /// **'PDF'**
  String get filesPdf;

  /// No description provided for @filesImage.
  ///
  /// In id, this message translates to:
  /// **'Gambar'**
  String get filesImage;

  /// No description provided for @filesEmpty.
  ///
  /// In id, this message translates to:
  /// **'Hasil pertamamu akan muncul di sini'**
  String get filesEmpty;

  /// No description provided for @filesEmptyHint.
  ///
  /// In id, this message translates to:
  /// **'Pilih satu tool di Beranda untuk memulai.'**
  String get filesEmptyHint;

  /// No description provided for @filesEmptyFilter.
  ///
  /// In id, this message translates to:
  /// **'Belum ada hasil jenis ini'**
  String get filesEmptyFilter;

  /// No description provided for @filesPrivate.
  ///
  /// In id, this message translates to:
  /// **'Mode Privat aktif, jadi hasil tidak dicatat.'**
  String get filesPrivate;

  /// No description provided for @filesGoHome.
  ///
  /// In id, this message translates to:
  /// **'Buka Beranda'**
  String get filesGoHome;

  /// No description provided for @filesMissing.
  ///
  /// In id, this message translates to:
  /// **'File tidak ditemukan'**
  String get filesMissing;

  /// No description provided for @filesClean.
  ///
  /// In id, this message translates to:
  /// **'Bersihkan yang hilang'**
  String get filesClean;

  /// No description provided for @filesLoadError.
  ///
  /// In id, this message translates to:
  /// **'Riwayat tidak bisa dibuka.'**
  String get filesLoadError;

  /// No description provided for @today.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get yesterday;

  /// No description provided for @setAppearance.
  ///
  /// In id, this message translates to:
  /// **'Tampilan'**
  String get setAppearance;

  /// No description provided for @setTheme.
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get setTheme;

  /// No description provided for @themeSystem.
  ///
  /// In id, this message translates to:
  /// **'Ikuti HP'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get themeDark;

  /// No description provided for @setLanguage.
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get setLanguage;

  /// No description provided for @langSystem.
  ///
  /// In id, this message translates to:
  /// **'Ikuti HP'**
  String get langSystem;

  /// No description provided for @setResults.
  ///
  /// In id, this message translates to:
  /// **'Hasil'**
  String get setResults;

  /// No description provided for @setFolder.
  ///
  /// In id, this message translates to:
  /// **'Folder simpan'**
  String get setFolder;

  /// No description provided for @setFolderDefault.
  ///
  /// In id, this message translates to:
  /// **'Download/C-Tool'**
  String get setFolderDefault;

  /// No description provided for @setFolderAsk.
  ///
  /// In id, this message translates to:
  /// **'Pilih folder dulu'**
  String get setFolderAsk;

  /// No description provided for @setFolderReset.
  ///
  /// In id, this message translates to:
  /// **'Kembalikan ke bawaan'**
  String get setFolderReset;

  /// No description provided for @setPdfQuality.
  ///
  /// In id, this message translates to:
  /// **'Kualitas awal dokumen'**
  String get setPdfQuality;

  /// No description provided for @setImageQuality.
  ///
  /// In id, this message translates to:
  /// **'Kualitas awal gambar'**
  String get setImageQuality;

  /// No description provided for @setRetention.
  ///
  /// In id, this message translates to:
  /// **'Simpan riwayat'**
  String get setRetention;

  /// No description provided for @keep7.
  ///
  /// In id, this message translates to:
  /// **'7 hari'**
  String get keep7;

  /// No description provided for @keep30.
  ///
  /// In id, this message translates to:
  /// **'30 hari'**
  String get keep30;

  /// No description provided for @keepForever.
  ///
  /// In id, this message translates to:
  /// **'Selamanya'**
  String get keepForever;

  /// No description provided for @keepPrivate.
  ///
  /// In id, this message translates to:
  /// **'Mode Privat'**
  String get keepPrivate;

  /// No description provided for @keepPrivateHint.
  ///
  /// In id, this message translates to:
  /// **'Hasil tidak dicatat dan langsung dihapus setelah kamu selesai.'**
  String get keepPrivateHint;

  /// No description provided for @setPrivacy.
  ///
  /// In id, this message translates to:
  /// **'Privasi & penyimpanan'**
  String get setPrivacy;

  /// No description provided for @setNotify.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi progres'**
  String get setNotify;

  /// No description provided for @setNotifyHint.
  ///
  /// In id, this message translates to:
  /// **'Tampil saat proses lama berjalan di belakang'**
  String get setNotifyHint;

  /// No description provided for @setNotifyOn.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get setNotifyOn;

  /// No description provided for @setNotifyOff.
  ///
  /// In id, this message translates to:
  /// **'Belum diizinkan. Ketuk untuk mengizinkan.'**
  String get setNotifyOff;

  /// No description provided for @setStats.
  ///
  /// In id, this message translates to:
  /// **'Izinkan statistik anonim'**
  String get setStats;

  /// No description provided for @setStatsHint.
  ///
  /// In id, this message translates to:
  /// **'Hanya nama tool dan kode error, tanpa nama atau isi file. Versi ini belum mengirim data ke mana pun.'**
  String get setStatsHint;

  /// No description provided for @setCache.
  ///
  /// In id, this message translates to:
  /// **'Bersihkan cache'**
  String get setCache;

  /// No description provided for @setCacheSize.
  ///
  /// In id, this message translates to:
  /// **'{size} file sementara'**
  String setCacheSize(String size);

  /// No description provided for @setCacheDone.
  ///
  /// In id, this message translates to:
  /// **'Cache dibersihkan'**
  String get setCacheDone;

  /// No description provided for @setWipe.
  ///
  /// In id, this message translates to:
  /// **'Hapus semua data'**
  String get setWipe;

  /// No description provided for @setWipeHint.
  ///
  /// In id, this message translates to:
  /// **'Riwayat, hasil, favorit, dan setelan'**
  String get setWipeHint;

  /// No description provided for @setWipeTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus semua data C-Tool?'**
  String get setWipeTitle;

  /// No description provided for @setWipeBody.
  ///
  /// In id, this message translates to:
  /// **'Riwayat dan hasil yang belum disimpan ke HP akan hilang. File asli dan yang sudah disimpan tetap ada.'**
  String get setWipeBody;

  /// No description provided for @setWipeDone.
  ///
  /// In id, this message translates to:
  /// **'Semua data sudah dihapus'**
  String get setWipeDone;

  /// No description provided for @setAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang'**
  String get setAbout;

  /// No description provided for @setPolicy.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan privasi'**
  String get setPolicy;

  /// No description provided for @setLicenses.
  ///
  /// In id, this message translates to:
  /// **'Lisensi open source'**
  String get setLicenses;

  /// No description provided for @setSupport.
  ///
  /// In id, this message translates to:
  /// **'Hubungi dukungan'**
  String get setSupport;

  /// No description provided for @setVersion.
  ///
  /// In id, this message translates to:
  /// **'Versi {version}'**
  String setVersion(String version);

  /// No description provided for @onbTitle1.
  ///
  /// In id, this message translates to:
  /// **'Urusan file, beres di HP'**
  String get onbTitle1;

  /// No description provided for @onbBody1.
  ///
  /// In id, this message translates to:
  /// **'Gabung, kompres, scan, dan hapus background. Pilih tool, pilih file, selesai.'**
  String get onbBody1;

  /// No description provided for @onbTitle2.
  ///
  /// In id, this message translates to:
  /// **'Dokumenmu tidak diunggah'**
  String get onbTitle2;

  /// No description provided for @onbBody2.
  ///
  /// In id, this message translates to:
  /// **'KTP, ijazah, dan slip gaji diproses di HP ini. C-Tool hanya membuka file yang kamu pilih, tanpa meminta akses ke seluruh penyimpanan.'**
  String get onbBody2;

  /// No description provided for @onbTitle3.
  ///
  /// In id, this message translates to:
  /// **'Boleh beri kabar?'**
  String get onbTitle3;

  /// No description provided for @onbBody3.
  ///
  /// In id, this message translates to:
  /// **'Untuk file besar, progresnya bisa tampil di notifikasi, jadi kamu bebas pindah aplikasi. Boleh dilewati.'**
  String get onbBody3;

  /// No description provided for @onbNext.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get onbNext;

  /// No description provided for @onbSkip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get onbSkip;

  /// No description provided for @onbAllow.
  ///
  /// In id, this message translates to:
  /// **'Izinkan notifikasi'**
  String get onbAllow;

  /// No description provided for @onbStart.
  ///
  /// In id, this message translates to:
  /// **'Masuk tanpa notifikasi'**
  String get onbStart;

  /// No description provided for @viewerError.
  ///
  /// In id, this message translates to:
  /// **'Halaman tidak bisa ditampilkan.'**
  String get viewerError;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return L10nEn();
    case 'id':
      return L10nId();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
