package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import java.io.File

/** Application letters and CVs, set in real text so recruiters and their software can read them. */
object LetterEngine {
    private const val W = 595
    private const val H = 842

    /** Writes down the page and moves on to a new one when a line no longer fits. */
    private class Writer(private val doc: PdfDocument, val top: Float, val bottom: Float, private val backdrop: (Canvas) -> Unit = {}) {
        private var page: PdfDocument.Page? = null
        private var count = 0
        var y = top
        lateinit var canvas: Canvas

        init { next() }

        fun next() {
            page?.let { doc.finishPage(it) }
            count++
            page = doc.startPage(PdfDocument.PageInfo.Builder(W, H, count).create())
            canvas = page!!.canvas
            backdrop(canvas)
            y = top
        }

        /** Keeps a heading with at least the start of what follows it. */
        fun need(space: Float) {
            if (y + space > H - bottom) next()
        }

        fun text(
            text: String, paint: TextPaint, x: Float, width: Float, align: Layout.Alignment = Layout.Alignment.ALIGN_NORMAL,
            leading: Float = 1.32f, justify: Boolean = false,
        ) {
            if (text.isEmpty()) return
            val builder = StaticLayout.Builder.obtain(text, 0, text.length, paint, width.toInt()).setAlignment(align)
                .setLineSpacing(0f, leading).setIncludePad(false)
            if (justify) builder.setJustificationMode(Layout.JUSTIFICATION_MODE_INTER_WORD)
            val layout = builder.build()
            var line = 0
            while (line < layout.lineCount) {
                val start = layout.getLineTop(line)
                var end = line
                while (end < layout.lineCount && y + layout.getLineBottom(end) - start <= H - bottom) end++
                if (end == line) {
                    if (y > top) { next(); continue }
                    end = line + 1
                }
                val height = layout.getLineBottom(end - 1) - start
                canvas.save()
                canvas.translate(x, y - start)
                canvas.clipRect(0f, start.toFloat(), width, start + height.toFloat())
                layout.draw(canvas)
                canvas.restore()
                y += height
                line = end
                if (line < layout.lineCount) next()
            }
        }

        fun close() {
            page?.let { doc.finishPage(it) }
            page = null
        }
    }

