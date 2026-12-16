package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.ByteArrayOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

/** DOC-13. PDF to an editable Word file, worked out entirely on the phone. */
object WordEngine {
    /** Sharp in print without making the file heavy. */
    private const val DPI = 200

    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.single()
        var scanned = 0
        PdfEngine.renderer(input).use { view ->
            val pages = PdfEngine.open(input, job.workDir).use { doc ->
                val reader = lazy { TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) }
                try {
                    doc.pages.mapIndexed { i, page ->
                        job.progress(0.6 * i / doc.numberOfPages)
                        val content = WordReader(page).read()
                        // A scan: one picture and no letters. The words are read off the picture instead.
                        if (content.glyphs.none { !it.blank } && content.images.any { it.w * it.h > content.w * content.h * 0.4 }) {
                            if (recognise(view, i, content, reader.value)) scanned++
                        }
                        content
                    }
                } finally {
                    if (reader.isInitialized()) reader.value.close()
                }
            }
            val document = WordLayout(pages).build { job.progress(0.6 + 0.2 * it) }
            val total = max(1, pages.sumOf { it.images.size + it.shapes.size / 20 })
            var drawn = 0
            val writer = WordWriter(document) { page, box ->
                job.progress(0.8 + 0.19 * (drawn++.toDouble() / total).coerceAtMost(1.0))
                cut(view, page, box)
            }
            writer.write(job.output(job.string("name") + ".docx"), job.string("name"))
        }
        return mapOf("scanned" to (scanned > 0))
    }

    /** The part of a page inside [box], exactly as it looks. */
    private fun cut(view: PdfRenderer, page: Int, box: Box): Picture? {
        val scale = (DPI / 72.0).coerceAtMost(2400 / max(box.w, box.h))
        val w = (box.w * scale).roundToInt()
        val h = (box.h * scale).roundToInt()
        if (w < 1 || h < 1) return null
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(Color.WHITE)
        val place = Matrix().apply {
            setTranslate(-box.l.toFloat(), -box.t.toFloat())
            postScale(scale.toFloat(), scale.toFloat())
        }
        view.openPage(page).use { it.render(bitmap, null, place, PdfRenderer.Page.RENDER_MODE_FOR_PRINT) }
        val out = ByteArrayOutputStream()
        val flat = fewColours(bitmap)
        bitmap.compress(if (flat) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, 90, out)
        bitmap.recycle()
        return Picture(out.toByteArray(), if (flat) "png" else "jpeg")
    }

    /** Drawings and screenshots stay crisp as PNG; photos are far smaller as JPEG. */
    private fun fewColours(b: Bitmap): Boolean {
        val seen = HashSet<Int>()
        for (y in 0 until b.height step max(1, b.height / 48)) for (x in 0 until b.width step max(1, b.width / 48)) seen += b.getPixel(x, y) and 0xF8F8F8
        return seen.size < 200
    }

    private fun recognise(view: PdfRenderer, index: Int, content: PageContent, reader: TextRecognizer): Boolean {
        val image = view.openPage(index).use { PdfEngine.render(it, 220 / 72.0, 9e6) }
        val scale = image.width / content.w
        val found = Tasks.await(reader.process(InputImage.fromBitmap(image, 0)))
        image.recycle()
        val lines = found.textBlocks.flatMap { it.lines }.filter { it.boundingBox != null && it.elements.isNotEmpty() && kotlin.math.abs(it.angle) < 8 }
        if (lines.isEmpty()) return false
        // Boxes hug the letters, so their height depends on which letters there are; the middle of many does not.
        fun size(l: com.google.mlkit.vision.text.Text.Line) = l.boundingBox!!.height() / scale * 0.82
        val sizes = lines.map(::size).sorted()
        val usual = (sizes[sizes.size / 2] * 2).roundToInt() / 2.0
        var order = 0
        for (line in lines) {
            val own = size(line)
            val size = if (own in usual * 0.78..usual * 1.28) usual else (own * 2).roundToInt() / 2.0
            val style = TextStyle("Times New Roman", size)
            val base = line.boundingBox!!.bottom / scale - size * 0.2
            var end: Double? = null
            for (word in line.elements) {
                val b = word.boundingBox ?: continue
                end?.let { content.glyphs += Glyph(" ", it, b.left / scale, base, style, order++) }
                content.glyphs += Glyph(word.text, b.left / scale, b.right / scale, base, style, order++)
                end = b.right / scale
            }
        }
        content.images.removeAll { it.w * it.h > content.w * content.h * 0.4 }
        return true
    }
}
