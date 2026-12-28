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
        mapOf("name" to "hasil") + options, null, onProgress,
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

    private fun asset(name: String) = File(dir, name).also { f ->
        InstrumentationRegistry.getInstrumentation().context.assets.open(name).use { i -> f.outputStream().use { i.copyTo(it) } }
    }

    @Test
    fun videoToTargetAndPresets() {
        val src = asset("clip.mp4")
        for (mb in listOf(1.5, 0.4)) {
            val (out, e) = run("med.compress_video", listOf(src), mapOf("mode" to "target", "target_mb" to mb))
            assertTrue("$mb MB got ${out.single().length()}", out.single().length() <= mb * 1024 * 1024 && e["target_missed"] == false)
            val info = MediaEngine.info(context, InputFile(out.single().path, "o.mp4"))
            assertTrue("duration ${info.durationMs}", abs(info.durationMs - 8_000) < 400 && info.hasAudio && info.hasVideo)
        }
        val (p, _) = run("med.compress_video", listOf(src), mapOf("mode" to "480"))
        assertEquals(480, MediaEngine.info(context, InputFile(p.single().path, "o.mp4")).height)
        assertTrue(p.single().length() < src.length())
        val (same, f) = run("med.compress_video", listOf(src), mapOf("mode" to "target", "target_mb" to 50.0))
        assertEquals(true, f["already_small"])
        assertEquals(src.length(), same.single().length())
    }

    @Test
    fun soundFromVideo() {
        val (out, _) = run("med.video_to_audio", listOf(asset("clip.mp4")))
        val info = MediaEngine.info(context, InputFile(out.single().path, "o.m4a"))
        assertTrue(info.hasAudio && !info.hasVideo && abs(info.durationMs - 8_000) < 300)
        assertTrue("no padding: ${out.single().length()}", out.single().length() < 8 * 18_000)
        assertEquals("E_NO_AUDIO", code { run("med.video_to_audio", listOf(asset("mute.mp4"))) })
        val fake = File(dir, "x.mp4").apply { writeText("bukan video") }
        assertEquals(ErrorCode.CORRUPT, code { run("med.compress_video", listOf(fake)) })
    }

    @Test
    fun videoCancelLeavesQuickly() {
        lateinit var j: JobContext
        j = job(listOf(asset("clip.mp4")), mapOf("mode" to "720")) { if (it > 0.05) j.cancelled = true }
        val start = System.currentTimeMillis()
        assertEquals(ErrorCode.CANCELLED, code { Tools.execute("med.compress_video", j) })
        Log.i("CToolBench", "video cancelled after ${System.currentTimeMillis() - start} ms")
        j.workDir.deleteRecursively(); j.outDir.deleteRecursively()
    }

    @Test
    fun qrRoundTrip() {
        for (text in listOf("https://fkstudio.id/?a=1&b=2", "WIFI:T:WPA;S:Kantor Lt 2;P:r4h\\;asia;;", "Halo dunia, ini QR 😀 ünïcode", "x".repeat(900))) {
            val (out, _) = run("util.qr", emptyList(), mapOf("text" to text, "color" to Color.rgb(11, 94, 215)))
            assertEquals(text, QrEngine.readImage(InputFile(out.single().path, "q.png"))?.get("text"))
        }
        assertEquals("E_QR_TOO_LONG", code { QrEngine.matrix("x".repeat(4000)) })
        assertEquals(null, QrEngine.readImage(InputFile(jpeg("no.jpg", 800, 600).path, "no.jpg")))
    }

    /** A dark-haired "person" on a green wall, so leftover wall colour would be easy to spot. */
    private fun person(): File {
        val b = Bitmap.createBitmap(1800, 2400, Bitmap.Config.ARGB_8888)
        val c = Canvas(b)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        c.drawColor(Color.rgb(120, 200, 120))
        p.color = Color.rgb(40, 60, 120); c.drawRoundRect(300f, 1500f, 1500f, 2600f, 300f, 300f, p)
        p.color = Color.rgb(225, 180, 150); c.drawRect(780f, 1250f, 1020f, 1600f, p); c.drawOval(600f, 600f, 1200f, 1400f, p)
        p.color = Color.rgb(30, 22, 20); c.drawArc(570f, 540f, 1230f, 1250f, 180f, 180f, true, p)
        val f = File(dir, "orang.jpg")
        f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) }
        return f
    }

    @Test
    fun passportPhoto() {
        val src = person()
        val (_, m) = run("internal.matte", listOf(src), job = job(listOf(src), emptyMap()))
        @Suppress("UNCHECKED_CAST") val box = m["box"] as List<Double>
        assertTrue("subject box $box", box[1] in 0.15..0.3 && box[0] in 0.08..0.36 && box[3] > 0.95)
        val red = Color.rgb(219, 21, 20)
        val options = mapOf("mask" to m["mask"], "view" to listOf(0.05, 0.1, 0.9), "color" to red, "width_mm" to 30.0, "height_mm" to 40.0, "target_kb" to 200)
        val (out, e) = run("img.passport", listOf(src), options + mapOf("output" to "both", "paper" to "4r"))
        assertEquals(listOf("hasil.jpg", "hasil_cetak-4R.jpg"), out.map { it.name })
        val file = out[0]
        assertTrue("${file.length()} $e", file.length() <= 200 * 1024)
        val r = BitmapFactory.decodeFile(file.path)
        assertEquals(709 to 945, r.width to r.height)
        val corner = r.getPixel(12, 12)
        assertTrue("red wall", Color.red(corner) > 200 && Color.green(corner) < 45)
        var green = 0
        for (y in 0 until r.height step 2) for (x in 0 until r.width step 2) {
            val c = r.getPixel(x, y)
            if (Color.green(c) > Color.red(c) + 25 && Color.green(c) > Color.blue(c) + 25) green++
        }
        assertTrue("old wall shows in $green spots", green < 60)
        assertEquals(600.0, ExifInterface(file.path).getAttributeDouble(ExifInterface.TAG_X_RESOLUTION, 0.0), 0.1)
        BitmapFactory.decodeFile(out[1].path).run { assertEquals(1205 to 1795, width to height) }
        for ((w, h) in listOf(20.0 to 30.0, 40.0 to 60.0)) {
            val (a4, _) = run("img.passport", listOf(src), options + mapOf("width_mm" to w, "height_mm" to h, "output" to "print", "paper" to "a4"))
            PDDocument.load(a4.single()).use { assertEquals(PDRectangle.A4.width, it.getPage(0).mediaBox.width, 0.5f) }
        }
    }

    @Test
    fun protectCard() {
        val b = Bitmap.createBitmap(1712, 1080, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.rgb(150, 200, 230)) }
        val src = File(dir, "ktp.jpg").also { f -> f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) } }
        val (out, _) = run("img.protect", listOf(src), mapOf("boxes" to listOf(listOf(0.1, 0.1, 0.5, 0.2)), "text" to "Hanya untuk verifikasi bank 15-12-2026"))
        val r = BitmapFactory.decodeFile(out.single().path)
        assertEquals(1712 to 1080, r.width to r.height)
        // Away from the stamp some pixels must still be the card, and some must be changed.
        val pixels = IntArray(1712 * 1080).also { r.getPixels(it, 0, 1712, 0, 0, 1712, 1080) }
        val kept = pixels.count { abs(Color.red(it) - 150) < 8 && abs(Color.blue(it) - 230) < 8 } / pixels.size.toDouble()
        assertTrue("kept $kept", kept in 0.5..0.93)
    }

    @Test
    fun signOnRotatedPages() {
        val ink = Bitmap.createBitmap(200, 100, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.RED) }
        val sign = File(dir, "ttd.png").also { f -> f.outputStream().use { ink.compress(Bitmap.CompressFormat.PNG, 100, it) } }
        val src = File(dir, "r.pdf")
        PDDocument().use { d ->
            for (turn in listOf(0, 90, 180, 270)) d.addPage(PDPage(PDRectangle(10f, 20f, 400f, 600f)).apply { rotation = turn })
            d.save(src)
        }
        val marks = (1..4).map { mapOf("page" to it, "x" to 0.6, "y" to 0.8, "w" to 0.2, "image" to sign.path) }
        val (out, _) = run("doc.sign_pdf", listOf(src), mapOf("marks" to marks))
        PdfEngine.renderer(InputFile(out.single().path, "o.pdf")).use { pdf ->
            for (i in 0..3) pdf.openPage(i).use { page ->
                val r = PdfEngine.render(page, 1.0)
                fun red(x: Double, y: Double) = r.getPixel((x * r.width).toInt(), (y * r.height).toInt()).let { Color.red(it) > 200 && Color.green(it) < 60 }
                val bottom = 0.8 + 0.1 * r.width / r.height
                assertTrue("page ${i + 1} inside", red(0.62, 0.81) && red(0.78, bottom - 0.01))
                assertFalse("page ${i + 1} outside", red(0.57, 0.85) || red(0.83, 0.85) || red(0.7, 0.77) || red(0.7, bottom + 0.02))
            }
        }
    }

    @Test
    fun signatureFromPaper() {
        val b = Bitmap.createBitmap(1600, 1200, Bitmap.Config.ARGB_8888)
        val c = Canvas(b)
        // Uneven light across the sheet, as under a desk lamp.
        c.drawPaint(Paint().apply { shader = LinearGradient(0f, 0f, 1600f, 1200f, Color.rgb(235, 230, 220), Color.rgb(140, 138, 130), Shader.TileMode.CLAMP) })
        c.drawPath(android.graphics.Path().apply { moveTo(500f, 700f); cubicTo(650f, 300f, 800f, 900f, 1000f, 550f) },
            Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 12f; color = Color.rgb(30, 40, 110) })
        val src = File(dir, "kertas.jpg").also { f -> f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 92, it) } }
        val png = SignEngine.fromPhoto(InputFile(src.path, "kertas.jpg"), File(dir, "sig/t.png"))
        val r = BitmapFactory.decodeFile(png)
        assertTrue("${r.width}x${r.height}", r.width in 380..500 && r.height in 120..330)
        assertTrue(Color.alpha(r.getPixel(2, 2)) < 20)
        val blank = jpeg("blank.jpg", 10, 10)
        assertEquals("E_NO_INK", code { SignEngine.fromPhoto(InputFile(blank.path, "b"), File(dir, "sig/b.png")) })
    }

    @Test
    fun applicationBundle() {
        val scan = scanPdf("ijazah.pdf", 3)
        val files = listOf(textPdf("surat.pdf", 1, "SURAT"), textPdf("cv.pdf", 2, "CV"), scan, jpeg("ktp.jpg", 3000, 2000))
        val groups = listOf(mapOf("name" to "Surat lamaran", "count" to 1), mapOf("name" to "CV", "count" to 1), mapOf("name" to "Berkas", "count" to 2))
        val (one, e) = run("job.application", files, mapOf("groups" to groups, "output" to "one", "target_kb" to 500))
        assertTrue("${one.single().length()} $e", one.single().length() <= 500 * 1024 && e["target_missed"] == false)
        assertEquals(7, pages(one.single()))
        assertTrue(text(one.single()).let { it.indexOf("SURAT") < it.indexOf("CV halaman 1") })
        val (each, _) = run("job.application", files, mapOf("groups" to groups, "output" to "each", "target_kb" to 200))
        assertEquals(listOf("1_Surat lamaran.pdf", "2_CV.pdf", "3_Berkas.pdf"), each.map { it.name })
        assertEquals(listOf(1, 2, 4), each.map { pages(it) })
        assertTrue(each.all { it.length() <= 200 * 1024 })
        // So small that only pictures of the pages can fit.
        val (_, tiny) = run("job.application", listOf(scan), mapOf("groups" to groups.take(1), "output" to "one", "target_kb" to 60))
        assertTrue("$tiny", tiny["rasterized"] == true || tiny["target_missed"] == false)
    }

    @Test
    fun lockAndUnlock() {
        val src = textPdf("gaji.pdf", 2, "GAJI")
        val (locked, _) = run("doc.lock_pdf", listOf(src), mapOf("mode" to "lock", "password" to "Rahasia 77"))
        val f = InputFile(locked.single().path, "gaji.pdf")
        assertEquals(ErrorCode.PASSWORD, code { PdfEngine.renderer(f).close() })
        assertEquals(ErrorCode.PASSWORD, code { PdfEngine.unlock(f, "rahasia 77", dir) })
        val open = PdfEngine.unlock(f, "Rahasia 77", dir)
        val (free, _) = run("doc.lock_pdf", listOf(open), mapOf("mode" to "unlock"))
        assertEquals(2, pages(free.single()))
        assertTrue(text(free.single()).contains("GAJI halaman 2"))
    }

    @Test
    fun numbersAndWatermark() {
        val src = textPdf("skripsi.pdf", 6, "BAB")
        val (a, _) = run("doc.stamp_pdf", listOf(src), mapOf("numbers" to true, "format" to "roman", "from_page" to 2, "first_number" to 3, "position" to "bottom_center"))
        PDDocument.load(a.single()).use { d ->
            fun page(n: Int) = PDFTextStripper().apply { startPage = n; endPage = n }.getText(d).trim().lines().map { it.trim() }
            assertEquals(listOf("BAB halaman 1"), page(1))
            assertTrue("${page(2)}", page(2).contains("iii"))
            assertTrue("${page(6)}", page(6).contains("vii"))
        }
        val (b, _) = run("doc.stamp_pdf", listOf(src), mapOf("numbers" to true, "format" to "of", "watermark" to "DRAFT 😀", "opacity" to 0.3, "position" to "top_right"))
        assertTrue(text(b.single()).contains("6 / 6"))
        PdfEngine.renderer(InputFile(b.single().path, "b.pdf")).use { pdf ->
            pdf.openPage(0).use { p ->
                val r = PdfEngine.render(p, 1.5)
                fun ink(x0: Double, y0: Double, x1: Double, y1: Double): Int {
                    var n = 0
                    for (y in (y0 * r.height).toInt() until (y1 * r.height).toInt()) for (x in (x0 * r.width).toInt() until (x1 * r.width).toInt()) if (Color.green(r.getPixel(x, y)) < 235) n++
                    return n
                }
                assertTrue("watermark crosses the middle", ink(0.35, 0.4, 0.65, 0.6) > 500)
                assertTrue("number sits top right", ink(0.8, 0.02, 0.95, 0.07) > 20)
                assertEquals("bottom stays clean", 0, ink(0.3, 0.95, 0.7, 0.99))
            }
        }
    }

    @Test
    fun readsText() {
        val b = Bitmap.createBitmap(1600, 900, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 64f; color = Color.BLACK }
        Canvas(b).run {
            drawText("Pengumuman hasil seleksi", 120f, 200f, p)
            drawText("Nama: Rina Wati", 120f, 320f, p)
            drawText("Total", 120f, 560f, p); drawText("150.000", 1100f, 560f, p)
        }
        val src = File(dir, "surat.png").also { f -> f.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) } }
        val (out, _) = run("doc.ocr", listOf(src, textPdf("x.pdf", 2, "Dokumen")))
        val t = out.single().readText()
        Log.i("CToolBench", "ocr: ${t.replace("\n", " | ")}")
        assertTrue(t, t.contains("Pengumuman hasil seleksi") && t.contains("Rina Wati") && t.contains("Dokumen halaman 2"))
        assertTrue("same row stays together", t.lines().any { it.contains("Total") && it.contains("150.000") })
        assertEquals("E_NO_TEXT", code { run("doc.ocr", listOf(File(dir, "putih.png").also { f -> f.outputStream().use { Bitmap.createBitmap(400, 400, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }.compress(Bitmap.CompressFormat.PNG, 100, it) } })) })
    }

    @Test
    fun lettersAndCvs() {
        val long = "Saya terbiasa bekerja teliti dan menyelesaikan tugas tepat waktu. ".repeat(12)
        val (letter, _) = run("job.letter", emptyList(), mapOf(
            "place_date" to "Tasikmalaya, 15 Desember 2026", "head" to listOf(listOf("Perihal", "Lamaran kerja sebagai Admin")),
            "recipient" to "Yth. Bapak/Ibu Pimpinan HRD\nPT Maju", "blocks" to listOf("Dengan hormat,", listOf(listOf("Nama", "Rina Wati"), listOf("Alamat", "Jl. Mawar 1")), long, long, long, long, long),
            "closing" to "Hormat saya,", "sender" to "Rina Wati", "signature" to "",
        ))
        val t = text(letter.single())
        assertTrue(t, t.contains("Rina Wati") && t.contains("Hormat saya") && t.contains("Lamaran kerja"))
        assertTrue("long letters continue on a new page", pages(letter.single()) >= 2)
        val item = mapOf("title" to "Kasir", "place" to "Toko Jaya", "period" to "2023 - 2025", "lines" to listOf("Melayani pelanggan", long))
        for (template in listOf("plain", "side", "band", "timeline", "classic")) {
            val (cv, _) = run("job.cv", emptyList(), mapOf(
                "template" to template, "accent" to Color.rgb(107, 166, 255), "full_name" to "Rina Wati", "headline" to "Akuntansi", "contact_title" to "Kontak",
                "contacts" to listOf("0812", "rina@contoh.id"), "photo" to jpeg("f.jpg", 600, 800).path,
                "sections" to listOf(mapOf("title" to "Pengalaman kerja", "items" to List(6) { item }), mapOf("title" to "Keahlian", "text" to "Excel", "side" to true)),
            ))
            val c = text(cv.single())
            assertTrue("$template: $c", listOf("Rina Wati", "Toko Jaya", "2023 - 2025", "Excel", "rina@contoh.id").all { c.contains(it, ignoreCase = true) })
            assertTrue(pages(cv.single()) >= 2)
        }
    }

    @Test
    fun everydayLettersAndCoverPages() {
        // Kept where adb can fetch them, to look at by eye.
        val keep = File(context.filesDir, "papers-test").apply { deleteRecursively(); mkdirs() }
        val sign = File(dir, "ttd.png").also { f ->
            val b = Bitmap.createBitmap(300, 120, Bitmap.Config.ARGB_8888)
            Canvas(b).drawLine(20f, 90f, 280f, 30f, Paint().apply { color = Color.BLUE; strokeWidth = 8f })
            f.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
        val me = listOf(listOf("Nama", "Rina Wati"), listOf("NIK", "3278014507020003"), listOf("Alamat", "Jl. Mawar 1, Tasikmalaya"))
        val (statement, _) = run("doc.letters", emptyList(), mapOf(
            "kind_id" to "statement", "name" to "pernyataan", "title" to "SURAT PERNYATAAN", "date_bottom" to true,
            "place_date" to "Tasikmalaya, 4 Januari 2027",
            "blocks" to listOf("Saya yang bertanda tangan di bawah ini:", me, "Dengan ini menyatakan bahwa:",
                mapOf("items" to listOf("Saya belum pernah menikah.", "Saya bersedia ditempatkan di seluruh wilayah kerja perusahaan, termasuk di luar pulau Jawa, selama masa kontrak berlangsung.")),
                "Demikian surat pernyataan ini saya buat dengan sebenar-benarnya."),
            "signers" to listOf(mapOf("role" to "Yang menyatakan,", "name" to "Rina Wati", "signature" to sign.path, "stamp" to true)),
        ))
        val st = text(statement.single())
        assertTrue(st, listOf("SURAT PERNYATAAN", "1.", "2.", "belum pernah menikah", "METERAI", "Yang menyatakan", "Tasikmalaya, 4 Januari 2027").all { st.contains(it) })
        assertTrue("the date sits above the signature", st.indexOf("Tasikmalaya, 4 Januari") > st.indexOf("Demikian"))

        val (proxy, _) = run("doc.letters", emptyList(), mapOf(
            "kind_id" to "proxy", "name" to "kuasa", "title" to "SURAT KUASA", "date_bottom" to true, "place_date" to "Tasikmalaya, 4 Januari 2027",
            "blocks" to listOf("Yang bertanda tangan di bawah ini:", me, "Dengan ini memberikan kuasa kepada:", listOf(listOf("Nama", "Budi Santoso")), "Untuk mengambil ijazah atas nama saya."),
            "signers" to listOf(mapOf("role" to "Penerima Kuasa,", "name" to "Budi Santoso"), mapOf("role" to "Pemberi Kuasa,", "name" to "Rina Wati", "signature" to sign.path, "stamp" to true)),
        ))
        val px = text(proxy.single())
        assertTrue(px, listOf("SURAT KUASA", "Penerima Kuasa", "Pemberi Kuasa", "Budi Santoso", "METERAI").all { px.contains(it) })

        val logo = File(dir, "logo.png").also { f ->
            val b = Bitmap.createBitmap(500, 500, Bitmap.Config.ARGB_8888)
            Canvas(b).drawCircle(250f, 250f, 240f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(20, 90, 200) })
            f.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
        val (cover, _) = run("doc.letters", emptyList(), mapOf(
            "kind_id" to "cover", "name" to "sampul", "kind" to "MAKALAH", "title" to "DAMPAK MEDIA SOSIAL TERHADAP POLA BELAJAR REMAJA DI KOTA TASIKMALAYA",
            "note" to listOf("Disusun untuk memenuhi tugas mata kuliah Sosiologi", "Dosen Pengampu: Dr. Ani Rahmawati, M.Si."),
            "by_label" to "Disusun oleh:", "by" to listOf("Rina Wati (2205010023)", "Budi Santoso (2205010031)", "Dimas Pratama (2205010044)"),
            "logo" to logo.path, "foot" to listOf("PROGRAM STUDI INFORMATIKA", "FAKULTAS TEKNIK", "UNIVERSITAS PERJUANGAN", "TASIKMALAYA", "2027"),
        ))
        val cv = text(cover.single())
        assertTrue(cv, listOf("MAKALAH", "DAMPAK MEDIA SOSIAL", "Dosen Pengampu", "Dimas Pratama", "FAKULTAS TEKNIK", "2027").all { cv.contains(it) })
        assertEquals(1, pages(cover.single()))
        PdfEngine.renderer(InputFile(cover.single().path, "sampul.pdf")).use { r ->
            r.openPage(0).use { page ->
                val b = Bitmap.createBitmap(page.width, page.height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                page.render(b, null, null, android.graphics.pdf.PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                // The logo is drawn in the middle of the page.
                val blue = (0 until b.height).count { y -> b.getPixel(b.width * 311 / 595, y).let { Color.blue(it) > 150 && Color.red(it) < 80 } }
                assertTrue("logo: $blue", blue > b.height / 12)
            }
        }
        for (f in statement + proxy + cover) f.copyTo(File(keep, f.name), overwrite = true)
    }

    @Test
    fun pdfToExcelReadsRuledAndUnruledTables() {
        assertEquals(1250000.5 to 2, XlsxWriter.number("Rp 1.250.000,50"))
        assertEquals(-1250.0 to 1, XlsxWriter.number("(1,250)"))
        assertEquals(12.0 to 0, XlsxWriter.number("12"))
        assertEquals(12.5 to 0, XlsxWriter.number("12,5"))
        for (text in listOf("081234567890", "3278014507020003", "10.30", "04/01/2027", "Buku", "1.2.3")) assertEquals(text, null, XlsxWriter.number(text))
        assertEquals("AA", XlsxWriter.columnName(26))

        val f = File(dir, "laporan.pdf")
        PDDocument().use { doc ->
            fun text(c: PDPageContentStream, x: Float, y: Float, s: String, size: Float = 10f, bold: Boolean = false) {
                c.beginText(); c.setFont(if (bold) PDType1Font.HELVETICA_BOLD else PDType1Font.HELVETICA, size); c.newLineAtOffset(x, y); c.showText(s); c.endText()
            }
            fun ruled(c: PDPageContentStream, top: Float, rows: List<List<String>>) {
                val xs = listOf(60f, 100f, 280f, 360f, 480f)
                val h = 20f
                for (i in 0..rows.size) { c.moveTo(xs.first(), top - i * h); c.lineTo(xs.last(), top - i * h) }
                for (x in xs) { c.moveTo(x, top); c.lineTo(x, top - rows.size * h) }
                c.setLineWidth(0.8f); c.stroke()
                rows.forEachIndexed { r, row -> row.forEachIndexed { i, s -> text(c, xs[i] + 4, top - r * h - 14, s, bold = r == 0) } }
            }
            val head = listOf("No", "Barang", "Jumlah", "Harga")
            PDPage(PDRectangle.A4).also { doc.addPage(it) }.let { page ->
                PDPageContentStream(doc, page).use { c ->
                    text(c, 60f, 780f, "Laporan Penjualan Desember 2026", 16f, true)
                    ruled(c, 750f, listOf(head, listOf("1", "Buku tulis", "12", "Rp 1.250.000"), listOf("2", "Pensil 2B", "40", "Rp 80.000")))
                    text(c, 60f, 640f, "Rekap per kota", 12f, true)
                    for ((i, row) in listOf(listOf("Kota", "Transaksi", "Total"), listOf("Bandung", "12", "1.250.000,50"), listOf("Tasikmalaya", "7", "820.000")).withIndex()) {
                        val y = 615f - i * 16
                        text(c, 60f, y, row[0]); text(c, 220f, y, row[1]); text(c, 340f, y, row[2])
                    }
                    text(c, 60f, 540f, "Kontak: 081234567890")
                }
            }
            PDPage(PDRectangle.A4).also { doc.addPage(it) }.let { page ->
                PDPageContentStream(doc, page).use { c -> ruled(c, 780f, listOf(head, listOf("3", "Penghapus", "25", "Rp 50.000"))) }
            }
            doc.save(f)
        }
        fun cells(xlsx: File, sheet: Int = 1): Map<String, String> = java.util.zip.ZipFile(xlsx).use { z ->
            val x = z.getInputStream(z.getEntry("xl/worksheets/sheet$sheet.xml")).reader().readText()
            Regex("""<c r="([A-Z]+\d+)"[^>]*>(?:<v>([^<]*)</v>|<is><t[^>]*>([^<]*)</t></is>)</c>""").findAll(x).associate { m ->
                m.groupValues[1] to (m.groupValues[2].ifEmpty { "'" + m.groupValues[3] })
            }
        }
        val (one, _) = run("doc.pdf_to_excel", listOf(f), mapOf("sheets" to "one"))
        val c = cells(one.single())
        Log.i("CToolBench", "excel: $c")
        assertEquals("'Laporan Penjualan Desember 2026", c["A1"])
        assertEquals(listOf("'No", "'Barang", "'Jumlah", "'Harga"), listOf("A2", "B2", "C2", "D2").map { c[it] })
        assertEquals(listOf("1", "'Buku tulis", "12", "1250000"), listOf("A3", "B3", "C3", "D3").map { c[it] })
        val bandung = c.entries.single { it.value == "'Bandung" }.key.drop(1)
        assertEquals(listOf("12", "1250000.5"), listOf("B$bandung", "C$bandung").map { c[it] })
        assertTrue("the phone stays text: $c", c.values.any { it.startsWith("'") && it.contains("081234567890") })
        assertEquals("the heading of page 2 is not repeated", 1, c.values.count { it == "'Barang" })
        assertTrue("page 2 follows on", c.values.contains("'Penghapus"))

        val (pages, _) = run("doc.pdf_to_excel", listOf(f), mapOf("sheets" to "pages", "page_label" to "Halaman"))
        val wb = java.util.zip.ZipFile(pages.single()).use { z -> z.getInputStream(z.getEntry("xl/workbook.xml")).reader().readText() }
        assertTrue(wb, wb.contains("Halaman 1") && wb.contains("Halaman 2"))
        assertEquals("'Barang", cells(pages.single(), 2)["B1"])
        val keep = File(context.filesDir, "papers-test").apply { mkdirs() }
        one.single().copyTo(File(keep, "laporan.xlsx"), overwrite = true)
        assertEquals("E_NO_TEXT", code { run("doc.pdf_to_excel", listOf(File(dir, "kosong.pdf").also { e -> PDDocument().use { it.addPage(PDPage()); it.save(e) } })) })
    }

    @Test
    fun cardIsStraightenedToRealSize() {
        // A red card with a blue left edge, lying askew on a grey table.
        val b = Bitmap.createBitmap(2000, 1500, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.GRAY) }
        val c = Canvas(b)
        c.rotate(9f, 1000f, 750f)
        c.drawRect(500f, 435f, 1500f, 1065f, Paint().apply { color = Color.RED })
        c.drawRect(500f, 435f, 600f, 1065f, Paint().apply { color = Color.BLUE })
        val src = File(dir, "k.jpg").also { f -> f.outputStream().use { b.compress(Bitmap.CompressFormat.JPEG, 95, it) } }
        val pts = floatArrayOf(500f, 435f, 1500f, 435f, 1500f, 1065f, 500f, 1065f)
        android.graphics.Matrix().apply { setRotate(9f, 1000f, 750f) }.mapPoints(pts)
        val q = pts.mapIndexed { i, v -> (v / if (i % 2 == 0) 2000 else 1500).toDouble() }
        val (out, _) = run("img.card", listOf(src, src), mapOf("corners" to listOf(q, q), "copies" to 2, "gray" to false))
        PdfEngine.renderer(InputFile(out.single().path, "o.pdf")).use { pdf ->
            pdf.openPage(0).use { p ->
                assertEquals(595, p.width)
                val r = PdfEngine.render(p, 300 / 72.0)
                // Width of the first card along its middle row, in millimetres.
                val y = r.height * 47 / 297
                val row = (0 until r.width / 2).filter { Color.green(r.getPixel(it, y)) < 80 }
                val mm = (row.last() - row.first()) * 210.0 / r.width
                assertEquals(85.6, mm, 0.6)
                assertTrue("no table left at the edge", Color.blue(r.getPixel(row.first() + 8, y)) > 180)
            }
        }
    }

    @Test
    fun collagePaintsCells() {
        fun solid(n: String, c: Int, w: Int, h: Int) = File(dir, n).also { f -> Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).apply { eraseColor(c) }.let { b -> f.outputStream().use { b.compress(Bitmap.CompressFormat.PNG, 100, it) } } }
        val whole = listOf(0.0, 0.0, 1.0, 1.0)
        val (out, _) = run("img.collage", listOf(solid("a.png", Color.RED, 800, 800), solid("b.png", Color.BLUE, 400, 900)), mapOf(
            "width" to 2000, "height" to 1000, "color" to Color.WHITE, "radius" to 0.02,
            "cells" to listOf(mapOf("to" to listOf(0.02, 0.04, 0.49, 0.96), "from" to whole), mapOf("to" to listOf(0.51, 0.04, 0.98, 0.96), "from" to listOf(0.0, 0.2, 1.0, 0.8))),
        ))
        val r = BitmapFactory.decodeFile(out.single().path)
        assertEquals(2000 to 1000, r.width to r.height)
        assertTrue(Color.red(r.getPixel(500, 500)) > 230 && Color.blue(r.getPixel(500, 500)) < 40)
        assertTrue(Color.blue(r.getPixel(1500, 500)) > 230)
        assertTrue("gap and rounded corner show the backdrop", Color.green(r.getPixel(1000, 500)) > 240 && Color.green(r.getPixel(42, 42)) > 200)
    }

    @Test
    fun trimsVideo() {
        val src = asset("clip.mp4")
        val (out, _) = run("med.trim_video", listOf(src), mapOf("start" to 2.0, "end" to 5.0))
        val info = MediaEngine.info(context, InputFile(out.single().path, "o.mp4"))
        assertTrue("length ${info.durationMs}", abs(info.durationMs - 3000) < 250 && info.hasAudio)
        val begun = System.currentTimeMillis()
        val (mute, _) = run("med.trim_video", listOf(src), mapOf("start" to 0.0, "end" to 8.1, "mute" to true))
        assertFalse(MediaEngine.info(context, InputFile(mute.single().path, "o.mp4")).hasAudio)
        assertTrue("untouched video is copied, not encoded", System.currentTimeMillis() - begun < 6000)
        assertTrue("cutting must not grow the file: ${out.single().length()} ${mute.single().length()}",
            mute.single().length() < src.length() && out.single().length() < src.length() * 0.6)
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

    /** Signed the way the server signs, with a key made for this test. */
    @Test
    fun licenceOnlyCountsWhenGenuineAndForThisPhone() {
        fun encode(b: ByteArray) = android.util.Base64.encodeToString(b, android.util.Base64.URL_SAFE or android.util.Base64.NO_PADDING or android.util.Base64.NO_WRAP)
        val keys = java.security.KeyPairGenerator.getInstance("EC").apply { initialize(256) }.generateKeyPair()
        val public = android.util.Base64.encodeToString(keys.public.encoded, android.util.Base64.NO_WRAP)
        val phone = "a".repeat(64)
        val body = encode("""{"v":1,"id":"x","dev":"$phone","iat":1}""".toByteArray())
        val signature = java.security.Signature.getInstance("SHA256withECDSA").run {
            initSign(keys.private)
            update(body.toByteArray())
            encode(sign())
        }
        assertTrue(License.valid("$body.$signature", phone, public))
        assertFalse(License.valid("$body.$signature", "b".repeat(64), public))
        assertFalse(License.valid("$body.$signature", phone))
        val forged = encode("""{"v":1,"id":"x","dev":"${"b".repeat(64)}","iat":1}""".toByteArray())
        assertFalse(License.valid("$forged.$signature", "b".repeat(64), public))
        for (junk in listOf("", ".", "a.b", "a.b.c", "$body.")) assertFalse(License.valid(junk, phone, public))
    }

    @Test
    fun pdfToWordKeepsWordsAndReadsScans() {
        fun words(docx: File) = java.util.zip.ZipFile(docx).use { z -> z.getInputStream(z.getEntry("word/document.xml")).reader().readText() }.replace(Regex("<[^>]+>"), " ")
        val (typed, typedExtra) = run("doc.pdf_to_word", listOf(textPdf("surat.pdf", 3, "Dokumen")), mapOf("name" to "surat"))
        val t = words(typed.single())
        assertEquals("surat.docx", typed.single().name)
        assertTrue(t, (1..3).all { t.contains("Dokumen halaman $it") })
        assertEquals(false, typedExtra["scanned"])

        // The same page as a picture: no letters in the file, so they have to be read.
        val page = PdfEngine.renderer(InputFile(textPdf("asli.pdf", 1, "Dokumen").path, "asli.pdf")).use { pdf -> pdf.openPage(0).use { PdfEngine.render(it, 200 / 72.0) } }
        val scan = File(dir, "scan.pdf")
        ImagePdfWriter(scan.outputStream().buffered()).use { it.addPage(ImageEngine.jpeg(page, 90, Color.WHITE), page.width, page.height, 595.0, 842.0) }
        val (read, readExtra) = run("doc.pdf_to_word", listOf(scan), mapOf("name" to "scan"))
        assertTrue(words(read.single()), words(read.single()).contains("Dokumen"))
        assertEquals(true, readExtra["scanned"])
    }

    @Test
    fun batchesNameEachResultAndSurviveABadFile() {
        val broken = File(dir, "rusak.pdf").also { it.writeText("bukan pdf") }
        val (out, extra) = run("doc.compress_pdf", listOf(textPdf("a.pdf", 2, "AAA"), broken, textPdf("b.pdf", 3, "BBB")), mapOf("mode" to "medium"))
        assertEquals(listOf("a_hasil.pdf", "b_hasil.pdf"), out.map { it.name })
        assertEquals(3, pages(out[1]))
        assertEquals(listOf("rusak.pdf"), extra["failed"])
        val (photos, _) = run("img.compress", List(3) { jpeg("f$it.jpg", 1600, 1200) }, mapOf("mode" to "target", "target_kb" to 60.0))
        assertEquals(3, photos.size)
        assertTrue(photos.all { it.length() <= 60 * 1024 })
        assertTrue(code { run("doc.compress_pdf", listOf(broken, broken), mapOf("mode" to "medium")) } != "none")
    }

    @Test
    fun editsPdfsAndFillsTheirForms() {
        // A small form like the ones offices hand out: a text field and a box to tick.
        val form = File(dir, "formulir.pdf")
        PDDocument().use { doc ->
            val page = com.tom_roush.pdfbox.pdmodel.PDPage(PDRectangle.A4)
            doc.addPage(page)
            val acro = com.tom_roush.pdfbox.pdmodel.interactive.form.PDAcroForm(doc)
            doc.documentCatalog.acroForm = acro
            val resources = com.tom_roush.pdfbox.pdmodel.PDResources()
            resources.put(com.tom_roush.pdfbox.cos.COSName.getPDFName("Helv"), com.tom_roush.pdfbox.pdmodel.font.PDType1Font.HELVETICA)
            acro.defaultResources = resources
            acro.defaultAppearance = "/Helv 0 Tf 0 g"
            val name = com.tom_roush.pdfbox.pdmodel.interactive.form.PDTextField(acro).apply { partialName = "nama"; alternateFieldName = "Nama lengkap" }
            name.widgets.first().apply { rectangle = PDRectangle(60f, 700f, 300f, 24f); this.page = page }
            page.annotations.add(name.widgets.first())
            acro.fields.add(name)
            doc.save(form)
        }
        val fields = EditEngine.fields(InputFile(form.path, form.name), dir)
        assertEquals(listOf("nama"), fields.map { it["name"] })
        assertEquals("Nama lengkap", fields.single()["label"])

        val (out, extra) = run("doc.edit_pdf", listOf(form), mapOf(
            "name" to "isi", "flatten" to true, "fields" to mapOf("nama" to "Rani Putri"),
            "marks" to listOf(
                mapOf("kind" to "text", "page" to 1, "x" to 0.1, "y" to 0.3, "size" to 0.022, "text" to "Tasikmalaya, 28 Desember 2026 😀", "color" to 0x0B3FA8),
                mapOf("kind" to "check", "page" to 1, "x" to 0.5, "y" to 0.5, "w" to 0.04),
                mapOf("kind" to "cover", "page" to 1, "x" to 0.1, "y" to 0.6, "w" to 0.3, "h" to 0.03),
                mapOf("kind" to "highlight", "page" to 1, "x" to 0.1, "y" to 0.7, "w" to 0.3, "h" to 0.02),
            ),
        ))
        val t = text(out.single())
        assertTrue(t, t.contains("Tasikmalaya, 28 Desember 2026") && t.contains("Rani Putri"))
        assertEquals(0, extra["unfilled"])
        // Locked: the field is gone and its answer is part of the page.
        PDDocument.load(out.single()).use { assertTrue(it.documentCatalog.acroForm?.fields.isNullOrEmpty()) }
    }
}
