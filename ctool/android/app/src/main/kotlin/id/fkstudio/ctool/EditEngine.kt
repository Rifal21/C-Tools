package id.fkstudio.ctool

import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.font.PDFont
import com.tom_roush.pdfbox.pdmodel.font.PDType1Font
import com.tom_roush.pdfbox.pdmodel.graphics.state.PDExtendedGraphicsState
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDCheckBox
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDChoice
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDField
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDRadioButton
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDTextField

/**
 * DOC-14. Writing on a PDF: text, ticks, crosses, a white cover over old text and a highlighter,
 * plus the fill-in fields some PDFs come with. Everything is written into the page itself.
 */
object EditEngine {
    /** The fill-in fields of a PDF, for the app to show as an ordinary form. */
    fun fields(input: InputFile, dir: java.io.File): List<Map<String, Any?>> = PdfEngine.open(input, dir).use { doc ->
        val form = doc.documentCatalog.acroForm ?: return emptyList()
        form.fieldTree.mapNotNull { f -> describe(f, doc) }
    }

    private fun describe(f: PDField, doc: PDDocument): Map<String, Any?>? {
        if (f.isReadOnly) return null
        val page = f.widgets.firstOrNull()?.page?.let { doc.pages.indexOf(it) + 1 } ?: 1
        val label = f.alternateFieldName?.takeIf { it.isNotBlank() } ?: f.partialName ?: return null
        return when (f) {
            is PDCheckBox -> mapOf("name" to f.fullyQualifiedName, "label" to label, "type" to "check", "value" to f.isChecked, "page" to page)
            is PDRadioButton -> mapOf("name" to f.fullyQualifiedName, "label" to label, "type" to "choice", "value" to f.value, "options" to f.exportValues, "page" to page)
            is PDChoice -> mapOf("name" to f.fullyQualifiedName, "label" to label, "type" to "choice", "value" to f.value.firstOrNull(), "options" to f.optionsDisplayValues, "page" to page)
            is PDTextField -> mapOf(
                "name" to f.fullyQualifiedName, "label" to label, "type" to "text", "value" to f.value.orEmpty(),
                "multiline" to f.isMultiline, "max" to f.maxLen.takeIf { it > 0 }, "page" to page,
            )
            else -> null
        }
    }

    fun run(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        job.requireSpace(input.file.length() * 2)
        var unfilled = 0
        PdfEngine.open(input, job.workDir).use { doc ->
            val certified = runCatching { doc.signatureDictionaries.isNotEmpty() }.getOrDefault(false)
            job.progress(0.1)
            unfilled = fill(doc, job)
            job.progress(0.3)
            val sans = lazy { Fonts.pdf(job.context, doc, Fonts.REGULAR) }
            val bold = lazy { Fonts.pdf(job.context, doc, Fonts.BOLD) }
            val marks = (job.options["marks"] as? List<*>).orEmpty().map { it as Map<*, *> }
            for ((pageNo, onPage) in marks.groupBy { (it["page"] as Number).toInt() }) {
                job.check()
                val page = doc.getPage(pageNo - 1)
                val view = PdfEngine.upright(page)
                PDPageContentStream(doc, page, PDPageContentStream.AppendMode.APPEND, true, true).use { out ->
                    out.transform(view.matrix)
                    for (m in onPage) draw(out, m, view, sans, bold)
                }
            }
            job.progress(0.8)
            PdfEngine.save(doc, job.output(job.string("name") + ".pdf"), job)
            return mapOf("certificate_broken" to certified, "unfilled" to unfilled)
        }
    }

    /** Fills the form. Returns how many fields could not take their value. */
    private fun fill(doc: PDDocument, job: JobContext): Int {
        val values = job.options["fields"] as? Map<*, *> ?: return 0
        val form = doc.documentCatalog.acroForm ?: return 0
        if (values.isEmpty()) return 0
        var failed = 0
        // Field appearances need a font that can show what was typed.
        form.needAppearances = false
        for ((name, value) in values) {
            val f = form.getField(name as String) ?: continue
            try {
                when (f) {
                    is PDCheckBox -> if (value == true) f.check() else f.unCheck()
                    is PDRadioButton -> f.value = value as String
                    is PDChoice -> f.setValue(value as String)
                    is PDTextField -> f.value = (value as String).let { v -> f.maxLen.takeIf { it > 0 }?.let { v.take(it) } ?: v }
                }
            } catch (e: Exception) {
                android.util.Log.w("CTool", "field $name refused its value", e)
                failed++
            }
        }
        // Written into the page, so every viewer shows the same and it cannot be changed by accident.
        if (job.bool("flatten")) runCatching { form.flatten() }.onFailure { android.util.Log.w("CTool", "flatten failed", it) }
        return failed
    }

