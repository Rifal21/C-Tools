package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import com.tom_roush.pdfbox.contentstream.PDFStreamEngine
import com.tom_roush.pdfbox.contentstream.operator.Operator
import com.tom_roush.pdfbox.contentstream.operator.state.Concatenate
import com.tom_roush.pdfbox.contentstream.operator.state.Restore
import com.tom_roush.pdfbox.contentstream.operator.state.Save
import com.tom_roush.pdfbox.cos.COSArray
import com.tom_roush.pdfbox.cos.COSBase
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.cos.COSStream
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.common.PDStream
import com.tom_roush.pdfbox.pdmodel.graphics.form.PDFormXObject
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.IdentityHashMap
import kotlin.math.max
import kotlin.math.min

/**
 * DOC-04. Re-encodes the pictures inside a PDF and leaves text and vectors alone, so the result
 * stays searchable. Rasterizing is a separate mode because it destroys that.
 */
object PdfCompressor {
    private class Level(val dpi: Int, val quality: Int)

    private val light = Level(220, 80)
    private val medium = Level(150, 70)
    private val strong = Level(96, 52)

    /** Best to worst. Target mode looks for the first rung that fits. */
    private val ladder = listOf(
        Level(200, 82), Level(170, 75), Level(150, 70), Level(130, 62), Level(110, 55),
        Level(96, 48), Level(84, 42), Level(72, 36), Level(60, 30), Level(50, 24), Level(40, 18),
    )

    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val original = input.file.length()
        job.requireSpace(original * 3)
        val raster = job.bool("rasterize")
        val mode = job.string("mode", "medium")
        val out = job.output(job.string("name") + ".pdf")
        val target = (job.double("target_kb", 0.0) * 1024).toLong()

        val attempt: (Level, (Double) -> Unit) -> File = if (raster) {
            { level, step -> File(job.workDir, "try.pdf").also { PdfEngine.rasterize(job, input, it, level.dpi, level.quality, step) } }
        } else {
            val sizes = displayedSizes(job, input);
            { level, step -> File(job.workDir, "try.pdf").also { recompress(job, input, it, level, sizes, step) } }
        }

        var missed = false
        val best: File
        if (mode == "target") {
            if (original <= target) {
                input.file.copyTo(out, overwrite = true)
                return mapOf("already_small" to true, "target" to target)
            }
            val found = search(job, target, job::progress, attempt)
            best = found.first
            missed = !found.second
        } else {
            val level = when (mode) {
                "light" -> light
                "strong" -> strong
                else -> medium
            }
            best = attempt(level, job.step(0.05, 0.95))
        }

