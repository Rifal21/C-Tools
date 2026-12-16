package id.fkstudio.ctool

import android.content.Context
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.encryption.AccessPermission
import com.tom_roush.pdfbox.pdmodel.encryption.StandardProtectionPolicy
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.pdmodel.graphics.state.PDExtendedGraphicsState
import com.tom_roush.pdfbox.util.Matrix
import java.io.File
import java.util.UUID
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/** The app's own fonts, shared with the Flutter side so previews match what is written. */
object Fonts {
    const val REGULAR = "PlusJakartaSans-400"
    const val BOLD = "PlusJakartaSans-700"

    fun path(name: String) = "flutter_assets/assets/fonts/$name.ttf"

    fun pdf(context: Context, doc: PDDocument, name: String): PDType0Font =
        context.assets.open(path(name)).use { PDType0Font.load(doc, it, true) }
}

/** Puts a whole application together: sorted, joined, and small enough for the portal. */
object ApplicationEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val groups = (job.options["groups"] as List<*>).map { it as Map<*, *> }
        val target = (job.double("target_kb", 0.0) * 1024).toLong()
        job.requireSpace(job.inputs.sumOf { it.file.length() } * 3)
        val name = job.string("name")
        val missed = ArrayList<String>()
        var flat = false
        if (job.string("output", "one") == "one") {
            val all = File(job.workDir, "all.pdf")
            PdfEngine.mergeInto(job, job.inputs, all, job.step(0.0, 0.4))
            val r = PdfCompressor.fit(job, InputFile(all.path, all.name), target, job.output("$name.pdf"), job.step(0.4, 1.0))
            if (r.missed) missed.add(name)
            flat = r.rasterized
        } else {
            var at = 0
            groups.forEachIndexed { i, g ->
                val count = (g["count"] as Number).toInt()
                val label = g["name"] as String
                val from = i.toDouble() / groups.size
                val middle = from + 0.3 / groups.size
                val part = File(job.workDir, "part.pdf")
                PdfEngine.mergeInto(job, job.inputs.subList(at, at + count), part, job.step(from, middle))
                at += count
                // Numbered, so the folder shows them in the order they were arranged.
                val out = job.output("${i + 1}_$label.pdf")
                val r = PdfCompressor.fit(job, InputFile(part.path, part.name), target, out, job.step(middle, (i + 1.0) / groups.size))
                if (r.missed) missed.add(label)
                flat = flat || r.rasterized
            }
        }
        return mapOf("target_missed" to missed.isNotEmpty(), "target" to target, "rasterized" to flat)
    }
}

/** DOC-08. Opening is done while picking; here a file is either given a password or saved without one. */
object LockEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        PdfEngine.open(input, job.workDir).use { doc ->
            job.progress(0.4)
            if (job.string("mode") == "lock") {
                val policy = StandardProtectionPolicy(UUID.randomUUID().toString(), job.string("password"), AccessPermission())
                // 128-bit AES opens everywhere, including the viewer built into older phones.
                policy.encryptionKeyLength = 128
                policy.isPreferAES = true
                doc.protect(policy)
            }
            PdfEngine.save(doc, job.output(job.string("name") + ".pdf"), job)
        }
        return emptyMap()
    }
}