    private fun draw(out: PDPageContentStream, m: Map<*, *>, view: PdfEngine.Upright, sans: Lazy<PDFont>, bold: Lazy<PDFont>) {
        fun f(key: String) = (m[key] as? Number)?.toFloat() ?: 0f
        val w = view.width
        val h = view.height
        val x = f("x") * w
        val top = h - f("y") * h
        val color = (m["color"] as? Number)?.toInt() ?: 0x14183A
        fun rgb(c: Int) = floatArrayOf((c shr 16 and 255) / 255f, (c shr 8 and 255) / 255f, (c and 255) / 255f)
        when (m["kind"]) {
            "text" -> {
                val size = f("size") * w
                val formal = m["font"] == "serif"
                val font: PDFont = if (formal) (if (m["bold"] == true) PDType1Font.TIMES_BOLD else PDType1Font.TIMES_ROMAN)
                else if (m["bold"] == true) bold.value else sans.value
                val (r, g, b) = rgb(color).let { Triple(it[0], it[1], it[2]) }
                out.setNonStrokingColor(r, g, b)
                val leading = size * 1.25f
                (m["text"] as? String).orEmpty().split('\n').forEachIndexed { i, line ->
                    val shown = printable(font, line)
                    if (shown.isEmpty()) return@forEachIndexed
                    out.beginText()
                    out.setFont(font, size)
                    // The preview puts the top of the letters at y; PDF text sits on its baseline.
                    out.newLineAtOffset(x, top - size * 0.95f - i * leading)
                    out.showText(shown)
                    out.endText()
                }
            }
            "check", "cross" -> {
                val s = f("w") * w
                val (r, g, b) = rgb(color).let { Triple(it[0], it[1], it[2]) }
                out.setStrokingColor(r, g, b)
                out.setLineWidth(s * 0.13f)
                out.setLineCapStyle(1)
                out.setLineJoinStyle(1)
                if (m["kind"] == "check") {
                    out.moveTo(x + s * 0.12f, top - s * 0.55f)
                    out.lineTo(x + s * 0.4f, top - s * 0.85f)
                    out.lineTo(x + s * 0.9f, top - s * 0.15f)
                } else {
                    out.moveTo(x + s * 0.18f, top - s * 0.18f)
                    out.lineTo(x + s * 0.82f, top - s * 0.82f)
                    out.moveTo(x + s * 0.82f, top - s * 0.18f)
                    out.lineTo(x + s * 0.18f, top - s * 0.82f)
                }
                out.stroke()
            }
            "cover", "highlight" -> {
                val bw = f("w") * w
                val bh = f("h") * h
                out.saveGraphicsState()
                if (m["kind"] == "highlight") {
                    out.setGraphicsStateParameters(PDExtendedGraphicsState().apply {
                        nonStrokingAlphaConstant = 0.38f
                        blendMode = com.tom_roush.pdfbox.pdmodel.graphics.blend.BlendMode.MULTIPLY
                    })
                    out.setNonStrokingColor(1f, 0.83f, 0.18f)
                } else out.setNonStrokingColor(1f, 1f, 1f)
                out.addRect(x, top - bh, bw, bh)
                out.fill()
                out.restoreGraphicsState()
            }
        }
    }

    /** Leaves out what the font cannot draw, instead of failing the whole page over one emoji. */
    private fun printable(font: PDFont, text: String): String = buildString {
        var i = 0
        while (i < text.length) {
            val cp = text.codePointAt(i)
            val ch = String(Character.toChars(cp))
            if (runCatching { font.encode(ch) }.isSuccess) append(ch)
            i += Character.charCount(cp)
        }
    }
}
