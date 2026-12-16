package id.fkstudio.ctool

import java.io.File
import java.util.zip.CRC32
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.roundToLong

/** A picture cut out of a page. [type] is png or jpeg. */
class Picture(val bytes: ByteArray, val type: String)

/** Writes a [Document] as a .docx: a zip of XML files that Word, WPS and Google Docs all open. */
class WordWriter(private val doc: Document, private val picture: (page: Int, box: Box) -> Picture?) {
    private val pictures = mutableListOf<Picture>()
    private val x = StringBuilder()
    private var drawing = 1

    private fun tw(pt: Double) = (pt * 20).roundToInt()
    private fun emu(pt: Double) = (pt * 12700).roundToLong()
    private fun hex(c: Int) = "%06X".format(c and 0xFFFFFF)

    fun write(file: File, title: String) {
        body()
        val header = part("hdr", doc.header)
        val footer = part("ftr", doc.footer)
        ZipOutputStream(file.outputStream().buffered()).use { zip ->
            fun text(name: String, s: String) {
                zip.putNextEntry(ZipEntry(name))
                zip.write(s.toByteArray())
                zip.closeEntry()
            }
            val parts = listOfNotNull(header?.let { "header" to it }, footer?.let { "footer" to it })
            text("[Content_Types].xml", buildString {
                append(XML).append("<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Default Extension=\"png\" ContentType=\"image/png\"/><Default Extension=\"jpeg\" ContentType=\"image/jpeg\"/>")
                append("<Override PartName=\"/word/document.xml\" ContentType=\"$WML.document.main+xml\"/><Override PartName=\"/word/styles.xml\" ContentType=\"$WML.styles+xml\"/><Override PartName=\"/word/settings.xml\" ContentType=\"$WML.settings+xml\"/><Override PartName=\"/docProps/core.xml\" ContentType=\"application/vnd.openxmlformats-package.core-properties+xml\"/>")
                for ((name, _) in parts) append("<Override PartName=\"/word/${name}1.xml\" ContentType=\"$WML.$name+xml\"/>")
                append("</Types>")
            })
            text("_rels/.rels", "$XML<Relationships xmlns=\"$RELS\"><Relationship Id=\"rId1\" Type=\"$OFFICE/officeDocument\" Target=\"word/document.xml\"/><Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties\" Target=\"docProps/core.xml\"/></Relationships>")
            text("docProps/core.xml", "$XML<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\"><dc:title>${esc(title)}</dc:title></cp:coreProperties>")
            text("word/_rels/document.xml.rels", buildString {
                append(XML).append("<Relationships xmlns=\"$RELS\"><Relationship Id=\"rIdStyles\" Type=\"$OFFICE/styles\" Target=\"styles.xml\"/><Relationship Id=\"rIdSettings\" Type=\"$OFFICE/settings\" Target=\"settings.xml\"/>")
                for ((name, _) in parts) append("<Relationship Id=\"rId$name\" Type=\"$OFFICE/$name\" Target=\"${name}1.xml\"/>")
                pictures.forEachIndexed { i, p -> append("<Relationship Id=\"rIdPic${i + 1}\" Type=\"$OFFICE/image\" Target=\"media/image${i + 1}.${p.type}\"/>") }
                append("</Relationships>")
            })
            text("word/styles.xml", styles())
            // Compatibility 15 makes Word lay the text out the modern way instead of in "compatibility mode".
            text("word/settings.xml", "$XML<w:settings $NS><w:defaultTabStop w:val=\"720\"/><w:characterSpacingControl w:val=\"doNotCompress\"/><w:compat><w:compatSetting w:name=\"compatibilityMode\" w:uri=\"http://schemas.microsoft.com/office/word\" w:val=\"15\"/></w:compat></w:settings>")
            for ((name, s) in parts) text("word/${name}1.xml", s)
            text("word/document.xml", "$XML<w:document $NS><w:body>$x</w:body></w:document>")
            pictures.forEachIndexed { i, p ->
                // Already compressed; squeezing again only costs battery.
                zip.putNextEntry(ZipEntry("word/media/image${i + 1}.${p.type}").apply {
                    method = ZipEntry.STORED
                    size = p.bytes.size.toLong()
                    crc = CRC32().apply { update(p.bytes) }.value
                })
                zip.write(p.bytes)
                zip.closeEntry()
            }
        }
    }

