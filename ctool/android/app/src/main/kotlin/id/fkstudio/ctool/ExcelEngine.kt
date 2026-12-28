package id.fkstudio.ctool

import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/** PDF to Excel: the tables of a PDF, cell by cell, worked out on the phone. */
object ExcelEngine {
    class Cell(val text: String, val bold: Boolean = false, val boxed: Boolean = false)

    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.single()
        var scanned = 0
        val pages = mutableListOf<List<List<Cell?>>>()
        PdfEngine.renderer(input).use { view ->
            PdfEngine.open(input, job.workDir).use { doc ->
                val reader = lazy { TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) }
                try {
                    doc.pages.forEachIndexed { i, page ->
                        job.progress(0.9 * i / doc.numberOfPages)
                        val content = WordReader(page).read()
                        // A scan: the words are read off the picture, as for Word.
                        if (content.glyphs.none { !it.blank } && content.images.any { it.w * it.h > content.w * content.h * 0.4 }) {
                            if (WordEngine.recognise(view, i, content, reader.value)) scanned++
                        }
                        pages += rows(content)
                    }
                } finally {
                    if (reader.isInitialized()) reader.value.close()
                }
            }
        }
        if (pages.all { it.isEmpty() }) throw ToolException("E_NO_TEXT", input.name)
        val label = job.string("page_label", "Halaman")
        val sheets = if (job.string("sheets") == "pages") {
            pages.mapIndexedNotNull { i, rows -> if (rows.isEmpty()) null else "$label ${i + 1}" to rows }
        } else {
            listOf(job.string("sheet_name", "Sheet1") to joined(pages))
        }
        job.progress(0.95)
        XlsxWriter.write(job.output(job.string("name") + ".xlsx"), sheets)
        return mapOf("scanned" to (scanned > 0))
    }

    private fun signature(row: List<Cell?>) = row.joinToString("\u0001") { it?.text.orEmpty() }

    /** All pages on one sheet. A table running over several pages repeats its heading on each; it is kept once. */
    fun joined(pages: List<List<List<Cell?>>>): List<List<Cell?>> {
        // A heading: one of the first rows of a page with several cells, all of them words, not numbers.
        fun headings(rows: List<List<Cell?>>) = rows.filter { r -> r.count { it != null } >= 2 && r.all { it == null || XlsxWriter.number(it.text) == null } }.take(3)
        val seen = HashSet<String>()
        val out = mutableListOf<List<Cell?>>()
        for (rows in pages) {
            val heads = headings(rows).toSet()
            for (row in rows) {
                if (row in heads && signature(row) in seen) continue
                out += row
            }
            heads.forEach { seen += signature(it) }
        }
        return out
    }

    private class Word(val x0: Double, val x1: Double, val text: String, val bold: Boolean)

    private class Chunk(val glyphs: List<Glyph>) {
        private val solid = glyphs.filter { !it.blank }
        val x0 = solid.first().x0
        val x1 = solid.last().x1
        val base = solid.map { it.base }.sorted()[solid.size / 2]
        val size = solid.maxOf { it.style.size }
        val text = glyphs.joinToString("") { it.text }.trim().replace(Regex("\\s+"), " ")
        val bold = solid.count { it.style.bold } > solid.size * 0.9

        /** Split at spaces, so a heading set close to the next one can still be told apart from it. */
        val words: List<Word> = buildList {
            var part = mutableListOf<Glyph>()
            fun close() {
                if (part.isNotEmpty()) add(Word(part.first().x0, part.last().x1, part.joinToString("") { it.text }, part.all { it.style.bold }))
                part = mutableListOf()
            }
            for (g in glyphs) {
                if (g.blank) { close(); continue }
                if (part.isNotEmpty() && g.x0 - part.last().x1 > g.style.size * 0.2) close()
                part += g
            }
            close()
        }
    }

    private class Piece(val top: Double, val rows: List<List<Cell?>>)

    /**
     * A line split into cells. Most PDFs write the spaces between words as characters but not the room between
     * cells, so a jump with no space in it is where a cell ends, however narrow. Without spaces, only a gap
     * wider than a space could be ends one.
     */
    private fun chunks(line: Line, spaced: Boolean): List<Chunk> {
        val out = mutableListOf<MutableList<Glyph>>()
        var last: Glyph? = null
        var space = false
        for (g in line.glyphs) {
            if (g.blank) { out.lastOrNull()?.add(g); space = true; continue }
            val prev = last
            val gap = if (prev == null) 0.0 else g.x0 - prev.x1
            val size = max(g.style.size, prev?.style?.size ?: 0.0)
            if (prev == null || gap > size * 0.85 || spaced && !space && gap > size * 0.15) out += mutableListOf(g) else out.last() += g
            last = g
            space = false
        }
        return out.map { Chunk(it) }
    }

    /** A page's rows, top to bottom: the ruled tables as they are drawn, everything else in columns worked out from where the words line up. */
    fun rows(page: PageContent): List<List<Cell?>> {
        val layout = WordLayout(emptyList())
        val grids = layout.tableGrids(page)
        val pieces = mutableListOf<Piece>()
        fun inside(g: Glyph, xs: List<Double>, ys: List<Double>) = g.cx >= xs.first() && g.cx <= xs.last() && g.cy >= ys.first() && g.cy <= ys.last()

        for ((xs, ys) in grids) {
            val glyphs = page.glyphs.filter { inside(it, xs, ys) }
            val rows = (0 until ys.size - 1).map { r ->
                val band = glyphs.filter { it.cy >= ys[r] && it.cy < ys[r + 1] }
                (0 until xs.size - 1).map { c ->
                    val own = band.filter { it.cx >= xs[c] && it.cx < xs[c + 1] }
                    if (own.none { !it.blank }) null else {
                        val lines = layout.textLines(own)
                        Cell(lines.joinToString(" ") { it.text }, lines.all { it.bold }, true)
                    }
                }
            }.filter { row -> row.any { it != null } }
            if (rows.isNotEmpty()) pieces += Piece(ys.first(), rows)
        }

        val free = page.glyphs.filter { g -> grids.none { (xs, ys) -> inside(g, xs, ys) } }
        if (free.any { !it.blank }) {
            val spaced = free.count { it.blank } >= free.size * 0.01
            val all = layout.textLines(free).flatMap { chunks(it, spaced) }.sortedBy { it.base }
            val lines = mutableListOf<MutableList<Chunk>>()
            for (c in all) {
                val row = lines.lastOrNull()
                if (row != null && abs(row.first().base - c.base) < min(row.first().size, c.size) * 0.4) row += c else lines += mutableListOf(c)
            }
            lines.forEach { row -> row.sortBy { it.x0 } }
            val size = all.map { it.size }.sorted().let { it[it.size / 2] }
            val columns = columns(lines.filter { it.size >= 2 }, page.w, size, spaced)
            var last: Pair<Array<Cell?>, Chunk>? = null
            for (row in lines) {
                // A second line of text under a cell, like a reference under a description, belongs to that cell.
                val one = row.singleOrNull()
                val above = last
                if (one != null && above != null && columns.size > 1 && XlsxWriter.number(one.text) == null &&
                    one.base - above.second.base < max(one.size, above.second.size) * 1.6
                ) {
                    val at = column(columns, one.x0, one.x1)
                    val cell = above.first.getOrNull(at)
                    if (at > 0 && cell != null && XlsxWriter.number(cell.text) == null && one.x0 >= columns[at].first - 1) {
                        above.first[at] = Cell("${cell.text} ${one.text}", cell.bold && one.bold)
                        last = above.first to one
                        continue
                    }
                }
                val cells = arrayOfNulls<MutableList<Word>>(max(1, columns.size))
                fun start(x: Double) = columns.indexOfFirst { x >= it.first - 1 && x <= it.second + 1 }.takeIf { it >= 0 }
                    ?: columns.indexOfLast { it.first <= x }.coerceAtLeast(0)
                fun put(at: Int, words: List<Word>) { (cells[at] ?: mutableListOf<Word>().also { cells[at] = it }) += words }
                for (c in row) {
                    // Headings set close together are split word by word, but only when every word sits in one
                    // column. A title, a sentence or a line of details stays whole, where it starts.
                    val clean = !spaced && row.size > 1 && columns.isNotEmpty() && c.words.all { w ->
                        columns.any { (a, b) -> min(b, w.x1) - max(a, w.x0) >= (w.x1 - w.x0) * 0.9 }
                    }
                    when {
                        clean -> for (w in c.words) put(column(columns, w.x0, w.x1), listOf(w))
                        spaced && row.size > 1 && columns.isNotEmpty() -> put(column(columns, c.x0, c.x1), c.words)
                        else -> put(start(c.x0), c.words)
                    }
                }
                val out = cells.map { words -> words?.let { w -> Cell(w.joinToString(" ") { it.text }, w.all { it.bold }) } }.toTypedArray()
                pieces += Piece(row.minOf { it.base - it.size }, listOf(out.asList()))
                last = out to row.maxBy { it.base }
            }
        }
        return pieces.sortedBy { it.top }.flatMap { it.rows }
    }

    /**
     * Where the words of the table rows sit, as columns. A gap is where (almost) no row has a word; the odd row
     * that runs across, like a heading set close or a long line of details, does not close it. A column that
     * is rarely filled, like credits on a page of debits, is still a column.
     */
    private fun columns(rows: List<List<Chunk>>, width: Double, size: Double, spaced: Boolean): List<Pair<Double, Double>> {
        if (rows.isEmpty()) return emptyList()
        val step = 0.5
        val bins = (width / step).toInt() + 2
        fun bin(x: Double) = (x / step).toInt().coerceIn(0, bins - 1)
        val cover = IntArray(bins)
        for (row in rows) {
            val seen = BooleanArray(bins)
            // With spaces to go by, each piece is a cell; without, only words can be trusted.
            for (c in row) if (c.x1 - c.x0 < width * 0.4) {
                if (spaced) for (i in bin(c.x0)..bin(c.x1)) seen[i] = true else for (w in c.words) for (i in bin(w.x0)..bin(w.x1)) seen[i] = true
            }
            for (i in 0 until bins) if (seen[i]) cover[i]++
        }
        fun runs(on: BooleanArray): List<IntRange> {
            // Spaces between words are not gaps between columns.
            val hole = if (spaced) 0 else (size * 0.6 / step).toInt()
            val out = mutableListOf<IntRange>()
            var i = 0
            while (i < bins) {
                if (!on[i]) { i++; continue }
                var end = i
                while (end + 1 < bins) {
                    if (on[end + 1]) { end++; continue }
                    var next = end + 1
                    while (next < bins && !on[next]) next++
                    if (next < bins && next - end - 1 <= hole) end = next else break
                }
                out += i..end
                i = end + 1
            }
            return out
        }
        val limit = if (rows.size >= 5) max(1, rows.size / 10) else 0
        val strong = BooleanArray(bins) { cover[it] > limit }
        // A short dip where values of different widths thin out is still the same column; only an empty gap ends one.
        var i = 0
        while (i < bins) {
            if (strong[i]) { i++; continue }
            var end = i
            while (end < bins && !strong[end]) end++
            if (i > 0 && end < bins && (end - i) * step <= size * 1.5 && (i until end).all { cover[it] > 0 }) for (k in i until end) strong[k] = true
            i = end
        }
        val main = runs(strong)
        val any = runs(BooleanArray(bins) { cover[it] > 0 })
        // A rarely filled column still has its heading and a value or two; one stray line does not make one.
        val extra = any.filter { r ->
            main.none { m -> m.first <= r.last && r.first <= m.last } && (r.last - r.first) * step >= size * 1.5 &&
                (rows.size < 5 || r.maxOf { cover[it] } >= 2)
        }
        return (main + extra).sortedBy { it.first }.map { it.first * step to (it.last + 1) * step }
    }

    private fun column(columns: List<Pair<Double, Double>>, x0: Double, x1: Double): Int {
        val overlap = columns.map { (a, b) -> min(b, x1) - max(a, x0) }
        val best = overlap.indices.maxBy { overlap[it] }
        if (overlap[best] > 0) return best
        val mid = (x0 + x1) / 2
        return columns.indices.minBy { abs((columns[it].first + columns[it].second) / 2 - mid) }
    }
}

