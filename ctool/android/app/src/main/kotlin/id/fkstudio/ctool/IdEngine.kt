package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Typeface
import androidx.exifinterface.media.ExifInterface
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import com.tom_roush.pdfbox.util.Matrix as PdfMatrix
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.math.ceil
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** IMG-05. One cut-out, framed to an exact paper size, as a file for upload and as a sheet to print. */
object PassportEngine {
    private const val DIGITAL_DPI = 600
    private const val PRINT_DPI = 300
    private const val GAP_MM = 2.0

    fun run(job: JobContext): Map<String, Any?> {
        val wMm = job.double("width_mm", 30.0)
        val hMm = job.double("height_mm", 40.0)
        val name = job.string("name")
        val output = job.string("output", "both")
        val frame = frame(job, px(wMm, DIGITAL_DPI), px(hMm, DIGITAL_DPI))
        job.progress(0.55)
        var missed = false
        val target = (job.double("target_kb", 0.0) * 1024).toInt()
        if (output != "print") {
            val file = job.output("$name.jpg")
            val data = fit(frame, target)
            missed = target > 0 && data.size > target
            file.writeBytes(data)
            stampDpi(file, DIGITAL_DPI)
        }
        job.progress(0.7)
        if (output != "digital") {
            val print = Bitmap.createScaledBitmap(frame, px(wMm, PRINT_DPI), px(hMm, PRINT_DPI), true)
            if (job.string("paper", "4r") == "a4") {
                sheet(print, wMm, hMm, 210.0, 297.0, 8.0).let { page ->
                    val data = ImageEngine.jpeg(page, 94, Color.WHITE)
                    ImagePdfWriter(job.output("${name}_cetak-A4.pdf").outputStream().buffered()).use {
                        it.addPage(data, page.width, page.height, 210 * 72 / 25.4, 297 * 72 / 25.4)
                    }
                    page.recycle()
                }
            } else {
                val page = sheet(print, wMm, hMm, 102.0, 152.0, 3.0)
                val file = job.output("${name}_cetak-4R.jpg")
                file.writeBytes(ImageEngine.jpeg(page, 95, Color.WHITE))
                stampDpi(file, PRINT_DPI)
                page.recycle()
            }
            print.recycle()
        }
        frame.recycle()
        return mapOf("target_missed" to missed, "target" to target)
    }

    private fun px(mm: Double, dpi: Int) = (mm / 25.4 * dpi).roundToInt()

    /** Print shops and forms read the size in centimetres from this tag. */
    private fun stampDpi(file: File, dpi: Int) = ExifInterface(file.path).run {
        setAttribute(ExifInterface.TAG_X_RESOLUTION, "$dpi/1")
        setAttribute(ExifInterface.TAG_Y_RESOLUTION, "$dpi/1")
        setAttribute(ExifInterface.TAG_RESOLUTION_UNIT, "2")
        saveAttributes()
    }

    private fun fit(bitmap: Bitmap, target: Int): ByteArray {
        val out = ByteArrayOutputStream()
        fun at(q: Int): ByteArray { out.reset(); bitmap.compress(Bitmap.CompressFormat.JPEG, q, out); return out.toByteArray() }
        // The size tag added afterwards takes a few hundred bytes.
        val room = target - 1024
        if (target <= 0) return at(95)
        var lo = 30
        var hi = 96
        var best: ByteArray? = null
        while (lo <= hi) {
            val mid = (lo + hi) / 2
            val data = at(mid)
            if (data.size <= room) { best = data; lo = mid + 1 } else hi = mid - 1
        }
        return best ?: at(30)
    }

