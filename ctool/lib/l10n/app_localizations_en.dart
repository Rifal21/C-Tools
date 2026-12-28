// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navFiles => 'My files';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchHint => 'Search tools';

  @override
  String get searchClear => 'Clear search';

  @override
  String get recent => 'Recently used';

  @override
  String get favorites => 'Favorites';

  @override
  String get favAdd => 'Add to favorites';

  @override
  String get favRemove => 'Remove from favorites';

  @override
  String get catDocument => 'Documents & PDF';

  @override
  String get catImage => 'Photos & images';

  @override
  String searchEmpty(String query) {
    return 'No tool for \"$query\" yet';
  }

  @override
  String get searchEmptyHint =>
      'Try another word, such as compress, jpg or pages.';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Delete';

  @override
  String get toolMerge => 'Merge PDF';

  @override
  String get toolMergeTag =>
      'Join PDFs and photos into one file, in the order you want.';

  @override
  String toolMergeDo(int count) {
    return 'Merge $count files';
  }

  @override
  String get toolMergeBusy => 'Merging pages';

  @override
  String get toolSplit => 'Split PDF';

  @override
  String get toolSplitTag =>
      'Take only the pages you need, or break it into several files.';

  @override
  String get toolSplitDo => 'Split PDF';

  @override
  String get toolSplitBusy => 'Splitting pages';

  @override
  String get toolImg2Pdf => 'Image to PDF';

  @override
  String get toolImg2PdfTag => 'Turn photos into a tidy A4, F4 or Letter PDF.';

  @override
  String toolImg2PdfDo(int count) {
    return 'Make a $count-page PDF';
  }

  @override
  String get toolImg2PdfBusy => 'Laying photos onto pages';

  @override
  String get toolCompressPdf => 'Compress PDF';

  @override
  String get toolCompressPdfTag =>
      'Shrink it to fit an upload limit, such as 200 KB.';

  @override
  String get toolCompressPdfDo => 'Compress PDF';

  @override
  String get toolCompressPdfBusy => 'Shrinking pictures inside the PDF';

  @override
  String get toolPdf2Img => 'PDF to image';

  @override
  String get toolPdf2ImgTag => 'Save each page as a JPG or PNG.';

  @override
  String get toolPdf2ImgDo => 'Convert to images';

  @override
  String get toolPdf2ImgBusy => 'Rendering pages';

  @override
  String get toolOrganize => 'Organize pages';

  @override
  String get toolOrganizeTag => 'Rotate, move, duplicate or drop pages.';

  @override
  String get toolOrganizeDo => 'Save this order';

  @override
  String get toolOrganizeBusy => 'Rearranging pages';

  @override
  String get toolScan => 'Scan document';

  @override
  String get toolScanTag =>
      'Photograph paper, edges are straightened for you, and get a PDF.';

  @override
  String toolScanDo(int count) {
    return 'Make a $count-page PDF';
  }

  @override
  String get toolScanBusy => 'Assembling the scan';

  @override
  String get toolRemoveBg => 'Remove background';

  @override
  String get toolRemoveBgTag =>
      'Cut the subject out, then put it on a colour or another photo.';

  @override
  String get toolRemoveBgDo => 'Create image';

  @override
  String get toolRemoveBgBusy => 'Applying the cut-out to the full photo';

  @override
  String get toolCompressImg => 'Compress image';

  @override
  String get toolCompressImgTag =>
      'Shrink a photo to the KB size you were asked for.';

  @override
  String get toolCompressImgDo => 'Compress image';

  @override
  String get toolCompressImgBusy => 'Finding the best quality';

  @override
  String get toolResize => 'Resize & crop';

  @override
  String get toolResizeTag =>
      'Set pixels, crop to a ratio, or use a ready-made size.';

  @override
  String get toolResizeDo => 'Resize image';

  @override
  String get toolResizeBusy => 'Cropping and resizing';

  @override
  String get toolConvert => 'Convert format';

  @override
  String get toolConvertTag => 'Change to JPG, PNG, WebP, HEIC, BMP or GIF.';

  @override
  String toolConvertDo(String format) {
    return 'Convert to $format';
  }

  @override
  String get toolConvertBusy => 'Writing the new format';

  @override
  String get onDevice => 'Processed on this phone. Nothing is uploaded.';

  @override
  String get pickPdf => 'Choose PDF';

  @override
  String get pickPdfs => 'Choose PDF files';

  @override
  String get pickPhotos => 'Choose photos';

  @override
  String get pickPhoto => 'Choose photo';

  @override
  String get pickFromFiles => 'Pick from Files';

  @override
  String get takePhoto => 'Use the camera';

  @override
  String get startScan => 'Start scanning';

  @override
  String get opening => 'Opening files';

  @override
  String get addMore => 'Add';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get dragHint => 'Hold and drag to reorder';

  @override
  String removeFile(String name) {
    return 'Remove $name';
  }

  @override
  String rotateFile(String name) {
    return 'Rotate $name';
  }

  @override
  String minFiles(int count) {
    return 'Add at least $count files';
  }

  @override
  String maxFiles(int count) {
    return 'Up to $count files at a time. The rest were not added.';
  }

  @override
  String maxBytes(String size) {
    return 'The files add up to more than $size. Remove a few.';
  }

  @override
  String get passwordTitle => 'This PDF is locked';

  @override
  String passwordBody(String name) {
    return 'Enter the password for $name. It is not stored.';
  }

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordWrong => 'Wrong password. Try again.';

  @override
  String get passwordOpen => 'Unlock';

  @override
  String get passwordSkip => 'Skip this file';

  @override
  String get optName => 'Output file name';

  @override
  String get optMore => 'More options';

  @override
  String get optPageSize => 'Page size';

  @override
  String get optFit => 'Fit image';

  @override
  String get optOrientation => 'Orientation';

  @override
  String get optAuto => 'Auto';

  @override
  String get optPortrait => 'Portrait';

  @override
  String get optLandscape => 'Landscape';

  @override
  String get optMargin => 'Margin';

  @override
  String get optNone => 'None';

  @override
  String get optSmall => 'Small';

  @override
  String get optLarge => 'Large';

  @override
  String get optQuality => 'Quality';

  @override
  String get optHigh => 'High';

  @override
  String get optMedium => 'Medium';

  @override
  String get optLow => 'Low';

  @override
  String get optFormat => 'Format';

  @override
  String get optDpi => 'Sharpness';

  @override
  String get optDpiScreen => 'Screen, 96 DPI';

  @override
  String get optDpiNormal => 'General, 150 DPI';

  @override
  String get optDpiPrint => 'Print, 300 DPI';

  @override
  String get optPages => 'Pages';

  @override
  String get optAllPages => 'All pages';

  @override
  String get optSomePages => 'Choose pages';

  @override
  String get optBackground => 'Colour behind transparent areas';

  @override
  String get modeTarget => 'Target size';

  @override
  String get modeTargetHint => 'For sites that limit upload size';

  @override
  String get modeLight => 'Light';

  @override
  String get modeLightHint => 'Pictures stay sharp';

  @override
  String get modeMedium => 'Medium';

  @override
  String get modeMediumHint => 'Good for sending and reading on screen';

  @override
  String get modeStrong => 'Strong';

  @override
  String get modeStrongHint => 'Smallest, pictures visibly softer';

  @override
  String get modeQuality => 'Set quality';

  @override
  String get targetMax => 'At most';

  @override
  String get targetInvalid => 'Enter a number above 0.';

  @override
  String get rasterize => 'Turn pages into pictures';

  @override
  String get rasterizeHint =>
      'Can get much smaller, but text can no longer be selected or searched.';

  @override
  String get splitEach => 'Every page';

  @override
  String splitEachHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages become $count files',
      one: '1 page becomes 1 file',
    );
    return '$_temp0';
  }

  @override
  String get splitRanges => 'By range';

  @override
  String get splitPick => 'Choose pages';

  @override
  String get splitPickHint => 'The chosen pages become one PDF';

  @override
  String get rangesLabel => 'Page ranges';

  @override
  String get rangesHelp => 'Example 1-3, 5, 8-10. Each part becomes one file.';

  @override
  String rangesInvalid(int count) {
    return 'Write it like 1-3, 5. This file has pages 1 to $count.';
  }

  @override
  String pagesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages chosen',
      one: '1 page chosen',
    );
    return '$_temp0';
  }

  @override
  String get pagesNone => 'Choose at least one page';

  @override
  String get selectAll => 'Select all';

  @override
  String get selectNone => 'Clear';

  @override
  String pageN(int number) {
    return 'Page $number';
  }

  @override
  String get pageSelected => 'selected';

  @override
  String get orgHint => 'Tap a page to change it. Hold and drag to move it.';

  @override
  String get orgRotate => 'Rotate';

  @override
  String get orgDuplicate => 'Duplicate';

  @override
  String get orgLeft => 'Move earlier';

  @override
  String get orgRight => 'Move later';

  @override
  String get orgUndo => 'Undo';

  @override
  String get resizePixels => 'Pixels';

  @override
  String get resizePercent => 'Percent';

  @override
  String get resizePreset => 'Ready-made';

  @override
  String get resizeWidth => 'Width';

  @override
  String get resizeHeight => 'Height';

  @override
  String get resizeLock => 'Lock ratio';

  @override
  String get resizeInvalid => 'Enter 1 to 12000 pixels.';

  @override
  String resizeOut(int height, int width) {
    return 'Result $width x $height pixels';
  }

  @override
  String get cropRatio => 'Crop ratio';

  @override
  String get cropFree => 'Free';

  @override
  String get cropRotate => 'Rotate 90 degrees';

  @override
  String get cropArea => 'Crop area';

  @override
  String get presetSquare => 'Square';

  @override
  String get presetFeed => 'Portrait feed';

  @override
  String get presetStory => 'Story';

  @override
  String get presetMarket => 'Marketplace';

  @override
  String get presetWide => 'Widescreen';

  @override
  String get bgFinding => 'Finding the subject';

  @override
  String get bgWeak =>
      'The subject is hard to make out here. Tidy it with the brush below.';

  @override
  String get bgReduced => 'Photos above 12 MP are reduced to 12 MP.';

  @override
  String get bgTabBackdrop => 'Backdrop';

  @override
  String get bgTabBrush => 'Brush';

  @override
  String get bgTabEdge => 'Edge';

  @override
  String get bgTransparent => 'Transparent';

  @override
  String get bgBlur => 'Blur the original';

  @override
  String get bgPhoto => 'Photo from gallery';

  @override
  String bgColor(String name) {
    return '$name colour';
  }

  @override
  String bgGradient(String name) {
    return '$name gradient';
  }

  @override
  String get bgErase => 'Erase';

  @override
  String get bgRestore => 'Restore';

  @override
  String get bgMove => 'Move & zoom';

  @override
  String get bgBrushSize => 'Brush size';

  @override
  String get bgBrushHint => 'Use two fingers to zoom';

  @override
  String get bgUndo => 'Undo';

  @override
  String get bgRedo => 'Redo';

  @override
  String get bgSoftness => 'Edge softness';

  @override
  String get bgModel => 'Mode';

  @override
  String get bgFast => 'Fast';

  @override
  String get bgHd => 'HD';

  @override
  String get bgHdTitle => 'Download HD mode?';

  @override
  String bgHdBody(String size) {
    return '$size, once. After that it works offline. Your photo is not sent.';
  }

  @override
  String bgHdDownload(String size) {
    return 'Download $size';
  }

  @override
  String get bgHdDownloading => 'Downloading HD mode';

  @override
  String get bgDownloadPaused =>
      'The download stopped. Tap HD again to resume.';

  @override
  String get colorWhite => 'White';

  @override
  String get colorBlack => 'Black';

  @override
  String get colorRed => 'Red';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorPink => 'Pink';

  @override
  String get colorGrey => 'Grey';

  @override
  String get gradSunset => 'Sunset';

  @override
  String get gradSea => 'Sea';

  @override
  String get gradMint => 'Mint';

  @override
  String get cancelled => 'Cancelled. No files were left behind.';

  @override
  String get leaveTitle => 'Stop this job?';

  @override
  String get leaveBody => 'Your original is safe, but no result will be made.';

  @override
  String get leaveStay => 'Keep going';

  @override
  String get leaveStop => 'Stop job';

  @override
  String get doneTitle => 'Done';

  @override
  String doneSaved(int percent) {
    return '$percent% smaller';
  }

  @override
  String doneFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files ready',
      one: '1 file ready',
    );
    return '$_temp0';
  }

  @override
  String donePages(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0, $size';
  }

  @override
  String get before => 'Before';

  @override
  String get after => 'After';

  @override
  String get compareHint => 'Slide to compare';

  @override
  String get keptOriginal =>
      'This file is already as small as it gets. The compressed version came out larger, so you get the original.';

  @override
  String alreadySmall(String size) {
    return 'This file is already under $size, so it was left alone.';
  }

  @override
  String targetMissed(String size) {
    return 'Could not reach $size. This is the smallest we could make.';
  }

  @override
  String get tryRaster => 'Try turning pages into pictures';

  @override
  String get rasterized =>
      'Text in this result cannot be selected because the pages are now pictures.';

  @override
  String get reduced => 'The image was reduced to fit this phone\'s memory.';

  @override
  String get save => 'Save';

  @override
  String get saving => 'Saving';

  @override
  String get saved => 'Saved';

  @override
  String savedTo(String folder) {
    return 'Saved in $folder';
  }

  @override
  String get share => 'Share';

  @override
  String get openWith => 'Open with';

  @override
  String get rename => 'Rename';

  @override
  String get renameInvalid => 'The name cannot be empty.';

  @override
  String get preview => 'View';

  @override
  String get noApp => 'No app can open this file.';

  @override
  String get continueWith => 'Continue with';

  @override
  String get deleteResultTitle => 'Delete this result?';

  @override
  String get deleteResultBody =>
      'Copies you already saved to the phone stay there.';

  @override
  String get again => 'Do another file';

  @override
  String get privateNote =>
      'Private mode is on. This result is deleted when you leave this screen.';

  @override
  String get keptNote => 'You can also find this in My files.';

  @override
  String get errTitle => 'That did not work';

  @override
  String get errUnsupported => 'This file format is not supported yet.';

  @override
  String errCorrupt(String name) {
    return '\"$name\" cannot be read. Try another file.';
  }

  @override
  String errPassword(String name) {
    return '\"$name\" is password protected.';
  }

  @override
  String get errStorage =>
      'Not enough storage. Free up some space and try again.';

  @override
  String get errOom =>
      'The file is too big for this phone. Try a lower quality.';

  @override
  String get errNetwork => 'No internet connection. Reconnect and try again.';

  @override
  String get errOutput =>
      'This phone cannot create that format. Pick another one.';

  @override
  String get errScanner =>
      'The scanner needs an up-to-date Google Play services. You can still take photos with the camera.';

  @override
  String get errUnknown =>
      'Something failed while processing. Try again, or use another file.';

  @override
  String get errBack => 'Change settings';

  @override
  String get errRetry => 'Try again';

  @override
  String get sharedTitle => 'What should we do with this?';

  @override
  String get sharedNone => 'No tool fits this mix of files yet.';

  @override
  String interrupted(String tool) {
    return '$tool stopped because the app was closed. Your original is safe.';
  }

  @override
  String get filesAll => 'All';

  @override
  String get filesPdf => 'PDF';

  @override
  String get filesImage => 'Images';

  @override
  String get filesEmpty => 'Your first result will show up here';

  @override
  String get filesEmptyHint => 'Pick a tool on Home to begin.';

  @override
  String get filesEmptyFilter => 'Nothing of this kind yet';

  @override
  String get filesPrivate => 'Private mode is on, so results are not recorded.';

  @override
  String get filesGoHome => 'Go to Home';

  @override
  String get filesMissing => 'File not found';

  @override
  String get filesClean => 'Clear missing entries';

  @override
  String get filesLoadError => 'The history could not be opened.';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get setAppearance => 'Appearance';

  @override
  String get setTheme => 'Theme';

  @override
  String get themeSystem => 'Match phone';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get setLanguage => 'Language';

  @override
  String get langSystem => 'Match phone';

  @override
  String get setResults => 'Results';

  @override
  String get setFolder => 'Save folder';

  @override
  String get setFolderDefault => 'Download/C-Tools';

  @override
  String get setFolderAsk => 'Choose a folder first';

  @override
  String get setFolderReset => 'Use the default';

  @override
  String get setPdfQuality => 'Default document quality';

  @override
  String get setImageQuality => 'Default image quality';

  @override
  String get setRetention => 'Keep history';

  @override
  String get keep7 => '7 days';

  @override
  String get keep30 => '30 days';

  @override
  String get keepForever => 'Forever';

  @override
  String get keepPrivate => 'Private mode';

  @override
  String get keepPrivateHint =>
      'Results are not recorded and are deleted once you are done.';

  @override
  String get setPrivacy => 'Privacy & storage';

  @override
  String get setNotify => 'Progress notification';

  @override
  String get setNotifyHint => 'Shown while a long job runs in the background';

  @override
  String get setNotifyOn => 'On';

  @override
  String get setNotifyOff => 'Not allowed yet. Tap to allow.';

  @override
  String get setStats => 'Allow anonymous statistics';

  @override
  String get setStatsHint =>
      'Only tool names and error codes, never file names or contents. This version does not send any data yet.';

  @override
  String get setCache => 'Clear cache';

  @override
  String setCacheSize(String size) {
    return '$size of temporary files';
  }

  @override
  String get setCacheDone => 'Cache cleared';

  @override
  String get setWipe => 'Delete all data';

  @override
  String get setWipeHint => 'History, results, favorites and settings';

  @override
  String get setWipeTitle => 'Delete all C-Tools data?';

  @override
  String get setWipeBody =>
      'History and results you have not saved to the phone will be gone. Originals and saved copies stay.';

  @override
  String get setWipeDone => 'All data deleted';

  @override
  String get setAbout => 'About';

  @override
  String get setPolicy => 'Privacy policy';

  @override
  String get setLicenses => 'Open source licences';

  @override
  String get setSupport => 'Contact support';

  @override
  String setVersion(String version) {
    return 'Version $version';
  }

  @override
  String get onbTitle1 => 'File chores, done on your phone';

  @override
  String get onbBody1 =>
      'Merge, compress, scan and cut out backgrounds. Pick a tool, pick a file, done.';

  @override
  String get onbTitle2 => 'Your documents stay here';

  @override
  String get onbBody2 =>
      'IDs, certificates and payslips are processed on this phone. C-Tools only opens files you pick and never asks for access to all your storage.';

  @override
  String get onbTitle3 => 'Can we keep you posted?';

  @override
  String get onbBody3 =>
      'For big files, progress can show in a notification so you can switch apps. You can skip this.';

  @override
  String get onbNext => 'Continue';

  @override
  String get onbSkip => 'Skip';

  @override
  String get onbAllow => 'Allow notifications';

  @override
  String get onbStart => 'Continue without them';

  @override
  String get viewerError => 'This page cannot be shown.';

  @override
  String get catMedia => 'Video & audio';

  @override
  String get catUtility => 'Everyday tools';

  @override
  String get toolSign => 'Sign PDF';

  @override
  String get toolSignTag => 'Put your signature right on the page.';

  @override
  String get toolSignDo => 'Save PDF';

  @override
  String get toolSignBusy => 'Placing the signature';

  @override
  String get toolPassport => 'ID photo';

  @override
  String get toolPassportTag =>
      'Red or blue backdrop, exact size, ready to upload and print.';

  @override
  String get toolPassportDo => 'Make ID photo';

  @override
  String get toolPassportBusy => 'Preparing the ID photo';

  @override
  String get toolProtect => 'Protect ID card';

  @override
  String get toolProtectTag =>
      'Stamp the purpose and cover data before you send it.';

  @override
  String get toolProtectDo => 'Save the safe copy';

  @override
  String get toolProtectBusy => 'Stamping the photo';

  @override
  String get toolVideo => 'Compress video';

  @override
  String get toolVideoTag => 'Shrink a video so it sends quickly.';

  @override
  String get toolVideoDo => 'Compress video';

  @override
  String get toolVideoBusy => 'Shrinking the video';

  @override
  String get toolAudio => 'Video to audio';

  @override
  String get toolAudioTag => 'Keep only the sound from a recording or lecture.';

  @override
  String get toolAudioDo => 'Extract the sound';

  @override
  String get toolAudioBusy => 'Pulling the sound out of the video';

  @override
  String get toolAudioNote =>
      'The result is M4A, which plays on any phone and in WhatsApp.';

  @override
  String get toolQr => 'Scan & make QR';

  @override
  String get toolQrTag => 'Read QR codes and barcodes, or make your own.';

  @override
  String get toolQrBusy => 'Drawing the QR code';

  @override
  String get pickVideo => 'Choose video';

  @override
  String get videoQualityHint => 'Choose a sharpness';

  @override
  String get videoTargetHint => 'Good for WhatsApp and email';

  @override
  String get video1080 => '1080p';

  @override
  String get video1080Hint => 'Sharp on big screens';

  @override
  String get video720 => '720p';

  @override
  String get video720Hint => 'Right for phones';

  @override
  String get video480 => '480p';

  @override
  String get video480Hint => 'Smallest';

  @override
  String get errNoAudio => 'This video has no sound.';

  @override
  String get errCamera =>
      'The camera could not be opened. Close other apps that use it.';

  @override
  String get errCameraDenied =>
      'Camera access is off. Turn it on in your phone\'s app settings.';

  @override
  String get errQrLong => 'That is too long for one QR code.';

  @override
  String get errNoInk => 'No signature found. Use white paper and a dark pen.';

  @override
  String get qrScanTab => 'Scan';

  @override
  String get qrMakeTab => 'Make';

  @override
  String get qrAim => 'Point at a QR code or barcode';

  @override
  String get qrOpening => 'Opening the camera';

  @override
  String get qrTorchOn => 'Turn the light on';

  @override
  String get qrTorchOff => 'Turn the light off';

  @override
  String get qrFromPhoto => 'Read from a photo';

  @override
  String get qrNone => 'No code could be read in this photo.';

  @override
  String get qrAllowBody =>
      'The camera is only used while this screen is open. Nothing it sees is saved.';

  @override
  String get qrAllow => 'Open the camera';

  @override
  String get qrAgain => 'Scan again';

  @override
  String get qrOpenLink => 'Open link';

  @override
  String get qrCopy => 'Copy';

  @override
  String get qrCopied => 'Copied';

  @override
  String get qrCopyPassword => 'Copy password';

  @override
  String get qrKindUrl => 'Link';

  @override
  String get qrKindText => 'Text';

  @override
  String get qrKindWifi => 'Wi-Fi';

  @override
  String get qrKindWhatsapp => 'WhatsApp';

  @override
  String get qrKindPhone => 'Phone number';

  @override
  String get qrKindEmail => 'Email';

  @override
  String get qrKindContact => 'Contact';

  @override
  String get qrKindQris => 'QRIS payment';

  @override
  String get qrKindProduct => 'Product code';

  @override
  String get qrCall => 'Call';

  @override
  String get qrQrisNote =>
      'This is a payment code. Pay in your bank or wallet app, and check that the name matches.';

  @override
  String get qrLinkCare =>
      'Check the address first. Do not enter a password or OTP on a site you do not know.';

  @override
  String get qrWifiName => 'Wi-Fi name';

  @override
  String get qrWifiPassword => 'Password';

  @override
  String get qrWifiOpen => 'No password';

  @override
  String get qrFieldLink => 'Link address';

  @override
  String get qrFieldText => 'Text';

  @override
  String get qrFieldWa => 'WhatsApp number';

  @override
  String get qrFieldWaHint => 'For example 0812 3456 7890';

  @override
  String get qrFieldMessage => 'Opening message (optional)';

  @override
  String get qrFieldName => 'Name';

  @override
  String get qrFieldPhone => 'Phone number';

  @override
  String get qrFieldEmail => 'Email (optional)';

  @override
  String get qrColor => 'Code colour';

  @override
  String get qrFill => 'Fill this in to see your code';

  @override
  String get qrSave => 'Save QR';

  @override
  String get ppFinding => 'Separating the person from the backdrop';

  @override
  String get ppWeak =>
      'The person is hard to make out. Use a brighter photo, or tidy it in Remove background first.';

  @override
  String get ppHint => 'Drag and pinch to position the face';

  @override
  String get ppSize => 'Size';

  @override
  String get ppBackdrop => 'Backdrop';

  @override
  String get srMake => 'Make PDF';

  @override
  String get ppMake => 'What to make';

  @override
  String get ppDigital => 'Upload file';

  @override
  String get ppPrint => 'Print sheet';

  @override
  String get ppBoth => 'Both';

  @override
  String get ppPaper => 'Print paper';

  @override
  String get ppLimit => 'File size limit';

  @override
  String get ppNoLimit => 'No limit';

  @override
  String get ppRules =>
      'Check the colour and size rules in the official notice you are applying to.';

  @override
  String get ppReset => 'Reset position';

  @override
  String get prStamp => 'Purpose stamp';

  @override
  String get prCover => 'Cover data';

  @override
  String get prText => 'Stamp text';

  @override
  String get prUseFor => 'Used for';

  @override
  String get prJob => 'a job application';

  @override
  String get prBank => 'bank verification';

  @override
  String get prRent => 'vehicle rental';

  @override
  String get prStay => 'renting a room';

  @override
  String get prEvent => 'registration';

  @override
  String prSentence(String date, String purpose) {
    return 'Only for $purpose, $date';
  }

  @override
  String get prOpacity => 'Strength';

  @override
  String get prSize => 'Text size';

  @override
  String get prCoverHint =>
      'Drag over the photo to cover a number, address or face. Covers are solid black, because blur can be undone.';

  @override
  String get prUndo => 'Undo';

  @override
  String get prNothing => 'Write a stamp or cover some data.';

  @override
  String get prNote =>
      'A stamp helps trace misuse. It cannot guarantee to prevent it.';

  @override
  String get sgNone => 'Pick a signature, then place it on the page.';

  @override
  String get sgDraw => 'Draw new';

  @override
  String get sgPhoto => 'From paper';

  @override
  String get sgPad => 'Sign here';

  @override
  String get sgClear => 'Start over';

  @override
  String get sgUse => 'Use signature';

  @override
  String get sgBlack => 'Black';

  @override
  String get sgBlue => 'Blue';

  @override
  String get sgSaved => 'Saved signatures';

  @override
  String sgAdd(int number) {
    return 'Place signature $number';
  }

  @override
  String get sgDeleteTitle => 'Delete this signature?';

  @override
  String get sgDeleteBody => 'PDFs you already signed do not change.';

  @override
  String get sgPrev => 'Previous page';

  @override
  String get sgNext => 'Next page';

  @override
  String sgPageOf(int count, int number) {
    return '$number of $count';
  }

  @override
  String get sgMark => 'Signature on the page';

  @override
  String get sgRemove => 'Remove from page';

  @override
  String get sgBigger => 'Bigger';

  @override
  String get sgSmaller => 'Smaller';

  @override
  String get sgNote =>
      'This is a picture of a signature, not a certified electronic signature.';

  @override
  String get certBroken =>
      'This PDF had an electronic signature. It is no longer valid because the contents changed.';

  @override
  String get filesMedia => 'Video & audio';

  @override
  String get errVideo =>
      'This phone cannot process this video. Try the 480p size.';

  @override
  String get qrChat => 'Chat on WhatsApp';

  @override
  String get qrMail => 'Write email';

  @override
  String get catCareer => 'Applications & paperwork';

  @override
  String get homeAll => 'All';

  @override
  String get toolApply => 'Application bundle';

  @override
  String get toolApplyTag =>
      'Put your letter, CV, certificates and ID into one PDF that fits the portal.';

  @override
  String get toolApplyDo => 'Make the bundle';

  @override
  String get toolApplyBusy => 'Putting your application together';

  @override
  String get toolLetter => 'Letter & CV';

  @override
  String get toolLetterTag => 'Fill in a form, pick a look, get a PDF.';

  @override
  String get toolLetterBusy => 'Typing it up';

  @override
  String get toolCard => 'Print cards';

  @override
  String get toolCardTag => 'ID cards at real size on A4, front and back.';

  @override
  String get toolCardDo => 'Make the print sheet';

  @override
  String get toolCardBusy => 'Straightening the card';

  @override
  String get toolStamp => 'Numbers & watermark';

  @override
  String get toolStampTag =>
      'Page numbers and a mark such as DRAFT on every page.';

  @override
  String get toolStampDo => 'Apply to PDF';

  @override
  String get toolStampBusy => 'Writing on each page';

  @override
  String get toolLock => 'Lock PDF';

  @override
  String get toolLockTag => 'Add a password, or remove it if you know it.';

  @override
  String get toolLockDo => 'Lock PDF';

  @override
  String get toolUnlockDo => 'Save without a password';

  @override
  String get toolLockBusy => 'Setting the password';

  @override
  String get toolOcr => 'Photo to text';

  @override
  String get toolOcrTag =>
      'Copy the words out of a photo, book or scanned PDF.';

  @override
  String get toolOcrDo => 'Get the text';

  @override
  String get toolOcrBusy => 'Reading the words';

  @override
  String get toolCollage => 'Photo collage';

  @override
  String get toolCollageTag => 'Join several photos into one picture.';

  @override
  String toolCollageDo(int count) {
    return 'Join $count photos';
  }

  @override
  String get toolCollageBusy => 'Arranging the photos';

  @override
  String get toolTrim => 'Trim video';

  @override
  String get toolTrimTag => 'Keep only the part you need.';

  @override
  String get toolTrimDo => 'Trim video';

  @override
  String get toolTrimBusy => 'Trimming the video';

  @override
  String get errNoText =>
      'No text could be read. Try a brighter, straighter photo.';

  @override
  String get apLetter => 'Application letter';

  @override
  String get apCv => 'CV';

  @override
  String get apDiploma => 'Diploma';

  @override
  String get apGrades => 'Transcript';

  @override
  String get apId => 'ID card';

  @override
  String get apPhoto => 'ID photo';

  @override
  String get apPolice => 'Police record';

  @override
  String get apCerts => 'Certificates';

  @override
  String get apOther => 'Other file';

  @override
  String get apAdd => 'Add another file';

  @override
  String get apName => 'File name';

  @override
  String get apHint =>
      'Fill in only what is asked for. Hold and drag to reorder.';

  @override
  String get apEmpty => 'Empty';

  @override
  String apPick(String name) {
    return 'Fill in $name';
  }

  @override
  String get apNone => 'Fill in at least one file.';

  @override
  String get apOutput => 'Result';

  @override
  String get apOne => 'One PDF';

  @override
  String get apEach => 'One PDF each';

  @override
  String get apEachHint => 'The size limit applies to each file';

  @override
  String get apLimit => 'Size limit';

  @override
  String get apPickPdf => 'PDF';

  @override
  String get apRaster =>
      'Some pages were turned into pictures to fit. Their text can no longer be selected.';

  @override
  String get ltLetterTab => 'Letter';

  @override
  String get ltCvTab => 'CV';

  @override
  String get ltSelf => 'About you';

  @override
  String get ltName => 'Full name';

  @override
  String get ltBirth => 'Place and date of birth';

  @override
  String get ltAddress => 'Address';

  @override
  String get ltPhone => 'Phone number';

  @override
  String get ltEmail => 'Email';

  @override
  String get ltEducation => 'Highest education';

  @override
  String get ltJob => 'The vacancy';

  @override
  String get ltCompany => 'Company name';

  @override
  String get ltCompanyCity => 'Company city';

  @override
  String get ltPosition => 'Position';

  @override
  String get ltSource => 'Where you saw it';

  @override
  String get ltSourceHint => 'For example the company\'s Instagram';

  @override
  String get ltCity => 'Your city today';

  @override
  String get ltTone => 'Experience';

  @override
  String get ltFresh => 'New graduate';

  @override
  String get ltSkilled => 'Have worked before';

  @override
  String get ltAttach => 'Attachments';

  @override
  String get ltText => 'Letter text';

  @override
  String get ltOpening => 'Opening paragraph';

  @override
  String get ltBody => 'Following paragraphs';

  @override
  String get ltRewrite => 'Write it again';

  @override
  String get ltSign => 'Signature';

  @override
  String get ltSignNone => 'None';

  @override
  String get ltSignHint => 'Make a signature with Sign PDF, then use it here.';

  @override
  String get ltMakeLetter => 'Make letter';

  @override
  String get ltMakeCv => 'Make CV';

  @override
  String ltNeed(String fields) {
    return 'Fill in $fields first.';
  }

  @override
  String get ltHeadline => 'Profession or major';

  @override
  String get ltSummary => 'Summary';

  @override
  String get ltSummaryHint =>
      'Two or three sentences about your skills and goals';

  @override
  String get ltWork => 'Work experience';

  @override
  String get ltRole => 'Role';

  @override
  String get ltPlace => 'Company or organisation';

  @override
  String get ltPeriod => 'Period';

  @override
  String get ltPeriodHint => '2023 - now';

  @override
  String get ltDuties => 'Duties and results, one per line';

  @override
  String get ltSchool => 'Education';

  @override
  String get ltSchoolName => 'School or university';

  @override
  String get ltMajor => 'Major';

  @override
  String get ltNotes => 'Notes, one per line';

  @override
  String get ltSkills => 'Skills';

  @override
  String get ltSkillsHint => 'Separate with commas';

  @override
  String get ltLanguages => 'Languages';

  @override
  String get ltCertificates => 'Certificates & training, one per line';

  @override
  String get ltAddItem => 'Add';

  @override
  String get ltRemoveItem => 'Remove this entry';

  @override
  String get ltLook => 'Look';

  @override
  String get ltPlain => 'Clean, one column';

  @override
  String get ltPlainHint => 'Safest for portals that read CVs automatically';

  @override
  String get ltSide => 'Two columns with colour';

  @override
  String get ltSideHint => 'Good when a person will read it';

  @override
  String get ltAccent => 'Colour';

  @override
  String get ltPhoto => 'Photo on the CV';

  @override
  String get ltPhotoAdd => 'Choose photo';

  @override
  String get ltPhotoRemove => 'Remove photo';

  @override
  String get ltSaved =>
      'What you type is kept on this phone so you need not type it again.';

  @override
  String get ltContact => 'Contact';

  @override
  String get stNumbers => 'Page numbers';

  @override
  String get stFormat => 'Number style';

  @override
  String get stPageWord => 'Page 1';

  @override
  String get stPosition => 'Position';

  @override
  String get stBottomCenter => 'Bottom centre';

  @override
  String get stBottomRight => 'Bottom right';

  @override
  String get stTopRight => 'Top right';

  @override
  String get stFrom => 'Start at page';

  @override
  String get stFirst => 'First number';

  @override
  String get stMark => 'Watermark';

  @override
  String get stMarkHint => 'For example DRAFT or your name';

  @override
  String get stDiagonal => 'Diagonal';

  @override
  String get stFlat => 'Flat';

  @override
  String get stStrength => 'Strength';

  @override
  String get stNothing => 'Turn on page numbers or write a watermark.';

  @override
  String stRange(int count) {
    return 'Enter a page from 1 to $count.';
  }

  @override
  String get lkNew => 'New password';

  @override
  String get lkAgain => 'Repeat password';

  @override
  String get lkEmpty => 'Enter a password.';

  @override
  String get lkDiffer => 'The two passwords do not match.';

  @override
  String get lkWarn =>
      'Write the password down. We do not keep it, so it cannot be recovered.';

  @override
  String get lkModeLock => 'Add password';

  @override
  String get lkModeUnlock => 'Remove password';

  @override
  String get lkUnlockNote =>
      'Anyone will be able to open the result without a password.';

  @override
  String get cdFront => 'Front';

  @override
  String get cdBack => 'Back';

  @override
  String get cdHint => 'Drag the four dots to the corners of the card.';

  @override
  String get cdCopies => 'Copies';

  @override
  String get cdGray => 'Black and white, like a photocopy';

  @override
  String get cdAddBack => 'Add the back';

  @override
  String get cdPrintNote =>
      'When printing, choose 100% or \"Actual size\" so the size comes out right.';

  @override
  String cdCorner(int number) {
    return 'Corner $number';
  }

  @override
  String get clLayout => 'Layout';

  @override
  String get clGrid => 'Grid';

  @override
  String get clDown => 'Stacked';

  @override
  String get clAcross => 'Side by side';

  @override
  String get clShape => 'Shape';

  @override
  String get clGap => 'Spacing';

  @override
  String get clRound => 'Corners';

  @override
  String get clColor => 'Gap colour';

  @override
  String get clHint => 'Drag a photo inside its box to choose what shows.';

  @override
  String clOption(int number) {
    return 'Layout $number';
  }

  @override
  String get trStart => 'Start';

  @override
  String get trEnd => 'End';

  @override
  String trLength(String time) {
    return 'Length $time';
  }

  @override
  String get trMute => 'Remove the sound';

  @override
  String get trRange => 'The part to keep';

  @override
  String get txCopy => 'Copy all';

  @override
  String get txEdit => 'You can correct the text here before saving it.';

  @override
  String upTitle(String version) {
    return 'Version $version is out';
  }

  @override
  String get upBody =>
      'Download it, then install. My files and your settings stay.';

  @override
  String get upGet => 'Download';

  @override
  String get upLater => 'Later';

  @override
  String get upSetting => 'Tell me about new versions';

  @override
  String get upSettingHint =>
      'Checks the release page on GitHub at most once a day';

  @override
  String get upCheck => 'Check for a new version';

  @override
  String get upLatest => 'You have the latest version.';

  @override
  String get upFailed => 'Could not check. Look at your connection.';

  @override
  String get proTagline => 'Pay once, keep it forever.';

  @override
  String get proActiveShort => 'Active on this phone. Thank you!';

  @override
  String get proOnce => 'no monthly bill';

  @override
  String get proNoAds => 'No ads';

  @override
  String get proNoAdsHint => 'Every tool starts right away, no waiting.';

  @override
  String get proWord => 'PDF to Word & Excel';

  @override
  String get proWordHint => 'Convert as many as you need, without ads.';

  @override
  String get proQuality => 'High quality';

  @override
  String get proQualityHint =>
      'HD background, 1080p video and 300 DPI images without ads.';

  @override
  String get proMany => 'Many files at once';

  @override
  String get proManyHint => 'Up to 20 PDFs or photos in one go.';

  @override
  String proPhones(int count) {
    return 'Works on $count of your phones.';
  }

  @override
  String get proBuy => 'Get Pro';

  @override
  String get proRestore => 'Already bought it? Restore';

  @override
  String get proClosed =>
      'Pro is not on sale yet. If you already have a code, you can still restore it.';

  @override
  String get proRetry => 'Try again';

  @override
  String get proEmail => 'Email';

  @override
  String get proEmailHint =>
      'Your Pro code goes here. You need it when you change phones.';

  @override
  String get proEmailBad => 'Check the email address.';

  @override
  String get proPayWith => 'Pay with';

  @override
  String get proGroupQris => 'QRIS';

  @override
  String get proQrisHint => 'From any bank or e-wallet app';

  @override
  String get proGroupWallet => 'E-wallet';

  @override
  String get proGroupVa => 'Virtual account transfer';

  @override
  String get proGroupRetail => 'Pay at a store';

  @override
  String proPay(String price) {
    return 'Pay $price';
  }

  @override
  String get proPickMethod => 'Choose how to pay first.';

  @override
  String get proWaitingTitle => 'Waiting for payment';

  @override
  String proWaitingBody(String method, String time) {
    return 'Finish paying with $method before $time. Pro turns on by itself once the money arrives.';
  }

  @override
  String get proOpenPay => 'Open payment page';

  @override
  String get proCheck => 'I have paid';

  @override
  String get proNotYet =>
      'The payment has not arrived yet. Wait a moment, then check again.';

  @override
  String get proChange => 'Pay another way';

  @override
  String get proExpired => 'That payment has closed. You can start again.';

  @override
  String get proThanks => 'Pro is active. Thank you!';

  @override
  String get proCode => 'Your Pro code';

  @override
  String proCodeHint(String email) {
    return 'Keep this code. On another phone, choose Restore and enter $email with the code.';
  }

  @override
  String get proCopied => 'Code copied.';

  @override
  String get proRestoreTitle => 'Restore Pro';

  @override
  String get proRestoreBody =>
      'Enter the email you bought with and your Pro code.';

  @override
  String get proCodeField => 'Pro code, like CTP-XXXX-XXXX-XXXX';

  @override
  String get proRestoreDo => 'Restore';

  @override
  String get proSendCode => 'Forgot the code? Email it';

  @override
  String get proCodeSent =>
      'If that email ever bought Pro, the code is on its way.';

  @override
  String get proErrNetwork => 'Could not reach fkstudio. Check your internet.';

  @override
  String get proErrNotFound => 'The email or code does not match. Check both.';

  @override
  String get proErrDevices =>
      'This Pro is already active on as many phones as it allows. Contact fkstudio to move it.';

  @override
  String get proErrAlready =>
      'This email already has Pro. Restore it, no need to pay again.';

  @override
  String get proErrPay =>
      'The payment could not be created. Try again or pay another way.';

  @override
  String get proErrMany => 'Too many tries. Wait a minute.';

  @override
  String get proErrServer =>
      'The fkstudio server has a problem. Try again later.';

  @override
  String get toolWord => 'PDF to Word';

  @override
  String get toolWordTag =>
      'Make a PDF editable again, tables and pictures included.';

  @override
  String get toolWordDo => 'Convert to Word';

  @override
  String get toolWordBusy => 'Building the Word file';

  @override
  String get filesWord => 'Word';

  @override
  String get wordScanned =>
      'This PDF is a scan, so the words were read off the picture. Check spelling, numbers and layout.';

  @override
  String get adLabel => 'Ad';

  @override
  String get adTitle => 'No website for your business yet?';

  @override
  String get adBody =>
      'We design and build websites that look right on phones and laptops. Every package shows its price, and you can start with a down payment.';

  @override
  String get adOpen => 'See website packages';

  @override
  String get adContinue => 'Continue';

  @override
  String adWait(int seconds) {
    return 'Continue in $seconds';
  }

  @override
  String get adPro => 'Remove ads with Pro';

  @override
  String get gateTitle => 'This is a Pro feature';

  @override
  String get gateBody =>
      'With Pro it starts right away, for good. Or watch an ad to use it once.';

  @override
  String get gatePro => 'Get Pro';

  @override
  String gateProHint(String price) {
    return 'Pay $price once, no ads ever';
  }

  @override
  String get gateProHintPlain => 'Pay once, no ads ever';

  @override
  String get gateAd => 'Watch an ad';

  @override
  String gateAdHint(int seconds) {
    return '$seconds seconds, for one use';
  }

  @override
  String get ad2Title => 'Easy to order, even from your phone';

  @override
  String get ad2Step1 => 'Pick a package that fits';

  @override
  String get ad2Step2 => 'Enter the site name and type of business';

  @override
  String get ad2Step3 => 'Pay a down payment or the full price';

  @override
  String get ad2Step4 => 'Follow the progress from your account';

  @override
  String get ad3Title => 'Need something more specific?';

  @override
  String get ad3Body =>
      'Business systems, mobile apps, or a website with special features. Tell us what you need and we will plan it with you.';

  @override
  String batchDo(String action, int count) {
    return '$action, $count files';
  }

  @override
  String batchFailed(int count, String names) {
    return '$count could not be processed: $names';
  }

  @override
  String get ltBand => 'Colour band';

  @override
  String get ltBandHint => 'Name and photo stand out at the top.';

  @override
  String get ltTimeline => 'Timeline';

  @override
  String get ltTimelineHint =>
      'Years on the left, so your career is easy to follow.';

  @override
  String get ltClassic => 'Formal classic';

  @override
  String get ltClassicHint =>
      'Black on white in a formal typeface, for government offices and banks.';

  @override
  String get ltLetterPlain => 'Standard';

  @override
  String get ltLetterPlainHint => 'The form most companies expect.';

  @override
  String get ltModern => 'Modern';

  @override
  String get ltModernHint =>
      'Your name and contacts become a letterhead, with a bar in your colour.';

  @override
  String get proLooks => 'Extra CV and letter looks';

  @override
  String get proLooksHint =>
      'Colour band, Timeline, Formal classic and the Modern letter.';

  @override
  String get fbTitle => 'Rating & feedback';

  @override
  String get fbSettingHint => 'Tell us what is missing or what you like';

  @override
  String get fbAsk => 'How happy are you with C-⁠Tools?';

  @override
  String get fbStarsHint => 'Tap the stars';

  @override
  String fbStar(int count) {
    return '$count of 5 stars';
  }

  @override
  String get fbRate1 => 'Disappointing';

  @override
  String get fbRate2 => 'Not great';

  @override
  String get fbRate3 => 'Okay';

  @override
  String get fbRate4 => 'Good';

  @override
  String get fbRate5 => 'Love it!';

  @override
  String get fbKind => 'What is it about?';

  @override
  String get fbProblem => 'A problem';

  @override
  String get fbIdea => 'A feature idea';

  @override
  String get fbPraise => 'Praise';

  @override
  String get fbOther => 'Something else';

  @override
  String get fbMessage => 'Your feedback';

  @override
  String get fbMessageHint => 'Write anything. We read all of it.';

  @override
  String get fbMessageProblem =>
      'What happened, in which tool, and what did you expect?';

  @override
  String get fbEmail => 'Email (optional)';

  @override
  String get fbEmailHint => 'Fill this in if you would like a reply.';

  @override
  String get fbDetails => 'Include phone details';

  @override
  String get fbDetailsHint =>
      'Phone model, Android and app version. Helps us find the problem. No files are sent.';

  @override
  String get fbSend => 'Send';

  @override
  String get fbEmpty => 'Pick a star or write something first.';

  @override
  String get fbThanks => 'Thank you! We got your feedback.';

  @override
  String get fbTooMany =>
      'This phone has sent a lot today. Try again tomorrow.';

  @override
  String get fbCardTitle => 'Enjoying C-⁠Tools?';

  @override
  String get fbThanksShort => 'Thanks for the rating!';

  @override
  String get fbWriteMore => 'Write more';

  @override
  String get toolShorten => 'Short link';

  @override
  String get toolShortenTag =>
      'Shorten a long link and see how often it is opened.';

  @override
  String get lnUrl => 'Long link';

  @override
  String get lnPaste => 'Paste';

  @override
  String get lnOwn => 'Choose the name';

  @override
  String get lnOwnHint =>
      'For example fkstudio.id/s/lamaran-rani, easy to remember and type.';

  @override
  String get lnAlias => 'Link name';

  @override
  String get lnMake => 'Shorten link';

  @override
  String get lnNote =>
      'Needs internet. Links are kept on fkstudio.id so anyone can open them.';

  @override
  String get lnReady => 'Your short link is ready';

  @override
  String get lnCopied => 'Link copied.';

  @override
  String get lnQr => 'Make a QR';

  @override
  String get lnMine => 'Your links';

  @override
  String lnClicks(int count) {
    return '$count clicks';
  }

  @override
  String get lnRemoveTitle => 'Turn this link off?';

  @override
  String get lnRemoveBody =>
      'Anyone who opens it will see that it is no longer active.';

  @override
  String get lnEmpty => 'Paste or type the link first.';

  @override
  String get lnBadUrl =>
      'That address is not right. For example: https://example.com/page';

  @override
  String get lnBadAlias => 'Link names are 3 to 40 letters, digits or hyphens.';

  @override
  String get lnTaken => 'That name is taken. Try another.';

  @override
  String get lnBlocked => 'This address cannot be shortened.';

  @override
  String get lnTooMany =>
      'This phone has made many links today. Try again tomorrow.';

  @override
  String get lnFreeLeft =>
      'Without Pro: 1 short link a day. Today\'s is still free.';

  @override
  String get lnFreeUsed =>
      'Today\'s free short link is used. Get Pro to make more, or try again tomorrow.';

  @override
  String get lnUnlock => 'Make more with Pro';

  @override
  String get proLinks => 'Short links';

  @override
  String get proLinksHint => 'Up to 100 links a day. Without Pro, only 1.';

  @override
  String get toolEdit => 'Fill & edit PDF';

  @override
  String get toolEditTag =>
      'Type, tick, date or fill in a PDF form right on your phone.';

  @override
  String get toolEditBusy => 'Writing on the PDF';

  @override
  String get toolEditDo => 'Save PDF';

  @override
  String get edText => 'Text';

  @override
  String get edTextHint => 'Type here';

  @override
  String get edPut => 'Place';

  @override
  String get edDate => 'Date';

  @override
  String get edCheck => 'Tick';

  @override
  String get edCross => 'Cross';

  @override
  String get edCover => 'Cover';

  @override
  String get edHighlight => 'Highlight';

  @override
  String get edEdit => 'Edit text';

  @override
  String get edBold => 'Bold';

  @override
  String get edSans => 'Plain';

  @override
  String get edSerif => 'Formal';

  @override
  String get edNote =>
      'Tap a tool below, then drag it into place. Pull the blue dot to resize. Cover is a white box that hides old text.';

  @override
  String get edNone => 'Add text, a mark, or fill in the form first.';

  @override
  String edFormFound(int count) {
    return 'This PDF has $count fill-in fields.';
  }

  @override
  String get edFormFill => 'Fill in the form';

  @override
  String edFormFilled(int count) {
    return '$count fields filled';
  }

  @override
  String get edFormTitle => 'Fill in the form';

  @override
  String edFormPage(int page) {
    return 'Page $page';
  }

  @override
  String get edFormDone => 'Done';

  @override
  String get edFlatten => 'Lock the answers';

  @override
  String get edFlattenHint =>
      'Answers become part of the page, the same in every PDF app, and cannot change by accident.';

  @override
  String get edUnfilled =>
      'Some form fields refused their answer. Check the result.';

  @override
  String get toolPapers => 'Letters & covers';

  @override
  String get toolPapersTag =>
      'Leave, statement, proxy, resignation, cover pages';

  @override
  String get toolPapersBusy => 'Putting it together';

  @override
  String get srLeave => 'Leave letter';

  @override
  String get srStatement => 'Statement';

  @override
  String get srProxy => 'Power of attorney';

  @override
  String get srResign => 'Resignation';

  @override
  String get srCover => 'Cover page';

  @override
  String get srLeaveHint => 'Absence from school, campus or work.';

  @override
  String get srStatementHint =>
      'A stamped statement for job and scholarship applications.';

  @override
  String get srProxyHint =>
      'Let someone else take care of something in your name.';

  @override
  String get srResignHint => 'Leave a job politely.';

  @override
  String get srCoverHint =>
      'The front page of a paper, report, proposal or thesis.';

  @override
  String get srIndonesian =>
      'The document itself is written in Indonesian, as offices and campuses expect.';

  @override
  String get srNik => 'NIK (ID card number)';

  @override
  String get srLvWho => 'Who is absent';

  @override
  String get srLvSelf => 'Me';

  @override
  String get srLvChild => 'My child';

  @override
  String get srLvChildName => 'Child\'s name';

  @override
  String get srLvClass => 'Class / position';

  @override
  String get srLvTo => 'Addressed to';

  @override
  String get srLvToHint => 'Form teacher of XI IPA 2, or the HR manager';

  @override
  String get srLvPlace => 'School, campus or office';

  @override
  String get srLvReason => 'Reason';

  @override
  String get srLvSick => 'Ill';

  @override
  String get srLvFamily => 'Family matters';

  @override
  String get srLvOther => 'Other';

  @override
  String get srLvOtherHint => 'Write the reason';

  @override
  String get srLvStart => 'From';

  @override
  String get srLvDays => 'How long';

  @override
  String get srStLines => 'What you declare';

  @override
  String get srStLinesHint => 'One statement per line';

  @override
  String get srStQuick => 'Quick add';

  @override
  String get srStamp => 'Duty stamp box';

  @override
  String get srStampHint =>
      'Stick a Rp10,000 duty stamp in the box, then sign over it.';

  @override
  String get srPxWho => 'Person you authorise';

  @override
  String get srPxFor => 'For what';

  @override
  String get srPxForHint => 'Collecting my diploma at SMA Negeri 1 Tasikmalaya';

  @override
  String get srRsCompany => 'Company';

  @override
  String get srRsCity => 'Company\'s city';

  @override
  String get srRsPosition => 'Position';

  @override
  String get srRsLast => 'Last working day';

  @override
  String get srRsReason => 'Reason (optional)';

  @override
  String get srPickDate => 'Pick a date';

  @override
  String get srCvKind => 'Type';

  @override
  String get srMakalah => 'Paper';

  @override
  String get srLaporan => 'Report';

  @override
  String get srProposal => 'Proposal';

  @override
  String get srSkripsi => 'Thesis';

  @override
  String get srTugas => 'Assignment';

  @override
  String get srCvContent => 'On the cover';

  @override
  String get srCvTitle => 'Title';

  @override
  String get srCvCourse => 'Course';

  @override
  String get srCvLecturer => 'Lecturer or supervisor';

  @override
  String get srCvNote => 'Line under the title (optional)';

  @override
  String get srCvBy => 'Written by';

  @override
  String get srCvByHint => 'One person per line, e.g. Rani Putri (2205010023)';

  @override
  String get srCvCampus => 'Campus';

  @override
  String get srCvLogo => 'Logo';

  @override
  String get srCvLogoAdd => 'Choose a logo';

  @override
  String get srCvLogoRemove => 'Remove logo';

  @override
  String get srCvProdi => 'Study programme';

  @override
  String get srCvFaculty => 'Faculty';

  @override
  String get srCvSchool => 'Campus or school';

  @override
  String get srCvCity => 'City';

  @override
  String get srCvYear => 'Year';

  @override
  String srDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get toolExcel => 'PDF to Excel';

  @override
  String get toolExcelTag =>
      'Turn the tables in a PDF into an Excel file you can calculate with.';

  @override
  String get toolExcelDo => 'Convert to Excel';

  @override
  String get toolExcelBusy => 'Building the Excel file';

  @override
  String get xlSheets => 'Sheets';

  @override
  String get xlOne => 'All on one sheet';

  @override
  String get xlPages => 'One sheet per page';

  @override
  String get xlPage => 'Page';

  @override
  String get xlSheet => 'Table';

  @override
  String get filesExcel => 'Excel';

  @override
  String get upWhatsNew => 'See what\'s new';

  @override
  String get newOk => 'Got it';

  @override
  String upNew(String names) {
    return 'New: $names';
  }

  @override
  String upNotesTitle(String version) {
    return 'In version $version';
  }

  @override
  String newTitle(String version) {
    return 'New in version $version';
  }
}
