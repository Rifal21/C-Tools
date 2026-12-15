package id.fkstudio.ctool

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.Shader
import android.os.Build
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL
import java.nio.FloatBuffer
import java.security.MessageDigest
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * IMG-01. Everything runs on the phone: the network is only touched when the user asks to
 * download the HD model.
 */
object BgEngine {
    private const val SIDE = 320
    private const val WORK = 1024
    private const val MAX_PIXELS = 12_600_000L

    private const val HD_URL = "https://github.com/danielgatis/rembg/releases/download/v0.0.0/silueta.onnx"
    private const val HD_SIZE = 44_173_029L
    private const val HD_SHA256 = "75da6c8d2f8096ec743d071951be73b4a8bc7b3e51d9a6625d63644f90ffeedb"

    private var session: OrtSession? = null
    private var loaded = ""

    private fun hdFile(context: Context) = File(context.filesDir, "models/silueta.onnx")

    fun modelInfo(context: Context) = mapOf("ready" to hdFile(context).exists(), "size" to HD_SIZE)

    private fun session(context: Context, hd: Boolean): OrtSession {
        val key = if (hd) "hd" else "fast"
        session?.let { if (loaded == key) return it else it.close() }
        session = null
        val env = OrtEnvironment.getEnvironment()
        val options = OrtSession.SessionOptions().apply {
            setIntraOpNumThreads(min(4, Runtime.getRuntime().availableProcessors()))
        }
        val made = if (hd) env.createSession(hdFile(context).path, options)
        else env.createSession(context.assets.open("models/u2netp.onnx").use { it.readBytes() }, options)
        session = made
        loaded = key
        return made
    }

    fun release() {
        session?.close()
        session = null
    }

    /** Finds the subject and writes the files the editor needs: preview, mask and blurred copy. */
    fun matte(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val full = ImageEngine.size(input)
        val preview = ImageEngine.decode(input, maxSide = 1600)
        job.progress(0.2)
        val fit = min(1.0, WORK.toDouble() / max(preview.width, preview.height))
        val w = max(1, (preview.width * fit).roundToInt())
        val h = max(1, (preview.height * fit).roundToInt())
        val work = Bitmap.createScaledBitmap(preview, w, h, true)
        val hd = job.string("model") == "hd" && hdFile(job.context).exists()
        val strength: Float
        val mask: FloatArray
        if (job.bool("keep_alpha") && ImageEngine.isTransparent(work)) {
            // Already cut out, perhaps touched up by hand: its own edges are the best ones.
            val p = IntArray(w * h)
            work.getPixels(p, 0, w, 0, 0, w, h)
            mask = FloatArray(w * h) { (p[it] ushr 24) / 255f }
            strength = 1f
        } else {
            val (small, peak) = infer(job.context, work, hd)
            strength = peak
            job.progress(0.75)
            mask = refineEdges(work, small)
        }
        job.progress(0.9)

        val dir = File(job.context.cacheDir, "input/matte-${job.id}").apply { mkdirs() }
        val rawFile = File(dir, "raw.png")
        writeMask(mask, w, h, rawFile)
        val soft = File(dir, "mask-50.png")
        writeMask(soften(mask, w, h, 0.5), w, h, soft)
        val previewFile = File(dir, "preview.webp")
        @Suppress("DEPRECATION")
        previewFile.outputStream().use { preview.compress(Bitmap.CompressFormat.WEBP, 92, it) }
        val blurFile = File(dir, "blur.png")
        blurFile.outputStream().use { blurred(preview).compress(Bitmap.CompressFormat.PNG, 100, it) }
        return mapOf(
            "preview" to previewFile.path,
            "raw" to rawFile.path,
            "mask" to soft.path,
            "blur" to blurFile.path,
            "width" to preview.width,
            "height" to preview.height,
            "weak" to (strength < 0.5f),
            "box" to subject(mask, w, h),
            "reduced" to (full.width.toLong() * full.height > MAX_PIXELS),
        )
    }

    /** Left, top, right and bottom of the subject as fractions, or null when there is none. */
    private fun subject(mask: FloatArray, w: Int, h: Int): List<Double>? {
        var l = w; var t = h; var r = -1; var b = -1
        for (y in 0 until h) {
            var n = 0
            for (x in 0 until w) if (mask[y * w + x] > 0.6f) n++
            // Stray specks should not count as the top of a head.
            if (n < w / 60) continue
            if (y < t) t = y
            b = y
            for (x in 0 until w) if (mask[y * w + x] > 0.6f) { if (x < l) l = x; if (x > r) r = x }
        }
        return if (r < 0) null else listOf(l.toDouble() / w, t.toDouble() / h, (r + 1.0) / w, (b + 1.0) / h)
    }

