package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import kotlin.math.max
import kotlin.math.roundToInt

/** Straightens photographed cards and prints them at their real size, front and back on one sheet. */
object CardEngine {
    /** ISO ID-1, the size of a KTP, SIM or bank card. */
    private const val CARD_W = 85.6
    private const val CARD_H = 53.98
    private const val DPI = 300

    private fun px(mm: Double) = (mm / 25.4 * DPI).roundToInt()

    fun run(job: JobContext): Map<String, Any?> {
        val corners = job.options["corners"] as List<*>
        val cards = job.inputs.mapIndexed { i, input ->
            job.progress(0.1 + 0.3 * i)
            straighten(input, (corners[i] as List<*>).map { (it as Number).toFloat() })
        }
        val page = Bitmap.createBitmap(px(210.0), px(297.0), Bitmap.Config.ARGB_8888)
        page.eraseColor(Color.WHITE)
        val canvas = Canvas(page)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG)
        if (job.bool("gray")) paint.colorFilter = ColorMatrixColorFilter(ColorMatrix().apply { setSaturation(0f) })
        val line = Paint().apply { style = Paint.Style.STROKE; color = Color.rgb(200, 200, 200); strokeWidth = 1f }
        val gap = px(6.0)
        val w = cards[0].width
        val h = cards[0].height
        val left = (page.width - w * 2 - gap) / 2
        var y = px(20.0)
        repeat(job.int("copies", 1)) {
            cards.forEachIndexed { i, card ->
                // A single side stands in the middle; two sides stand next to each other.
                val x = if (cards.size == 1) (page.width - w) / 2 else left + i * (w + gap)
                canvas.drawBitmap(card, x.toFloat(), y.toFloat(), paint)
                canvas.drawRect(x - 1f, y - 1f, (x + w).toFloat(), (y + h).toFloat(), line)
            }
            y += h + gap
        }
        cards.forEach { it.recycle() }
        job.progress(0.8)
        val data = ImageEngine.jpeg(page, 92, Color.WHITE)
        ImagePdfWriter(job.output(job.string("name") + ".pdf").outputStream().buffered()).use {
            it.addPage(data, page.width, page.height, 210 * 72 / 25.4, 297 * 72 / 25.4)
        }
        page.recycle()
        return emptyMap()
    }

    /** [q] is top-left, top-right, bottom-right, bottom-left, as fractions of the photo. */
    private fun straighten(input: InputFile, q: List<Float>): Bitmap {
        val photo = ImageEngine.decode(input, maxSide = 3600)
        val w = px(CARD_W)
        val h = px(CARD_H)
        val from = FloatArray(8) { q[it] * if (it % 2 == 0) photo.width else photo.height }
        val to = floatArrayOf(0f, 0f, w.toFloat(), 0f, w.toFloat(), h.toFloat(), 0f, h.toFloat())
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        out.eraseColor(Color.WHITE)
        Canvas(out).drawBitmap(photo, Matrix().apply { setPolyToPoly(from, 0, to, 0, 4) }, Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG))
        photo.recycle()
        return out
    }
}

/** IMG-12. The app works out where everything goes; this only paints it at full size. */
object CollageEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val w = job.int("width", 2000).coerceIn(64, 8000)
        val h = job.int("height", 2000).coerceIn(64, 16000)
        val page = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        page.eraseColor(job.int("color", Color.WHITE))
        val canvas = Canvas(page)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
        val radius = (job.double("radius", 0.0) * w).toFloat()
        val cells = (job.options["cells"] as List<*>).map { it as Map<*, *> }
        cells.forEachIndexed { i, cell ->
            job.progress(0.85 * i / cells.size)
            fun box(key: String) = (cell[key] as List<*>).map { (it as Number).toDouble() }
            val (l, t, r, b) = box("to")
            val (sl, st, sr, sb) = box("from")
            val to = RectF((l * w).toFloat(), (t * h).toFloat(), (r * w).toFloat(), (b * h).toFloat())
            // Only as many pixels as the cell can show.
            val input = job.inputs[i]
            val full = ImageEngine.size(input)
            val need = max(to.width() / ((sr - sl) * full.width), to.height() / ((sb - st) * full.height)).coerceAtMost(1.0)
            val photo = ImageEngine.decode(input, maxSide = (max(full.width, full.height) * need).roundToInt().coerceAtLeast(32))
            val from = Rect(
                (sl * photo.width).roundToInt(), (st * photo.height).roundToInt(),
                (sr * photo.width).roundToInt(), (sb * photo.height).roundToInt(),
            )
            canvas.save()
            if (radius > 0) canvas.clipPath(Path().apply { addRoundRect(to, radius, radius, Path.Direction.CW) })
            canvas.drawBitmap(photo, from, to, paint)
            canvas.restore()
            photo.recycle()
        }
        job.output(job.string("name") + ".jpg").outputStream().buffered().use { page.compress(Bitmap.CompressFormat.JPEG, 92, it) }
        page.recycle()
        return emptyMap()
    }
}