        // Never hand back something larger than what came in.
        val larger = best.length() >= original
        (if (larger) input.file else best).copyTo(out, overwrite = true)
        job.progress(1.0)
        return mapOf(
            "kept_original" to larger,
            "target_missed" to (missed || (mode == "target" && larger)),
            "target" to target,
            "rasterized" to (raster && !larger),
        )
    }

    class Fitted(val missed: Boolean, val rasterized: Boolean)

    /**
     * Brings [input] under [target] for tools that chain into this one. Text is kept when it can be;
     * pages become pictures only when that is what it takes to fit.
     */
    fun fit(job: JobContext, input: InputFile, target: Long, out: File, step: (Double) -> Unit): Fitted {
        if (target <= 0 || input.file.length() <= target) {
            input.file.copyTo(out, overwrite = true)
            return Fitted(missed = false, rasterized = false)
        }
        val sizes = displayedSizes(job, input)
        val (kept, ok) = search(job, target, { step(it * 0.6) }) { level, s ->
            File(job.workDir, "try.pdf").also { recompress(job, input, it, level, sizes, s) }
        }
        kept.copyTo(out, overwrite = true)
        if (ok) return Fitted(missed = false, rasterized = false)
        val (flat, fits) = search(job, target, { step(0.6 + it * 0.4) }) { level, s ->
            File(job.workDir, "try.pdf").also { PdfEngine.rasterize(job, input, it, level.dpi, level.quality, s) }
        }
        if (flat.length() >= out.length()) return Fitted(missed = true, rasterized = false)
        flat.copyTo(out, overwrite = true)
        return Fitted(missed = !fits, rasterized = true)
    }

    /** Binary search over the ladder: about four passes instead of eleven. */
    private fun search(
        job: JobContext, target: Long, report: (Double) -> Unit, attempt: (Level, (Double) -> Unit) -> File,
    ): Pair<File, Boolean> {
        val fitting = File(job.workDir, "fit.pdf")
        val smallest = File(job.workDir, "small.pdf")
        fitting.delete()
        smallest.delete()
        var lo = 0
        var hi = ladder.size - 1
        var pass = 0
        while (lo <= hi) {
            val mid = (lo + hi) / 2
            val from = min(0.9, 0.05 + pass * 0.23)
            val to = min(0.95, from + 0.23)
            val file = attempt(ladder[mid]) { report(from + (to - from) * it) }
            pass++
            if (file.length() <= target) {
                file.copyTo(fitting, overwrite = true)
                hi = mid - 1
            } else {
                if (!smallest.exists() || file.length() < smallest.length()) file.copyTo(smallest, overwrite = true)
                lo = mid + 1
            }
        }
        return if (fitting.exists()) fitting to true else smallest to false
    }

    private fun recompress(
        job: JobContext, input: InputFile, out: File, level: Level,
        sizes: Map<String, FloatArray>, step: (Double) -> Unit,
    ) {
        PdfEngine.open(input, job.workDir).use { doc ->
            val objects = doc.document.objects
            val skip = IdentityHashMap<COSBase, Boolean>()
            for (o in objects) {
                val s = o.`object` as? COSStream ?: continue
                s.getDictionaryObject(COSName.SMASK)?.let { skip[it] = true }
                s.getDictionaryObject(COSName.MASK)?.let { skip[it] = true }
            }
            val fallback = largestPage(doc)
            objects.forEachIndexed { i, o ->
                step(0.9 * i / objects.size)
                val stream = o.`object` as? COSStream ?: return@forEachIndexed
                if (stream.getCOSName(COSName.SUBTYPE) == COSName.IMAGE) {
                    if (!skip.containsKey(stream)) {
                        val inches = sizes["${o.objectNumber}"] ?: fallback
                        // One unreadable picture must not fail the document; it stays as it was.
                        try {
                            shrink(stream, inches, level)
                        } catch (_: Exception) {
                        }
                    }
                } else if (stream.getDictionaryObject(COSName.FILTER) == null && stream.length > 512) {
                    deflate(stream)
                }
            }
            for (page in doc.pages) page.cosObject.removeItem(COSName.getPDFName("Thumb"))
            PdfEngine.save(doc, out, job)
        }
    }

    private fun shrink(stream: COSStream, inches: FloatArray, level: Level) {
        val w = stream.getInt(COSName.WIDTH)
        val h = stream.getInt(COSName.HEIGHT)
        if (w < 48 || h < 48 || stream.length < 6 * 1024) return
        if (stream.getBoolean(COSName.IMAGE_MASK, false)) return
        // One-bit scans are already tighter than JPEG, and colour-key masks break under JPEG noise.
        if (stream.getInt(COSName.BITS_PER_COMPONENT, 8) == 1) return
        if (stream.getDictionaryObject(COSName.MASK) is COSArray) return
        if (stream.getDictionaryObject(COSName.DECODE) != null) return

        val scale = min(1f, max(inches[0] * level.dpi / w, inches[1] * level.dpi / h))
        val tw = max(1, (w * scale).toInt())
        val th = max(1, (h * scale).toInt())
        var sample = 1
        while (w / (sample * 2) >= tw && h / (sample * 2) >= th) sample *= 2

        val source = decode(stream, sample) ?: return
        val scaled = if (source.width > tw) Bitmap.createScaledBitmap(source, tw, th, true) else source
        val jpeg = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, level.quality, jpeg)
        val newW = scaled.width
        val newH = scaled.height
        if (scaled !== source) scaled.recycle()
        source.recycle()
        if (jpeg.size() >= stream.length * 0.95) return

        stream.createRawOutputStream().use { jpeg.writeTo(it) }
        stream.setItem(COSName.FILTER, COSName.DCT_DECODE)
        stream.removeItem(COSName.DECODE_PARMS)
        stream.setItem(COSName.COLORSPACE, COSName.DEVICERGB)
        stream.setInt(COSName.BITS_PER_COMPONENT, 8)
        stream.setInt(COSName.WIDTH, newW)
        stream.setInt(COSName.HEIGHT, newH)
    }

    private fun decode(stream: COSStream, sample: Int): Bitmap? {
        val filter = stream.getDictionaryObject(COSName.FILTER)
        val jpegOnly = filter == COSName.DCT_DECODE ||
            (filter is COSArray && filter.size() == 1 && filter.getObject(0) == COSName.DCT_DECODE)
        val image = PDImageXObject(PDStream(stream), null)
        val components = runCatching { image.colorSpace.numberOfComponents }.getOrDefault(0)
        if (jpegOnly && (components == 1 || components == 3)) {
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            return stream.createRawInputStream().use { BitmapFactory.decodeStream(it, null, options) }
        }
        val soft = stream.getDictionaryObject(COSName.SMASK) != null
        return if (soft) image.opaqueImage else image.getImage(null, sample)
    }

    private fun deflate(stream: COSStream) {
        val bytes = stream.createRawInputStream().use { it.readBytes() }
        stream.createOutputStream(COSName.FLATE_DECODE).use { it.write(bytes) }
    }

    private fun largestPage(doc: PDDocument): FloatArray {
        var w = 1f
        var h = 1f
        for (page in doc.pages) {
            w = max(w, page.mediaBox.width / 72)
            h = max(h, page.mediaBox.height / 72)
        }
        return floatArrayOf(w, h)
    }

    /** Inches each picture really covers on paper, by object number. Drives the DPI maths. */
    private fun displayedSizes(job: JobContext, input: InputFile): Map<String, FloatArray> =
        PdfEngine.open(input, job.workDir).use { doc ->
            val ids = IdentityHashMap<COSBase, Long>()
            for (o in doc.document.objects) (o.`object` as? COSStream)?.let { ids[it] = o.objectNumber }
            val finder = SizeFinder()
            for (page in doc.pages) {
                job.check()
                try {
                    finder.processPage(page)
                } catch (_: Exception) {
                    // Broken page content: those pictures fall back to the page size.
                }
            }
            finder.found.entries.mapNotNull { (s, v) -> ids[s]?.let { "$it" to v } }.toMap()
        }

    private class SizeFinder : PDFStreamEngine() {
        val found = IdentityHashMap<COSBase, FloatArray>()

        init {
            addOperator(Concatenate())
            addOperator(Save())
            addOperator(Restore())
        }

        override fun processOperator(operator: Operator, operands: MutableList<COSBase>) {
            if (operator.name != "Do") return super.processOperator(operator, operands)
            val name = operands.firstOrNull() as? COSName ?: return
            when (val x = resources.getXObject(name)) {
                is PDImageXObject -> {
                    val m = graphicsState.currentTransformationMatrix
                    val size = found.getOrPut(x.cosObject) { floatArrayOf(0f, 0f) }
                    size[0] = max(size[0], m.scalingFactorX / 72)
                    size[1] = max(size[1], m.scalingFactorY / 72)
                }
                is PDFormXObject -> showForm(x)
            }
        }
    }
}
