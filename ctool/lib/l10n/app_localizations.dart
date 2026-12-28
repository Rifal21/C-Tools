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
  /// **'Cari tool'**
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
  /// **'Download/C-Tools'**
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
  /// **'Hapus semua data C-Tools?'**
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
  /// **'KTP, ijazah, dan slip gaji diproses di HP ini. C-Tools hanya membuka file yang kamu pilih, tanpa meminta akses ke seluruh penyimpanan.'**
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

  /// No description provided for @catMedia.
  ///
  /// In id, this message translates to:
  /// **'Video & Audio'**
  String get catMedia;

  /// No description provided for @catUtility.
  ///
  /// In id, this message translates to:
  /// **'Alat harian'**
  String get catUtility;

  /// No description provided for @toolSign.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan PDF'**
  String get toolSign;

  /// No description provided for @toolSignTag.
  ///
  /// In id, this message translates to:
  /// **'Bubuhkan tanda tanganmu langsung di halaman.'**
  String get toolSignTag;

  /// No description provided for @toolSignDo.
  ///
  /// In id, this message translates to:
  /// **'Simpan PDF'**
  String get toolSignDo;

  /// No description provided for @toolSignBusy.
  ///
  /// In id, this message translates to:
  /// **'Menempelkan tanda tangan'**
  String get toolSignBusy;

  /// No description provided for @toolPassport.
  ///
  /// In id, this message translates to:
  /// **'Pas foto'**
  String get toolPassport;

  /// No description provided for @toolPassportTag.
  ///
  /// In id, this message translates to:
  /// **'Latar merah atau biru, siap upload dan cetak.'**
  String get toolPassportTag;

  /// No description provided for @toolPassportDo.
  ///
  /// In id, this message translates to:
  /// **'Buat pas foto'**
  String get toolPassportDo;

  /// No description provided for @toolPassportBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyiapkan pas foto'**
  String get toolPassportBusy;

  /// No description provided for @toolProtect.
  ///
  /// In id, this message translates to:
  /// **'Lindungi KTP'**
  String get toolProtect;

  /// No description provided for @toolProtectTag.
  ///
  /// In id, this message translates to:
  /// **'Beri cap tujuan dan tutup data sebelum dikirim.'**
  String get toolProtectTag;

  /// No description provided for @toolProtectDo.
  ///
  /// In id, this message translates to:
  /// **'Simpan versi aman'**
  String get toolProtectDo;

  /// No description provided for @toolProtectBusy.
  ///
  /// In id, this message translates to:
  /// **'Memberi cap pada foto'**
  String get toolProtectBusy;

  /// No description provided for @toolVideo.
  ///
  /// In id, this message translates to:
  /// **'Kompres video'**
  String get toolVideo;

  /// No description provided for @toolVideoTag.
  ///
  /// In id, this message translates to:
  /// **'Kecilkan video supaya cepat dikirim.'**
  String get toolVideoTag;

  /// No description provided for @toolVideoDo.
  ///
  /// In id, this message translates to:
  /// **'Kompres video'**
  String get toolVideoDo;

  /// No description provided for @toolVideoBusy.
  ///
  /// In id, this message translates to:
  /// **'Mengecilkan video'**
  String get toolVideoBusy;

  /// No description provided for @toolAudio.
  ///
  /// In id, this message translates to:
  /// **'Video ke audio'**
  String get toolAudio;

  /// No description provided for @toolAudioTag.
  ///
  /// In id, this message translates to:
  /// **'Ambil suaranya saja dari rekaman atau kuliah.'**
  String get toolAudioTag;

  /// No description provided for @toolAudioDo.
  ///
  /// In id, this message translates to:
  /// **'Ambil suara'**
  String get toolAudioDo;

  /// No description provided for @toolAudioBusy.
  ///
  /// In id, this message translates to:
  /// **'Mengambil suara dari video'**
  String get toolAudioBusy;

  /// No description provided for @toolAudioNote.
  ///
  /// In id, this message translates to:
  /// **'Hasilnya M4A, bisa diputar di semua HP dan WhatsApp.'**
  String get toolAudioNote;

  /// No description provided for @toolQr.
  ///
  /// In id, this message translates to:
  /// **'Scan & buat QR'**
  String get toolQr;

  /// No description provided for @toolQrTag.
  ///
  /// In id, this message translates to:
  /// **'Baca QR dan barcode, atau buat sendiri.'**
  String get toolQrTag;

  /// No description provided for @toolQrBusy.
  ///
  /// In id, this message translates to:
  /// **'Menggambar kode QR'**
  String get toolQrBusy;

  /// No description provided for @pickVideo.
  ///
  /// In id, this message translates to:
  /// **'Pilih video'**
  String get pickVideo;

  /// No description provided for @videoQualityHint.
  ///
  /// In id, this message translates to:
  /// **'Pilih ketajaman'**
  String get videoQualityHint;

  /// No description provided for @videoTargetHint.
  ///
  /// In id, this message translates to:
  /// **'Cocok untuk WhatsApp dan email'**
  String get videoTargetHint;

  /// No description provided for @video1080.
  ///
  /// In id, this message translates to:
  /// **'1080p'**
  String get video1080;

  /// No description provided for @video1080Hint.
  ///
  /// In id, this message translates to:
  /// **'Tajam untuk layar besar'**
  String get video1080Hint;

  /// No description provided for @video720.
  ///
  /// In id, this message translates to:
  /// **'720p'**
  String get video720;

  /// No description provided for @video720Hint.
  ///
  /// In id, this message translates to:
  /// **'Pas untuk HP'**
  String get video720Hint;

  /// No description provided for @video480.
  ///
  /// In id, this message translates to:
  /// **'480p'**
  String get video480;

  /// No description provided for @video480Hint.
  ///
  /// In id, this message translates to:
  /// **'Paling kecil'**
  String get video480Hint;

  /// No description provided for @errNoAudio.
  ///
  /// In id, this message translates to:
  /// **'Video ini tidak punya suara.'**
  String get errNoAudio;

  /// No description provided for @errCamera.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak bisa dibuka. Tutup aplikasi lain yang memakai kamera.'**
  String get errCamera;

  /// No description provided for @errCameraDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin kamera belum diberikan. Aktifkan di pengaturan aplikasi HP.'**
  String get errCameraDenied;

  /// No description provided for @errQrLong.
  ///
  /// In id, this message translates to:
  /// **'Isinya terlalu panjang untuk satu QR.'**
  String get errQrLong;

  /// No description provided for @errNoInk.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan tidak terlihat. Pakai kertas putih dan pulpen gelap.'**
  String get errNoInk;

  /// No description provided for @qrScanTab.
  ///
  /// In id, this message translates to:
  /// **'Scan'**
  String get qrScanTab;

  /// No description provided for @qrMakeTab.
  ///
  /// In id, this message translates to:
  /// **'Buat'**
  String get qrMakeTab;

  /// No description provided for @qrAim.
  ///
  /// In id, this message translates to:
  /// **'Arahkan ke QR atau barcode'**
  String get qrAim;

  /// No description provided for @qrOpening.
  ///
  /// In id, this message translates to:
  /// **'Membuka kamera'**
  String get qrOpening;

  /// No description provided for @qrTorchOn.
  ///
  /// In id, this message translates to:
  /// **'Nyalakan senter'**
  String get qrTorchOn;

  /// No description provided for @qrTorchOff.
  ///
  /// In id, this message translates to:
  /// **'Matikan senter'**
  String get qrTorchOff;

  /// No description provided for @qrFromPhoto.
  ///
  /// In id, this message translates to:
  /// **'Baca dari foto'**
  String get qrFromPhoto;

  /// No description provided for @qrNone.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kode yang terbaca di foto ini.'**
  String get qrNone;

  /// No description provided for @qrAllowBody.
  ///
  /// In id, this message translates to:
  /// **'Kamera hanya dipakai saat layar ini terbuka. Gambarnya tidak disimpan.'**
  String get qrAllowBody;

  /// No description provided for @qrAllow.
  ///
  /// In id, this message translates to:
  /// **'Buka kamera'**
  String get qrAllow;

  /// No description provided for @qrAgain.
  ///
  /// In id, this message translates to:
  /// **'Scan lagi'**
  String get qrAgain;

  /// No description provided for @qrOpenLink.
  ///
  /// In id, this message translates to:
  /// **'Buka tautan'**
  String get qrOpenLink;

  /// No description provided for @qrCopy.
  ///
  /// In id, this message translates to:
  /// **'Salin'**
  String get qrCopy;

  /// No description provided for @qrCopied.
  ///
  /// In id, this message translates to:
  /// **'Disalin'**
  String get qrCopied;

  /// No description provided for @qrCopyPassword.
  ///
  /// In id, this message translates to:
  /// **'Salin sandi'**
  String get qrCopyPassword;

  /// No description provided for @qrKindUrl.
  ///
  /// In id, this message translates to:
  /// **'Tautan'**
  String get qrKindUrl;

  /// No description provided for @qrKindText.
  ///
  /// In id, this message translates to:
  /// **'Teks'**
  String get qrKindText;

  /// No description provided for @qrKindWifi.
  ///
  /// In id, this message translates to:
  /// **'Wi-Fi'**
  String get qrKindWifi;

  /// No description provided for @qrKindWhatsapp.
  ///
  /// In id, this message translates to:
  /// **'WhatsApp'**
  String get qrKindWhatsapp;

  /// No description provided for @qrKindPhone.
  ///
  /// In id, this message translates to:
  /// **'Nomor telepon'**
  String get qrKindPhone;

  /// No description provided for @qrKindEmail.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get qrKindEmail;

  /// No description provided for @qrKindContact.
  ///
  /// In id, this message translates to:
  /// **'Kontak'**
  String get qrKindContact;

  /// No description provided for @qrKindQris.
  ///
  /// In id, this message translates to:
  /// **'QRIS pembayaran'**
  String get qrKindQris;

  /// No description provided for @qrKindProduct.
  ///
  /// In id, this message translates to:
  /// **'Kode produk'**
  String get qrKindProduct;

  /// No description provided for @qrCall.
  ///
  /// In id, this message translates to:
  /// **'Telepon'**
  String get qrCall;

  /// No description provided for @qrQrisNote.
  ///
  /// In id, this message translates to:
  /// **'Ini kode pembayaran. Bayar lewat aplikasi bank atau dompet digital, dan cocokkan nama penerimanya.'**
  String get qrQrisNote;

  /// No description provided for @qrLinkCare.
  ///
  /// In id, this message translates to:
  /// **'Periksa alamatnya dulu. Jangan isi sandi atau OTP bila situsnya asing.'**
  String get qrLinkCare;

  /// No description provided for @qrWifiName.
  ///
  /// In id, this message translates to:
  /// **'Nama Wi-Fi'**
  String get qrWifiName;

  /// No description provided for @qrWifiPassword.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get qrWifiPassword;

  /// No description provided for @qrWifiOpen.
  ///
  /// In id, this message translates to:
  /// **'Tanpa kata sandi'**
  String get qrWifiOpen;

  /// No description provided for @qrFieldLink.
  ///
  /// In id, this message translates to:
  /// **'Alamat tautan'**
  String get qrFieldLink;

  /// No description provided for @qrFieldText.
  ///
  /// In id, this message translates to:
  /// **'Teks'**
  String get qrFieldText;

  /// No description provided for @qrFieldWa.
  ///
  /// In id, this message translates to:
  /// **'Nomor WhatsApp'**
  String get qrFieldWa;

  /// No description provided for @qrFieldWaHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh 0812 3456 7890'**
  String get qrFieldWaHint;

  /// No description provided for @qrFieldMessage.
  ///
  /// In id, this message translates to:
  /// **'Pesan pembuka (boleh kosong)'**
  String get qrFieldMessage;

  /// No description provided for @qrFieldName.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get qrFieldName;

  /// No description provided for @qrFieldPhone.
  ///
  /// In id, this message translates to:
  /// **'Nomor telepon'**
  String get qrFieldPhone;

  /// No description provided for @qrFieldEmail.
  ///
  /// In id, this message translates to:
  /// **'Email (boleh kosong)'**
  String get qrFieldEmail;

  /// No description provided for @qrColor.
  ///
  /// In id, this message translates to:
  /// **'Warna kode'**
  String get qrColor;

  /// No description provided for @qrFill.
  ///
  /// In id, this message translates to:
  /// **'Isi dulu supaya kodenya muncul'**
  String get qrFill;

  /// No description provided for @qrSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan QR'**
  String get qrSave;

  /// No description provided for @ppFinding.
  ///
  /// In id, this message translates to:
  /// **'Memisahkan orang dari latar'**
  String get ppFinding;

  /// No description provided for @ppWeak.
  ///
  /// In id, this message translates to:
  /// **'Orangnya kurang jelas. Pakai foto yang lebih terang, atau rapikan dulu lewat Hapus background.'**
  String get ppWeak;

  /// No description provided for @ppHint.
  ///
  /// In id, this message translates to:
  /// **'Geser dan cubit untuk mengatur posisi wajah'**
  String get ppHint;

  /// No description provided for @ppSize.
  ///
  /// In id, this message translates to:
  /// **'Ukuran'**
  String get ppSize;

  /// No description provided for @ppBackdrop.
  ///
  /// In id, this message translates to:
  /// **'Latar'**
  String get ppBackdrop;

  /// No description provided for @srMake.
  ///
  /// In id, this message translates to:
  /// **'Buat PDF'**
  String get srMake;

  /// No description provided for @ppMake.
  ///
  /// In id, this message translates to:
  /// **'Yang dibuat'**
  String get ppMake;

  /// No description provided for @ppDigital.
  ///
  /// In id, this message translates to:
  /// **'File upload'**
  String get ppDigital;

  /// No description provided for @ppPrint.
  ///
  /// In id, this message translates to:
  /// **'Lembar cetak'**
  String get ppPrint;

  /// No description provided for @ppBoth.
  ///
  /// In id, this message translates to:
  /// **'Keduanya'**
  String get ppBoth;

  /// No description provided for @ppPaper.
  ///
  /// In id, this message translates to:
  /// **'Kertas cetak'**
  String get ppPaper;

  /// No description provided for @ppLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas ukuran file'**
  String get ppLimit;

  /// No description provided for @ppNoLimit.
  ///
  /// In id, this message translates to:
  /// **'Tanpa batas'**
  String get ppNoLimit;

  /// No description provided for @ppRules.
  ///
  /// In id, this message translates to:
  /// **'Cek syarat warna dan ukuran di pengumuman resmi instansi yang kamu tuju.'**
  String get ppRules;

  /// No description provided for @ppReset.
  ///
  /// In id, this message translates to:
  /// **'Atur ulang posisi'**
  String get ppReset;

  /// No description provided for @prStamp.
  ///
  /// In id, this message translates to:
  /// **'Cap tujuan'**
  String get prStamp;

  /// No description provided for @prCover.
  ///
  /// In id, this message translates to:
  /// **'Tutup data'**
  String get prCover;

  /// No description provided for @prText.
  ///
  /// In id, this message translates to:
  /// **'Tulisan cap'**
  String get prText;

  /// No description provided for @prUseFor.
  ///
  /// In id, this message translates to:
  /// **'Dipakai untuk'**
  String get prUseFor;

  /// No description provided for @prJob.
  ///
  /// In id, this message translates to:
  /// **'lamaran kerja'**
  String get prJob;

  /// No description provided for @prBank.
  ///
  /// In id, this message translates to:
  /// **'verifikasi bank'**
  String get prBank;

  /// No description provided for @prRent.
  ///
  /// In id, this message translates to:
  /// **'sewa kendaraan'**
  String get prRent;

  /// No description provided for @prStay.
  ///
  /// In id, this message translates to:
  /// **'sewa kos'**
  String get prStay;

  /// No description provided for @prEvent.
  ///
  /// In id, this message translates to:
  /// **'pendaftaran'**
  String get prEvent;

  /// No description provided for @prSentence.
  ///
  /// In id, this message translates to:
  /// **'Hanya untuk {purpose}, {date}'**
  String prSentence(String date, String purpose);

  /// No description provided for @prOpacity.
  ///
  /// In id, this message translates to:
  /// **'Kejelasan'**
  String get prOpacity;

  /// No description provided for @prSize.
  ///
  /// In id, this message translates to:
  /// **'Ukuran tulisan'**
  String get prSize;

  /// No description provided for @prCoverHint.
  ///
  /// In id, this message translates to:
  /// **'Geser di atas foto untuk menutup NIK, alamat, atau wajah. Penutupnya hitam penuh, karena blur masih bisa dibaca ulang.'**
  String get prCoverHint;

  /// No description provided for @prUndo.
  ///
  /// In id, this message translates to:
  /// **'Urungkan'**
  String get prUndo;

  /// No description provided for @prNothing.
  ///
  /// In id, this message translates to:
  /// **'Isi tulisan cap atau tutup sebagian data.'**
  String get prNothing;

  /// No description provided for @prNote.
  ///
  /// In id, this message translates to:
  /// **'Cap membantu melacak penyalahgunaan, tetapi tidak menjamin mencegahnya.'**
  String get prNote;

  /// No description provided for @sgNone.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanda tangan, lalu taruh di halaman.'**
  String get sgNone;

  /// No description provided for @sgDraw.
  ///
  /// In id, this message translates to:
  /// **'Gambar baru'**
  String get sgDraw;

  /// No description provided for @sgPhoto.
  ///
  /// In id, this message translates to:
  /// **'Dari foto kertas'**
  String get sgPhoto;

  /// No description provided for @sgPad.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan di sini'**
  String get sgPad;

  /// No description provided for @sgClear.
  ///
  /// In id, this message translates to:
  /// **'Ulangi'**
  String get sgClear;

  /// No description provided for @sgUse.
  ///
  /// In id, this message translates to:
  /// **'Pakai tanda tangan'**
  String get sgUse;

  /// No description provided for @sgBlack.
  ///
  /// In id, this message translates to:
  /// **'Hitam'**
  String get sgBlack;

  /// No description provided for @sgBlue.
  ///
  /// In id, this message translates to:
  /// **'Biru'**
  String get sgBlue;

  /// No description provided for @sgSaved.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan tersimpan'**
  String get sgSaved;

  /// No description provided for @sgAdd.
  ///
  /// In id, this message translates to:
  /// **'Pasang tanda tangan {number}'**
  String sgAdd(int number);

  /// No description provided for @sgDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus tanda tangan ini?'**
  String get sgDeleteTitle;

  /// No description provided for @sgDeleteBody.
  ///
  /// In id, this message translates to:
  /// **'PDF yang sudah ditandatangani tidak berubah.'**
  String get sgDeleteBody;

  /// No description provided for @sgPrev.
  ///
  /// In id, this message translates to:
  /// **'Halaman sebelumnya'**
  String get sgPrev;

  /// No description provided for @sgNext.
  ///
  /// In id, this message translates to:
  /// **'Halaman berikutnya'**
  String get sgNext;

  /// No description provided for @sgPageOf.
  ///
  /// In id, this message translates to:
  /// **'{number} dari {count}'**
  String sgPageOf(int count, int number);

  /// No description provided for @sgMark.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan di halaman'**
  String get sgMark;

  /// No description provided for @sgRemove.
  ///
  /// In id, this message translates to:
  /// **'Lepas dari halaman'**
  String get sgRemove;

  /// No description provided for @sgBigger.
  ///
  /// In id, this message translates to:
  /// **'Perbesar'**
  String get sgBigger;

  /// No description provided for @sgSmaller.
  ///
  /// In id, this message translates to:
  /// **'Perkecil'**
  String get sgSmaller;

  /// No description provided for @sgNote.
  ///
  /// In id, this message translates to:
  /// **'Ini gambar tanda tangan, bukan tanda tangan elektronik tersertifikasi.'**
  String get sgNote;

  /// No description provided for @certBroken.
  ///
  /// In id, this message translates to:
  /// **'PDF ini tadinya punya tanda tangan elektronik. Karena isinya berubah, tanda tangan itu tidak berlaku lagi.'**
  String get certBroken;

  /// No description provided for @filesMedia.
  ///
  /// In id, this message translates to:
  /// **'Video & audio'**
  String get filesMedia;

  /// No description provided for @errVideo.
  ///
  /// In id, this message translates to:
  /// **'HP ini tidak bisa mengolah video ini. Coba ukuran 480p.'**
  String get errVideo;

  /// No description provided for @qrChat.
  ///
  /// In id, this message translates to:
  /// **'Chat di WhatsApp'**
  String get qrChat;

  /// No description provided for @qrMail.
  ///
  /// In id, this message translates to:
  /// **'Tulis email'**
  String get qrMail;

  /// No description provided for @catCareer.
  ///
  /// In id, this message translates to:
  /// **'Lamaran & berkas'**
  String get catCareer;

  /// No description provided for @homeAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get homeAll;

  /// No description provided for @toolApply.
  ///
  /// In id, this message translates to:
  /// **'Berkas lamaran'**
  String get toolApply;

  /// No description provided for @toolApplyTag.
  ///
  /// In id, this message translates to:
  /// **'Susun surat, CV, ijazah, dan KTP jadi satu PDF yang muat di portal.'**
  String get toolApplyTag;

  /// No description provided for @toolApplyDo.
  ///
  /// In id, this message translates to:
  /// **'Buat berkas lamaran'**
  String get toolApplyDo;

  /// No description provided for @toolApplyBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun berkas lamaran'**
  String get toolApplyBusy;

  /// No description provided for @toolLetter.
  ///
  /// In id, this message translates to:
  /// **'Surat lamaran & CV'**
  String get toolLetter;

  /// No description provided for @toolLetterTag.
  ///
  /// In id, this message translates to:
  /// **'Isi formulir, pilih tampilan, jadi PDF.'**
  String get toolLetterTag;

  /// No description provided for @toolLetterBusy.
  ///
  /// In id, this message translates to:
  /// **'Mengetik suratmu'**
  String get toolLetterBusy;

  /// No description provided for @toolCard.
  ///
  /// In id, this message translates to:
  /// **'Cetak kartu'**
  String get toolCard;

  /// No description provided for @toolCardTag.
  ///
  /// In id, this message translates to:
  /// **'KTP atau SIM ukuran asli di A4, depan dan belakang.'**
  String get toolCardTag;

  /// No description provided for @toolCardDo.
  ///
  /// In id, this message translates to:
  /// **'Buat lembar cetak'**
  String get toolCardDo;

  /// No description provided for @toolCardBusy.
  ///
  /// In id, this message translates to:
  /// **'Meluruskan kartu'**
  String get toolCardBusy;

  /// No description provided for @toolStamp.
  ///
  /// In id, this message translates to:
  /// **'Nomor & watermark'**
  String get toolStamp;

  /// No description provided for @toolStampTag.
  ///
  /// In id, this message translates to:
  /// **'Nomor halaman dan cap seperti DRAFT di tiap halaman.'**
  String get toolStampTag;

  /// No description provided for @toolStampDo.
  ///
  /// In id, this message translates to:
  /// **'Terapkan ke PDF'**
  String get toolStampDo;

  /// No description provided for @toolStampBusy.
  ///
  /// In id, this message translates to:
  /// **'Menulis di tiap halaman'**
  String get toolStampBusy;

  /// No description provided for @toolLock.
  ///
  /// In id, this message translates to:
  /// **'Kunci PDF'**
  String get toolLock;

  /// No description provided for @toolLockTag.
  ///
  /// In id, this message translates to:
  /// **'Pasang kata sandi, atau lepas bila kamu tahu sandinya.'**
  String get toolLockTag;

  /// No description provided for @toolLockDo.
  ///
  /// In id, this message translates to:
  /// **'Kunci PDF'**
  String get toolLockDo;

  /// No description provided for @toolUnlockDo.
  ///
  /// In id, this message translates to:
  /// **'Simpan tanpa sandi'**
  String get toolUnlockDo;

  /// No description provided for @toolLockBusy.
  ///
  /// In id, this message translates to:
  /// **'Mengatur kata sandi'**
  String get toolLockBusy;

  /// No description provided for @toolOcr.
  ///
  /// In id, this message translates to:
  /// **'Foto ke teks'**
  String get toolOcr;

  /// No description provided for @toolOcrTag.
  ///
  /// In id, this message translates to:
  /// **'Salin tulisan dari foto, buku, atau PDF hasil scan.'**
  String get toolOcrTag;

  /// No description provided for @toolOcrDo.
  ///
  /// In id, this message translates to:
  /// **'Ambil teksnya'**
  String get toolOcrDo;

  /// No description provided for @toolOcrBusy.
  ///
  /// In id, this message translates to:
  /// **'Membaca tulisan'**
  String get toolOcrBusy;

  /// No description provided for @toolCollage.
  ///
  /// In id, this message translates to:
  /// **'Kolase foto'**
  String get toolCollage;

  /// No description provided for @toolCollageTag.
  ///
  /// In id, this message translates to:
  /// **'Gabung beberapa foto jadi satu gambar.'**
  String get toolCollageTag;

  /// No description provided for @toolCollageDo.
  ///
  /// In id, this message translates to:
  /// **'Gabung {count} foto'**
  String toolCollageDo(int count);

  /// No description provided for @toolCollageBusy.
  ///
  /// In id, this message translates to:
  /// **'Menata foto'**
  String get toolCollageBusy;

  /// No description provided for @toolTrim.
  ///
  /// In id, this message translates to:
  /// **'Potong video'**
  String get toolTrim;

  /// No description provided for @toolTrimTag.
  ///
  /// In id, this message translates to:
  /// **'Ambil bagian yang perlu saja.'**
  String get toolTrimTag;

  /// No description provided for @toolTrimDo.
  ///
  /// In id, this message translates to:
  /// **'Potong video'**
  String get toolTrimDo;

  /// No description provided for @toolTrimBusy.
  ///
  /// In id, this message translates to:
  /// **'Memotong video'**
  String get toolTrimBusy;

  /// No description provided for @errNoText.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada tulisan yang terbaca. Coba foto yang lebih terang dan lurus.'**
  String get errNoText;

  /// No description provided for @apLetter.
  ///
  /// In id, this message translates to:
  /// **'Surat lamaran'**
  String get apLetter;

  /// No description provided for @apCv.
  ///
  /// In id, this message translates to:
  /// **'CV'**
  String get apCv;

  /// No description provided for @apDiploma.
  ///
  /// In id, this message translates to:
  /// **'Ijazah'**
  String get apDiploma;

  /// No description provided for @apGrades.
  ///
  /// In id, this message translates to:
  /// **'Transkrip nilai'**
  String get apGrades;

  /// No description provided for @apId.
  ///
  /// In id, this message translates to:
  /// **'KTP'**
  String get apId;

  /// No description provided for @apPhoto.
  ///
  /// In id, this message translates to:
  /// **'Pas foto'**
  String get apPhoto;

  /// No description provided for @apPolice.
  ///
  /// In id, this message translates to:
  /// **'SKCK'**
  String get apPolice;

  /// No description provided for @apCerts.
  ///
  /// In id, this message translates to:
  /// **'Sertifikat'**
  String get apCerts;

  /// No description provided for @apOther.
  ///
  /// In id, this message translates to:
  /// **'Berkas lain'**
  String get apOther;

  /// No description provided for @apAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah berkas lain'**
  String get apAdd;

  /// No description provided for @apName.
  ///
  /// In id, this message translates to:
  /// **'Nama berkas'**
  String get apName;

  /// No description provided for @apHint.
  ///
  /// In id, this message translates to:
  /// **'Isi yang diminta saja. Tahan dan geser untuk mengurutkan.'**
  String get apHint;

  /// No description provided for @apEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum diisi'**
  String get apEmpty;

  /// No description provided for @apPick.
  ///
  /// In id, this message translates to:
  /// **'Isi {name}'**
  String apPick(String name);

  /// No description provided for @apNone.
  ///
  /// In id, this message translates to:
  /// **'Isi minimal satu berkas.'**
  String get apNone;

  /// No description provided for @apOutput.
  ///
  /// In id, this message translates to:
  /// **'Hasilnya'**
  String get apOutput;

  /// No description provided for @apOne.
  ///
  /// In id, this message translates to:
  /// **'Satu PDF'**
  String get apOne;

  /// No description provided for @apEach.
  ///
  /// In id, this message translates to:
  /// **'PDF per berkas'**
  String get apEach;

  /// No description provided for @apEachHint.
  ///
  /// In id, this message translates to:
  /// **'Batas ukuran berlaku untuk tiap berkas'**
  String get apEachHint;

  /// No description provided for @apLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas ukuran'**
  String get apLimit;

  /// No description provided for @apPickPdf.
  ///
  /// In id, this message translates to:
  /// **'PDF'**
  String get apPickPdf;

  /// No description provided for @apRaster.
  ///
  /// In id, this message translates to:
  /// **'Sebagian halaman diubah jadi gambar supaya muat. Teksnya tidak bisa dipilih lagi.'**
  String get apRaster;

  /// No description provided for @ltLetterTab.
  ///
  /// In id, this message translates to:
  /// **'Surat'**
  String get ltLetterTab;

  /// No description provided for @ltCvTab.
  ///
  /// In id, this message translates to:
  /// **'CV'**
  String get ltCvTab;

  /// No description provided for @ltSelf.
  ///
  /// In id, this message translates to:
  /// **'Tentang kamu'**
  String get ltSelf;

  /// No description provided for @ltName.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap'**
  String get ltName;

  /// No description provided for @ltBirth.
  ///
  /// In id, this message translates to:
  /// **'Tempat, tanggal lahir'**
  String get ltBirth;

  /// No description provided for @ltAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat'**
  String get ltAddress;

  /// No description provided for @ltPhone.
  ///
  /// In id, this message translates to:
  /// **'Nomor HP'**
  String get ltPhone;

  /// No description provided for @ltEmail.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get ltEmail;

  /// No description provided for @ltEducation.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan terakhir'**
  String get ltEducation;

  /// No description provided for @ltJob.
  ///
  /// In id, this message translates to:
  /// **'Lowongannya'**
  String get ltJob;

  /// No description provided for @ltCompany.
  ///
  /// In id, this message translates to:
  /// **'Nama perusahaan'**
  String get ltCompany;

  /// No description provided for @ltCompanyCity.
  ///
  /// In id, this message translates to:
  /// **'Kota perusahaan'**
  String get ltCompanyCity;

  /// No description provided for @ltPosition.
  ///
  /// In id, this message translates to:
  /// **'Posisi yang dilamar'**
  String get ltPosition;

  /// No description provided for @ltSource.
  ///
  /// In id, this message translates to:
  /// **'Info lowongan dari'**
  String get ltSource;

  /// No description provided for @ltSourceHint.
  ///
  /// In id, this message translates to:
  /// **'Misal Instagram perusahaan'**
  String get ltSourceHint;

  /// No description provided for @ltCity.
  ///
  /// In id, this message translates to:
  /// **'Kota kamu saat ini'**
  String get ltCity;

  /// No description provided for @ltTone.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman'**
  String get ltTone;

  /// No description provided for @ltFresh.
  ///
  /// In id, this message translates to:
  /// **'Baru lulus'**
  String get ltFresh;

  /// No description provided for @ltSkilled.
  ///
  /// In id, this message translates to:
  /// **'Sudah pernah kerja'**
  String get ltSkilled;

  /// No description provided for @ltAttach.
  ///
  /// In id, this message translates to:
  /// **'Lampiran'**
  String get ltAttach;

  /// No description provided for @ltText.
  ///
  /// In id, this message translates to:
  /// **'Isi surat'**
  String get ltText;

  /// No description provided for @ltOpening.
  ///
  /// In id, this message translates to:
  /// **'Paragraf pembuka'**
  String get ltOpening;

  /// No description provided for @ltBody.
  ///
  /// In id, this message translates to:
  /// **'Paragraf berikutnya'**
  String get ltBody;

  /// No description provided for @ltRewrite.
  ///
  /// In id, this message translates to:
  /// **'Tulis ulang otomatis'**
  String get ltRewrite;

  /// No description provided for @ltSign.
  ///
  /// In id, this message translates to:
  /// **'Tanda tangan'**
  String get ltSign;

  /// No description provided for @ltSignNone.
  ///
  /// In id, this message translates to:
  /// **'Tanpa'**
  String get ltSignNone;

  /// No description provided for @ltSignHint.
  ///
  /// In id, this message translates to:
  /// **'Buat tanda tangan lewat tool Tanda tangan PDF, lalu pakai di sini.'**
  String get ltSignHint;

  /// No description provided for @ltMakeLetter.
  ///
  /// In id, this message translates to:
  /// **'Buat surat'**
  String get ltMakeLetter;

  /// No description provided for @ltMakeCv.
  ///
  /// In id, this message translates to:
  /// **'Buat CV'**
  String get ltMakeCv;

  /// No description provided for @ltNeed.
  ///
  /// In id, this message translates to:
  /// **'Lengkapi {fields} dulu.'**
  String ltNeed(String fields);

  /// No description provided for @ltHeadline.
  ///
  /// In id, this message translates to:
  /// **'Profesi atau jurusan'**
  String get ltHeadline;

  /// No description provided for @ltSummary.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan diri'**
  String get ltSummary;

  /// No description provided for @ltSummaryHint.
  ///
  /// In id, this message translates to:
  /// **'Dua atau tiga kalimat tentang keahlian dan tujuanmu'**
  String get ltSummaryHint;

  /// No description provided for @ltWork.
  ///
  /// In id, this message translates to:
  /// **'Pengalaman kerja'**
  String get ltWork;

  /// No description provided for @ltRole.
  ///
  /// In id, this message translates to:
  /// **'Jabatan'**
  String get ltRole;

  /// No description provided for @ltPlace.
  ///
  /// In id, this message translates to:
  /// **'Perusahaan atau organisasi'**
  String get ltPlace;

  /// No description provided for @ltPeriod.
  ///
  /// In id, this message translates to:
  /// **'Periode'**
  String get ltPeriod;

  /// No description provided for @ltPeriodHint.
  ///
  /// In id, this message translates to:
  /// **'2023 - sekarang'**
  String get ltPeriodHint;

  /// No description provided for @ltDuties.
  ///
  /// In id, this message translates to:
  /// **'Tugas dan hasil, satu per baris'**
  String get ltDuties;

  /// No description provided for @ltSchool.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan'**
  String get ltSchool;

  /// No description provided for @ltSchoolName.
  ///
  /// In id, this message translates to:
  /// **'Sekolah atau kampus'**
  String get ltSchoolName;

  /// No description provided for @ltMajor.
  ///
  /// In id, this message translates to:
  /// **'Jurusan'**
  String get ltMajor;

  /// No description provided for @ltNotes.
  ///
  /// In id, this message translates to:
  /// **'Catatan, satu per baris'**
  String get ltNotes;

  /// No description provided for @ltSkills.
  ///
  /// In id, this message translates to:
  /// **'Keahlian'**
  String get ltSkills;

  /// No description provided for @ltSkillsHint.
  ///
  /// In id, this message translates to:
  /// **'Pisahkan dengan koma'**
  String get ltSkillsHint;

  /// No description provided for @ltLanguages.
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get ltLanguages;

  /// No description provided for @ltCertificates.
  ///
  /// In id, this message translates to:
  /// **'Sertifikat & pelatihan, satu per baris'**
  String get ltCertificates;

  /// No description provided for @ltAddItem.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get ltAddItem;

  /// No description provided for @ltRemoveItem.
  ///
  /// In id, this message translates to:
  /// **'Hapus bagian ini'**
  String get ltRemoveItem;

  /// No description provided for @ltLook.
  ///
  /// In id, this message translates to:
  /// **'Tampilan'**
  String get ltLook;

  /// No description provided for @ltPlain.
  ///
  /// In id, this message translates to:
  /// **'Rapi satu kolom'**
  String get ltPlain;

  /// No description provided for @ltPlainHint.
  ///
  /// In id, this message translates to:
  /// **'Paling aman untuk portal yang membaca CV otomatis'**
  String get ltPlainHint;

  /// No description provided for @ltSide.
  ///
  /// In id, this message translates to:
  /// **'Dua kolom berwarna'**
  String get ltSide;

  /// No description provided for @ltSideHint.
  ///
  /// In id, this message translates to:
  /// **'Cocok dikirim langsung ke orangnya'**
  String get ltSideHint;

  /// No description provided for @ltAccent.
  ///
  /// In id, this message translates to:
  /// **'Warna'**
  String get ltAccent;

  /// No description provided for @ltPhoto.
  ///
  /// In id, this message translates to:
  /// **'Foto di CV'**
  String get ltPhoto;

  /// No description provided for @ltPhotoAdd.
  ///
  /// In id, this message translates to:
  /// **'Pilih foto'**
  String get ltPhotoAdd;

  /// No description provided for @ltPhotoRemove.
  ///
  /// In id, this message translates to:
  /// **'Lepas foto'**
  String get ltPhotoRemove;

  /// No description provided for @ltSaved.
  ///
  /// In id, this message translates to:
  /// **'Isianmu disimpan di HP ini supaya tidak mengetik ulang.'**
  String get ltSaved;

  /// No description provided for @ltContact.
  ///
  /// In id, this message translates to:
  /// **'Kontak'**
  String get ltContact;

  /// No description provided for @stNumbers.
  ///
  /// In id, this message translates to:
  /// **'Nomor halaman'**
  String get stNumbers;

  /// No description provided for @stFormat.
  ///
  /// In id, this message translates to:
  /// **'Bentuk nomor'**
  String get stFormat;

  /// No description provided for @stPageWord.
  ///
  /// In id, this message translates to:
  /// **'Halaman 1'**
  String get stPageWord;

  /// No description provided for @stPosition.
  ///
  /// In id, this message translates to:
  /// **'Letak'**
  String get stPosition;

  /// No description provided for @stBottomCenter.
  ///
  /// In id, this message translates to:
  /// **'Bawah tengah'**
  String get stBottomCenter;

  /// No description provided for @stBottomRight.
  ///
  /// In id, this message translates to:
  /// **'Bawah kanan'**
  String get stBottomRight;

  /// No description provided for @stTopRight.
  ///
  /// In id, this message translates to:
  /// **'Atas kanan'**
  String get stTopRight;

  /// No description provided for @stFrom.
  ///
  /// In id, this message translates to:
  /// **'Mulai dari halaman'**
  String get stFrom;

  /// No description provided for @stFirst.
  ///
  /// In id, this message translates to:
  /// **'Angka pertama'**
  String get stFirst;

  /// No description provided for @stMark.
  ///
  /// In id, this message translates to:
  /// **'Watermark'**
  String get stMark;

  /// No description provided for @stMarkHint.
  ///
  /// In id, this message translates to:
  /// **'Misal DRAFT atau nama kamu'**
  String get stMarkHint;

  /// No description provided for @stDiagonal.
  ///
  /// In id, this message translates to:
  /// **'Miring'**
  String get stDiagonal;

  /// No description provided for @stFlat.
  ///
  /// In id, this message translates to:
  /// **'Datar'**
  String get stFlat;

  /// No description provided for @stStrength.
  ///
  /// In id, this message translates to:
  /// **'Kejelasan'**
  String get stStrength;

  /// No description provided for @stNothing.
  ///
  /// In id, this message translates to:
  /// **'Nyalakan nomor halaman atau isi watermark.'**
  String get stNothing;

  /// No description provided for @stRange.
  ///
  /// In id, this message translates to:
  /// **'Isi halaman 1 sampai {count}.'**
  String stRange(int count);

  /// No description provided for @lkNew.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi baru'**
  String get lkNew;

  /// No description provided for @lkAgain.
  ///
  /// In id, this message translates to:
  /// **'Ulangi kata sandi'**
  String get lkAgain;

  /// No description provided for @lkEmpty.
  ///
  /// In id, this message translates to:
  /// **'Isi kata sandinya.'**
  String get lkEmpty;

  /// No description provided for @lkDiffer.
  ///
  /// In id, this message translates to:
  /// **'Kedua kata sandi belum sama.'**
  String get lkDiffer;

  /// No description provided for @lkWarn.
  ///
  /// In id, this message translates to:
  /// **'Catat kata sandinya. Kami tidak menyimpannya, jadi tidak bisa dipulihkan kalau lupa.'**
  String get lkWarn;

  /// No description provided for @lkModeLock.
  ///
  /// In id, this message translates to:
  /// **'Pasang sandi'**
  String get lkModeLock;

  /// No description provided for @lkModeUnlock.
  ///
  /// In id, this message translates to:
  /// **'Lepas sandi'**
  String get lkModeUnlock;

  /// No description provided for @lkUnlockNote.
  ///
  /// In id, this message translates to:
  /// **'Hasilnya bisa dibuka siapa saja tanpa kata sandi.'**
  String get lkUnlockNote;

  /// No description provided for @cdFront.
  ///
  /// In id, this message translates to:
  /// **'Depan'**
  String get cdFront;

  /// No description provided for @cdBack.
  ///
  /// In id, this message translates to:
  /// **'Belakang'**
  String get cdBack;

  /// No description provided for @cdHint.
  ///
  /// In id, this message translates to:
  /// **'Geser keempat titik ke sudut kartu.'**
  String get cdHint;

  /// No description provided for @cdCopies.
  ///
  /// In id, this message translates to:
  /// **'Jumlah rangkap'**
  String get cdCopies;

  /// No description provided for @cdGray.
  ///
  /// In id, this message translates to:
  /// **'Hitam putih seperti fotokopi'**
  String get cdGray;

  /// No description provided for @cdAddBack.
  ///
  /// In id, this message translates to:
  /// **'Tambah sisi belakang'**
  String get cdAddBack;

  /// No description provided for @cdPrintNote.
  ///
  /// In id, this message translates to:
  /// **'Saat mencetak, pilih ukuran 100% atau \"Actual size\" supaya ukurannya pas.'**
  String get cdPrintNote;

  /// No description provided for @cdCorner.
  ///
  /// In id, this message translates to:
  /// **'Titik sudut {number}'**
  String cdCorner(int number);

  /// No description provided for @clLayout.
  ///
  /// In id, this message translates to:
  /// **'Susunan'**
  String get clLayout;

  /// No description provided for @clGrid.
  ///
  /// In id, this message translates to:
  /// **'Kotak'**
  String get clGrid;

  /// No description provided for @clDown.
  ///
  /// In id, this message translates to:
  /// **'Memanjang ke bawah'**
  String get clDown;

  /// No description provided for @clAcross.
  ///
  /// In id, this message translates to:
  /// **'Menyamping'**
  String get clAcross;

  /// No description provided for @clShape.
  ///
  /// In id, this message translates to:
  /// **'Bentuk'**
  String get clShape;

  /// No description provided for @clGap.
  ///
  /// In id, this message translates to:
  /// **'Jarak'**
  String get clGap;

  /// No description provided for @clRound.
  ///
  /// In id, this message translates to:
  /// **'Sudut'**
  String get clRound;

  /// No description provided for @clColor.
  ///
  /// In id, this message translates to:
  /// **'Warna sela'**
  String get clColor;

  /// No description provided for @clHint.
  ///
  /// In id, this message translates to:
  /// **'Geser foto di dalam kotaknya untuk mengatur bagian yang terlihat.'**
  String get clHint;

  /// No description provided for @clOption.
  ///
  /// In id, this message translates to:
  /// **'Susunan {number}'**
  String clOption(int number);

  /// No description provided for @trStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get trStart;

  /// No description provided for @trEnd.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get trEnd;

  /// No description provided for @trLength.
  ///
  /// In id, this message translates to:
  /// **'Panjang {time}'**
  String trLength(String time);

  /// No description provided for @trMute.
  ///
  /// In id, this message translates to:
  /// **'Hilangkan suara'**
  String get trMute;

  /// No description provided for @trRange.
  ///
  /// In id, this message translates to:
  /// **'Bagian yang diambil'**
  String get trRange;

  /// No description provided for @txCopy.
  ///
  /// In id, this message translates to:
  /// **'Salin semua'**
  String get txCopy;

  /// No description provided for @txEdit.
  ///
  /// In id, this message translates to:
  /// **'Teksnya bisa kamu perbaiki di sini sebelum disimpan.'**
  String get txEdit;

  /// No description provided for @upTitle.
  ///
  /// In id, this message translates to:
  /// **'Versi {version} sudah ada'**
  String upTitle(String version);

  /// No description provided for @upBody.
  ///
  /// In id, this message translates to:
  /// **'Unduh, lalu pasang. Isi File Saya dan setelanmu tetap ada.'**
  String get upBody;

  /// No description provided for @upGet.
  ///
  /// In id, this message translates to:
  /// **'Unduh'**
  String get upGet;

  /// No description provided for @upLater.
  ///
  /// In id, this message translates to:
  /// **'Nanti'**
  String get upLater;

  /// No description provided for @upSetting.
  ///
  /// In id, this message translates to:
  /// **'Kabari kalau ada versi baru'**
  String get upSetting;

  /// No description provided for @upSettingHint.
  ///
  /// In id, this message translates to:
  /// **'Mengecek halaman rilis di GitHub paling banyak sekali sehari'**
  String get upSettingHint;

  /// No description provided for @upCheck.
  ///
  /// In id, this message translates to:
  /// **'Cek versi baru'**
  String get upCheck;

  /// No description provided for @upLatest.
  ///
  /// In id, this message translates to:
  /// **'Kamu sudah memakai versi terbaru.'**
  String get upLatest;

  /// No description provided for @upFailed.
  ///
  /// In id, this message translates to:
  /// **'Belum bisa mengecek. Periksa internetmu.'**
  String get upFailed;

  /// No description provided for @proTagline.
  ///
  /// In id, this message translates to:
  /// **'Sekali bayar, dipakai selamanya.'**
  String get proTagline;

  /// No description provided for @proActiveShort.
  ///
  /// In id, this message translates to:
  /// **'Aktif di HP ini. Terima kasih!'**
  String get proActiveShort;

  /// No description provided for @proOnce.
  ///
  /// In id, this message translates to:
  /// **'tanpa tagihan bulanan'**
  String get proOnce;

  /// No description provided for @proNoAds.
  ///
  /// In id, this message translates to:
  /// **'Tanpa iklan'**
  String get proNoAds;

  /// No description provided for @proNoAdsHint.
  ///
  /// In id, this message translates to:
  /// **'Semua tool langsung jalan, tidak perlu menunggu.'**
  String get proNoAdsHint;

  /// No description provided for @proWord.
  ///
  /// In id, this message translates to:
  /// **'PDF ke Word & Excel'**
  String get proWord;

  /// No description provided for @proWordHint.
  ///
  /// In id, this message translates to:
  /// **'Ubah sebanyak yang kamu perlu, tanpa iklan.'**
  String get proWordHint;

  /// No description provided for @proQuality.
  ///
  /// In id, this message translates to:
  /// **'Kualitas tinggi'**
  String get proQuality;

  /// No description provided for @proQualityHint.
  ///
  /// In id, this message translates to:
  /// **'Background HD, video 1080p, dan gambar 300 DPI tanpa iklan.'**
  String get proQualityHint;

  /// No description provided for @proMany.
  ///
  /// In id, this message translates to:
  /// **'Banyak file sekaligus'**
  String get proMany;

  /// No description provided for @proManyHint.
  ///
  /// In id, this message translates to:
  /// **'Sampai 20 PDF atau foto dalam sekali proses.'**
  String get proManyHint;

  /// No description provided for @proPhones.
  ///
  /// In id, this message translates to:
  /// **'Bisa dipakai di {count} HP milikmu.'**
  String proPhones(int count);

  /// No description provided for @proBuy.
  ///
  /// In id, this message translates to:
  /// **'Beli Pro'**
  String get proBuy;

  /// No description provided for @proRestore.
  ///
  /// In id, this message translates to:
  /// **'Sudah pernah beli? Pulihkan'**
  String get proRestore;

  /// No description provided for @proClosed.
  ///
  /// In id, this message translates to:
  /// **'Pembelian Pro belum dibuka. Kalau sudah punya kode, kamu tetap bisa memulihkannya.'**
  String get proClosed;

  /// No description provided for @proRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get proRetry;

  /// No description provided for @proEmail.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get proEmail;

  /// No description provided for @proEmailHint.
  ///
  /// In id, this message translates to:
  /// **'Kode Pro dikirim ke sini. Dipakai kalau kamu ganti HP.'**
  String get proEmailHint;

  /// No description provided for @proEmailBad.
  ///
  /// In id, this message translates to:
  /// **'Periksa lagi alamat emailnya.'**
  String get proEmailBad;

  /// No description provided for @proPayWith.
  ///
  /// In id, this message translates to:
  /// **'Bayar pakai'**
  String get proPayWith;

  /// No description provided for @proGroupQris.
  ///
  /// In id, this message translates to:
  /// **'QRIS'**
  String get proGroupQris;

  /// No description provided for @proQrisHint.
  ///
  /// In id, this message translates to:
  /// **'Dari aplikasi bank atau e-wallet mana pun'**
  String get proQrisHint;

  /// No description provided for @proGroupWallet.
  ///
  /// In id, this message translates to:
  /// **'E-wallet'**
  String get proGroupWallet;

  /// No description provided for @proGroupVa.
  ///
  /// In id, this message translates to:
  /// **'Transfer virtual account'**
  String get proGroupVa;

  /// No description provided for @proGroupRetail.
  ///
  /// In id, this message translates to:
  /// **'Bayar di gerai'**
  String get proGroupRetail;

  /// No description provided for @proPay.
  ///
  /// In id, this message translates to:
  /// **'Bayar {price}'**
  String proPay(String price);

  /// No description provided for @proPickMethod.
  ///
  /// In id, this message translates to:
  /// **'Pilih cara bayar dulu.'**
  String get proPickMethod;

  /// No description provided for @proWaitingTitle.
  ///
  /// In id, this message translates to:
  /// **'Menunggu pembayaran'**
  String get proWaitingTitle;

  /// No description provided for @proWaitingBody.
  ///
  /// In id, this message translates to:
  /// **'Selesaikan pembayaran lewat {method} sebelum {time}. Pro aktif sendiri begitu uangnya masuk.'**
  String proWaitingBody(String method, String time);

  /// No description provided for @proOpenPay.
  ///
  /// In id, this message translates to:
  /// **'Buka halaman bayar'**
  String get proOpenPay;

  /// No description provided for @proCheck.
  ///
  /// In id, this message translates to:
  /// **'Saya sudah bayar'**
  String get proCheck;

  /// No description provided for @proNotYet.
  ///
  /// In id, this message translates to:
  /// **'Pembayarannya belum masuk. Tunggu sebentar, lalu cek lagi.'**
  String get proNotYet;

  /// No description provided for @proChange.
  ///
  /// In id, this message translates to:
  /// **'Ganti cara bayar'**
  String get proChange;

  /// No description provided for @proExpired.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran tadi sudah ditutup. Kamu bisa mulai lagi.'**
  String get proExpired;

  /// No description provided for @proThanks.
  ///
  /// In id, this message translates to:
  /// **'Pro sudah aktif. Terima kasih!'**
  String get proThanks;

  /// No description provided for @proCode.
  ///
  /// In id, this message translates to:
  /// **'Kode Pro kamu'**
  String get proCode;

  /// No description provided for @proCodeHint.
  ///
  /// In id, this message translates to:
  /// **'Simpan kode ini. Di HP lain, pilih Pulihkan lalu masukkan {email} dan kodenya.'**
  String proCodeHint(String email);

  /// No description provided for @proCopied.
  ///
  /// In id, this message translates to:
  /// **'Kode disalin.'**
  String get proCopied;

  /// No description provided for @proRestoreTitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan Pro'**
  String get proRestoreTitle;

  /// No description provided for @proRestoreBody.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email yang dipakai saat membeli dan kode Pro kamu.'**
  String get proRestoreBody;

  /// No description provided for @proCodeField.
  ///
  /// In id, this message translates to:
  /// **'Kode Pro, contoh CTP-XXXX-XXXX-XXXX'**
  String get proCodeField;

  /// No description provided for @proRestoreDo.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan'**
  String get proRestoreDo;

  /// No description provided for @proSendCode.
  ///
  /// In id, this message translates to:
  /// **'Lupa kode? Kirim ke email'**
  String get proSendCode;

  /// No description provided for @proCodeSent.
  ///
  /// In id, this message translates to:
  /// **'Kalau email itu pernah membeli Pro, kodenya sudah dikirim.'**
  String get proCodeSent;

  /// No description provided for @proErrNetwork.
  ///
  /// In id, this message translates to:
  /// **'Belum terhubung ke fkstudio. Periksa internetmu.'**
  String get proErrNetwork;

  /// No description provided for @proErrNotFound.
  ///
  /// In id, this message translates to:
  /// **'Email atau kodenya tidak cocok. Periksa lagi keduanya.'**
  String get proErrNotFound;

  /// No description provided for @proErrDevices.
  ///
  /// In id, this message translates to:
  /// **'Pro ini sudah aktif di HP lain sampai batasnya. Hubungi fkstudio untuk memindahkannya.'**
  String get proErrDevices;

  /// No description provided for @proErrAlready.
  ///
  /// In id, this message translates to:
  /// **'Email ini sudah punya Pro. Pulihkan saja, tidak perlu bayar lagi.'**
  String get proErrAlready;

  /// No description provided for @proErrPay.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran belum bisa dibuat. Coba lagi atau pilih cara lain.'**
  String get proErrPay;

  /// No description provided for @proErrMany.
  ///
  /// In id, this message translates to:
  /// **'Terlalu sering mencoba. Tunggu satu menit.'**
  String get proErrMany;

  /// No description provided for @proErrServer.
  ///
  /// In id, this message translates to:
  /// **'Server fkstudio sedang bermasalah. Coba lagi nanti.'**
  String get proErrServer;

  /// No description provided for @toolWord.
  ///
  /// In id, this message translates to:
  /// **'PDF ke Word'**
  String get toolWord;

  /// No description provided for @toolWordTag.
  ///
  /// In id, this message translates to:
  /// **'Jadikan PDF bisa diedit lagi, lengkap dengan tabel dan gambarnya.'**
  String get toolWordTag;

  /// No description provided for @toolWordDo.
  ///
  /// In id, this message translates to:
  /// **'Ubah ke Word'**
  String get toolWordDo;

  /// No description provided for @toolWordBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun dokumen Word'**
  String get toolWordBusy;

  /// No description provided for @filesWord.
  ///
  /// In id, this message translates to:
  /// **'Word'**
  String get filesWord;

  /// No description provided for @wordScanned.
  ///
  /// In id, this message translates to:
  /// **'PDF ini hasil scan, jadi tulisannya dibaca dari gambar. Periksa lagi ejaan, angka, dan susunannya.'**
  String get wordScanned;

  /// No description provided for @adLabel.
  ///
  /// In id, this message translates to:
  /// **'Iklan'**
  String get adLabel;

  /// No description provided for @adTitle.
  ///
  /// In id, this message translates to:
  /// **'Usahamu belum punya website?'**
  String get adTitle;

  /// No description provided for @adBody.
  ///
  /// In id, this message translates to:
  /// **'Kami merancang dan membangun website yang rapi dibuka di HP maupun laptop. Harga tertera di tiap paket, dan bisa bayar DP dulu.'**
  String get adBody;

  /// No description provided for @adOpen.
  ///
  /// In id, this message translates to:
  /// **'Lihat paket website'**
  String get adOpen;

  /// No description provided for @adContinue.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get adContinue;

  /// No description provided for @adWait.
  ///
  /// In id, this message translates to:
  /// **'Lanjut dalam {seconds}'**
  String adWait(int seconds);

  /// No description provided for @adPro.
  ///
  /// In id, this message translates to:
  /// **'Hilangkan iklan dengan Pro'**
  String get adPro;

  /// No description provided for @gateTitle.
  ///
  /// In id, this message translates to:
  /// **'Ini fitur Pro'**
  String get gateTitle;

  /// No description provided for @gateBody.
  ///
  /// In id, this message translates to:
  /// **'Dengan Pro langsung jalan, selamanya. Atau tonton iklan dulu untuk memakainya sekali.'**
  String get gateBody;

  /// No description provided for @gatePro.
  ///
  /// In id, this message translates to:
  /// **'Pakai Pro'**
  String get gatePro;

  /// No description provided for @gateProHint.
  ///
  /// In id, this message translates to:
  /// **'Sekali bayar {price}, tanpa iklan selamanya'**
  String gateProHint(String price);

  /// No description provided for @gateProHintPlain.
  ///
  /// In id, this message translates to:
  /// **'Sekali bayar, tanpa iklan selamanya'**
  String get gateProHintPlain;

  /// No description provided for @gateAd.
  ///
  /// In id, this message translates to:
  /// **'Tonton iklan'**
  String get gateAd;

  /// No description provided for @gateAdHint.
  ///
  /// In id, this message translates to:
  /// **'{seconds} detik, untuk sekali pakai'**
  String gateAdHint(int seconds);

  /// No description provided for @ad2Title.
  ///
  /// In id, this message translates to:
  /// **'Pesannya mudah, dari HP juga bisa'**
  String get ad2Title;

  /// No description provided for @ad2Step1.
  ///
  /// In id, this message translates to:
  /// **'Pilih paket yang cocok'**
  String get ad2Step1;

  /// No description provided for @ad2Step2.
  ///
  /// In id, this message translates to:
  /// **'Isi nama website dan jenis usaha'**
  String get ad2Step2;

  /// No description provided for @ad2Step3.
  ///
  /// In id, this message translates to:
  /// **'Bayar DP dulu atau langsung lunas'**
  String get ad2Step3;

  /// No description provided for @ad2Step4.
  ///
  /// In id, this message translates to:
  /// **'Pantau pengerjaannya dari akunmu'**
  String get ad2Step4;

  /// No description provided for @ad3Title.
  ///
  /// In id, this message translates to:
  /// **'Butuh yang lebih khusus?'**
  String get ad3Title;

  /// No description provided for @ad3Body.
  ///
  /// In id, this message translates to:
  /// **'Sistem untuk usaha, aplikasi HP, atau website dengan fitur khusus. Ceritakan kebutuhanmu, kami bantu rancang.'**
  String get ad3Body;

  /// No description provided for @batchDo.
  ///
  /// In id, this message translates to:
  /// **'{action}, {count} file'**
  String batchDo(String action, int count);

  /// No description provided for @batchFailed.
  ///
  /// In id, this message translates to:
  /// **'{count} file tidak bisa diproses: {names}'**
  String batchFailed(int count, String names);

  /// No description provided for @ltBand.
  ///
  /// In id, this message translates to:
  /// **'Pita warna'**
  String get ltBand;

  /// No description provided for @ltBandHint.
  ///
  /// In id, this message translates to:
  /// **'Nama dan foto menonjol di bagian atas.'**
  String get ltBandHint;

  /// No description provided for @ltTimeline.
  ///
  /// In id, this message translates to:
  /// **'Garis waktu'**
  String get ltTimeline;

  /// No description provided for @ltTimelineHint.
  ///
  /// In id, this message translates to:
  /// **'Tahun di kiri, jadi perjalanan kariermu mudah diikuti.'**
  String get ltTimelineHint;

  /// No description provided for @ltClassic.
  ///
  /// In id, this message translates to:
  /// **'Klasik formal'**
  String get ltClassic;

  /// No description provided for @ltClassicHint.
  ///
  /// In id, this message translates to:
  /// **'Hitam putih dan huruf resmi, cocok untuk instansi dan perbankan.'**
  String get ltClassicHint;

  /// No description provided for @ltLetterPlain.
  ///
  /// In id, this message translates to:
  /// **'Resmi biasa'**
  String get ltLetterPlain;

  /// No description provided for @ltLetterPlainHint.
  ///
  /// In id, this message translates to:
  /// **'Bentuk yang paling umum diterima perusahaan.'**
  String get ltLetterPlainHint;

  /// No description provided for @ltModern.
  ///
  /// In id, this message translates to:
  /// **'Modern'**
  String get ltModern;

  /// No description provided for @ltModernHint.
  ///
  /// In id, this message translates to:
  /// **'Nama dan kontakmu jadi kop surat, dengan garis warna pilihanmu.'**
  String get ltModernHint;

  /// No description provided for @proLooks.
  ///
  /// In id, this message translates to:
  /// **'Tampilan CV dan surat khusus'**
  String get proLooks;

  /// No description provided for @proLooksHint.
  ///
  /// In id, this message translates to:
  /// **'Pita warna, Garis waktu, Klasik formal, dan surat Modern.'**
  String get proLooksHint;

  /// No description provided for @fbTitle.
  ///
  /// In id, this message translates to:
  /// **'Rating & masukan'**
  String get fbTitle;

  /// No description provided for @fbSettingHint.
  ///
  /// In id, this message translates to:
  /// **'Ceritakan yang kurang atau yang kamu suka'**
  String get fbSettingHint;

  /// No description provided for @fbAsk.
  ///
  /// In id, this message translates to:
  /// **'Seberapa puas kamu dengan C-⁠Tools?'**
  String get fbAsk;

  /// No description provided for @fbStarsHint.
  ///
  /// In id, this message translates to:
  /// **'Ketuk bintangnya'**
  String get fbStarsHint;

  /// No description provided for @fbStar.
  ///
  /// In id, this message translates to:
  /// **'{count} dari 5 bintang'**
  String fbStar(int count);

  /// No description provided for @fbRate1.
  ///
  /// In id, this message translates to:
  /// **'Mengecewakan'**
  String get fbRate1;

  /// No description provided for @fbRate2.
  ///
  /// In id, this message translates to:
  /// **'Kurang'**
  String get fbRate2;

  /// No description provided for @fbRate3.
  ///
  /// In id, this message translates to:
  /// **'Lumayan'**
  String get fbRate3;

  /// No description provided for @fbRate4.
  ///
  /// In id, this message translates to:
  /// **'Bagus'**
  String get fbRate4;

  /// No description provided for @fbRate5.
  ///
  /// In id, this message translates to:
  /// **'Suka sekali!'**
  String get fbRate5;

  /// No description provided for @fbKind.
  ///
  /// In id, this message translates to:
  /// **'Tentang apa?'**
  String get fbKind;

  /// No description provided for @fbProblem.
  ///
  /// In id, this message translates to:
  /// **'Ada masalah'**
  String get fbProblem;

  /// No description provided for @fbIdea.
  ///
  /// In id, this message translates to:
  /// **'Ide fitur'**
  String get fbIdea;

  /// No description provided for @fbPraise.
  ///
  /// In id, this message translates to:
  /// **'Pujian'**
  String get fbPraise;

  /// No description provided for @fbOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get fbOther;

  /// No description provided for @fbMessage.
  ///
  /// In id, this message translates to:
  /// **'Masukan kamu'**
  String get fbMessage;

  /// No description provided for @fbMessageHint.
  ///
  /// In id, this message translates to:
  /// **'Tulis apa saja. Kami baca semuanya.'**
  String get fbMessageHint;

  /// No description provided for @fbMessageProblem.
  ///
  /// In id, this message translates to:
  /// **'Apa yang terjadi, di tool apa, dan apa yang kamu harapkan?'**
  String get fbMessageProblem;

  /// No description provided for @fbEmail.
  ///
  /// In id, this message translates to:
  /// **'Email (opsional)'**
  String get fbEmail;

  /// No description provided for @fbEmailHint.
  ///
  /// In id, this message translates to:
  /// **'Isi kalau kamu ingin dibalas.'**
  String get fbEmailHint;

  /// No description provided for @fbDetails.
  ///
  /// In id, this message translates to:
  /// **'Sertakan info HP'**
  String get fbDetails;

  /// No description provided for @fbDetailsHint.
  ///
  /// In id, this message translates to:
  /// **'Tipe HP, versi Android dan aplikasi. Membantu kami mencari masalahnya. Tidak ada file yang dikirim.'**
  String get fbDetailsHint;

  /// No description provided for @fbSend.
  ///
  /// In id, this message translates to:
  /// **'Kirim'**
  String get fbSend;

  /// No description provided for @fbEmpty.
  ///
  /// In id, this message translates to:
  /// **'Pilih bintang atau tulis masukannya dulu.'**
  String get fbEmpty;

  /// No description provided for @fbThanks.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih! Masukanmu sudah kami terima.'**
  String get fbThanks;

  /// No description provided for @fbTooMany.
  ///
  /// In id, this message translates to:
  /// **'Masukan dari HP ini sudah banyak hari ini. Coba lagi besok.'**
  String get fbTooMany;

  /// No description provided for @fbCardTitle.
  ///
  /// In id, this message translates to:
  /// **'Suka C-⁠Tools?'**
  String get fbCardTitle;

  /// No description provided for @fbThanksShort.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih atas ratingnya!'**
  String get fbThanksShort;

  /// No description provided for @fbWriteMore.
  ///
  /// In id, this message translates to:
  /// **'Tulis masukan'**
  String get fbWriteMore;

  /// No description provided for @toolShorten.
  ///
  /// In id, this message translates to:
  /// **'Link pendek'**
  String get toolShorten;

  /// No description provided for @toolShortenTag.
  ///
  /// In id, this message translates to:
  /// **'Pendekkan link panjang dan lihat berapa kali diklik.'**
  String get toolShortenTag;

  /// No description provided for @lnUrl.
  ///
  /// In id, this message translates to:
  /// **'Link panjang'**
  String get lnUrl;

  /// No description provided for @lnPaste.
  ///
  /// In id, this message translates to:
  /// **'Tempel'**
  String get lnPaste;

  /// No description provided for @lnOwn.
  ///
  /// In id, this message translates to:
  /// **'Pakai nama sendiri'**
  String get lnOwn;

  /// No description provided for @lnOwnHint.
  ///
  /// In id, this message translates to:
  /// **'Misalnya fkstudio.id/s/lamaran-rani, mudah diingat dan diketik.'**
  String get lnOwnHint;

  /// No description provided for @lnAlias.
  ///
  /// In id, this message translates to:
  /// **'Nama link'**
  String get lnAlias;

  /// No description provided for @lnMake.
  ///
  /// In id, this message translates to:
  /// **'Pendekkan link'**
  String get lnMake;

  /// No description provided for @lnNote.
  ///
  /// In id, this message translates to:
  /// **'Butuh internet. Link disimpan di fkstudio.id supaya bisa dibuka siapa saja.'**
  String get lnNote;

  /// No description provided for @lnReady.
  ///
  /// In id, this message translates to:
  /// **'Link pendekmu sudah jadi'**
  String get lnReady;

  /// No description provided for @lnCopied.
  ///
  /// In id, this message translates to:
  /// **'Link disalin.'**
  String get lnCopied;

  /// No description provided for @lnQr.
  ///
  /// In id, this message translates to:
  /// **'Jadikan QR'**
  String get lnQr;

  /// No description provided for @lnMine.
  ///
  /// In id, this message translates to:
  /// **'Link kamu'**
  String get lnMine;

  /// No description provided for @lnClicks.
  ///
  /// In id, this message translates to:
  /// **'{count} klik'**
  String lnClicks(int count);

  /// No description provided for @lnRemoveTitle.
  ///
  /// In id, this message translates to:
  /// **'Matikan link ini?'**
  String get lnRemoveTitle;

  /// No description provided for @lnRemoveBody.
  ///
  /// In id, this message translates to:
  /// **'Siapa pun yang membukanya akan melihat bahwa link sudah tidak aktif.'**
  String get lnRemoveBody;

  /// No description provided for @lnEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tempel atau ketik link-nya dulu.'**
  String get lnEmpty;

  /// No description provided for @lnBadUrl.
  ///
  /// In id, this message translates to:
  /// **'Alamatnya belum benar. Contoh: https://contoh.com/halaman'**
  String get lnBadUrl;

  /// No description provided for @lnBadAlias.
  ///
  /// In id, this message translates to:
  /// **'Nama link 3 sampai 40 huruf, angka, atau tanda hubung.'**
  String get lnBadAlias;

  /// No description provided for @lnTaken.
  ///
  /// In id, this message translates to:
  /// **'Nama itu sudah dipakai. Coba nama lain.'**
  String get lnTaken;

  /// No description provided for @lnBlocked.
  ///
  /// In id, this message translates to:
  /// **'Alamat ini tidak bisa dipendekkan.'**
  String get lnBlocked;

  /// No description provided for @lnTooMany.
  ///
  /// In id, this message translates to:
  /// **'Link dari HP ini sudah banyak hari ini. Coba lagi besok.'**
  String get lnTooMany;

  /// No description provided for @lnFreeLeft.
  ///
  /// In id, this message translates to:
  /// **'Tanpa Pro: 1 link pendek per hari. Jatah hari ini masih ada.'**
  String get lnFreeLeft;

  /// No description provided for @lnFreeUsed.
  ///
  /// In id, this message translates to:
  /// **'Jatah link pendek gratis hari ini sudah terpakai. Pakai Pro untuk membuat lebih banyak, atau coba lagi besok.'**
  String get lnFreeUsed;

  /// No description provided for @lnUnlock.
  ///
  /// In id, this message translates to:
  /// **'Buat lebih banyak dengan Pro'**
  String get lnUnlock;

  /// No description provided for @proLinks.
  ///
  /// In id, this message translates to:
  /// **'Link pendek'**
  String get proLinks;

  /// No description provided for @proLinksHint.
  ///
  /// In id, this message translates to:
  /// **'Sampai 100 link sehari. Tanpa Pro hanya 1.'**
  String get proLinksHint;

  /// No description provided for @toolEdit.
  ///
  /// In id, this message translates to:
  /// **'Isi & edit PDF'**
  String get toolEdit;

  /// No description provided for @toolEditTag.
  ///
  /// In id, this message translates to:
  /// **'Tulis, centang, beri tanggal, atau isi formulir PDF langsung di HP.'**
  String get toolEditTag;

  /// No description provided for @toolEditBusy.
  ///
  /// In id, this message translates to:
  /// **'Menulis di PDF'**
  String get toolEditBusy;

  /// No description provided for @toolEditDo.
  ///
  /// In id, this message translates to:
  /// **'Simpan PDF'**
  String get toolEditDo;

  /// No description provided for @edText.
  ///
  /// In id, this message translates to:
  /// **'Teks'**
  String get edText;

  /// No description provided for @edTextHint.
  ///
  /// In id, this message translates to:
  /// **'Ketik di sini'**
  String get edTextHint;

  /// No description provided for @edPut.
  ///
  /// In id, this message translates to:
  /// **'Taruh'**
  String get edPut;

  /// No description provided for @edDate.
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get edDate;

  /// No description provided for @edCheck.
  ///
  /// In id, this message translates to:
  /// **'Centang'**
  String get edCheck;

  /// No description provided for @edCross.
  ///
  /// In id, this message translates to:
  /// **'Silang'**
  String get edCross;

  /// No description provided for @edCover.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get edCover;

  /// No description provided for @edHighlight.
  ///
  /// In id, this message translates to:
  /// **'Stabilo'**
  String get edHighlight;

  /// No description provided for @edEdit.
  ///
  /// In id, this message translates to:
  /// **'Ubah teks'**
  String get edEdit;

  /// No description provided for @edBold.
  ///
  /// In id, this message translates to:
  /// **'Tebal'**
  String get edBold;

  /// No description provided for @edSans.
  ///
  /// In id, this message translates to:
  /// **'Biasa'**
  String get edSans;

  /// No description provided for @edSerif.
  ///
  /// In id, this message translates to:
  /// **'Formal'**
  String get edSerif;

  /// No description provided for @edNote.
  ///
  /// In id, this message translates to:
  /// **'Ketuk alat di bawah, lalu geser ke tempatnya. Tarik titik biru untuk mengubah ukuran. Tutup = kotak putih untuk menutupi tulisan lama.'**
  String get edNote;

  /// No description provided for @edNone.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan tulisan, tanda, atau isi formulirnya dulu.'**
  String get edNone;

  /// No description provided for @edFormFound.
  ///
  /// In id, this message translates to:
  /// **'PDF ini punya {count} kolom isian.'**
  String edFormFound(int count);

  /// No description provided for @edFormFill.
  ///
  /// In id, this message translates to:
  /// **'Isi formulir'**
  String get edFormFill;

  /// No description provided for @edFormFilled.
  ///
  /// In id, this message translates to:
  /// **'{count} kolom terisi'**
  String edFormFilled(int count);

  /// No description provided for @edFormTitle.
  ///
  /// In id, this message translates to:
  /// **'Isi formulir'**
  String get edFormTitle;

  /// No description provided for @edFormPage.
  ///
  /// In id, this message translates to:
  /// **'Halaman {page}'**
  String edFormPage(int page);

  /// No description provided for @edFormDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get edFormDone;

  /// No description provided for @edFlatten.
  ///
  /// In id, this message translates to:
  /// **'Kunci isian'**
  String get edFlatten;

  /// No description provided for @edFlattenHint.
  ///
  /// In id, this message translates to:
  /// **'Isian jadi bagian halaman, sama di semua aplikasi PDF dan tidak terubah tanpa sengaja.'**
  String get edFlattenHint;

  /// No description provided for @edUnfilled.
  ///
  /// In id, this message translates to:
  /// **'Ada kolom formulir yang menolak isiannya. Periksa lagi hasilnya.'**
  String get edUnfilled;

  /// No description provided for @toolPapers.
  ///
  /// In id, this message translates to:
  /// **'Surat & sampul'**
  String get toolPapers;

  /// No description provided for @toolPapersTag.
  ///
  /// In id, this message translates to:
  /// **'Izin, pernyataan, kuasa, resign, sampul makalah'**
  String get toolPapersTag;

  /// No description provided for @toolPapersBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun dokumen'**
  String get toolPapersBusy;

  /// No description provided for @srLeave.
  ///
  /// In id, this message translates to:
  /// **'Surat izin'**
  String get srLeave;

  /// No description provided for @srStatement.
  ///
  /// In id, this message translates to:
  /// **'Pernyataan'**
  String get srStatement;

  /// No description provided for @srProxy.
  ///
  /// In id, this message translates to:
  /// **'Surat kuasa'**
  String get srProxy;

  /// No description provided for @srResign.
  ///
  /// In id, this message translates to:
  /// **'Pengunduran diri'**
  String get srResign;

  /// No description provided for @srCover.
  ///
  /// In id, this message translates to:
  /// **'Sampul'**
  String get srCover;

  /// No description provided for @srLeaveHint.
  ///
  /// In id, this message translates to:
  /// **'Izin tidak masuk sekolah, kuliah, atau kerja.'**
  String get srLeaveHint;

  /// No description provided for @srStatementHint.
  ///
  /// In id, this message translates to:
  /// **'Pernyataan bermeterai untuk melamar kerja, beasiswa, dan lainnya.'**
  String get srStatementHint;

  /// No description provided for @srProxyHint.
  ///
  /// In id, this message translates to:
  /// **'Minta orang lain mengurus sesuatu atas namamu.'**
  String get srProxyHint;

  /// No description provided for @srResignHint.
  ///
  /// In id, this message translates to:
  /// **'Mengundurkan diri dari pekerjaan dengan sopan.'**
  String get srResignHint;

  /// No description provided for @srCoverHint.
  ///
  /// In id, this message translates to:
  /// **'Halaman depan makalah, laporan, proposal, atau skripsi.'**
  String get srCoverHint;

  /// No description provided for @srIndonesian.
  ///
  /// In id, this message translates to:
  /// **'Isi dokumen ditulis dalam bahasa Indonesia.'**
  String get srIndonesian;

  /// No description provided for @srNik.
  ///
  /// In id, this message translates to:
  /// **'NIK (nomor KTP)'**
  String get srNik;

  /// No description provided for @srLvWho.
  ///
  /// In id, this message translates to:
  /// **'Yang izin'**
  String get srLvWho;

  /// No description provided for @srLvSelf.
  ///
  /// In id, this message translates to:
  /// **'Saya sendiri'**
  String get srLvSelf;

  /// No description provided for @srLvChild.
  ///
  /// In id, this message translates to:
  /// **'Anak saya'**
  String get srLvChild;

  /// No description provided for @srLvChildName.
  ///
  /// In id, this message translates to:
  /// **'Nama anak'**
  String get srLvChildName;

  /// No description provided for @srLvClass.
  ///
  /// In id, this message translates to:
  /// **'Kelas / jabatan'**
  String get srLvClass;

  /// No description provided for @srLvTo.
  ///
  /// In id, this message translates to:
  /// **'Ditujukan kepada'**
  String get srLvTo;

  /// No description provided for @srLvToHint.
  ///
  /// In id, this message translates to:
  /// **'Wali kelas XI IPA 2, atau Bapak/Ibu HRD'**
  String get srLvToHint;

  /// No description provided for @srLvPlace.
  ///
  /// In id, this message translates to:
  /// **'Nama sekolah / kampus / kantor'**
  String get srLvPlace;

  /// No description provided for @srLvReason.
  ///
  /// In id, this message translates to:
  /// **'Alasan'**
  String get srLvReason;

  /// No description provided for @srLvSick.
  ///
  /// In id, this message translates to:
  /// **'Sakit'**
  String get srLvSick;

  /// No description provided for @srLvFamily.
  ///
  /// In id, this message translates to:
  /// **'Keperluan keluarga'**
  String get srLvFamily;

  /// No description provided for @srLvOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get srLvOther;

  /// No description provided for @srLvOtherHint.
  ///
  /// In id, this message translates to:
  /// **'Tuliskan alasannya'**
  String get srLvOtherHint;

  /// No description provided for @srLvStart.
  ///
  /// In id, this message translates to:
  /// **'Mulai tanggal'**
  String get srLvStart;

  /// No description provided for @srLvDays.
  ///
  /// In id, this message translates to:
  /// **'Lama izin'**
  String get srLvDays;

  /// No description provided for @srStLines.
  ///
  /// In id, this message translates to:
  /// **'Isi pernyataan'**
  String get srStLines;

  /// No description provided for @srStLinesHint.
  ///
  /// In id, this message translates to:
  /// **'Satu pernyataan per baris'**
  String get srStLinesHint;

  /// No description provided for @srStQuick.
  ///
  /// In id, this message translates to:
  /// **'Tambah cepat'**
  String get srStQuick;

  /// No description provided for @srStamp.
  ///
  /// In id, this message translates to:
  /// **'Kotak meterai'**
  String get srStamp;

  /// No description provided for @srStampHint.
  ///
  /// In id, this message translates to:
  /// **'Tempel meterai 10.000 di kotak itu, lalu tanda tangan di atasnya.'**
  String get srStampHint;

  /// No description provided for @srPxWho.
  ///
  /// In id, this message translates to:
  /// **'Penerima kuasa'**
  String get srPxWho;

  /// No description provided for @srPxFor.
  ///
  /// In id, this message translates to:
  /// **'Keperluan'**
  String get srPxFor;

  /// No description provided for @srPxForHint.
  ///
  /// In id, this message translates to:
  /// **'Mengambil ijazah atas nama saya di SMA Negeri 1 Tasikmalaya'**
  String get srPxForHint;

  /// No description provided for @srRsCompany.
  ///
  /// In id, this message translates to:
  /// **'Nama perusahaan'**
  String get srRsCompany;

  /// No description provided for @srRsCity.
  ///
  /// In id, this message translates to:
  /// **'Kota perusahaan'**
  String get srRsCity;

  /// No description provided for @srRsPosition.
  ///
  /// In id, this message translates to:
  /// **'Jabatan'**
  String get srRsPosition;

  /// No description provided for @srRsLast.
  ///
  /// In id, this message translates to:
  /// **'Hari kerja terakhir'**
  String get srRsLast;

  /// No description provided for @srRsReason.
  ///
  /// In id, this message translates to:
  /// **'Alasan (boleh kosong)'**
  String get srRsReason;

  /// No description provided for @srPickDate.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal'**
  String get srPickDate;

  /// No description provided for @srCvKind.
  ///
  /// In id, this message translates to:
  /// **'Jenis'**
  String get srCvKind;

  /// No description provided for @srMakalah.
  ///
  /// In id, this message translates to:
  /// **'Makalah'**
  String get srMakalah;

  /// No description provided for @srLaporan.
  ///
  /// In id, this message translates to:
  /// **'Laporan'**
  String get srLaporan;

  /// No description provided for @srProposal.
  ///
  /// In id, this message translates to:
  /// **'Proposal'**
  String get srProposal;

  /// No description provided for @srSkripsi.
  ///
  /// In id, this message translates to:
  /// **'Skripsi'**
  String get srSkripsi;

  /// No description provided for @srTugas.
  ///
  /// In id, this message translates to:
  /// **'Tugas'**
  String get srTugas;

  /// No description provided for @srCvContent.
  ///
  /// In id, this message translates to:
  /// **'Isi sampul'**
  String get srCvContent;

  /// No description provided for @srCvTitle.
  ///
  /// In id, this message translates to:
  /// **'Judul'**
  String get srCvTitle;

  /// No description provided for @srCvCourse.
  ///
  /// In id, this message translates to:
  /// **'Mata kuliah'**
  String get srCvCourse;

  /// No description provided for @srCvLecturer.
  ///
  /// In id, this message translates to:
  /// **'Dosen pengampu / pembimbing'**
  String get srCvLecturer;

  /// No description provided for @srCvNote.
  ///
  /// In id, this message translates to:
  /// **'Keterangan di bawah judul (boleh kosong)'**
  String get srCvNote;

  /// No description provided for @srCvBy.
  ///
  /// In id, this message translates to:
  /// **'Disusun oleh'**
  String get srCvBy;

  /// No description provided for @srCvByHint.
  ///
  /// In id, this message translates to:
  /// **'Satu orang per baris, misalnya Rani Putri (2205010023)'**
  String get srCvByHint;

  /// No description provided for @srCvCampus.
  ///
  /// In id, this message translates to:
  /// **'Kampus'**
  String get srCvCampus;

  /// No description provided for @srCvLogo.
  ///
  /// In id, this message translates to:
  /// **'Logo'**
  String get srCvLogo;

  /// No description provided for @srCvLogoAdd.
  ///
  /// In id, this message translates to:
  /// **'Pilih logo'**
  String get srCvLogoAdd;

  /// No description provided for @srCvLogoRemove.
  ///
  /// In id, this message translates to:
  /// **'Hapus logo'**
  String get srCvLogoRemove;

  /// No description provided for @srCvProdi.
  ///
  /// In id, this message translates to:
  /// **'Program studi'**
  String get srCvProdi;

  /// No description provided for @srCvFaculty.
  ///
  /// In id, this message translates to:
  /// **'Fakultas'**
  String get srCvFaculty;

  /// No description provided for @srCvSchool.
  ///
  /// In id, this message translates to:
  /// **'Nama kampus / sekolah'**
  String get srCvSchool;

  /// No description provided for @srCvCity.
  ///
  /// In id, this message translates to:
  /// **'Kota'**
  String get srCvCity;

  /// No description provided for @srCvYear.
  ///
  /// In id, this message translates to:
  /// **'Tahun'**
  String get srCvYear;

  /// No description provided for @srDays.
  ///
  /// In id, this message translates to:
  /// **'{count} hari'**
  String srDays(int count);

  /// No description provided for @toolExcel.
  ///
  /// In id, this message translates to:
  /// **'PDF ke Excel'**
  String get toolExcel;

  /// No description provided for @toolExcelTag.
  ///
  /// In id, this message translates to:
  /// **'Ambil tabel dari PDF jadi file Excel yang angkanya bisa dihitung.'**
  String get toolExcelTag;

  /// No description provided for @toolExcelDo.
  ///
  /// In id, this message translates to:
  /// **'Ubah ke Excel'**
  String get toolExcelDo;

  /// No description provided for @toolExcelBusy.
  ///
  /// In id, this message translates to:
  /// **'Menyusun tabel Excel'**
  String get toolExcelBusy;

  /// No description provided for @xlSheets.
  ///
  /// In id, this message translates to:
  /// **'Susunan sheet'**
  String get xlSheets;

  /// No description provided for @xlOne.
  ///
  /// In id, this message translates to:
  /// **'Semua dalam 1 sheet'**
  String get xlOne;

  /// No description provided for @xlPages.
  ///
  /// In id, this message translates to:
  /// **'1 sheet per halaman'**
  String get xlPages;

  /// No description provided for @xlPage.
  ///
  /// In id, this message translates to:
  /// **'Halaman'**
  String get xlPage;

  /// No description provided for @xlSheet.
  ///
  /// In id, this message translates to:
  /// **'Tabel'**
  String get xlSheet;

  /// No description provided for @filesExcel.
  ///
  /// In id, this message translates to:
  /// **'Excel'**
  String get filesExcel;

  /// No description provided for @upWhatsNew.
  ///
  /// In id, this message translates to:
  /// **'Lihat yang baru'**
  String get upWhatsNew;

  /// No description provided for @newOk.
  ///
  /// In id, this message translates to:
  /// **'Oke, mengerti'**
  String get newOk;

  /// No description provided for @upNew.
  ///
  /// In id, this message translates to:
  /// **'Baru: {names}'**
  String upNew(String names);

  /// No description provided for @upNotesTitle.
  ///
  /// In id, this message translates to:
  /// **'Isi versi {version}'**
  String upNotesTitle(String version);

  /// No description provided for @newTitle.
  ///
  /// In id, this message translates to:
  /// **'Yang baru di versi {version}'**
  String newTitle(String version);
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
