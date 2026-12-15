package id.fkstudio.ctool

import android.app.ActivityManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import android.os.Build
import android.util.Size
import androidx.exifinterface.media.ExifInterface
import androidx.heifwriter.HeifWriter
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

fun Bitmap.rotated(degrees: Int): Bitmap {
    if (degrees % 360 == 0) return this
    val turned = Bitmap.createBitmap(this, 0, 0, width, height, Matrix().apply { postRotate(degrees.toFloat()) }, true)
    if (turned !== this) recycle()
    return turned
}

/** IMG-02, IMG-03, IMG-04 and the decoder every other tool shares. EXIF rotation is always applied. */
object ImageEngine {
    /** Full-size working limit: 16 MP on phones under about 4 GB of RAM, 50 MP above that. */
    private fun pixelLimit(context: Context): Long {
        val info = ActivityManager.MemoryInfo()
        (context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(info)
        return if (info.totalMem < 3_600_000_000L) 16_800_000L else 50_500_000L
    }

    fun size(input: InputFile): Size {
        val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(input.path, o)
        if (o.outWidth <= 0 || o.outHeight <= 0) {
            throw ToolException(if (input.file.length() == 0L) ErrorCode.CORRUPT else ErrorCode.UNSUPPORTED, input.name)
        }
        val swap = orientation(input) in 5..8
        return if (swap) Size(o.outHeight, o.outWidth) else Size(o.outWidth, o.outHeight)
    }

    private fun orientation(input: InputFile) = try {
        ExifInterface(input.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)
    } catch (_: IOException) {
        1
    }

    /** Upright, mutable, sRGB. Fits inside [maxSide] and [maxPixels] when given; never enlarges. */
    fun decode(input: InputFile, maxSide: Int = Int.MAX_VALUE, maxPixels: Long = Long.MAX_VALUE): Bitmap {
        fun scaleFor(w: Int, h: Int) =
            min(1.0, min(maxSide.toDouble() / max(w, h), sqrt(maxPixels.toDouble() / (w.toLong() * h))))
        try {
            if (Build.VERSION.SDK_INT >= 28) {
                return ImageDecoder.decodeBitmap(ImageDecoder.createSource(input.file)) { decoder, info, _ ->
                    decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                    decoder.isMutableRequired = true
                    decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
                    val s = scaleFor(info.size.width, info.size.height)
                    if (s < 1) {
                        decoder.setTargetSize(
                            max(1, (info.size.width * s).roundToInt()), max(1, (info.size.height * s).roundToInt()),
                        )
                    }
                }
            }
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(input.path, bounds)
            val s = scaleFor(max(1, bounds.outWidth), max(1, bounds.outHeight))
            val options = BitmapFactory.Options().apply {
                inMutable = true
                inPreferredColorSpace = ColorSpace.get(ColorSpace.Named.SRGB)
                inSampleSize = 1
                while (1.0 / (inSampleSize * 2) >= s) inSampleSize *= 2
            }
            val raw = BitmapFactory.decodeFile(input.path, options) ?: throw ToolException(ErrorCode.CORRUPT, input.name)
            val m = Matrix()
            when (orientation(input)) {
                2 -> m.postScale(-1f, 1f)
                3 -> m.postRotate(180f)
                4 -> m.postScale(1f, -1f)
                5 -> { m.postRotate(90f); m.postScale(-1f, 1f) }
                6 -> m.postRotate(90f)
                7 -> { m.postRotate(270f); m.postScale(-1f, 1f) }
                8 -> m.postRotate(270f)
            }
            val rest = (s * options.inSampleSize).toFloat()
            if (rest < 1f) m.postScale(rest, rest)
            if (m.isIdentity) return raw
            val fixed = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, m, true)
            if (fixed !== raw) raw.recycle()
            return if (fixed.isMutable) fixed else fixed.copy(Bitmap.Config.ARGB_8888, true).also { fixed.recycle() }
        } catch (e: IOException) {
            throw ToolException(ErrorCode.CORRUPT, input.name, e)
        }
    }