    /** Re-cuts the edge of an existing mask. Fast enough to call when a slider is released. */
    fun refine(rawPath: String, softness: Double): String {
        val raw = BitmapFactory.decodeFile(rawPath)
        val w = raw.width
        val h = raw.height
        val mask = FloatArray(w * h)
        val row = IntArray(w)
        for (y in 0 until h) {
            raw.getPixels(row, 0, w, 0, y, w, 1)
            for (x in 0 until w) mask[y * w + x] = (row[x] ushr 24) / 255f
        }
        raw.recycle()
        val file = File(File(rawPath).parentFile, "mask-${(softness * 100).roundToInt()}.png")
        if (!file.exists()) writeMask(soften(mask, w, h, softness), w, h, file)
        return file.path
    }

    private fun infer(context: Context, image: Bitmap, hd: Boolean): Pair<FloatArray, Float> {
        val scaled = Bitmap.createScaledBitmap(image, SIDE, SIDE, true)
        val pixels = IntArray(SIDE * SIDE)
        scaled.getPixels(pixels, 0, SIDE, 0, 0, SIDE, SIDE)
        var peak = 1
        for (p in pixels) peak = max(peak, max(p shr 16 and 255, max(p shr 8 and 255, p and 255)))
        val data = FloatBuffer.allocate(3 * SIDE * SIDE)
        val mean = floatArrayOf(0.485f, 0.456f, 0.406f)
        val std = floatArrayOf(0.229f, 0.224f, 0.225f)
        for (c in 0..2) for (p in pixels) {
            data.put(((p shr (16 - 8 * c) and 255) / peak.toFloat() - mean[c]) / std[c])
        }
        data.rewind()
        val env = OrtEnvironment.getEnvironment()
        val net = session(context, hd)
        OnnxTensor.createTensor(env, data, longArrayOf(1, 3, SIDE.toLong(), SIDE.toLong())).use { tensor ->
            net.run(mapOf(net.inputNames.first() to tensor)).use { result ->
                val out = FloatArray(SIDE * SIDE)
                (result[0] as OnnxTensor).floatBuffer.get(out)
                val hi = out.max()
                val lo = out.min()
                val span = max(1e-5f, hi - lo)
                // Stretching a weak answer would invent a subject, so only strong ones are stretched.
                if (hi > 0.5f) for (i in out.indices) out[i] = (out[i] - lo) / span
                return out to hi
            }
        }
    }

    /**
     * Guided filter: the 320 px answer is snapped to real edges in the 1024 px picture, which is
     * what keeps outlines crisp after scaling up to the full photo.
     */
    private fun refineEdges(image: Bitmap, small: FloatArray): FloatArray {
        val w = image.width
        val h = image.height
        val guide = FloatArray(w * h)
        val row = IntArray(w)
        for (y in 0 until h) {
            image.getPixels(row, 0, w, 0, y, w, 1)
            for (x in 0 until w) {
                val p = row[x]
                guide[y * w + x] = ((p shr 16 and 255) * 0.299f + (p shr 8 and 255) * 0.587f + (p and 255) * 0.114f) / 255f
            }
        }
        val p = FloatArray(w * h)
        for (y in 0 until h) {
            val sy = ((y + 0.5f) * SIDE / h - 0.5f).coerceIn(0f, SIDE - 1f)
            val y0 = sy.toInt(); val y1 = min(SIDE - 1, y0 + 1); val fy = sy - y0
            for (x in 0 until w) {
                val sx = ((x + 0.5f) * SIDE / w - 0.5f).coerceIn(0f, SIDE - 1f)
                val x0 = sx.toInt(); val x1 = min(SIDE - 1, x0 + 1); val fx = sx - x0
                val top = small[y0 * SIDE + x0] * (1 - fx) + small[y0 * SIDE + x1] * fx
                val bottom = small[y1 * SIDE + x0] * (1 - fx) + small[y1 * SIDE + x1] * fx
                p[y * w + x] = top * (1 - fy) + bottom * fy
            }
        }
        val r = max(2, max(w, h) / 128)
        val eps = 4e-4f
        val meanI = box(guide, w, h, r)
        val meanP = box(p, w, h, r)
        val corrIP = box(FloatArray(w * h) { guide[it] * p[it] }, w, h, r)
        val corrII = box(FloatArray(w * h) { guide[it] * guide[it] }, w, h, r)
        val a = FloatArray(w * h) { (corrIP[it] - meanI[it] * meanP[it]) / (corrII[it] - meanI[it] * meanI[it] + eps) }
        val b = FloatArray(w * h) { meanP[it] - a[it] * meanI[it] }
        val meanA = box(a, w, h, r)
        val meanB = box(b, w, h, r)
        return FloatArray(w * h) {
            // Away from the border the plain answer is more reliable than the filtered one.
            val q = (meanA[it] * guide[it] + meanB[it]).coerceIn(0f, 1f)
            if (p[it] > 0.97f) max(q, p[it]) else if (p[it] < 0.03f) min(q, p[it]) else q
        }
    }

