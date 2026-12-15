import '../core/flags.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import 'tool.dart';

const _pdf = {FileKind.pdf};
const _image = {FileKind.image};

final _pageOptions = [
  ChoiceOption(
    key: 'page_size',
    label: (l) => l.optPageSize,
    initial: 'a4',
    values: [('a4', (_) => 'A4'), ('f4', (_) => 'F4 / Folio'), ('letter', (_) => 'Letter'), ('fit', (l) => l.optFit)],
  ),
  ChoiceOption(
    key: 'orientation',
    label: (l) => l.optOrientation,
    initial: 'auto',
    values: [('auto', (l) => l.optAuto), ('portrait', (l) => l.optPortrait), ('landscape', (l) => l.optLandscape)],
    visible: (o) => o['page_size'] != 'fit',
  ),
  ChoiceOption(
    key: 'margin',
    label: (l) => l.optMargin,
    initial: 'none',
    values: [('none', (l) => l.optNone), ('small', (l) => l.optSmall), ('large', (l) => l.optLarge)],
  ),
  ChoiceOption(
    key: 'quality',
    label: (l) => l.optQuality,
    initial: 'medium',
    values: [('high', (l) => l.optHigh), ('medium', (l) => l.optMedium), ('low', (l) => l.optLow)],
  ),
];