    private fun paint(job: JobContext, font: String?, size: Float, color: Int = Color.rgb(20, 24, 58)) =
        // Linear and unhinted: otherwise widths are rounded to whole points and words run together.
        TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG).apply {
            hinting = Paint.HINTING_OFF
            typeface = when (font) {
                null -> Typeface.SERIF
                else -> Typeface.createFromAsset(job.context.assets, Fonts.path(font))
            }
            textSize = size
            this.color = color
        }

    private fun JobContext.list(key: String) = (options[key] as? List<*>).orEmpty()
    private fun save(doc: PdfDocument, job: JobContext) {
        CancellableOutputStream(job.output(job.string("name") + ".pdf").outputStream().buffered(), job).use { doc.writeTo(it) }
        doc.close()
    }

    fun letter(job: JobContext): Map<String, Any?> {
        val doc = PdfDocument()
        val left = 71f
        val width = W - left * 2
        val body = paint(job, null, 11.5f, Color.BLACK)
        val w = Writer(doc, 64f, 60f)
        fun gap(v: Float) { w.y += v }
        w.text(job.string("place_date"), body, left, width, Layout.Alignment.ALIGN_OPPOSITE)
        gap(12f)
        fun pairs(items: List<*>, label: Float) {
            for (item in items) {
                val (k, v) = (item as List<*>).map { it as String }
                w.need(18f)
                val y = w.y
                w.text(k, body, left, label)
                val end = w.y
                w.y = y
                w.canvas.drawText(":", left + label, y - body.fontMetrics.ascent, body)
                w.text(v, body, left + label + 10, width - label - 10)
                w.y = maxOf(w.y, end)
            }
        }
        pairs(job.list("head"), 62f)
        gap(12f)
        w.text(job.string("recipient"), body, left, width)
        gap(12f)
        for (block in job.list("blocks")) {
            if (block is String) w.text(block, body, left, width, justify = true, leading = 1.4f) else pairs(block as List<*>, 128f)
            gap(9f)
        }
        // The signature belongs with its closing line.
        w.need(120f)
        gap(8f)
        val right = left + width * 0.58f
        w.text(job.string("closing"), body, right, width * 0.42f)
        val sign = job.string("signature").takeIf { it.isNotEmpty() }?.let { BitmapFactory.decodeFile(it) }
        if (sign != null) {
            val h = 48f
            val sw = minOf(h * sign.width / sign.height, width * 0.4f)
            w.canvas.drawBitmap(sign, null, RectF(right, w.y + 4, right + sw, w.y + 4 + sw * sign.height / sign.width), Paint(Paint.FILTER_BITMAP_FLAG))
        }
        gap(58f)
        w.text(job.string("sender"), body, right, width * 0.42f)
        w.close()
        save(doc, job)
        return emptyMap()
    }

    fun cv(job: JobContext): Map<String, Any?> {
        val doc = PdfDocument()
        if (job.string("template", "plain") == "side") sideCv(job, doc) else plainCv(job, doc)
        save(doc, job)
        return emptyMap()
    }

    private val muted = Color.rgb(83, 89, 125)

    private fun photo(job: JobContext, w: Int, h: Int): Bitmap? {
        val path = job.string("photo").ifEmpty { return null }
        val source = ImageEngine.decode(InputFile(path, File(path).name), maxSide = 900)
        val out = Bitmap.createBitmap(w * 4, h * 4, Bitmap.Config.ARGB_8888)
        ImageEngine.drawCover(Canvas(out), source, out.width, out.height, Paint(Paint.FILTER_BITMAP_FLAG))
        source.recycle()
        return out
    }

    private fun sections(job: JobContext, w: Writer, x: Float, width: Float, accent: Int, onlyMain: Boolean) {
        val heading = paint(job, Fonts.BOLD, 12.5f)
        val title = paint(job, Fonts.BOLD, 10.5f)
        val small = paint(job, Fonts.REGULAR, 9.4f, muted)
        val body = paint(job, Fonts.REGULAR, 9.8f)
        for (item in job.list("sections")) {
            val s = item as Map<*, *>
            if (onlyMain && s["side"] == true) continue
            w.need(58f)
            w.y += 13f
            w.text(s["title"] as String, heading, x, width)
            w.canvas.drawRect(x, w.y + 3, x + 26, w.y + 5.5f, Paint().apply { color = accent })
            w.y += 12f
            (s["text"] as? String)?.let { w.text(it, body, x, width, leading = 1.42f) }
            for (entry in (s["items"] as? List<*>).orEmpty()) {
                val e = entry as Map<*, *>
                val period = e["period"] as? String ?: ""
                w.need(34f)
                val y = w.y
                val room = if (period.isEmpty()) 0f else small.measureText(period) + 12
                w.text(e["title"] as String, title, x, width - room)
                if (period.isNotEmpty()) w.canvas.drawText(period, x + width - room + 12, y - title.fontMetrics.ascent, small)
                (e["place"] as? String)?.takeIf { it.isNotEmpty() }?.let { w.text(it, small, x, width) }
                for (line in (e["lines"] as? List<*>).orEmpty()) {
                    w.need(14f)
                    w.canvas.drawCircle(x + 3, w.y - body.fontMetrics.ascent * 0.62f, 1.5f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accent })
                    w.text(line as String, body, x + 11, width - 11)
                }
                w.y += 7f
            }
        }
    }

    /** One column, no boxes: the layout applicant tracking software reads best. */
    private fun plainCv(job: JobContext, doc: PdfDocument) {
        val x = 50f
        val width = W - x * 2
        val accent = job.int("accent", Color.BLUE)
        val w = Writer(doc, 48f, 46f)
        val picture = photo(job, 66, 88)
        val room = if (picture == null) width else width - 82
        picture?.let { w.canvas.drawBitmap(it, null, RectF(W - x - 66, w.y, W - x, w.y + 88), Paint(Paint.FILTER_BITMAP_FLAG)) }
        val y = w.y
        w.text(job.string("full_name"), paint(job, "Gabarito-800", 25f), x, room, leading = 1.1f)
        w.text(job.string("headline"), paint(job, Fonts.BOLD, 11.5f, muted), x, room)
        w.y += 4f
        w.text(job.list("contacts").joinToString("   "), paint(job, Fonts.REGULAR, 9.6f, muted), x, room, leading = 1.5f)
        if (picture != null) w.y = maxOf(w.y, y + 92)
        sections(job, w, x, width, accent, onlyMain = false)
        w.close()
        picture?.recycle()
    }

    private fun sideCv(job: JobContext, doc: PdfDocument) {
        val accent = job.int("accent", Color.BLUE)
        val side = 182f
        val w = Writer(doc, 46f, 44f) { it.drawRect(0f, 0f, side, H.toFloat(), Paint().apply { color = accent }) }
        // Ink on the bright accents reads better than white does.
        val ink = Color.rgb(20, 24, 58)
        val x = 22f
        val room = side - x * 2
        photo(job, 96, 128)?.let {
            val r = RectF(x, w.y, x + 96, w.y + 128)
            w.canvas.save()
            w.canvas.clipPath(Path().apply { addRoundRect(r, 12f, 12f, Path.Direction.CW) })
            w.canvas.drawBitmap(it, null, r, Paint(Paint.FILTER_BITMAP_FLAG))
            w.canvas.restore()
            w.y += 144f
            it.recycle()
        }
        val heading = paint(job, Fonts.BOLD, 11.5f, ink)
        val small = paint(job, Fonts.REGULAR, 9.3f, ink)
        w.text(job.string("contact_title"), heading, x, room)
        w.y += 5f
        for (c in job.list("contacts")) { w.text(c as String, small, x, room); w.y += 4f }
        for (item in job.list("sections")) {
            val s = item as Map<*, *>
            if (s["side"] != true || w.y > H - 90) continue
            w.y += 14f
            w.text(s["title"] as String, heading, x, room)
            w.y += 5f
            (s["text"] as? String)?.let { w.text(it, small, x, room, leading = 1.45f) }
        }
        w.y = w.top
        val mx = side + 26
        val width = W - mx - 34
        w.text(job.string("full_name"), paint(job, "Gabarito-800", 25f), mx, width, leading = 1.1f)
        w.text(job.string("headline"), paint(job, Fonts.BOLD, 11.5f, muted), mx, width)
        sections(job, w, mx, width, accent, onlyMain = true)
        w.close()
    }
}
