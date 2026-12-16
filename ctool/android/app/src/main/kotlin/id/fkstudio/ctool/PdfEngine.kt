package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.multipdf.PDFMergerUtility
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.encryption.InvalidPasswordException
import com.tom_roush.pdfbox.util.Matrix
import com.tom_roush.pdfbox.pdmodel.interactive.action.PDActionGoTo
import com.tom_roush.pdfbox.pdmodel.interactive.annotation.PDAnnotationLink
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

object PdfEngine {
    private const val MM = 72.0 / 25.4

    /** Keeps up to 24 MB of parsed streams in RAM and spills the rest to the job folder. */
    fun memory(dir: File): MemoryUsageSetting =
        MemoryUsageSetting.setupMixed(24L * 1024 * 1024).setTempDir(dir.apply { mkdirs() })

    fun open(input: InputFile, dir: File, password: String = ""): PDDocument {
        if (input.file.length() == 0L) throw ToolException(ErrorCode.CORRUPT, input.name)
        val doc = try {
            PDDocument.load(input.file, password, memory(dir))
        } catch (e: InvalidPasswordException) {
            throw ToolException(ErrorCode.PASSWORD, input.name, e)
        } catch (e: IOException) {
            if ("ENOSPC" in e.message.orEmpty()) throw e
            throw ToolException(ErrorCode.CORRUPT, input.name, e)
        }
        if (doc.numberOfPages == 0) {
            doc.close()
            throw ToolException(ErrorCode.CORRUPT, input.name)
        }
        doc.isAllSecurityToBeRemoved = true
        return doc
    }

    fun save(doc: PDDocument, file: File, job: JobContext) {
        CancellableOutputStream(file.outputStream().buffered(1 shl 16), job).use { doc.save(it) }
    }

    /** From "as the reader sees it", origin bottom left, to a page's own and possibly rotated space. */
    fun upright(page: PDPage): Upright {
        val box = page.cropBox
        val turn = ((page.rotation % 360) + 360) % 360
        val matrix = when (turn) {
            90 -> Matrix(0f, 1f, -1f, 0f, box.lowerLeftX + box.width, box.lowerLeftY)
            180 -> Matrix(-1f, 0f, 0f, -1f, box.lowerLeftX + box.width, box.lowerLeftY + box.height)
            270 -> Matrix(0f, -1f, 1f, 0f, box.lowerLeftX, box.lowerLeftY + box.height)
            else -> Matrix(1f, 0f, 0f, 1f, box.lowerLeftX, box.lowerLeftY)
        }
        return if (turn % 180 == 0) Upright(box.width, box.height, matrix) else Upright(box.height, box.width, matrix)
    }

    class Upright(val width: Float, val height: Float, val matrix: Matrix)

    /** Writes a copy without encryption so every later step can treat the file as a plain PDF. */
    fun unlock(input: InputFile, password: String, dir: File): File {
        val out = File(dir, "unlocked.pdf")
        open(input, dir, password).use { doc -> doc.save(out) }
        return out
    }

    // DOC-01

    fun merge(job: JobContext): Map<String, Any?> {
        job.requireSpace(job.inputs.sumOf { it.file.length() } * 2)
        return mapOf("pages" to mergeInto(job, job.inputs, job.output(job.string("name") + ".pdf"), job::progress))
    }

    /** Joins PDFs and pictures, in order. Returns the page count. */
    fun mergeInto(job: JobContext, inputs: List<InputFile>, out: File, step: (Double) -> Unit): Int {
        val sources = ArrayList<PDDocument>()
        val merger = PDFMergerUtility()
        val target = PDDocument(memory(job.workDir))
        try {
            inputs.forEachIndexed { i, input ->
                step(0.8 * i / inputs.size)
                val source = if (input.isPdf) input else imageAsPdf(job, input, i)
                val doc = open(source, job.workDir)
                sources.add(doc)
                try {
                    merger.appendDocument(target, doc)
                } catch (e: IOException) {
                    throw ToolException(ErrorCode.CORRUPT, input.name, e)
                }
            }
            step(0.85)
            save(target, out, job)
            return target.numberOfPages
        } finally {
            target.close()
            sources.forEach { runCatching { it.close() } }
        }
    }

    private fun imageAsPdf(job: JobContext, input: InputFile, index: Int): InputFile {
        val file = File(job.workDir, "image-$index.pdf")
        ImagePdfWriter(file.outputStream().buffered()).use {
            addImage(it, input, PageSetup("a4", "auto", 0.0, 200, 82), 0)
        }
        return InputFile(file.path, "$index.pdf")
    }

