package id.fkstudio.ctool

import android.graphics.Path
import android.graphics.PointF
import com.tom_roush.pdfbox.contentstream.PDFGraphicsStreamEngine
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.font.PDFont
import com.tom_roush.pdfbox.pdmodel.graphics.color.PDColor
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImage
import com.tom_roush.pdfbox.pdmodel.graphics.state.RenderingMode
import com.tom_roush.pdfbox.util.Matrix
import com.tom_roush.pdfbox.util.Vector
import java.text.Normalizer
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

/** Points, measured from the top left of the page as it is seen. */
data class Box(val l: Double, val t: Double, val r: Double, val b: Double) {
    val w get() = r - l
    val h get() = b - t
    val cx get() = (l + r) / 2
    val cy get() = (t + b) / 2

    fun union(o: Box) = Box(min(l, o.l), min(t, o.t), max(r, o.r), max(b, o.b))
    fun clip(o: Box) = Box(max(l, o.l), max(t, o.t), min(r, o.r), min(b, o.b))
    fun grow(d: Double) = Box(l - d, t - d, r + d, b + d)
    fun has(x: Double, y: Double) = x in l..r && y in t..b
    fun touches(o: Box) = l <= o.r && o.l <= r && t <= o.b && o.t <= b
    fun within(o: Box) = l >= o.l && r <= o.r && t >= o.t && b <= o.b
}

data class TextStyle(
    val family: String,
    val size: Double,
    val bold: Boolean = false,
    val italic: Boolean = false,
    val color: Int = 0,
    val underline: Boolean = false,
    /** 1 above the line, -1 below it. */
    val shift: Int = 0,
)

class Glyph(val text: String, val x0: Double, val x1: Double, val base: Double, var style: TextStyle, val order: Int) {
    val blank = text.isBlank()
    val cx get() = (x0 + x1) / 2
    val cy get() = base - style.size * 0.3
}

/** A straight horizontal or vertical line, which is how PDFs draw table borders and underlines. */
class Rule(val box: Box, val color: Int) {
    val flat get() = box.w >= box.h
}

class Fill(val box: Box, val color: Int)

class PageContent(val w: Double, val h: Double) {
    val glyphs = mutableListOf<Glyph>()
    val rules = mutableListOf<Rule>()
    val fills = mutableListOf<Fill>()

    /** Curves, slanted lines and turned text: anything that only survives as a picture. */
    val shapes = mutableListOf<Box>()
    val images = mutableListOf<Box>()
}

/** Collects what is on a page with its place and looks, without drawing anything. */
class WordReader(private val page: PDPage) : PDFGraphicsStreamEngine(page) {
    private val crop = page.cropBox
    private val turn = ((page.rotation % 360) + 360) % 360
    private val cw = crop.width.toDouble()
    private val ch = crop.height.toDouble()
    private val out = if (turn % 180 == 0) PageContent(cw, ch) else PageContent(ch, cw)
    private val sheet = Box(0.0, 0.0, out.w, out.h)

    private var style = TextStyle("", 0.0)
    private val looks = java.util.IdentityHashMap<PDFont, TextStyle>()
    private var order = 0
    private val clips = ArrayDeque<Box>()
    private var clip = sheet
    private var clipNext = false

    private class Sub(val points: MutableList<DoubleArray> = mutableListOf(), var curved: Boolean = false)

    private val path = mutableListOf<Sub>()
    private var at = PointF(0f, 0f)

    fun read(): PageContent {
        processPage(page)
        return out
    }

    private fun place(x: Double, y: Double): DoubleArray {
        val u = x - crop.lowerLeftX
        val v = y - crop.lowerLeftY
        return when (turn) {
            90 -> doubleArrayOf(v, u)
            180 -> doubleArrayOf(cw - u, v)
            270 -> doubleArrayOf(ch - v, cw - u)
            else -> doubleArrayOf(u, ch - v)
        }
    }

    override fun saveGraphicsState() {
        clips.addLast(clip)
        super.saveGraphicsState()
    }