    private val common: TextStyle by lazy {
        val count = HashMap<Pair<String, Double>, Int>()
        doc.sections.flatMap { s -> listOf(s) + s.more }.flatMap { it.columns }.flatMap { it.blocks }.filterIsInstance<Para>()
            .forEach { p -> p.runs.forEach { count.merge(it.style.family to it.style.size, it.text.length, Int::plus) } }
        count.maxByOrNull { it.value }?.key?.let { TextStyle(it.first, it.second) } ?: TextStyle("Times New Roman", 12.0)
    }

    private fun styles() = "$XML<w:styles $NS><w:docDefaults><w:rPrDefault><w:rPr>${fonts(common.family)}<w:sz w:val=\"${(common.size * 2).roundToInt()}\"/><w:szCs w:val=\"${(common.size * 2).roundToInt()}\"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:widowControl w:val=\"0\"/><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\"/></w:pPr></w:pPrDefault></w:docDefaults>" +
        "<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\"><w:name w:val=\"Normal\"/><w:qFormat/></w:style>" +
        "<w:style w:type=\"table\" w:default=\"1\" w:styleId=\"TableNormal\"><w:name w:val=\"Normal Table\"/><w:tblPr><w:tblInd w:w=\"0\" w:type=\"dxa\"/><w:tblCellMar><w:top w:w=\"0\" w:type=\"dxa\"/><w:left w:w=\"108\" w:type=\"dxa\"/><w:bottom w:w=\"0\" w:type=\"dxa\"/><w:right w:w=\"108\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr></w:style></w:styles>"

    private fun fonts(family: String) = esc(family).let { "<w:rFonts w:ascii=\"$it\" w:hAnsi=\"$it\" w:eastAsia=\"$it\" w:cs=\"$it\"/>" }

    private fun body() {
        doc.sections.forEachIndexed { i, s ->
            val last = i == doc.sections.lastIndex
            val flow = (listOf(s) + s.more).flatMap { part -> part.columns.mapIndexed { k, c -> k to c } }
            val blocks = mutableListOf<Pair<Block, String?>>()
            for ((n, c) in flow.withIndex()) {
                val (k, column) = c
                val break_ = if (n > 0 && column.forced && !column.joined) (if (k == 0) "page" else "column") else null
                column.blocks.forEachIndexed { b, block -> blocks += block to (if (b == 0) break_ else null) }
            }
            // The settings of a section sit in its last paragraph; those of the last one close the file.
            val holder = if (last) null else (blocks.lastOrNull()?.first as? Para)
            val width = s.columns[0].box.w
            var previous: Block? = null
            for ((block, stop) in blocks) {
                // Word glues tables that touch into one.
                if (block is Table && (previous is Table || stop != null)) tiny(stop)
                when (block) {
                    is Para -> para(block, stop, if (block === holder) section(s, i) else "", width)
                    is Table -> table(block)
                    is Figure -> figure(block, stop)
                }
                previous = block
            }
            if (!last && holder == null) tiny(null, section(s, i))
            if (last) {
                if (previous is Table || previous == null) tiny(null)
                x.append(section(s, i))
            }
        }
        if (doc.sections.isEmpty()) tiny(null)
    }

    private fun tiny(stop: String?, section: String = "") {
        x.append("<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"20\" w:lineRule=\"exact\"/><w:rPr><w:sz w:val=\"2\"/></w:rPr>$section</w:pPr>")
        if (stop != null) x.append("<w:r><w:br w:type=\"$stop\"/></w:r>")
        x.append("</w:p>")
    }

    private fun section(s: Section, index: Int) = buildString {
        append("<w:sectPr>")
        if (doc.header.isNotEmpty()) append("<w:headerReference w:type=\"default\" r:id=\"rIdheader\"/>")
        if (doc.footer.isNotEmpty()) append("<w:footerReference w:type=\"default\" r:id=\"rIdfooter\"/>")
        append("<w:type w:val=\"${if (s.newPage || index == 0) "nextPage" else "continuous"}\"/>")
        append("<w:pgSz w:w=\"${tw(doc.w)}\" w:h=\"${tw(doc.h)}\"${if (doc.w > doc.h) " w:orient=\"landscape\"" else ""}/>")
        val a = doc.area
        append("<w:pgMar w:top=\"${max(0, tw(a.t))}\" w:right=\"${max(0, tw(doc.w - a.r))}\" w:bottom=\"${max(200, tw(doc.h - a.b - 4))}\" w:left=\"${max(0, tw(a.l))}\" w:header=\"${max(100, tw(doc.headerTop))}\" w:footer=\"${max(100, tw(doc.footerBottom))}\" w:gutter=\"0\"/>")
        if (index == 0 && doc.firstPage != 1) append("<w:pgNumType w:start=\"${doc.firstPage}\"/>")
        if (s.columns.size > 1) {
            append("<w:cols w:num=\"${s.columns.size}\" w:equalWidth=\"0\">")
            s.columns.forEachIndexed { i, c ->
                val space = s.columns.getOrNull(i + 1)?.let { it.box.l - c.box.r }
                append("<w:col w:w=\"${tw(c.box.w)}\"${if (space != null) " w:space=\"${max(0, tw(space))}\"" else ""}/>")
            }
            append("</w:cols>")
        } else append("<w:cols w:space=\"720\"/>")
        append("</w:sectPr>")
    }