/** A .xlsx is a zip of XML files; this writes the few that Excel, WPS and Google Sheets need. */
object XlsxWriter {
    private const val MAIN = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
    private const val REL = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    private const val PKG = "http://schemas.openxmlformats.org/package/2006/relationships"

    /** A number as written in Indonesian or English, or null when the text is better kept as text. */
    fun number(text: String): Pair<Double, Int>? {
        var t = text.trim().replace('\u00A0', ' ')
        var negative = false
        if (t.startsWith("(") && t.endsWith(")")) { negative = true; t = t.substring(1, t.length - 1).trim() }
        if (t.startsWith("-") || t.startsWith("\u2212")) { negative = !negative; t = t.substring(1).trim() }
        t = t.replace(Regex("^(Rp\\.?|IDR|USD|\\$)\\s*", RegexOption.IGNORE_CASE), "")
        if (t.startsWith("-")) { negative = !negative; t = t.substring(1) }
        t = t.replace(" ", "")
        if (t.isEmpty() || t.length > 20) return null
        // Plain digits: a leading zero (a phone or an account) and anything Excel would show in E-notation stay text.
        val (value, format) = when {
            Regex("\\d+").matches(t) -> if (t.length > 1 && t[0] == '0' || t.length > 11) return null else t.toDouble() to 0
            Regex("\\d{1,3}(\\.\\d{3})+(,\\d+)?").matches(t) -> t.replace(".", "").replace(',', '.').toDouble() to if (',' in t) 2 else 1
            Regex("\\d{1,3}(,\\d{3})+(\\.\\d+)?").matches(t) -> t.replace(",", "").toDouble() to if ('.' in t) 2 else 1
            Regex("\\d+,\\d+").matches(t) -> t.replace(',', '.').toDouble() to 0
            // 10.30 is far more often a time than a number.
            Regex("\\d{1,2}\\.\\d{2}").matches(t) -> return null
            Regex("\\d+\\.\\d+").matches(t) -> t.toDouble() to 0
            else -> return null
        }
        return (if (negative) -value else value) to format
    }