    override fun restoreGraphicsState() {
        clips.removeLastOrNull()?.let { clip = it }
        super.restoreGraphicsState()
    }

    // Text

    @Deprecated("Overridden because the engine still calls it")
    override fun showGlyph(trm: Matrix, font: PDFont, code: Int, unicode: String?, displacement: Vector) {
        val a = place(trm.translateX.toDouble(), trm.translateY.toDouble())
        val dx = trm.scaleX.toDouble()
        val dy = trm.shearY.toDouble()
        val unit = place(trm.translateX + dx, trm.translateY + dy)
        val ux = unit[0] - a[0]
        val uy = unit[1] - a[1]
        val size = hypot(trm.shearX.toDouble(), trm.scaleY.toDouble())
        val text = clean(unicode ?: return, font)
        if (text.isEmpty() || size < 0.5) return
        val end = a[0] + ux * displacement.x
        if (abs(uy) > abs(ux) * 0.03 || ux < 0) {
            val far = doubleArrayOf(a[0] + ux * displacement.x, a[1] + uy * displacement.x)
            if (!text.isBlank()) {
                add(out.shapes, Box(min(a[0], far[0]), min(a[1], far[1]), max(a[0], far[0]), max(a[1], far[1])).grow(size * 0.5))
            }
            return
        }
        if (a[0] < -2 || a[0] > out.w + 2 || a[1] < -2 || a[1] > out.h + 2) return
        val state = graphicsState
        val color = if (state.textState.renderingMode == RenderingMode.STROKE) rgb(state.strokingColor) else rgb(state.nonStrokingColor)
        val look = looks.getOrPut(font) { TextStyle(FontNames.family(font), 0.0, FontNames.bold(font), FontNames.italic(font)) }
        val fresh = if (style.size == size && style.color == color && style.family == look.family && style.bold == look.bold && style.italic == look.italic) style
        else look.copy(size = size, color = color)
        // A long document has hundreds of thousands of letters in a handful of styles.
        val style = fresh.also { style = it }
        // Some programs fake bold by printing a letter twice, a hair apart.
        val twin = twin(text, a, size)
        if (twin != null) {
            twin.style = twin.style.copy(bold = true)
            return
        }
        out.glyphs += Glyph(text, a[0], max(end, a[0]), a[1], style, order++)
    }

    private fun twin(text: String, at: DoubleArray, size: Double): Glyph? {
        for (i in out.glyphs.lastIndex downTo max(0, out.glyphs.size - 120)) {
            val g = out.glyphs[i]
            if (abs(g.x0 - at[0]) < size * 0.08 && abs(g.base - at[1]) < 0.6 && g.text == text && !g.blank) return g
        }
        return null
    }

    private fun clean(s: String, font: PDFont): String {
        // Symbol fonts park their signs in a private range that no other font can show.
        if (s.length == 1 && s[0] in '\uF000'..'\uF0FF') {
            return when (s[0].code - 0xF000) {
                0xB7, 0xA7, 0x6C, 0x9F, 0x76, 0xA8 -> "\u2022"
                0xFC, 0xD6 -> "\u2713"
                0x6F, 0x71, 0x72 -> "\u25A1"
                0xD8 -> "\u27A2"
                0x20 -> " "
                else -> if (FontNames.symbolic(font)) "\u2022" else (s[0] - 0xF000).toString()
            }
        }
        val plain = if (s.any { it in '\uFB00'..'\uFB06' }) Normalizer.normalize(s, Normalizer.Form.NFKC) else s
        return plain.replace('\t', ' ').replace('\u00A0', ' ').filter { it >= ' ' && it !in "\uFFFD\u00AD\uFEFF\u200B" }
    }

    // Lines and shapes

    private fun add(list: MutableList<Box>, box: Box) {
        val seen = box.clip(clip).clip(sheet)
        if (seen.w > 0 && seen.h > 0) list += seen
    }

