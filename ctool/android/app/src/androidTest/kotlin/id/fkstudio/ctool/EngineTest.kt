package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.util.Log
import androidx.exifinterface.media.ExifInterface
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.encryption.AccessPermission
import com.tom_roush.pdfbox.pdmodel.encryption.StandardProtectionPolicy
import com.tom_roush.pdfbox.pdmodel.font.PDType1Font
import com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory
import com.tom_roush.pdfbox.text.PDFTextStripper
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.util.Random
import kotlin.math.abs

/** Acceptance criteria from PRD section 9, run against generated files on a device. */
@RunWith(AndroidJUnit4::class)
class EngineTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val dir = File(context.cacheDir, "engine-test")

    @Before
    fun setUp() {
        PDFBoxResourceLoader.init(context)
        dir.deleteRecursively()
        dir.mkdirs()
    }

    @After
    fun tearDown() {
        dir.deleteRecursively()
        File(context.filesDir, "results").listFiles()?.filter { it.name.startsWith("t-") }?.forEach { it.deleteRecursively() }
    }

    private fun run(
        tool: String, inputs: List<File>, options: Map<String, Any?> = emptyMap(), job: JobContext? = null,
    ): Pair<List<File>, Map<String, Any?>> {
        val ctx = job ?: job(inputs, options)
        val start = System.currentTimeMillis()
        val extra = Tools.execute(tool, ctx)
        Log.i("CToolBench", "$tool ${inputs.size} in ${inputs.sumOf { it.length() } / 1024} KB -> " +
            "${ctx.outDir.listFiles()!!.sumOf { it.length() } / 1024} KB, ${System.currentTimeMillis() - start} ms $extra")
        ctx.workDir.deleteRecursively()
        return ctx.outDir.listFiles()!!.sortedWith(compareBy(naturalOrder) { it.name }) to extra
    }

    private var counter = 0
    private fun job(inputs: List<File>, options: Map<String, Any?>, onProgress: (Double) -> Unit = {}) = JobContext(
        context, "t-${System.nanoTime()}-${counter++}", inputs.map { InputFile(it.path, it.name) },
        mapOf("name" to "hasil") + options, onProgress,
    )

    /** Photo-like: smooth gradients, shapes and sensor noise. */
    private fun photo(w: Int, h: Int, seed: Long = 1): Bitmap {
        val b = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(b)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        p.shader = LinearGradient(0f, 0f, w.toFloat(), h.toFloat(), Color.rgb(90, 140, 200), Color.rgb(230, 200, 150), Shader.TileMode.CLAMP)
        c.drawPaint(p)
        p.shader = null
        val r = Random(seed)
        repeat(60) {
            p.color = Color.rgb(r.nextInt(256), r.nextInt(256), r.nextInt(256))
            c.drawCircle(r.nextInt(w).toFloat(), r.nextInt(h).toFloat(), r.nextInt(w / 8 + 2) + 2f, p)
        }
        val row = IntArray(w)
        for (y in 0 until h) {
            b.getPixels(row, 0, w, 0, y, w, 1)
            for (x in row.indices) {
                val n = r.nextInt(13) - 6
                val v = row[x]
                row[x] = Color.rgb(
                    ((v shr 16 and 255) + n).coerceIn(0, 255), ((v shr 8 and 255) + n).coerceIn(0, 255), ((v and 255) + n).coerceIn(0, 255),
                )
            }
            b.setPixels(row, 0, w, 0, y, w, 1)
        }
        return b
    }

    private fun jpeg(name: String, w: Int, h: Int, seed: Long = 1, quality: Int = 94): File {
        val f = File(dir, name)
        val b = photo(w, h, seed)
        f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, quality, it) }
        b.recycle()
        return f
    }

    private fun textPdf(name: String, pages: Int, label: String, size: PDRectangle = PDRectangle.A4, password: String? = null): File {
        val f = File(dir, name)
        PDDocument().use { doc ->
            for (i in 1..pages) {
                val page = PDPage(size)
                doc.addPage(page)
                PDPageContentStream(doc, page).use {
                    it.beginText(); it.setFont(PDType1Font.HELVETICA, 18f); it.newLineAtOffset(60f, 300f)
                    it.showText("$label halaman $i"); it.endText()
                }
            }
            password?.let { doc.protect(StandardProtectionPolicy("owner", it, AccessPermission()).apply { encryptionKeyLength = 128 }) }
            doc.save(f)
        }
        return f
    }

    /** A phone scan: one large photo per page, with selectable text on top. */
    private fun scanPdf(name: String, pages: Int, w: Int = 2480, h: Int = 3508): File {
        val f = File(dir, name)
        PDDocument().use { doc ->
            for (i in 1..pages) {
                val page = PDPage(PDRectangle.A4)
                doc.addPage(page)
                val image = JPEGFactory.createFromStream(doc, jpeg("scan-$i.jpg", w, h, i.toLong(), 92).inputStream())
                PDPageContentStream(doc, page).use {
                    it.drawImage(image, 0f, 0f, page.mediaBox.width, page.mediaBox.height)
                    it.beginText(); it.setFont(PDType1Font.HELVETICA_BOLD, 24f); it.newLineAtOffset(60f, 700f)
                    it.showText("IJAZAH $i"); it.endText()
                }
            }
            doc.save(f)
        }
        return f
    }

    private fun text(f: File) = PDDocument.load(f).use { PDFTextStripper().getText(it) }
    private fun pages(f: File) = PdfEngine.renderer(InputFile(f.path, f.name)).use { it.pageCount }
    private fun code(block: () -> Unit): String = try { block(); "none" } catch (e: ToolException) { e.code }

    @Test
    fun mergeKeepsOrderSizesAndAcceptsImages() {
        val a = textPdf("a.pdf", 10, "AAA")
        val b = textPdf("b 😀.pdf", 20, "BBB", PDRectangle.A5)
        val c = textPdf("c.pdf", 20, "CCC")
        val (out, extra) = run("doc.merge_pdf", listOf(c, a, jpeg("foto.jpg", 1200, 800), b, a))
        assertEquals(61, pages(out.single()))
        assertEquals(61, extra["pages"])
        val t = text(out.single())
        assertTrue(t.indexOf("CCC halaman 20") < t.indexOf("AAA halaman 1"))
        assertTrue(t.indexOf("AAA halaman 10") < t.indexOf("BBB halaman 1"))
        PDDocument.load(out.single()).use {
            assertEquals(PDRectangle.A5.width, it.getPage(31).mediaBox.width, 0.5f)
            assertTrue("landscape photo page", it.getPage(30).mediaBox.run { width > height })
        }
    }

    @Test
    fun mergeThousandPages() {
        val (out, _) = run("doc.merge_pdf", listOf(textPdf("big.pdf", 1000, "X"), textPdf("s.pdf", 1, "Y")))
        assertEquals(1001, pages(out.single()))
    }

    @Test
    fun badInputsGetTheRightCode() {
        val empty = File(dir, "kosong.pdf").apply { createNewFile() }
        val junk = File(dir, "rusak.pdf").apply { writeText("bukan pdf") }
        val locked = textPdf("kunci.pdf", 2, "RAHASIA", password = "abc123")
        val ok = textPdf("ok.pdf", 1, "OK")
        assertEquals(ErrorCode.CORRUPT, code { run("doc.merge_pdf", listOf(ok, empty)) })
        assertEquals(ErrorCode.CORRUPT, code { run("doc.merge_pdf", listOf(ok, junk)) })
        assertEquals(ErrorCode.PASSWORD, code { run("doc.merge_pdf", listOf(ok, locked)) })
        assertEquals(ErrorCode.PASSWORD, code { PdfEngine.unlock(InputFile(locked.path, locked.name), "salah", dir) })
        val open = PdfEngine.unlock(InputFile(locked.path, locked.name), "abc123", dir)
        assertEquals(2, pages(open))
        val fake = File(dir, "palsu.jpg").apply { writeText("bukan gambar") }
        assertEquals(ErrorCode.UNSUPPORTED, code { run("img.compress", listOf(fake)) })
    }

    @Test
    fun splitAndOrganize() {
        val src = textPdf("s.pdf", 12, "P")
        val (each, _) = run("doc.split_pdf", listOf(src), mapOf("mode" to "each"))
        assertEquals(12, each.size)
        assertEquals("hasil_hal-2.pdf", each[1].name)
        val (ranges, _) = run("doc.split_pdf", listOf(src), mapOf("mode" to "ranges", "ranges" to listOf(listOf(1, 3), listOf(10, 12))))
        assertEquals(listOf(3, 3), ranges.map { pages(it) })
        assertTrue(text(ranges[1]).contains("P halaman 12"))
        val (pick, _) = run("doc.split_pdf", listOf(src), mapOf("mode" to "pick", "pages" to listOf(5, 2)))
        assertTrue(text(pick.single()).run { indexOf("halaman 5") < indexOf("halaman 2") })
        val (org, _) = run(
            "doc.organize_pdf", listOf(src),
            mapOf("pages" to listOf(mapOf("page" to 3, "rotate" to 90), mapOf("page" to 1, "rotate" to 0), mapOf("page" to 3, "rotate" to 0))),
        )
        PDDocument.load(org.single()).use {
            assertEquals(3, it.numberOfPages)
            assertEquals(90, it.getPage(0).rotation)
            assertEquals(0, it.getPage(2).rotation)
        }
    }

    @Test
    fun twentyPhotosToPdf() {
        val one = jpeg("12mp.jpg", 4000, 3000)
        val photos = (1..20).map { i -> one.copyTo(File(dir, "p$i.jpg")) }
        val (out, _) = run("doc.image_to_pdf", photos, mapOf("quality" to "medium"))
        assertEquals(20, pages(out.single()))
        assertTrue("size ${out.single().length()}", out.single().length() < 25L * 1024 * 1024)
        PDDocument.load(out.single()).close()
    }

    @Test
    fun imageToPdfEdgeCases() {
        val strip = jpeg("strip.jpg", 40, 16000)
        val clear = File(dir, "clear.png")
        Bitmap.createBitmap(300, 300, Bitmap.Config.ARGB_8888).also { b -> clear.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) } }
        for (size in listOf("a4", "letter", "f4", "fit")) {
            val (out, _) = run("doc.image_to_pdf", listOf(strip, clear), mapOf("page_size" to size, "margin" to "small"))
            assertEquals(2, pages(out.single()))
            PdfEngine.renderer(InputFile(out.single().path, "x.pdf")).use { pdf ->
                pdf.openPage(1).use { page ->
                    val b = PdfEngine.render(page, 1.0)
                    assertEquals("transparent turns white", Color.WHITE, b.getPixel(b.width / 2, b.height / 2))
                }
            }
        }
    }

    @Test
    fun exifRotationIsApplied() {
        val b = Bitmap.createBitmap(400, 200, Bitmap.Config.ARGB_8888)
        b.eraseColor(Color.BLUE)
        Canvas(b).drawRect(0f, 0f, 100f, 200f, Paint().apply { color = Color.RED })
        val f = File(dir, "exif.jpg")
        f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) }
        ExifInterface(f.path).apply { setAttribute(ExifInterface.TAG_ORIENTATION, "6"); saveAttributes() }
        val (out, _) = run("img.resize", listOf(f), mapOf("width" to 200, "height" to 400))
        val r = BitmapFactory.decodeFile(out.single().path)
        assertEquals(200 to 400, r.width to r.height)
        assertTrue("red strip moved to the top", Color.red(r.getPixel(100, 20)) > 200 && Color.blue(r.getPixel(100, 380)) > 200)
    }

    @Test
    fun compressPdfKeepsTextAndShrinks() {
        val src = scanPdf("scan.pdf", 4)
        var last = src.length()
        for (mode in listOf("light", "medium", "strong")) {
            val (out, _) = run("doc.compress_pdf", listOf(src), mapOf("mode" to mode))
            assertTrue("$mode smaller", out.single().length() < last)
            assertTrue("$mode keeps text", text(out.single()).contains("IJAZAH 4"))
            assertEquals(4, pages(out.single()))
            last = out.single().length()
        }
    }

    @Test
    fun compressPdfToTarget() {
        val src = scanPdf("scan.pdf", 5)
        val (a, e) = run("doc.compress_pdf", listOf(src), mapOf("mode" to "target", "target_kb" to 500))
        assertTrue("${a.single().length()} $e", a.single().length() <= 500 * 1024 && e["target_missed"] == false)
        assertTrue(text(a.single()).contains("IJAZAH 5"))
        val (b, f) = run("doc.compress_pdf", listOf(src), mapOf("mode" to "target", "target_kb" to 5))
        assertTrue(f["target_missed"] == true && b.single().length() < src.length())
        val (_, g) = run("doc.compress_pdf", listOf(src), mapOf("mode" to "target", "target_kb" to 300, "rasterize" to true))
        assertEquals(false, g["target_missed"])
    }

    @Test
    fun compressTextOnlyNeverGrows() {
        val src = textPdf("t.pdf", 3, "T")
        val (out, _) = run("doc.compress_pdf", listOf(src), mapOf("mode" to "medium"))
        assertTrue(out.single().length() <= src.length())
    }

    @Test
    fun pdfToImages() {
        val src = textPdf("t.pdf", 12, "T")
        val (all, _) = run("doc.pdf_to_image", listOf(src), mapOf("dpi" to "150", "format" to "png"))
        assertEquals(12, all.size)
        val o = BitmapFactory.decodeFile(all[0].path)
        assertTrue(abs(o.width - 1240) < 5)
        assertEquals("hasil_hal-10.png", all[9].name)
        val (some, _) = run("doc.pdf_to_image", listOf(src), mapOf("dpi" to "96", "pages" to listOf(3, 7)))
        assertEquals(2, some.size)
    }

    @Test
    fun imageTargets() {
        var hit = 0
        for (i in 1..10) {
            val src = jpeg("f$i.jpg", 1600 + i * 240, 1200 + i * 180, i.toLong())
            val (out, e) = run("img.compress", listOf(src), mapOf("mode" to "target", "target_kb" to 100))
            if (out.single().length() <= 100 * 1024) hit++ else assertEquals(true, e["target_missed"])
        }
        assertTrue("hit $hit/10", hit >= 9)
    }

    @Test
    fun convertEveryFormat() {
        val src = File(dir, "alpha.png")
        val b = photo(640, 480)
        b.setHasAlpha(true)
        Canvas(b).drawRect(0f, 0f, 200f, 200f, Paint().apply { xfermode = android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.CLEAR) })
        src.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) }
        for (f in listOf("jpg", "png", "webp", "bmp", "gif", "heic")) {
            val out = try {
                run("img.convert", listOf(src), mapOf("format" to f, "background" to Color.GREEN)).first.single()
            } catch (e: ToolException) {
                assertEquals("heic", f); assertEquals(ErrorCode.OUTPUT_UNSUPPORTED, e.code)
                Log.i("CToolBench", "heic encoder missing here"); continue
            }
            val r = ImageEngine.decode(InputFile(out.path, out.name))
            assertEquals(f, 640 to 480, r.width to r.height)
            val corner = r.getPixel(50, 50)
            if (f in listOf("jpg", "bmp", "heic")) assertTrue("$f corner ${Integer.toHexString(corner)}", Color.green(corner) > 230 && Color.red(corner) < 40)
            else assertEquals("$f keeps transparency", 0, Color.alpha(corner))
            val want = b.getPixel(500, 400)
            val got = r.getPixel(500, 400)
            if (f in listOf("png", "bmp")) assertTrue("$f colour", abs(Color.red(want) - Color.red(got)) <= 1 && abs(Color.blue(want) - Color.blue(got)) <= 1)
        }
    }

    @Test
    fun cropAndResizeAreExact() {
        val src = jpeg("c.jpg", 3000, 2000)
        val (out, _) = run("img.resize", listOf(src), mapOf("crop" to listOf(0.25, 0.0, 0.75, 1.0), "width" to 1080, "height" to 1350))
        BitmapFactory.decodeFile(out.single().path).run { assertEquals(1080 to 1350, width to height) }
    }

    @Test
    fun removeBackground() {
        // A bright ball on a plain wall: simple, but the subject must be kept and the wall removed.
        val b = Bitmap.createBitmap(4000, 3000, Bitmap.Config.ARGB_8888)
        val c = Canvas(b)
        c.drawColor(Color.rgb(205, 210, 214))
        c.drawCircle(2000f, 1500f, 900f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(220, 70, 40) })
        c.drawCircle(1700f, 1200f, 200f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(250, 170, 150) })
        val src = File(dir, "bola.jpg")
        src.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 94, it) }
        b.recycle()
        val j = job(listOf(src), emptyMap())
        val (_, m) = run("internal.matte", listOf(src), job = j)
        assertEquals(false, m["weak"])
        val mask = BgEngine.refine(m["raw"] as String, 0.3)
        val strokes = listOf(
            mapOf("erase" to false, "width" to 0.05, "points" to listOf(0.05, 0.05, 0.06, 0.06)),
            mapOf("erase" to true, "width" to 0.05, "points" to listOf(0.5, 0.375, 0.51, 0.375)),
        )
        val (out, _) = run("img.remove_bg", listOf(src), mapOf("mask" to mask, "format" to "png", "strokes" to strokes))
        val r = BitmapFactory.decodeFile(out.single().path)
        assertEquals(4000 to 3000, r.width to r.height)
        assertTrue("subject kept", Color.alpha(r.getPixel(2000, 2000)) > 240)
        assertTrue("wall gone", Color.alpha(r.getPixel(3800, 2900)) < 15)
        assertTrue("restore brush", Color.alpha(r.getPixel(220, 220)) > 240)
        assertTrue("erase brush", Color.alpha(r.getPixel(2020, 1500)) < 15)
        for (bg in listOf("color", "gradient", "blur")) {
            val (f, _) = run("img.remove_bg", listOf(src), mapOf("mask" to mask, "format" to "jpg", "background" to bg, "color" to Color.RED, "color2" to Color.RED))
            val p = BitmapFactory.decodeFile(f.single().path)
            if (bg != "blur") assertTrue(bg, Color.red(p.getPixel(3800, 2900)) > 240)
        }
    }

    @Test
    fun cancelStopsAndThrows() {
        val photos = (1..8).map { jpeg("p$it.jpg", 1500, 1000, it.toLong()) }
        lateinit var j: JobContext
        j = job(photos, emptyMap()) { if (it > 0.4) j.cancelled = true }
        assertEquals(ErrorCode.CANCELLED, code { Tools.execute("doc.image_to_pdf", j) })
        assertFalse(j.options.isEmpty())
        j.workDir.deleteRecursively(); j.outDir.deleteRecursively()
        try { j.check(); fail() } catch (_: ToolException) {}
    }
}