    /**
     * [view] is the part of the photo inside the frame: left, top and width as fractions of the
     * photo's width and height. The frame's own shape gives the rest.
     */
    private fun frame(job: JobContext, w: Int, h: Int): Bitmap {
        val view = (job.options["view"] as List<*>).map { (it as Number).toDouble() }
        val input = job.inputs.first()
        val size = ImageEngine.size(input)
        val full = w / view[2]
        val photo = ImageEngine.decode(input, maxSide = ceil(full * max(1.0, size.height.toDouble() / size.width)).toInt().coerceIn(64, 4096))
        job.progress(0.25)
        val scale = (full / photo.width).toFloat()
        val place = Matrix().apply {
            postScale(scale, scale)
            postTranslate((-view[0] * full).toFloat(), (-view[1] * full * photo.height / photo.width).toFloat())
        }
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
        canvas.drawBitmap(photo, place, paint)
        val mask = BitmapFactory.decodeFile(job.string("mask"))
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN)
        canvas.drawBitmap(
            mask, Matrix(place).apply { preScale(photo.width.toFloat() / mask.width, photo.height.toFloat() / mask.height) }, paint,
        )
        mask.recycle()
        photo.recycle()
        BgEngine.cleanEdges(out)
        canvas.drawColor(job.int("color", Color.RED), PorterDuff.Mode.DST_OVER)
        return out
    }

    /** As many copies as fit, whichever way round gives more, with hairlines to cut along. */
    private fun sheet(photo: Bitmap, wMm: Double, hMm: Double, paperW: Double, paperH: Double, edge: Double): Bitmap {
        fun count(space: Double, item: Double) = ((space - edge * 2 + GAP_MM) / (item + GAP_MM)).toInt()
        val upright = count(paperW, wMm) * count(paperH, hMm)
        val turned = count(paperW, hMm) * count(paperH, wMm)
        val turn = turned > upright
        val iw = if (turn) hMm else wMm
        val ih = if (turn) wMm else hMm
        val cols = max(1, count(paperW, iw))
        val rows = max(1, count(paperH, ih))
        val page = Bitmap.createBitmap(px(paperW, PRINT_DPI), px(paperH, PRINT_DPI), Bitmap.Config.ARGB_8888)
        page.eraseColor(Color.WHITE)
        val canvas = Canvas(page)
        val line = Paint().apply { color = Color.rgb(190, 190, 190); style = Paint.Style.STROKE; strokeWidth = 1f }
        val item = if (turn) photo.copy(Bitmap.Config.ARGB_8888, false).rotated(90) else photo
        val gap = px(GAP_MM, PRINT_DPI)
        val x0 = (page.width - cols * item.width - (cols - 1) * gap) / 2
        val y0 = (page.height - rows * item.height - (rows - 1) * gap) / 2
        for (r in 0 until rows) for (c in 0 until cols) {
            val x = (x0 + c * (item.width + gap)).toFloat()
            val y = (y0 + r * (item.height + gap)).toFloat()
            canvas.drawBitmap(item, x, y, null)
            canvas.drawRect(x - 1, y - 1, x + item.width, y + item.height, line)
        }
        return page
    }
}

/** Stamps a purpose across an identity card and blacks out what the recipient does not need. */
object ProtectEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val bitmap = ImageEngine.decode(job.inputs.first(), maxPixels = 16_000_000L)
        job.progress(0.3)
        val canvas = Canvas(bitmap)
        canvas.drawColor(Color.WHITE, PorterDuff.Mode.DST_OVER)
        // Solid, on purpose: blurred or pixelated digits can be worked out again.
        val block = Paint().apply { color = Color.BLACK }
        for (item in (job.options["boxes"] as? List<*>).orEmpty()) {
            val b = (item as List<*>).map { (it as Number).toFloat() }
            canvas.drawRect(b[0] * bitmap.width, b[1] * bitmap.height, b[2] * bitmap.width, b[3] * bitmap.height, block)
        }
        val text = job.string("text").trim()
        if (text.isNotEmpty()) stamp(canvas, text, job.double("size", 0.04), job.double("opacity", 0.45), bitmap.width, bitmap.height)
        job.progress(0.7)
        job.output(job.string("name") + ".jpg").outputStream().buffered().use { bitmap.compress(Bitmap.CompressFormat.JPEG, 92, it) }
        bitmap.recycle()
        return emptyMap()
    }

    /** Diagonal rows, shifted every other line. The app draws its preview with the same numbers. */
    private fun stamp(canvas: Canvas, text: String, size: Double, opacity: Double, w: Int, h: Int) {
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = (size * w).toFloat()
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            color = Color.WHITE
            alpha = (opacity * 255).roundToInt()
        }
        val edge = Paint(fill).apply {
            style = Paint.Style.STROKE
            strokeWidth = fill.textSize * 0.12f
            strokeJoin = Paint.Join.ROUND
            color = Color.BLACK
            alpha = (opacity * 255).roundToInt()
        }
        val step = fill.measureText(text) + fill.textSize * 1.6f
        val row = fill.textSize * 3.2f
        val reach = hypot(w.toFloat(), h.toFloat()) / 2
        canvas.save()
        canvas.translate(w / 2f, h / 2f)
        canvas.rotate(-28f)
        var line = 0
        var y = -reach
        while (y < reach + row) {
            var x = -reach - if (line % 2 == 0) 0f else step / 2
            while (x < reach) {
                canvas.drawText(text, x, y, edge)
                canvas.drawText(text, x, y, fill)
                x += step
            }
            y += row
            line++
        }
        canvas.restore()
    }
}