/// Adding a tool: one entry here, one line in Jobs.kt, its strings, and a panel if it needs one.
final List<Tool> allTools = [
  Tool(
    id: 'doc.compress_pdf',
    category: ToolCategory.document,
    glyph: GlyphKind.compressPdf,
    color: Hue.tomato,
    tile: TileSize.tall,
    title: (l) => l.toolCompressPdf,
    tagline: (l) => l.toolCompressPdfTag,
    busy: (l) => l.toolCompressPdfBusy,
    action: (l, _, _) => l.toolCompressPdfDo,
    keywords: ['kompres', 'kecilkan', 'perkecil', 'ukuran', 'kb', 'mb', 'compress', 'shrink', 'reduce', 'size', 'portal', 'cpns'],
    inputs: _pdf,
    outputs: _pdf,
    chainTo: ['doc.merge_pdf', 'doc.split_pdf', 'doc.pdf_to_image'],
  ),
  Tool(
    id: 'doc.merge_pdf',
    category: ToolCategory.document,
    glyph: GlyphKind.merge,
    color: Hue.sky,
    tile: TileSize.small,
    title: (l) => l.toolMerge,
    tagline: (l) => l.toolMergeTag,
    busy: (l) => l.toolMergeBusy,
    action: (l, n, _) => l.toolMergeDo(n),
    keywords: ['gabung', 'satukan', 'gabungkan', 'merge', 'combine', 'join'],
    inputs: {FileKind.pdf, FileKind.image},
    outputs: _pdf,
    min: 2,
    maxFree: 10,
    maxPro: 50,
    chainTo: ['doc.compress_pdf', 'doc.organize_pdf', 'doc.split_pdf'],
  ),
  Tool(
    id: 'doc.image_to_pdf',
    category: ToolCategory.document,
    glyph: GlyphKind.imageToPdf,
    color: Hue.leaf,
    tile: TileSize.tall,
    title: (l) => l.toolImg2Pdf,
    tagline: (l) => l.toolImg2PdfTag,
    busy: (l) => l.toolImg2PdfBusy,
    action: (l, n, _) => l.toolImg2PdfDo(n),
    keywords: ['jpg', 'jpeg', 'png', 'heic', 'foto', 'gambar', 'photo', 'image', 'picture', 'ktp', 'ijazah', 'f4', 'a4'],
    inputs: _image,
    outputs: _pdf,
    maxFree: 50,
    maxPro: 50,
    maxBytesFree: 500 << 20,
    options: _pageOptions,
    chainTo: ['doc.compress_pdf', 'doc.merge_pdf', 'doc.organize_pdf'],
  ),
  Tool(
    id: 'doc.split_pdf',
    category: ToolCategory.document,
    glyph: GlyphKind.split,
    color: Hue.aqua,
    tile: TileSize.small,
    title: (l) => l.toolSplit,
    tagline: (l) => l.toolSplitTag,
    busy: (l) => l.toolSplitBusy,
    action: (l, _, _) => l.toolSplitDo,
    keywords: ['pisah', 'pecah', 'ekstrak', 'ambil halaman', 'split', 'extract', 'separate'],
    inputs: _pdf,
    outputs: _pdf,
    multipleOutputs: true,
    chainTo: ['doc.compress_pdf', 'doc.merge_pdf', 'doc.pdf_to_image'],
  ),
  Tool(
    id: 'doc.pdf_to_image',
    category: ToolCategory.document,
    glyph: GlyphKind.pdfToImage,
    color: Hue.sky,
    tile: TileSize.small,
    title: (l) => l.toolPdf2Img,
    tagline: (l) => l.toolPdf2ImgTag,
    busy: (l) => l.toolPdf2ImgBusy,
    action: (l, _, _) => l.toolPdf2ImgDo,
    keywords: ['pdf ke jpg', 'jpg', 'png', 'gambar', 'image', 'foto', 'dpi', 'export'],
    inputs: _pdf,
    outputs: _image,
    multipleOutputs: true,
    options: [
      ChoiceOption(
        key: 'format',
        label: (l) => l.optFormat,
        initial: 'jpg',
        values: [('jpg', (_) => 'JPG'), ('png', (_) => 'PNG')],
      ),
      ChoiceOption(
        key: 'dpi',
        label: (l) => l.optDpi,
        initial: '150',
        values: [('96', (l) => l.optDpiScreen), ('150', (l) => l.optDpiNormal), ('300', (l) => l.optDpiPrint)],
      ),
    ],
    chainTo: ['img.compress', 'img.resize', 'img.convert', 'doc.image_to_pdf'],
  ),
  Tool(
    id: 'doc.organize_pdf',
    category: ToolCategory.document,
    glyph: GlyphKind.organize,
    color: Hue.pink,
    tile: TileSize.small,
    title: (l) => l.toolOrganize,
    tagline: (l) => l.toolOrganizeTag,
    busy: (l) => l.toolOrganizeBusy,
    action: (l, _, _) => l.toolOrganizeDo,
    keywords: ['atur', 'putar', 'urutkan', 'hapus halaman', 'duplikat', 'rotate', 'reorder', 'delete page', 'organize'],
    inputs: _pdf,
    outputs: _pdf,
    chainTo: ['doc.compress_pdf', 'doc.merge_pdf', 'doc.split_pdf'],
  ),
  Tool(
    id: 'doc.scan',
    category: ToolCategory.document,
    glyph: GlyphKind.scan,
    color: Hue.sun,
    tile: TileSize.wide,
    title: (l) => l.toolScan,
    tagline: (l) => l.toolScanTag,
    busy: (l) => l.toolScanBusy,
    action: (l, n, _) => l.toolScanDo(n),
    keywords: ['scan', 'pindai', 'kamera', 'camera', 'scanner', 'dokumen', 'document'],
    inputs: _image,
    outputs: _pdf,
    maxFree: 50,
    maxPro: 50,
    maxBytesFree: 500 << 20,
    source: ToolSource.scanner,
    options: _pageOptions,
    chainTo: ['doc.compress_pdf', 'doc.merge_pdf', 'doc.organize_pdf'],
  ),
  Tool(
    id: 'img.remove_bg',
    category: ToolCategory.image,
    glyph: GlyphKind.removeBg,
    color: Hue.pink,
    tile: TileSize.wide,
    title: (l) => l.toolRemoveBg,
    tagline: (l) => l.toolRemoveBgTag,
    busy: (l) => l.toolRemoveBgBusy,
    action: (l, _, _) => l.toolRemoveBgDo,
    keywords: [
      'hapus latar',
      'background',
      'transparan',
      'produk',
      'remove',
      'cutout',
      'transparent',
      'latar merah',
      'latar biru',
    ],
    inputs: _image,
    outputs: _image,
    chainTo: ['img.resize', 'img.compress', 'img.convert', 'doc.image_to_pdf'],
  ),
  Tool(
    id: 'img.compress',
    category: ToolCategory.image,
    glyph: GlyphKind.compressImage,
    color: Hue.aqua,
    tile: TileSize.third,
    title: (l) => l.toolCompressImg,
    tagline: (l) => l.toolCompressImgTag,
    busy: (l) => l.toolCompressImgBusy,
    action: (l, _, _) => l.toolCompressImgDo,
    keywords: ['kompres', 'kecilkan', 'foto', 'kb', 'compress', 'shrink', 'photo', 'size', 'ukuran', 'jpg'],
    inputs: _image,
    outputs: _image,
    chainTo: ['img.resize', 'img.convert', 'doc.image_to_pdf'],
  ),
  Tool(
    id: 'img.resize',
    category: ToolCategory.image,
    glyph: GlyphKind.resize,
    color: Hue.leaf,
    tile: TileSize.third,
    title: (l) => l.toolResize,
    tagline: (l) => l.toolResizeTag,
    busy: (l) => l.toolResizeBusy,
    action: (l, _, _) => l.toolResizeDo,
    keywords: ['resize', 'crop', 'potong', 'ukuran', 'piksel', 'pixel', 'rasio', 'instagram', 'marketplace', 'story'],
    inputs: _image,
    outputs: _image,
    chainTo: ['img.compress', 'img.remove_bg', 'img.convert'],
  ),
  Tool(
    id: 'img.convert',
    category: ToolCategory.image,
    glyph: GlyphKind.convert,
    color: Hue.tomato,
    tile: TileSize.third,
    title: (l) => l.toolConvert,
    tagline: (l) => l.toolConvertTag,
    busy: (l) => l.toolConvertBusy,
    action: (l, _, o) => l.toolConvertDo(_formatName('${o['format']}')),
    keywords: ['konversi', 'ubah', 'jpg', 'png', 'webp', 'heic', 'bmp', 'gif', 'convert', 'format'],
    inputs: _image,
    outputs: _image,
    options: [
      ChoiceOption(
        key: 'format',
        label: (l) => l.optFormat,
        initial: 'jpg',
        values: [
          for (final f in ['jpg', 'png', 'webp', 'heic', 'bmp', 'gif']) (f, (_) => _formatName(f)),
        ],
      ),
    ],
    chainTo: ['img.compress', 'img.resize', 'doc.image_to_pdf'],
  ),
];

String _formatName(String f) => f == 'webp' ? 'WebP' : f.toUpperCase();

Tool? toolById(String id) {
  for (final t in allTools) {
    if (t.id == id) return t;
  }
  return null;
}

/// What Home shows: hidden tools removed, the rest in the configured order.
List<Tool> visibleTools(Flags flags) {
  int rank(Tool t) {
    final i = flags.homeOrder.indexOf(t.id);
    return i < 0 ? 1000 + allTools.indexOf(t) : i;
  }

  return allTools.where((t) => !flags.hiddenTools.contains(t.id)).toList()..sort((a, b) => rank(a).compareTo(rank(b)));
}

/// Every word typed must match something, in either language. Title matches come first.
List<Tool> searchTools(String query, Flags flags, L10n l) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return const [];
  final hits = <(int, Tool)>[];
  for (final t in visibleTools(flags)) {
    final title = t.title(l).toLowerCase();
    final all = '$title ${t.tagline(l).toLowerCase()} ${t.keywords.join(' ')}';
    if (words.every(all.contains)) hits.add((words.where(title.contains).length, t));
  }
  hits.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final h in hits) h.$2];
}