    override fun appendRectangle(p0: PointF, p1: PointF, p2: PointF, p3: PointF) {
        path += Sub(listOf(p0, p1, p2, p3, p0).map { place(it.x.toDouble(), it.y.toDouble()) }.toMutableList())
        at = p0
    }

    override fun moveTo(x: Float, y: Float) {
        path += Sub(mutableListOf(place(x.toDouble(), y.toDouble())))
        at = PointF(x, y)
    }

    override fun lineTo(x: Float, y: Float) {
        if (path.isEmpty()) return moveTo(x, y)
        path.last().points += place(x.toDouble(), y.toDouble())
        at = PointF(x, y)
    }

    override fun curveTo(x1: Float, y1: Float, x2: Float, y2: Float, x3: Float, y3: Float) {
        if (path.isEmpty()) moveTo(x1, y1)
        path.last().apply {
            curved = true
            points += place(x1.toDouble(), y1.toDouble())
            points += place(x2.toDouble(), y2.toDouble())
            points += place(x3.toDouble(), y3.toDouble())
        }
        at = PointF(x3, y3)
    }

    override fun getCurrentPoint() = at

    override fun closePath() {
        path.lastOrNull()?.let { if (it.points.size > 2) it.points += it.points.first() }
    }

    override fun clip(rule: Path.FillType) {
        clipNext = true
    }

    private fun bounds(s: Sub) = Box(s.points.minOf { it[0] }, s.points.minOf { it[1] }, s.points.maxOf { it[0] }, s.points.maxOf { it[1] })

    private fun finish() {
        if (clipNext) {
            clipNext = false
            clip = if (path.isEmpty()) clip else path.map { bounds(it) }.reduce(Box::union).clip(clip)
        }
        path.clear()
    }

    override fun endPath() = finish()

    override fun strokePath() {
        stroke()
        finish()
    }

    override fun fillPath(rule: Path.FillType) {
        fill()
        finish()
    }

    override fun fillAndStrokePath(rule: Path.FillType) {
        fill()
        stroke()
        finish()
    }

    override fun shadingFill(name: COSName) {
        if (clip.w < out.w * 0.9 || clip.h < out.h * 0.9) add(out.shapes, clip)
    }

    private fun stroke() {
        val color = rgb(graphicsState.strokingColor)
        for (s in path) {
            if (s.points.size < 2 || unseen(color, s)) continue
            if (s.curved || s.points.zipWithNext().any { (a, b) -> abs(a[0] - b[0]) > 0.8 && abs(a[1] - b[1]) > 0.8 }) {
                add(out.shapes, bounds(s).grow(0.5))
                continue
            }
            for ((a, b) in s.points.zipWithNext()) rule(Box(min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])), color)
        }
    }

    /** White shows only on top of a coloured area. */
    private fun unseen(color: Int, s: Sub): Boolean {
        if (color != WHITE) return false
        val b = bounds(s)
        return out.fills.none { it.color != WHITE && it.box.has(b.cx, b.cy) }
    }

    private fun fill() {
        val color = rgb(graphicsState.nonStrokingColor)
        for (s in path) {
            if (s.points.size < 3) continue
            val box = bounds(s)
            val square = !s.curved && s.points.zipWithNext().all { (a, b) -> abs(a[0] - b[0]) < 0.3 || abs(a[1] - b[1]) < 0.3 }
            when {
                square && min(box.w, box.h) < 2.6 -> if (!unseen(color, s)) rule(box, color)
                square -> box.clip(clip).clip(sheet).let { if (it.w > 0 && it.h > 0) out.fills += Fill(it, color) }
                !unseen(color, s) -> add(out.shapes, box)
            }
        }
    }

    private fun rule(box: Box, color: Int) {
        val seen = box.grow(0.05).clip(clip.grow(1.0)).clip(sheet)
        if (seen.w > 0 && seen.h > 0) out.rules += Rule(seen, color)
    }

    override fun drawImage(image: PDImage) {
        val m = graphicsState.currentTransformationMatrix
        val corners = listOf(0f to 0f, 1f to 0f, 0f to 1f, 1f to 1f).map { (x, y) ->
            m.transformPoint(x, y).let { place(it.x.toDouble(), it.y.toDouble()) }
        }
        val box = Box(corners.minOf { it[0] }, corners.minOf { it[1] }, corners.maxOf { it[0] }, corners.maxOf { it[1] })
        val seen = box.clip(clip).clip(sheet)
        // A picture a hair thick is a border drawn by a program that knows nothing better.
        if (min(seen.w, seen.h) in 0.0..2.0) rule(seen, 0) else add(out.images, box)
    }

    private fun rgb(color: PDColor): Int = try {
        color.toRGB() and 0xFFFFFF
    } catch (_: Exception) {
        0
    }

    companion object {
        const val WHITE = 0xFFFFFF
    }
}

