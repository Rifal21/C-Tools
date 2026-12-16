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
        var count = 0
            private set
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
        val modern = job.string("style") == "modern"
        val left = if (modern) 60f else 71f
        val width = W - left * 2
        val body = if (modern) paint(job, Fonts.REGULAR, 10.4f) else paint(job, null, 11.5f, Color.BLACK)
        val w = Writer(doc, 64f, 60f)
        fun gap(v: Float) { w.y += v }
        if (modern) {
            // A letterhead of one's own: name, ways to reach them, and a bar in the chosen colour.
            w.canvas.drawRect(0f, 0f, W.toFloat(), 12f, Paint().apply { color = job.int("accent", Color.BLUE) })
            w.y = 42f
            w.text(job.string("sender"), paint(job, "Gabarito-800", 23f), left, width, leading = 1.1f)
            gap(2f)
            w.text(job.list("contacts").joinToString("   "), paint(job, Fonts.REGULAR, 9.4f, muted), left, width, leading = 1.5f)
            gap(8f)
            w.canvas.drawRect(left, w.y, left + width, w.y + 0.8f, Paint().apply { color = Color.rgb(213, 219, 242) })
            gap(18f)
        }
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
        when (job.string("template", "plain")) {
            "side" -> sideCv(job, doc)
            "band" -> bandCv(job, doc)
            "timeline" -> timelineCv(job, doc)
            "classic" -> classicCv(job, doc)
            else -> plainCv(job, doc)
        }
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

    private fun rounded(canvas: Canvas, picture: Bitmap, r: RectF, radius: Float) {
        canvas.save()
        canvas.clipPath(Path().apply { addRoundRect(r, radius, radius, Path.Direction.CW) })
        canvas.drawBitmap(picture, null, r, Paint(Paint.FILTER_BITMAP_FLAG))
        canvas.restore()
    }

    /** Name and photo on a band of colour across the top; everything else in one calm column. */
    private fun bandCv(job: JobContext, doc: PdfDocument) {
        val accent = job.int("accent", Color.BLUE)
        val ink = Color.rgb(20, 24, 58)
        val x = 46f
        val width = W - x * 2
        val w = Writer(doc, 44f, 44f)
        val picture = photo(job, 84, 112)
        val room = if (picture == null) width else width - 104
        val name = paint(job, "Gabarito-800", 27f, ink)
        val headline = paint(job, Fonts.BOLD, 11.5f, ink)
        val small = paint(job, Fonts.REGULAR, 9.5f, ink)
        val contacts = job.list("contacts").joinToString("   ")
        // The band grows with what is on it, so it is measured before it is painted.
        fun height(text: String, p: TextPaint, leading: Float) = if (text.isEmpty()) 0 else
            StaticLayout.Builder.obtain(text, 0, text.length, p, room.toInt()).setLineSpacing(0f, leading).setIncludePad(false).build().height
        val text = height(job.string("full_name"), name, 1.1f) + height(job.string("headline"), headline, 1.32f) + 6 + height(contacts, small, 1.5f)
        val band = maxOf(text + 60f, if (picture == null) 0f else 148f)
        w.canvas.drawRect(0f, 0f, W.toFloat(), band, Paint().apply { color = accent })
        picture?.let { rounded(w.canvas, it, RectF(W - x - 84, (band - 112) / 2, W - x, (band + 112) / 2), 14f) }
        w.y = (band - text) / 2
        w.text(job.string("full_name"), name, x, room, leading = 1.1f)
        w.text(job.string("headline"), headline, x, room)
        w.y += 6f
        w.text(contacts, small, x, room, leading = 1.5f)
        w.y = band + 8f
        sections(job, w, x, width, accent, onlyMain = false)
        w.close()
        picture?.recycle()
    }

    /** Years down the left, joined by a line, so a career can be followed at a glance. */
    private fun timelineCv(job: JobContext, doc: PdfDocument) {
        val accent = job.int("accent", Color.BLUE)
        val x = 46f
        val width = W - x * 2
        val years = 108f
        val cx = x + years + 18
        val cw = width - years - 18
        val w = Writer(doc, 46f, 44f)
        val picture = photo(job, 66, 88)
        val room = if (picture == null) width else width - 82
        val y = w.y
        picture?.let { rounded(w.canvas, it, RectF(W - x - 66, y, W - x, y + 88), 12f) }
        w.text(job.string("full_name"), paint(job, "Gabarito-800", 27f), x, room, leading = 1.1f)
        w.text(job.string("headline"), paint(job, Fonts.BOLD, 11.5f, muted), x, room)
        w.y += 4f
        w.text(job.list("contacts").joinToString("   "), paint(job, Fonts.REGULAR, 9.6f, muted), x, room, leading = 1.5f)
        if (picture != null) w.y = maxOf(w.y, y + 92)
        val heading = paint(job, Fonts.BOLD, 12.5f)
        val title = paint(job, Fonts.BOLD, 10.5f)
        val small = paint(job, Fonts.BOLD, 9.2f, muted)
        val place = paint(job, Fonts.REGULAR, 9.4f, muted)
        val body = paint(job, Fonts.REGULAR, 9.8f)
        val line = Paint().apply { color = Color.rgb(213, 219, 242) }
        val dot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accent }
        val lx = x + years + 4
        for (item in job.list("sections")) {
            val s = item as Map<*, *>
            w.need(62f)
            w.y += 16f
            w.canvas.drawRoundRect(RectF(x, w.y - 3, x + 5, w.y + 15), 2.5f, 2.5f, dot)
            w.text(s["title"] as String, heading, x + 13, width - 13)
            w.y += 8f
            (s["text"] as? String)?.let { w.text(it, body, x + 13, width - 13, leading = 1.42f) }
            for (entry in (s["items"] as? List<*>).orEmpty()) {
                val e = entry as Map<*, *>
                w.need(40f)
                val from = w.y
                val page = w.count
                val canvas = w.canvas
                w.text(e["period"] as? String ?: "", small, x, years - 8)
                val yearsEnd = w.y
                if (w.count == page) w.y = from
                w.text(e["title"] as String, title, cx, cw)
                (e["place"] as? String)?.takeIf { it.isNotEmpty() }?.let { w.text(it, place, cx, cw) }
                for (l in (e["lines"] as? List<*>).orEmpty()) {
                    w.need(14f)
                    w.canvas.drawCircle(cx + 3, w.y - body.fontMetrics.ascent * 0.62f, 1.4f, dot)
                    w.text(l as String, body, cx + 11, cw - 11)
                }
                if (w.count == page) w.y = maxOf(w.y, yearsEnd)
                val foot = w.y
                w.y += 11f
                // It ends with the last entry instead of pointing at nothing.
                val to = if (entry === (s["items"] as List<*>).last()) foot else w.y
                // The line stops at the foot of a page and picks up at the head of the next.
                if (w.count == page) canvas.drawRect(lx - 0.6f, from + 6, lx + 0.6f, to, line)
                else w.canvas.drawRect(lx - 0.6f, w.top, lx + 0.6f, to, line)
                if (w.count == page) canvas.drawCircle(lx, from + 7, 3.6f, dot)
            }
        }
        w.close()
        picture?.recycle()
    }

    /** Serif, centred and black on white, for offices that expect a formal paper. */
    private fun classicCv(job: JobContext, doc: PdfDocument) {
        val x = 64f
        val width = W - x * 2
        val center = Layout.Alignment.ALIGN_CENTER
        val black = Color.BLACK
        val w = Writer(doc, 54f, 52f)
        fun serif(size: Float, style: Int = Typeface.NORMAL) = paint(job, null, size, black).apply { typeface = Typeface.create(Typeface.SERIF, style) }
        val picture = photo(job, 66, 88)
        val y = w.y
        // The text stays centred on the page, with equal room on both sides of it.
        val inset = if (picture == null) 0f else 74f
        picture?.let { w.canvas.drawBitmap(it, null, RectF(W - x - 66, y, W - x, y + 88), Paint(Paint.FILTER_BITMAP_FLAG)) }
        w.text(job.string("full_name").uppercase(), serif(20f, Typeface.BOLD).apply { letterSpacing = 0.06f }, x + inset, width - inset * 2, center, leading = 1.12f)
        w.y += 2f
        w.text(job.string("headline"), serif(12f, Typeface.ITALIC), x + inset, width - inset * 2, center)
        w.y += 4f
        w.text(job.list("contacts").joinToString("  |  "), serif(10f), x + inset, width - inset * 2, center, leading = 1.4f)
        if (picture != null) w.y = maxOf(w.y, y + 92)
        val heading = serif(11.5f, Typeface.BOLD).apply { letterSpacing = 0.08f }
        val title = serif(11f, Typeface.BOLD)
        val place = serif(10.5f, Typeface.ITALIC)
        val body = serif(10.7f)
        val rule = Paint().apply { color = black }
        for (item in job.list("sections")) {
            val s = item as Map<*, *>
            w.need(62f)
            w.y += 16f
            w.text((s["title"] as String).uppercase(), heading, x, width)
            w.canvas.drawRect(x, w.y + 2, x + width, w.y + 2.8f, rule)
            w.y += 9f
            (s["text"] as? String)?.let { w.text(it, body, x, width, leading = 1.36f, justify = '\n' !in it) }
            for (entry in (s["items"] as? List<*>).orEmpty()) {
                val e = entry as Map<*, *>
                val period = e["period"] as? String ?: ""
                w.need(36f)
                val top = w.y
                val room = if (period.isEmpty()) 0f else body.measureText(period) + 14
                w.text(e["title"] as String, title, x, width - room)
                if (period.isNotEmpty()) w.canvas.drawText(period, x + width - room + 14, top - title.fontMetrics.ascent, body)
                (e["place"] as? String)?.takeIf { it.isNotEmpty() }?.let { w.text(it, place, x, width) }
                for (l in (e["lines"] as? List<*>).orEmpty()) {
                    w.need(15f)
                    w.canvas.drawText("\u2022", x + 6, w.y - body.fontMetrics.ascent, body)
                    w.text(l as String, body, x + 18, width - 18)
                }
                w.y += 7f
            }
        }
        w.close()
        picture?.recycle()
    }
}