    // DOC-02, DOC-06

    /** Zero-based pages with an extra rotation. A page may appear more than once. */
    private data class PageRef(val index: Int, val rotate: Int)

    fun split(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        open(input, job.workDir).use { source ->
            val count = source.numberOfPages
            val base = job.string("name")
            val groups: List<Pair<String, List<Int>>> = when (job.string("mode")) {
                "each" -> (1..count).map { "${base}_hal-$it" to listOf(it) }
                "ranges" -> ranges(job.options["ranges"]).map { (a, b) ->
                    val label = if (a == b) "$a" else "$a-$b"
                    "${base}_hal-$label" to (a..b).toList()
                }
                else -> listOf(base to ints(job.options["pages"]))
            }
            if (groups.isEmpty() || groups.any { g -> g.second.isEmpty() || g.second.any { it !in 1..count } }) {
                throw ToolException(ErrorCode.UNSUPPORTED, input.name)
            }
            groups.forEachIndexed { i, (name, pages) ->
                job.progress(i.toDouble() / groups.size)
                writePages(source, pages.map { PageRef(it - 1, 0) }, job.output("$name.pdf"), job)
            }
        }
        return emptyMap()
    }

    fun organize(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        val refs = (job.options["pages"] as List<*>).map {
            val m = it as Map<*, *>
            PageRef((m["page"] as Number).toInt() - 1, (m["rotate"] as Number).toInt())
        }
        open(input, job.workDir).use { source ->
            job.progress(0.3)
            writePages(source, refs, job.output(job.string("name") + ".pdf"), job)
        }
        return mapOf("pages" to refs.size)
    }

    private fun writePages(source: PDDocument, refs: List<PageRef>, file: File, job: JobContext) {
        PDDocument(memory(job.workDir)).use { target ->
            for (ref in refs) {
                job.check()
                val page = source.getPage(ref.index)
                val copy = target.importPage(page)
                // These may be inherited from the page tree, which the copy no longer has.
                copy.cropBox = page.cropBox
                copy.mediaBox = page.mediaBox
                copy.resources = page.resources
                copy.rotation = ((page.rotation + ref.rotate) % 360 + 360) % 360
                detachLinks(copy)
            }
            save(target, file, job)
        }
    }

    /** Links to other pages would otherwise drag the whole source document into the copy. */
    private fun detachLinks(page: PDPage) {
        val annotations = runCatching { page.annotations }.getOrNull() ?: return
        if (annotations.isEmpty()) return
        page.annotations = annotations.filter { a ->
            val internal = a is PDAnnotationLink && runCatching {
                a.destination != null || a.action is PDActionGoTo
            }.getOrDefault(true)
            if (!internal) a.page = page
            !internal
        }
    }

    private fun ints(value: Any?) = (value as? List<*>).orEmpty().map { (it as Number).toInt() }

    private fun ranges(value: Any?) = (value as? List<*>).orEmpty().map {
        val pair = ints(it)
        pair[0] to pair[1]
    }

    // DOC-03, DOC-07

    private class PageSetup(
        val size: String, val orientation: String, val margin: Double, val dpi: Int, val quality: Int,
    )

    fun imagesToPdf(job: JobContext): Map<String, Any?> {
        val (dpi, quality) = when (job.string("quality", "medium")) {
            "high" -> 300 to 90
            "low" -> 110 to 62
            else -> 200 to 78
        }
        val margin = when (job.string("margin", "none")) {
            "small" -> 8 * MM
            "large" -> 20 * MM
            else -> 0.0
        }
        val setup = PageSetup(job.string("page_size", "a4"), job.string("orientation", "auto"), margin, dpi, quality)
        val rotations = ints(job.options["rotations"])
        job.requireSpace(job.inputs.size * 2L * 1024 * 1024)
        val file = job.output(job.string("name") + ".pdf")
        ImagePdfWriter(CancellableOutputStream(file.outputStream().buffered(1 shl 16), job)).use { writer ->
            job.inputs.forEachIndexed { i, input ->
                job.progress(i.toDouble() / job.inputs.size)
                addImage(writer, input, setup, rotations.getOrElse(i) { 0 })
            }
        }
        return mapOf("pages" to job.inputs.size)
    }