/** Turns the font names inside PDFs into the ones Word lists. */
object FontNames {
    private val known = listOf(
        "timesnewroman" to "Times New Roman", "times" to "Times New Roman", "nimbusrom" to "Times New Roman", "liberationserif" to "Times New Roman",
        "arialnarrow" to "Arial Narrow", "arialblack" to "Arial Black", "arial" to "Arial", "helvetica" to "Arial", "nimbussan" to "Arial", "liberationsans" to "Arial",
        "couriernew" to "Courier New", "courier" to "Courier New", "liberationmono" to "Courier New",
        "calibri" to "Calibri", "carlito" to "Calibri", "cambria" to "Cambria", "caladea" to "Cambria", "bookmanoldstyle" to "Bookman Old Style",
        "bookantiqua" to "Book Antiqua", "palatino" to "Palatino Linotype", "garamond" to "Garamond", "georgia" to "Georgia", "verdana" to "Verdana",
        "tahoma" to "Tahoma", "trebuchet" to "Trebuchet MS", "segoeui" to "Segoe UI", "centurygothic" to "Century Gothic", "century" to "Century",
        "comicsans" to "Comic Sans MS", "consolas" to "Consolas", "cmr" to "Cambria", "cmbx" to "Cambria", "cmti" to "Cambria", "sfrm" to "Cambria",
        "symbol" to "Times New Roman", "wingdings" to "Times New Roman",
    )
    private val families = HashMap<String, String>()
    private val style = Regex("(?i)[-,_ ]?(bold|italic|oblique|regular|roman|medium|light|semibold|demi|black|heavy|book|mt|ps|psmt)+$")

    private fun raw(font: PDFont) = (font.name ?: "").substringAfter('+')

    fun family(font: PDFont): String = families.getOrPut(raw(font)) {
        val name = raw(font)
        val key = name.lowercase().filter { it.isLetterOrDigit() }
        known.firstOrNull { key.startsWith(it.first) }?.second ?: name.substringBefore(',').substringBefore('-').replace(style, "")
            .replace(Regex("(?<=[a-z])(?=[A-Z])"), " ").ifBlank { "Times New Roman" }
    }

    fun symbolic(font: PDFont) = raw(font).lowercase().let { "symbol" in it || "wingding" in it || "webding" in it || "dingbat" in it }

    fun bold(font: PDFont): Boolean {
        val n = raw(font).lowercase()
        return "bold" in n || "black" in n || "heavy" in n || "demi" in n || n.startsWith("cmbx") || (font.fontDescriptor?.fontWeight ?: 0f) >= 600
    }

    fun italic(font: PDFont): Boolean {
        val n = raw(font).lowercase()
        return "italic" in n || "oblique" in n || n.startsWith("cmti") || abs(font.fontDescriptor?.italicAngle ?: 0f) > 4
    }

    /** Height of a single-spaced line, as a multiple of the font size. */
    fun lineHeight(family: String) = when (family) {
        "Calibri" -> 1.2207
        "Cambria" -> 1.1724
        "Segoe UI" -> 1.33
        "Verdana" -> 1.2154
        "Tahoma" -> 1.207
        "Georgia" -> 1.136
        "Courier New" -> 1.1328
        "Garamond" -> 1.125
        else -> 1.1499
    }
}