    fun box(src: FloatArray, w: Int, h: Int, r: Int): FloatArray {
        val tmp = FloatArray(w * h)
        val out = FloatArray(w * h)
        for (y in 0 until h) {
            var sum = 0f
            val o = y * w
            for (x in 0..min(r, w - 1)) sum += src[o + x]
            for (x in 0 until w) {
                tmp[o + x] = sum / (min(w - 1, x + r) - max(0, x - r) + 1)
                if (x + r + 1 < w) sum += src[o + x + r + 1]
                if (x - r >= 0) sum -= src[o + x - r]
            }
        }
        val sums = FloatArray(w)
        for (y in 0..min(r, h - 1)) for (x in 0 until w) sums[x] += tmp[y * w + x]
        for (y in 0 until h) {
            val n = min(h - 1, y + r) - max(0, y - r) + 1
            for (x in 0 until w) out[y * w + x] = sums[x] / n
            if (y + r + 1 < h) for (x in 0 until w) sums[x] += tmp[(y + r + 1) * w + x]
            if (y - r >= 0) for (x in 0 until w) sums[x] -= tmp[(y - r) * w + x]
        }
        return out
    }

    private fun soften(mask: FloatArray, w: Int, h: Int, softness: Double): FloatArray {
        val radius = (softness * 4 - 1).roundToInt()
        val base = if (radius > 0) box(mask, w, h, radius) else mask
        val half = (0.06 + 0.42 * softness).toFloat()
        return FloatArray(base.size) {
            val t = ((base[it] - (0.5f - half)) / (2 * half)).coerceIn(0f, 1f)
            t * t * (3 - 2 * t)
        }
    }

    private fun writeMask(mask: FloatArray, w: Int, h: Int, file: File) {
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val row = IntArray(w)
        for (y in 0 until h) {
            for (x in 0 until w) row[x] = (mask[y * w + x] * 255).roundToInt().coerceIn(0, 255) shl 24
            bitmap.setPixels(row, 0, w, 0, y, w, 1)
        }
        file.outputStream().buffered().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
    }

    private fun blurred(image: Bitmap): Bitmap {
        val s = 200.0 / max(image.width, image.height)
        val w = max(1, (image.width * s).roundToInt())
        val h = max(1, (image.height * s).roundToInt())
        val small = Bitmap.createScaledBitmap(image, w, h, true).copy(Bitmap.Config.ARGB_8888, true)
        val pixels = IntArray(w * h)
        small.getPixels(pixels, 0, w, 0, 0, w, h)
        val channels = (0..2).map { c ->
            var f = FloatArray(w * h) { (pixels[it] shr (16 - 8 * c) and 255).toFloat() }
            repeat(3) { f = box(f, w, h, 5) }
            f
        }
        for (i in pixels.indices) {
            pixels[i] = Color.rgb(channels[0][i].toInt(), channels[1][i].toInt(), channels[2][i].toInt())
        }
        small.setPixels(pixels, 0, w, 0, 0, w, h)
        return small
    }