/** DOC-11. Puts pictures of a signature on PDF pages without touching anything else. */
object SignEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        PdfEngine.open(input, job.workDir).use { doc ->
            val certified = runCatching { doc.signatureDictionaries.isNotEmpty() }.getOrDefault(false)
            val images = HashMap<String, com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject>()
            val marks = (job.options["marks"] as List<*>).map { it as Map<*, *> }
            marks.forEachIndexed { i, m ->
                job.progress(0.1 + 0.6 * i / marks.size)
                val path = m["image"] as String
                val image = images.getOrPut(path) {
                    LosslessFactory.createFromImage(doc, BitmapFactory.decodeFile(path) ?: throw ToolException(ErrorCode.CORRUPT, input.name))
                }
                val page = doc.getPage((m["page"] as Number).toInt() - 1)
                val box = page.cropBox
                val turn = ((page.rotation % 360) + 360) % 360
                val shownW = if (turn % 180 == 0) box.width else box.height
                val shownH = if (turn % 180 == 0) box.height else box.width
                fun f(key: String) = (m[key] as Number).toFloat()
                val w = f("w") * shownW
                val h = w * image.height / image.width
                val x = f("x") * shownW
                val y = shownH - f("y") * shownH - h
                PDPageContentStream(doc, page, PDPageContentStream.AppendMode.APPEND, true, true).use {
                    // From "as the reader sees it" to the page's own, possibly rotated, coordinates.
                    it.transform(
                        when (turn) {
                            90 -> PdfMatrix(0f, 1f, -1f, 0f, box.lowerLeftX + box.width, box.lowerLeftY)
                            180 -> PdfMatrix(-1f, 0f, 0f, -1f, box.lowerLeftX + box.width, box.lowerLeftY + box.height)
                            270 -> PdfMatrix(0f, -1f, 1f, 0f, box.lowerLeftX, box.lowerLeftY + box.height)
                            else -> PdfMatrix(1f, 0f, 0f, 1f, box.lowerLeftX, box.lowerLeftY)
                        },
                    )
                    it.drawImage(image, x, y, w, h)
                }
            }
            PdfEngine.save(doc, job.output(job.string("name") + ".pdf"), job)
            return mapOf("certificate_broken" to certified)
        }
    }

    /** Lifts ink off a photo of a signature on paper, whatever the light, and trims the rest. */
    fun fromPhoto(input: InputFile, out: File): String {
        val photo = ImageEngine.decode(input, maxSide = 1400)
        val w = photo.width
        val h = photo.height
        val pixels = IntArray(w * h)
        photo.getPixels(pixels, 0, w, 0, 0, w, h)
        photo.recycle()
        val light = FloatArray(w * h) {
            val p = pixels[it]
            ((p shr 16 and 255) * 0.3f + (p shr 8 and 255) * 0.59f + (p and 255) * 0.11f) / 255f
        }
        val paper = BgEngine.box(light, w, h, max(w, h) / 16)
        var left = w; var top = h; var right = -1; var bottom = -1
        for (y in 0 until h) for (x in 0 until w) {
            val i = y * w + x
            val a = ((paper[i] - light[i] - 0.09f) / 0.16f).coerceIn(0f, 1f)
            pixels[i] = (a * 255).roundToInt() shl 24 or 0x14183A
            if (a > 0.5f) { left = min(left, x); right = max(right, x); top = min(top, y); bottom = max(bottom, y) }
        }
        if (right - left < 24 || bottom - top < 8) throw ToolException("E_NO_INK", input.name)
        val pad = 8
        left = max(0, left - pad); top = max(0, top - pad); right = min(w - 1, right + pad); bottom = min(h - 1, bottom + pad)
        val all = Bitmap.createBitmap(pixels, w, h, Bitmap.Config.ARGB_8888)
        val cut = Bitmap.createBitmap(all, left, top, right - left + 1, bottom - top + 1)
        out.parentFile!!.mkdirs()
        out.outputStream().use { cut.compress(Bitmap.CompressFormat.PNG, 100, it) }
        return out.path
    }
}