    private fun addImage(writer: ImagePdfWriter, input: InputFile, setup: PageSetup, rotate: Int) {
        val info = ImageEngine.size(input)
        val turned = rotate % 180 != 0
        val w = if (turned) info.height else info.width
        val h = if (turned) info.width else info.height

        val pageW: Double
        val pageH: Double
        if (setup.size == "fit") {
            // The long side matches A4 so a photo opens at a normal zoom in any reader.
            val scale = (297 * MM) / max(w, h)
            pageW = max(w * scale, 8.0) + setup.margin * 2
            pageH = max(h * scale, 8.0) + setup.margin * 2
        } else {
            val (pw, ph) = when (setup.size) {
                "letter" -> 612.0 to 792.0
                "f4" -> 215 * MM to 330 * MM
                else -> 210 * MM to 297 * MM
            }
            val landscape = setup.orientation == "landscape" || (setup.orientation == "auto" && w > h)
            pageW = if (landscape) ph else pw
            pageH = if (landscape) pw else ph
        }
        val boxW = pageW - setup.margin * 2
        val boxH = pageH - setup.margin * 2
        val fit = min(boxW / w, boxH / h)
        val drawW = w * fit
        val drawH = h * fit

        val limit = max(drawW, drawH) / 72 * setup.dpi
        val bitmap = ImageEngine.decode(input, maxSide = limit.toInt().coerceAtLeast(64)).rotated(rotate)
        val jpeg = ImageEngine.jpeg(bitmap, setup.quality, Color.WHITE)
        writer.addPage(
            jpeg, bitmap.width, bitmap.height, pageW, pageH,
            (pageW - drawW) / 2, (pageH - drawH) / 2, drawW, drawH,
        )
        bitmap.recycle()
    }

    // DOC-05

    fun toImages(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val dpi = job.string("dpi", "150").toInt()
        val png = job.string("format", "jpg") == "png"
        renderer(input).use { pdf ->
            val pages = ints(job.options["pages"]).ifEmpty { (1..pdf.pageCount).toList() }
            job.requireSpace(pages.size * 1024L * 1024)
            pages.forEachIndexed { i, number ->
                job.progress(i.toDouble() / pages.size)
                val bitmap = pdf.openPage(number - 1).use { render(it, dpi / 72.0) }
                val suffix = if (pages.size == 1 && pdf.pageCount == 1) "" else "_hal-$number"
                val file = job.output("${job.string("name")}$suffix.${if (png) "png" else "jpg"}")
                file.outputStream().buffered().use {
                    bitmap.compress(if (png) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, 90, it)
                }
                bitmap.recycle()
            }
        }
        return emptyMap()
    }

    // Rendering, shared with thumbnails, the viewer and the rasterizing compressor

    fun renderer(input: InputFile): PdfRenderer {
        if (input.file.length() == 0L) throw ToolException(ErrorCode.CORRUPT, input.name)
        val fd = ParcelFileDescriptor.open(input.file, ParcelFileDescriptor.MODE_READ_ONLY)
        return try {
            PdfRenderer(fd)
        } catch (e: SecurityException) {
            fd.close()
            throw ToolException(ErrorCode.PASSWORD, input.name, e)
        } catch (e: IOException) {
            fd.close()
            throw ToolException(ErrorCode.CORRUPT, input.name, e)
        }
    }

    fun render(page: PdfRenderer.Page, scale: Double, maxPixels: Double = 24e6): Bitmap {
        val pixels = page.width * scale * page.height * scale
        val s = if (pixels > maxPixels) scale * sqrt(maxPixels / pixels) else scale
        val bitmap = Bitmap.createBitmap(
            max(1, (page.width * s).toInt()), max(1, (page.height * s).toInt()), Bitmap.Config.ARGB_8888,
        )
        bitmap.eraseColor(Color.WHITE)
        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
        return bitmap
    }

    fun rasterize(job: JobContext, input: InputFile, file: File, dpi: Int, quality: Int, onStep: (Double) -> Unit) {
        renderer(input).use { pdf ->
            ImagePdfWriter(CancellableOutputStream(file.outputStream().buffered(1 shl 16), job)).use { writer ->
                val buffer = ByteArrayOutputStream()
                for (i in 0 until pdf.pageCount) {
                    onStep(i.toDouble() / pdf.pageCount)
                    pdf.openPage(i).use { page ->
                        val bitmap = render(page, dpi / 72.0)
                        buffer.reset()
                        bitmap.compress(Bitmap.CompressFormat.JPEG, quality, buffer)
                        writer.addPage(
                            buffer.toByteArray(), bitmap.width, bitmap.height,
                            page.width.toDouble(), page.height.toDouble(),
                        )
                        bitmap.recycle()
                    }
                }
            }
        }
    }
}