    /** Applies mask and brush strokes to the full-size photo, in place, then paints the background. */
    fun export(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val photo = ImageEngine.decode(input, maxPixels = MAX_PIXELS)
        val w = photo.width
        val h = photo.height
        job.progress(0.3)
        val background = job.string("background", "transparent")
        val blur = if (background == "blur") blurred(photo) else null

        val stored = BitmapFactory.decodeFile(job.string("mask"))
        val mask = stored.copy(Bitmap.Config.ARGB_8888, true)
        stored.recycle()
        drawStrokes(mask, job.options["strokes"] as? List<*>)
        job.progress(0.45)

        photo.setHasAlpha(true)
        val canvas = Canvas(photo)
        val full = Rect(0, 0, w, h)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN)
        canvas.drawBitmap(mask, null, full, paint)
        mask.recycle()
        job.progress(0.6)

        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_OVER)
        when (background) {
            "color" -> canvas.drawColor(job.int("color", Color.WHITE), PorterDuff.Mode.DST_OVER)
            "gradient" -> {
                paint.shader = LinearGradient(
                    0f, 0f, 0f, h.toFloat(), job.int("color", Color.WHITE), job.int("color2", Color.WHITE), Shader.TileMode.CLAMP,
                )
                canvas.drawRect(full, paint)
            }
            "image" -> {
                val path = job.string("image")
                val image = ImageEngine.decode(InputFile(path, File(path).name), maxSide = max(w, h))
                ImageEngine.drawCover(canvas, image, w, h, paint)
            }
            "blur" -> canvas.drawBitmap(blur!!, null, full, paint)
        }
        job.progress(0.75)

        var format = job.string("format", "png")
        if (format == "jpg" && background == "transparent") format = "png"
        val out = job.output("${job.string("name")}.$format")
        CancellableOutputStream(out.outputStream().buffered(1 shl 16), job).use {
            @Suppress("DEPRECATION")
            when (format) {
                "jpg" -> photo.compress(Bitmap.CompressFormat.JPEG, 93, it)
                "webp" -> photo.compress(
                    if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY else Bitmap.CompressFormat.WEBP, 92, it,
                )
                else -> photo.compress(Bitmap.CompressFormat.PNG, 100, it)
            }
        }
        photo.recycle()
        return emptyMap()
    }

    /**
     * Half-transparent edge pixels still carry the old wall's colour, which shows as a halo on red or
     * blue. Their colour is replaced by that of the solid subject next to them.
     */
    fun cleanEdges(image: Bitmap) {
        val w = image.width
        val h = image.height
        val pixels = IntArray(w * h)
        image.getPixels(pixels, 0, w, 0, 0, w, h)
        val solid = FloatArray(w * h) { if (pixels[it] ushr 24 > 242) 1f else 0f }
        val r = max(3, max(w, h) / 110)
        val weight = box(solid, w, h, r)
        val near = (0..2).map { c -> box(FloatArray(w * h) { solid[it] * (pixels[it] shr (16 - 8 * c) and 255) }, w, h, r) }
        for (i in pixels.indices) {
            val a = pixels[i] ushr 24
            if (a == 0 || a > 242 || weight[i] < 0.004f) continue
            fun c(n: Int) = (near[n][i] / weight[i]).roundToInt().coerceIn(0, 255)
            pixels[i] = a shl 24 or (c(0) shl 16) or (c(1) shl 8) or c(2)
        }
        image.setPixels(pixels, 0, w, 0, 0, w, h)
    }

    /** Coordinates and widths are fractions of the picture width, so they fit any resolution. */
    private fun drawStrokes(mask: Bitmap, strokes: List<*>?) {
        val canvas = Canvas(mask)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        for (item in strokes.orEmpty()) {
            val s = item as Map<*, *>
            val p = (s["points"] as List<*>).map { ((it as Number).toDouble() * mask.width).toFloat() }
            if (p.size < 2) continue
            paint.strokeWidth = ((s["width"] as Number).toDouble() * mask.width).toFloat()
            paint.color = Color.BLACK
            paint.xfermode = if (s["erase"] == true) PorterDuffXfermode(PorterDuff.Mode.CLEAR) else null
            val path = Path().apply {
                moveTo(p[0], p[1])
                if (p.size == 2) lineTo(p[0] + 0.01f, p[1])
                for (i in 2 until p.size - 1 step 2) lineTo(p[i], p[i + 1])
            }
            canvas.drawPath(path, paint)
        }
    }

    /** Resumes a partial file and refuses anything whose checksum differs. */
    fun downloadModel(job: JobContext): Map<String, Any?> {
        val target = hdFile(job.context)
        if (target.exists()) return emptyMap()
        target.parentFile!!.mkdirs()
        val part = File(target.path + ".part")
        job.requireSpace(HD_SIZE)
        if (part.length() > HD_SIZE) part.delete()
        if (part.length() < HD_SIZE) {
            try {
                val link = URL(HD_URL).openConnection() as HttpURLConnection
                link.connectTimeout = 15_000
                link.readTimeout = 20_000
                if (part.length() > 0) link.setRequestProperty("Range", "bytes=${part.length()}-")
                val resumed = link.responseCode == 206
                if (!resumed && link.responseCode != 200) throw IOException("HTTP ${link.responseCode}")
                RandomAccessFile(part, "rw").use { file ->
                    if (resumed) file.seek(file.length()) else file.setLength(0)
                    link.inputStream.use { stream ->
                        val buffer = ByteArray(1 shl 16)
                        while (true) {
                            val n = stream.read(buffer)
                            if (n < 0) break
                            file.write(buffer, 0, n)
                            job.progress(file.filePointer.toDouble() / HD_SIZE)
                        }
                    }
                }
            } catch (e: IOException) {
                if ("ENOSPC" in e.message.orEmpty()) throw e
                throw ToolException(ErrorCode.NETWORK, null, e)
            }
        }
        val digest = MessageDigest.getInstance("SHA-256")
        part.inputStream().use { s ->
            val buffer = ByteArray(1 shl 16)
            while (true) { val n = s.read(buffer); if (n < 0) break; digest.update(buffer, 0, n) }
        }
        if (digest.digest().joinToString("") { "%02x".format(it) } != HD_SHA256) {
            // A short file just means the connection dropped, so keep it and resume next time.
            if (part.length() >= HD_SIZE) part.delete()
            throw ToolException(ErrorCode.NETWORK)
        }
        part.renameTo(target)
        return emptyMap()
    }
}