    fun columnName(i: Int): String {
        var n = i + 1
        val s = StringBuilder()
        while (n > 0) { s.insert(0, ('A' + (n - 1) % 26)); n = (n - 1) / 26 }
        return s.toString()
    }

    private fun xml(s: String) = buildString {
        for (ch in s) when {
            ch == '&' -> append("&amp;")
            ch == '<' -> append("&lt;")
            ch == '>' -> append("&gt;")
            ch == '"' -> append("&quot;")
            ch < ' ' && ch != '\t' && ch != '\n' -> {}
            ch == '\uFFFE' || ch == '\uFFFF' -> {}
            else -> append(ch)
        }
    }

    private fun sheetName(name: String, used: MutableSet<String>): String {
        val clean = name.replace(Regex("[\\[\\]:*?/\\\\]"), " ").trim().take(31).ifEmpty { "Sheet" }
        var out = clean
        var n = 2
        while (!used.add(out.lowercase())) out = "${clean.take(27)} (${n++})"
        return out
    }

    fun write(file: java.io.File, sheets: List<Pair<String, List<List<ExcelEngine.Cell?>>>>) {
        val used = HashSet<String>()
        val names = sheets.map { sheetName(it.first, used) }
        java.util.zip.ZipOutputStream(file.outputStream().buffered()).use { zip ->
            fun put(path: String, text: String) {
                zip.putNextEntry(java.util.zip.ZipEntry(path))
                zip.write(text.toByteArray())
                zip.closeEntry()
            }
            put("[Content_Types].xml", buildString {
                append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">""")
                append("""<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>""")
                append("""<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>""")
                append("""<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>""")
                for (i in sheets.indices) append("""<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>""")
                append("</Types>")
            })
            put("_rels/.rels", """<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="$PKG"><Relationship Id="rId1" Type="$REL/officeDocument" Target="xl/workbook.xml"/></Relationships>""")
            put("xl/workbook.xml", buildString {
                append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?><workbook xmlns="$MAIN" xmlns:r="$REL"><sheets>""")
                names.forEachIndexed { i, n -> append("""<sheet name="${xml(n)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>""") }
                append("</sheets></workbook>")
            })
            put("xl/_rels/workbook.xml.rels", buildString {
                append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="$PKG">""")
                for (i in sheets.indices) append("""<Relationship Id="rId${i + 1}" Type="$REL/worksheet" Target="worksheets/sheet${i + 1}.xml"/>""")
                append("""<Relationship Id="rId${sheets.size + 1}" Type="$REL/styles" Target="styles.xml"/></Relationships>""")
            })
            // Styles: plain, bold, #,##0 and #,##0.00, each again with thin borders for cells of a ruled table.
            put("xl/styles.xml", buildString {
                append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?><styleSheet xmlns="$MAIN">""")
                append("""<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>""")
                append("""<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>""")
                append("""<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>""")
                append("""<border><left style="thin"><color auto="1"/></left><right style="thin"><color auto="1"/></right><top style="thin"><color auto="1"/></top><bottom style="thin"><color auto="1"/></bottom><diagonal/></border></borders>""")
                append("""<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="8">""")
                for (border in 0..1) for ((format, font) in listOf(0 to 0, 0 to 1, 3 to 0, 4 to 0)) {
                    append("""<xf numFmtId="$format" fontId="$font" fillId="0" borderId="$border" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1"><alignment vertical="top" wrapText="0"/></xf>""")
                }
                append("""</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>""")
            })
            sheets.forEachIndexed { i, (_, rows) -> put("xl/worksheets/sheet${i + 1}.xml", sheet(rows)) }
        }
    }

    private fun sheet(rows: List<List<ExcelEngine.Cell?>>): String = buildString {
        val widths = HashMap<Int, Int>()
        for (row in rows) row.forEachIndexed { c, cell -> if (cell != null) widths[c] = max(widths[c] ?: 0, cell.text.length) }
        append("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="$MAIN">""")
        if (widths.isNotEmpty()) {
            append("<cols>")
            for (c in 0..widths.keys.max()) {
                val w = ((widths[c] ?: 6) * 1.1 + 2).coerceIn(6.0, 60.0)
                append("""<col min="${c + 1}" max="${c + 1}" width="${"%.1f".format(java.util.Locale.US, w)}" customWidth="1"/>""")
            }
            append("</cols>")
        }
        append("<sheetData>")
        rows.forEachIndexed { r, row ->
            append("""<row r="${r + 1}">""")
            row.forEachIndexed { c, cell ->
                if (cell == null || cell.text.isEmpty()) return@forEachIndexed
                val ref = "${columnName(c)}${r + 1}"
                val border = if (cell.boxed) 4 else 0
                val n = number(cell.text)
                if (n != null) {
                    val style = border + when (n.second) { 1 -> 2; 2 -> 3; else -> if (cell.bold) 1 else 0 }
                    val v = n.first
                    append("""<c r="$ref" s="$style"><v>${if (v == Math.floor(v) && abs(v) < 1e15) v.toLong().toString() else v.toString()}</v></c>""")
                } else {
                    append("""<c r="$ref" s="${border + if (cell.bold) 1 else 0}" t="inlineStr"><is><t xml:space="preserve">${xml(cell.text)}</t></is></c>""")
                }
            }
            append("</row>")
        }
        append("</sheetData></worksheet>")
    }
}