    private fun part(tag: String, paras: List<Para>): String? {
        if (paras.isEmpty()) return null
        val mark = x.length
        paras.forEach { para(it, null, "", doc.area.w) }
        val inner = x.substring(mark)
        x.setLength(mark)
        return "$XML<w:$tag $NS>$inner</w:$tag>"
    }

    private fun para(p: Para, stop: String?, section: String, width: Double) {
        x.append("<w:p><w:pPr>")
        if (p.border) x.append("<w:pBdr><w:bottom w:val=\"single\" w:sz=\"6\" w:space=\"1\" w:color=\"${if (p.borderColor == 0) "auto" else hex(p.borderColor)}\"/></w:pBdr>")
        if (p.shade >= 0) x.append("<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"${hex(p.shade)}\"/>")
        if (p.tabs.isNotEmpty()) {
            x.append("<w:tabs>")
            for (t in p.tabs.map { if (it.at < 0) Tab(width, it.right, it.dots) else it }.sortedBy { it.at }) {
                x.append("<w:tab w:val=\"${if (t.right) "right" else "left"}\"${if (t.dots) " w:leader=\"dot\"" else ""} w:pos=\"${tw(t.at)}\"/>")
            }
            x.append("</w:tabs>")
        }
        val style = p.runs.filter { it.text.isNotBlank() }.maxByOrNull { it.text.length }?.style ?: common
        val natural = (p.runs.filter { it.text.isNotBlank() }.maxOfOrNull { it.style.size } ?: style.size) * FontNames.lineHeight(style.family)
        val ratio = if (p.leading <= 0) 1.0 else p.leading / natural
        // Multiples grow with the letters when someone makes them bigger; fixed heights would cut them off.
        val line = when {
            ratio in 0.97..1.03 -> "w:line=\"240\" w:lineRule=\"auto\""
            ratio in 0.9..3.5 -> "w:line=\"${(240 * ratio).roundToInt()}\" w:lineRule=\"auto\""
            else -> "w:line=\"${tw(p.leading)}\" w:lineRule=\"exact\""
        }
        x.append("<w:spacing w:before=\"${tw(min(p.before, 400.0))}\" w:after=\"${tw(min(p.after, 400.0))}\" $line/>")
        val indent = buildString {
            if (p.left > 0.7) append(" w:left=\"${tw(p.left)}\"")
            if (p.right > 0.7) append(" w:right=\"${tw(p.right)}\"")
            if (p.first > 0.7) append(" w:firstLine=\"${tw(p.first)}\"")
            if (p.first < -0.7) append(" w:hanging=\"${tw(-p.first)}\"")
        }
        if (indent.isNotEmpty()) x.append("<w:ind$indent/>")
        if (p.align != Align.LEFT) x.append("<w:jc w:val=\"${p.align.name.lowercase()}\"/>")
        if (p.outline >= 0) x.append("<w:outlineLvl w:val=\"${p.outline}\"/>")
        x.append(section).append("</w:pPr>")
        if (stop != null) x.append("<w:r><w:br w:type=\"$stop\"/></w:r>")
        for (f in p.floats) image(f, floating = true)
        for (r in p.runs) run(r)
        x.append("</w:p>\n")
    }

    private fun run(r: Run) {
        val s = r.style
        val look = buildString {
            append("<w:rPr>")
            if (s.family != common.family) append(fonts(s.family))
            if (s.bold) append("<w:b/><w:bCs/>")
            if (s.italic) append("<w:i/><w:iCs/>")
            if (s.color != 0 && s.color != 0xFFFFFF) append("<w:color w:val=\"${hex(s.color)}\"/>")
            if (s.color == 0xFFFFFF) append("<w:color w:val=\"FFFFFF\"/>")
            if (s.size != common.size) (s.size * 2).roundToInt().let { append("<w:sz w:val=\"$it\"/><w:szCs w:val=\"$it\"/>") }
            if (s.underline) append("<w:u w:val=\"single\"/>")
            if (s.shift != 0) append("<w:vertAlign w:val=\"${if (s.shift > 0) "superscript" else "subscript"}\"/>")
            append("</w:rPr>")
        }.takeIf { it != "<w:rPr></w:rPr>" }.orEmpty()
        val pieces = r.text.split(WordLayout.PAGE)
        pieces.forEachIndexed { i, piece ->
            if (i > 0) x.append("<w:r>$look<w:fldChar w:fldCharType=\"begin\"/></w:r><w:r>$look<w:instrText xml:space=\"preserve\"> PAGE </w:instrText></w:r><w:r>$look<w:fldChar w:fldCharType=\"separate\"/></w:r><w:r>$look<w:t>1</w:t></w:r><w:r>$look<w:fldChar w:fldCharType=\"end\"/></w:r>")
            if (piece.isEmpty()) return@forEachIndexed
            x.append("<w:r>").append(look)
            piece.split('\t').forEachIndexed { k, t ->
                if (k > 0) x.append("<w:tab/>")
                if (t.isNotEmpty()) x.append("<w:t xml:space=\"preserve\">${esc(t)}</w:t>")
            }
            x.append("</w:r>")
        }
    }

    private fun figure(f: Figure, stop: String?) {
        x.append("<w:p><w:pPr><w:spacing w:before=\"${tw(min(f.before, 400.0))}\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\"/>")
        if (f.align == Align.LEFT && f.left > 1) x.append("<w:ind w:left=\"${tw(f.left)}\"/>")
        if (f.align != Align.LEFT) x.append("<w:jc w:val=\"${f.align.name.lowercase()}\"/>")
        x.append("</w:pPr>")
        if (stop != null) x.append("<w:r><w:br w:type=\"$stop\"/></w:r>")
        image(f, floating = false)
        x.append("</w:p>\n")
    }

    private fun image(f: Figure, floating: Boolean) {
        val p = (if (f.color >= 0) plain(f.color) else picture(f.page, f.box)) ?: return
        pictures += p
        val id = drawing++
        val size = "cx=\"${emu(f.box.w)}\" cy=\"${emu(f.box.h)}\""
        val graphic = "<a:graphic xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\"><a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"><pic:pic xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"><pic:nvPicPr><pic:cNvPr id=\"$id\" name=\"Gambar $id\"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed=\"rIdPic${pictures.size}\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext $size/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic>"
        x.append("<w:r><w:drawing>")
        if (floating) {
            x.append("<wp:anchor distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\" simplePos=\"0\" relativeHeight=\"$id\" behindDoc=\"1\" locked=\"0\" layoutInCell=\"1\" allowOverlap=\"1\"><wp:simplePos x=\"0\" y=\"0\"/><wp:positionH relativeFrom=\"page\"><wp:posOffset>${emu(f.box.l)}</wp:posOffset></wp:positionH><wp:positionV relativeFrom=\"page\"><wp:posOffset>${emu(f.box.t)}</wp:posOffset></wp:positionV><wp:extent $size/><wp:wrapNone/><wp:docPr id=\"$id\" name=\"Gambar $id\"/><wp:cNvGraphicFramePr/>$graphic</wp:anchor>")
        } else x.append("<wp:inline distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\"><wp:extent $size/><wp:docPr id=\"$id\" name=\"Gambar $id\"/><wp:cNvGraphicFramePr/>$graphic</wp:inline>")
        x.append("</w:drawing></w:r>")
    }

    /** One pixel of colour, stretched. Every word processor shows it, unlike drawn shapes. */
    private fun plain(color: Int): Picture {
        val out = java.io.ByteArrayOutputStream()
        out.write(byteArrayOf(0x89.toByte(), 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A))
        fun chunk(type: String, data: ByteArray) {
            val d = java.io.DataOutputStream(out)
            d.writeInt(data.size)
            d.write(type.toByteArray())
            d.write(data)
            d.writeInt(CRC32().apply { update(type.toByteArray()); update(data) }.value.toInt())
        }
        chunk("IHDR", byteArrayOf(0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0))
        val pixel = java.io.ByteArrayOutputStream()
        java.util.zip.DeflaterOutputStream(pixel).use { it.write(byteArrayOf(0, (color shr 16).toByte(), (color shr 8).toByte(), color.toByte())) }
        chunk("IDAT", pixel.toByteArray())
        chunk("IEND", ByteArray(0))
        return Picture(out.toByteArray(), "png")
    }

    private fun table(t: Table) {
        if (t.before > 3) x.append("<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"${tw(min(t.before, 400.0))}\" w:lineRule=\"exact\"/><w:rPr><w:sz w:val=\"2\"/></w:rPr></w:pPr></w:p>")
        x.append("<w:tbl><w:tblPr><w:tblW w:w=\"${tw(t.widths.sum())}\" w:type=\"dxa\"/><w:tblInd w:w=\"${tw(t.left)}\" w:type=\"dxa\"/><w:tblLayout w:type=\"fixed\"/><w:tblCellMar><w:left w:w=\"${tw(t.pad)}\" w:type=\"dxa\"/><w:right w:w=\"${tw(t.pad)}\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr><w:tblGrid>")
        t.widths.forEach { x.append("<w:gridCol w:w=\"${tw(it)}\"/>") }
        x.append("</w:tblGrid>")
        for ((r, height) in t.heights.withIndex()) {
            x.append("<w:tr><w:trPr><w:trHeight w:val=\"${tw(height)}\" w:hRule=\"atLeast\"/>")
            if (height < 60) x.append("<w:cantSplit/>")
            if (r < t.header) x.append("<w:tblHeader/>")
            x.append("</w:trPr>")
            var c = 0
            while (c < t.widths.size) {
                val cell = t.cells.firstOrNull { r in it.row until it.row + it.rows && c in it.col until it.col + it.cols }
                if (cell == null) {
                    x.append("<w:tc><w:tcPr><w:tcW w:w=\"${tw(t.widths[c])}\" w:type=\"dxa\"/></w:tcPr><w:p/></w:tc>")
                    c++
                    continue
                }
                x.append("<w:tc><w:tcPr><w:tcW w:w=\"${tw(cell.box.w)}\" w:type=\"dxa\"/>")
                if (cell.cols > 1) x.append("<w:gridSpan w:val=\"${cell.cols}\"/>")
                if (cell.rows > 1) x.append(if (r == cell.row) "<w:vMerge w:val=\"restart\"/>" else "<w:vMerge/>")
                x.append("<w:tcBorders>")
                for ((k, side) in listOf(1 to "top", 0 to "left", 3 to "bottom", 2 to "right")) {
                    x.append("<w:$side w:val=\"${if (cell.edges[k]) "single\" w:sz=\"4\" w:space=\"0\" w:color=\"auto" else "nil"}\"/>")
                }
                x.append("</w:tcBorders>")
                if (cell.fill >= 0) x.append("<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"${hex(cell.fill)}\"/>")
                if (cell.middle) x.append("<w:vAlign w:val=\"center\"/>")
                x.append("</w:tcPr>")
                if (r == cell.row && cell.blocks.isNotEmpty()) for (b in cell.blocks) when (b) {
                    is Para -> para(b, null, "", cell.box.w - 2 * t.pad)
                    is Figure -> figure(b, null)
                    is Table -> table(b)
                } else x.append("<w:p><w:pPr><w:spacing w:line=\"240\" w:lineRule=\"auto\"/><w:rPr><w:sz w:val=\"8\"/></w:rPr></w:pPr></w:p>")
                x.append("</w:tc>")
                c = cell.col + cell.cols
            }
            x.append("</w:tr>")
        }
        x.append("</w:tbl>\n")
    }

    private fun esc(s: String) = buildString {
        for (c in s) when {
            c == '&' -> append("&amp;")
            c == '<' -> append("&lt;")
            c == '>' -> append("&gt;")
            c == '"' -> append("&quot;")
            c < ' ' || c == '￾' || c == '￿' -> Unit
            else -> append(c)
        }
    }

    private companion object {
        const val XML = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
        const val RELS = "http://schemas.openxmlformats.org/package/2006/relationships"
        const val OFFICE = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
        const val WML = "application/vnd.openxmlformats-officedocument.wordprocessingml"
        const val NS = "xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" xmlns:r=\"$OFFICE\" xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\""
    }
}