    fun isTransparent(bitmap: Bitmap): Boolean {
        if (!bitmap.hasAlpha()) return false
        val row = IntArray(bitmap.width)
        for (y in 0 until bitmap.height) {
            bitmap.getPixels(row, 0, bitmap.width, 0, y, bitmap.width, 1)
            if (row.any { it ushr 24 < 250 }) return true
        }
        return false
    }

    /** Paints [color] behind the picture in place. JPEG has no alpha and would turn black otherwise. */
    private fun flatten(bitmap: Bitmap, color: Int) {
        if (bitmap.hasAlpha()) Canvas(bitmap).drawColor(color, android.graphics.PorterDuff.Mode.DST_OVER)
    }

    fun jpeg(bitmap: Bitmap, quality: Int, background: Int): ByteArray {
        flatten(bitmap, background)
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.JPEG, quality, it) }.toByteArray()
    }

    @Suppress("DEPRECATION")
    private val webp get() =
        if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY else Bitmap.CompressFormat.WEBP

    private fun resized(source: Bitmap, w: Int, h: Int): Bitmap {
        var current = source
        // Halving first avoids the shimmer a single large bilinear step leaves behind.
        while (current.width / 2 >= w && current.height / 2 >= h && current.width > 1 && current.height > 1) {
            val half = Bitmap.createScaledBitmap(current, current.width / 2, current.height / 2, true)
            if (current !== source) current.recycle()
            current = half
        }
        if (current.width == w && current.height == h) return current
        val out = Bitmap.createScaledBitmap(current, w, h, true)
        if (current !== source && current !== out) current.recycle()
        return out
    }

    // IMG-02

    fun compress(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val full = size(input)
        job.progress(0.1)
        val bitmap = decode(input, maxPixels = pixelLimit(job.context))
        val useWebp = when (job.string("format", "auto")) {
            "jpg" -> false
            "webp" -> true
            else -> isTransparent(bitmap)
        }
        if (!useWebp) flatten(bitmap, Color.WHITE)
        val format = if (useWebp) webp else Bitmap.CompressFormat.JPEG
        val buffer = ByteArrayOutputStream()
        fun encode(b: Bitmap, q: Int): ByteArray {
            job.check()
            buffer.reset()
            b.compress(format, q, buffer)
            return buffer.toByteArray()
        }

        var missed = false
        var scale = 1.0
        val result: ByteArray
        val target = (job.double("target_kb", 0.0) * 1024).toInt()
        if (job.string("mode", "quality") == "target") {
            var best: ByteArray? = null
            var smallest: ByteArray? = null
            var tries = 0
            while (best == null && tries < 14) {
                job.progress(0.15 + 0.05 * tries)
                val w = max(1, (bitmap.width * scale).roundToInt())
                val h = max(1, (bitmap.height * scale).roundToInt())
                val candidate = if (scale == 1.0) bitmap else resized(bitmap, w, h)
                // Fewer pixels look better than blocky ones, so quality stops falling at 45.
                val floor = encode(candidate, 45)
                if (smallest == null || floor.size < smallest.size) smallest = floor
                if (floor.size <= target) {
                    best = floor
                    var lo = 46
                    var hi = 95
                    while (lo <= hi) {
                        val mid = (lo + hi) / 2
                        val data = encode(candidate, mid)
                        if (data.size <= target) { best = data; lo = mid + 1 } else hi = mid - 1
                    }
                } else {
                    scale *= sqrt(target.toDouble() / floor.size).coerceIn(0.3, 0.92)
                    if (min(bitmap.width, bitmap.height) * scale < 16) tries = 99
                }
                if (candidate !== bitmap) candidate.recycle()
                tries++
            }
            missed = best == null
            result = best ?: smallest!!
        } else {
            job.progress(0.4)
            result = encode(bitmap, job.int("quality", 75))
        }
        bitmap.recycle()

        val keep = result.size >= input.file.length() && full.width.toLong() * full.height <= pixelLimit(job.context)
        val ext = if (keep) input.name.substringAfterLast('.', "jpg") else if (useWebp) "webp" else "jpg"
        val out = job.output("${job.string("name")}.$ext")
        if (keep) input.file.copyTo(out, overwrite = true) else out.writeBytes(result)
        return mapOf(
            "kept_original" to keep,
            "target_missed" to (missed && out.length() > target),
            "target" to target,
        )
    }

    // IMG-03

    fun resize(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val source = decode(input, maxPixels = pixelLimit(job.context)).rotated(job.int("rotate", 0))
        job.progress(0.35)
        val crop = (job.options["crop"] as? List<*>)?.map { (it as Number).toDouble() } ?: listOf(0.0, 0.0, 1.0, 1.0)
        val left = (crop[0] * source.width).roundToInt().coerceIn(0, source.width - 1)
        val top = (crop[1] * source.height).roundToInt().coerceIn(0, source.height - 1)
        val cw = ((crop[2] - crop[0]) * source.width).roundToInt().coerceIn(1, source.width - left)
        val ch = ((crop[3] - crop[1]) * source.height).roundToInt().coerceIn(1, source.height - top)
        val cut = if (cw == source.width && ch == source.height) source
        else Bitmap.createBitmap(source, left, top, cw, ch).also { source.recycle() }
        job.progress(0.5)
        val out = resized(cut, job.int("width", cw).coerceIn(1, 12000), job.int("height", ch).coerceIn(1, 12000))
        job.progress(0.75)
        val alpha = isTransparent(out)
        val file = job.output("${job.string("name")}.${if (alpha) "png" else "jpg"}")
        file.outputStream().buffered().use {
            out.compress(if (alpha) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, 92, it)
        }
        return emptyMap()
    }

    // IMG-04

    fun convert(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val format = job.string("format", "jpg")
        val background = job.int("background", Color.WHITE)
        // A GIF holds 256 colours; beyond this size it only grows, it does not look better.
        val side = if (format == "gif") 2048 else Int.MAX_VALUE
        val full = size(input)
        val bitmap = decode(input, side, pixelLimit(job.context))
        job.progress(0.4)
        val file = job.output("${job.string("name")}.$format")
        if (format in setOf("jpg", "bmp", "heic")) flatten(bitmap, background)
        when (format) {
            "heic" -> heic(bitmap, file)
            else -> CancellableOutputStream(file.outputStream().buffered(1 shl 16), job).use { out ->
                when (format) {
                    "png" -> bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                    "webp" -> bitmap.compress(webp, 90, out)
                    "bmp" -> BmpEncoder.write(bitmap, out)
                    "gif" -> GifEncoder.write(bitmap, out)
                    else -> bitmap.compress(Bitmap.CompressFormat.JPEG, 92, out)
                }
            }
        }
        val reduced = bitmap.width.toLong() * bitmap.height < full.width.toLong() * full.height
        bitmap.recycle()
        return mapOf("reduced" to reduced)
    }

    private fun heic(bitmap: Bitmap, file: File) {
        if (Build.VERSION.SDK_INT < 28) throw ToolException(ErrorCode.OUTPUT_UNSUPPORTED)
        try {
            HeifWriter.Builder(file.path, bitmap.width, bitmap.height, HeifWriter.INPUT_MODE_BITMAP)
                .setQuality(90).setMaxImages(1).build().use { writer ->
                    writer.start()
                    writer.addBitmap(bitmap)
                    writer.stop(30_000)
                }
        } catch (e: Exception) {
            // Phones without an HEVC encoder end up here.
            throw ToolException(ErrorCode.OUTPUT_UNSUPPORTED, null, e)
        }
    }

    /** Square-fit centre crop, used for replacement backgrounds. */
    fun drawCover(canvas: Canvas, image: Bitmap, w: Int, h: Int, paint: Paint) {
        val s = max(w.toDouble() / image.width, h.toDouble() / image.height)
        val cw = (w / s).roundToInt().coerceIn(1, image.width)
        val ch = (h / s).roundToInt().coerceIn(1, image.height)
        val x = (image.width - cw) / 2
        val y = (image.height - ch) / 2
        canvas.drawBitmap(image, Rect(x, y, x + cw, y + ch), Rect(0, 0, w, h), paint)
    }
}