/** DOC-09 and DOC-10. Sizes are fractions of the page width, matching the preview. */
object StampEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        PdfEngine.open(input, job.workDir).use { doc ->
            val font = Fonts.pdf(job.context, doc, Fonts.BOLD)
            val numbers = job.bool("numbers")
            val from = job.int("from_page", 1)
            val first = job.int("first_number", 1)
            val total = doc.numberOfPages
            val mark = printable(font, job.string("watermark").trim())
            val soft = PDExtendedGraphicsState().apply { nonStrokingAlphaConstant = job.double("opacity", 0.15).toFloat() }
            for (i in 0 until total) {
                job.progress(0.8 * i / total)
                val page = doc.getPage(i)
                val view = PdfEngine.upright(page)
                val text = if (numbers && i + 1 >= from) {
                    number(job.string("format", "plain"), first + i + 1 - from, first + total - from)
                } else null
                if (text == null && mark.isEmpty()) continue
                PDPageContentStream(doc, page, PDPageContentStream.AppendMode.APPEND, true, true).use { c ->
                    c.transform(view.matrix)
                    if (mark.isNotEmpty()) {
                        c.saveGraphicsState()
                        c.setGraphicsStateParameters(soft)
                        c.setNonStrokingColor(20, 24, 58)
                        // Along the diagonal, as large as fits but never bigger than a headline.
                        val angle = Math.toRadians(if (job.string("direction", "diagonal") == "diagonal") 45.0 else 0.0)
                        val room = if (angle == 0.0) view.width * 0.86f else min(view.width, view.height) * 1.12f
                        val one = font.getStringWidth(mark) / 1000
                        val size = min(room / one, view.width * 0.2f)
                        val w = one * size
                        val h = size * 0.7f
                        c.beginText()
                        c.setFont(font, size)
                        val dx = (-w / 2 * cos(angle) + h / 2 * sin(angle)).toFloat()
                        val dy = (-w / 2 * sin(angle) - h / 2 * cos(angle)).toFloat()
                        c.setTextMatrix(Matrix.getRotateInstance(angle, view.width / 2 + dx, view.height / 2 + dy))
                        c.showText(mark)
                        c.endText()
                        c.restoreGraphicsState()
                    }
                    if (text != null) {
                        val size = view.width * 0.0195f
                        val w = font.getStringWidth(text) / 1000 * size
                        val edge = view.width * 0.07f
                        val place = job.string("position", "bottom_center")
                        val x = when {
                            place.endsWith("left") -> edge
                            place.endsWith("right") -> view.width - edge - w
                            else -> (view.width - w) / 2
                        }
                        val y = if (place.startsWith("top")) view.height - view.width * 0.055f - size * 0.7f else view.width * 0.055f
                        c.setNonStrokingColor(20, 24, 58)
                        c.beginText()
                        c.setFont(font, size)
                        c.newLineAtOffset(x, y)
                        c.showText(text)
                        c.endText()
                    }
                }
            }
            PdfEngine.save(doc, job.output(job.string("name") + ".pdf"), job)
        }
        return emptyMap()
    }

    private fun number(format: String, n: Int, last: Int) = when (format) {
        "of" -> "$n / $last"
        "page" -> "Halaman $n"
        "roman" -> roman(n)
        else -> "$n"
    }

    fun roman(n: Int): String {
        var rest = n
        val out = StringBuilder()
        for ((v, s) in listOf(1000 to "m", 900 to "cm", 500 to "d", 400 to "cd", 100 to "c", 90 to "xc", 50 to "l", 40 to "xl", 10 to "x", 9 to "ix", 5 to "v", 4 to "iv", 1 to "i")) {
            while (rest >= v) { out.append(s); rest -= v }
        }
        return out.toString()
    }

    /** Characters the font lacks would stop the whole job. */
    private fun printable(font: PDType0Font, text: String) = buildString {
        for (ch in text) append(if (runCatching { font.encode("$ch") }.isSuccess) ch else '?')
    }
}

/** DOC-12 and IMG-10. ML Kit's bundled Latin model: no download, no network. */
object OcrEngine {
    fun run(job: JobContext): Map<String, Any?> {
        val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        val parts = ArrayList<String>()
        try {
            job.inputs.forEachIndexed { i, input ->
                val span = 1.0 / job.inputs.size
                if (input.isPdf) {
                    PdfEngine.renderer(input).use { pdf ->
                        for (p in 0 until pdf.pageCount) {
                            job.progress((i + p.toDouble() / pdf.pageCount) * span)
                            parts.add(read(reader, pdf.openPage(p).use { PdfEngine.render(it, 200 / 72.0, 9e6) }))
                        }
                    }
                } else {
                    job.progress(i * span)
                    parts.add(read(reader, ImageEngine.decode(input, maxSide = 3000)))
                }
            }
        } finally {
            reader.close()
        }
        val text = parts.filter { it.isNotBlank() }.joinToString("\n\n")
        if (text.isBlank()) throw ToolException("E_NO_TEXT", job.inputs.first().name)
        job.output(job.string("name") + ".txt").writeText(text)
        return emptyMap()
    }

    private fun read(reader: com.google.mlkit.vision.text.TextRecognizer, image: android.graphics.Bitmap): String {
        val found = Tasks.await(reader.process(InputImage.fromBitmap(image, 0)))
        val lines = found.textBlocks.flatMap { it.lines }.filter { it.boundingBox != null }
        image.recycle()
        if (lines.isEmpty()) return ""
        // Blocks arrive in no useful order for tables and receipts, so rows are rebuilt from positions.
        val sorted = lines.sortedBy { it.boundingBox!!.centerY() }
        val rows = ArrayList<MutableList<com.google.mlkit.vision.text.Text.Line>>()
        for (line in sorted) {
            val box = line.boundingBox!!
            val row = rows.lastOrNull()
            val same = row != null && row.last().boundingBox!!.let { kotlin.math.abs(it.centerY() - box.centerY()) < min(it.height(), box.height()) * 0.5 }
            if (same) row!!.add(line) else rows.add(mutableListOf(line))
        }
        val out = StringBuilder()
        var bottom = 0
        for (row in rows) {
            val top = row.minOf { it.boundingBox!!.top }
            val height = row.maxOf { it.boundingBox!!.height() }
            if (out.isNotEmpty()) out.append(if (top - bottom > height * 1.7) "\n\n" else "\n")
            out.append(row.sortedBy { it.boundingBox!!.left }.joinToString("  ") { it.text })
            bottom = row.maxOf { it.boundingBox!!.bottom }
        }
        return out.toString()
    }
}
