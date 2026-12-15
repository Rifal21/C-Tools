package id.fkstudio.ctool

import android.graphics.Bitmap
import android.graphics.Color
import android.view.Surface
import androidx.activity.ComponentActivity
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.EncodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.MultiFormatReader
import com.google.zxing.NotFoundException
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.Result
import com.google.zxing.WriterException
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.decoder.ErrorCorrectionLevel
import com.google.zxing.qrcode.encoder.Encoder
import io.flutter.view.TextureRegistry
import java.util.concurrent.Executors

/** UTL-01: making codes and reading them from pictures. */
object QrEngine {
    private val formats = listOf(
        BarcodeFormat.QR_CODE, BarcodeFormat.EAN_13, BarcodeFormat.EAN_8, BarcodeFormat.UPC_A, BarcodeFormat.UPC_E,
        BarcodeFormat.CODE_128, BarcodeFormat.CODE_39, BarcodeFormat.ITF, BarcodeFormat.DATA_MATRIX,
        BarcodeFormat.PDF_417, BarcodeFormat.AZTEC,
    )

    fun reader(hard: Boolean) = MultiFormatReader().apply {
        val hints = mutableMapOf<DecodeHintType, Any>(DecodeHintType.POSSIBLE_FORMATS to formats)
        if (hard) hints[DecodeHintType.TRY_HARDER] = true
        setHints(hints)
    }

    fun read(reader: MultiFormatReader, source: LuminanceSource): Result? = try {
        reader.decodeWithState(BinaryBitmap(HybridBinarizer(source)))
    } catch (_: ReaderException) {
        null
    } finally {
        reader.reset()
    }

    private fun modules(text: String) = try {
        Encoder.encode(text, ErrorCorrectionLevel.M, mapOf(EncodeHintType.CHARACTER_SET to "UTF-8")).matrix
    } catch (e: WriterException) {
        throw ToolException("E_QR_TOO_LONG", null, e)
    }

    /** Dark modules as a flat byte array, so the app can draw the preview itself. */
    fun matrix(text: String): Map<String, Any> {
        val m = modules(text)
        return mapOf("size" to m.width, "data" to ByteArray(m.width * m.height) { m.get(it % m.width, it / m.width) })
    }

    fun make(job: JobContext): Map<String, Any?> {
        val m = modules(job.string("text"))
        val quiet = 4
        val scale = 1200 / (m.width + quiet * 2)
        val side = (m.width + quiet * 2) * scale
        val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(Color.WHITE)
        val cell = IntArray(scale * scale) { job.int("color", Color.BLACK) }
        for (y in 0 until m.height) for (x in 0 until m.width) {
            if (m.get(x, y).toInt() == 1) bitmap.setPixels(cell, 0, scale, (x + quiet) * scale, (y + quiet) * scale, scale, scale)
        }
        job.output(job.string("name") + ".png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        return emptyMap()
    }

    /** Small codes in large photos need the full size, blurry ones a smaller size, so a few are tried. */
    fun readImage(input: InputFile): Map<String, Any?>? {
        val reader = reader(hard = true)
        for (side in listOf(1200, 2400, 600)) {
            val b = ImageEngine.decode(input, maxSide = side)
            android.graphics.Canvas(b).drawColor(Color.WHITE, android.graphics.PorterDuff.Mode.DST_OVER)
            val pixels = IntArray(b.width * b.height)
            b.getPixels(pixels, 0, b.width, 0, 0, b.width, b.height)
            val source = RGBLuminanceSource(b.width, b.height, pixels)
            b.recycle()
            (read(reader, source) ?: read(reader, source.invert()))?.let { return describe(it) }
        }
        return null
    }

    fun describe(r: Result): Map<String, Any?> = mapOf("text" to r.text, "format" to r.barcodeFormat.name)
}

/** Live scanning: the camera draws into a Flutter texture while frames go to the reader. */
class QrCamera(
    private val activity: ComponentActivity,
    private val textures: TextureRegistry,
    private val onCode: (Map<String, Any?>) -> Unit,
) {
    private var provider: ProcessCameraProvider? = null
    private var camera: Camera? = null
    private var texture: TextureRegistry.SurfaceProducer? = null
    private var wanted = false
    private val worker = Executors.newSingleThreadExecutor()
    private val fast = QrEngine.reader(hard = false)
    private val hard = QrEngine.reader(hard = true)
    private var frames = 0

    fun start(onReady: (Map<String, Any?>) -> Unit, onError: (Exception) -> Unit) {
        stop()
        wanted = true
        val main = ContextCompat.getMainExecutor(activity)
        val future = ProcessCameraProvider.getInstance(activity)
        future.addListener({
            if (!wanted) return@addListener
            try {
                val p = future.get()
                provider = p
                val output = textures.createSurfaceProducer()
                texture = output
                var told = false
                val preview = Preview.Builder().build()
                preview.setSurfaceProvider(main) { request ->
                    val size = request.resolution
                    output.setSize(size.width, size.height)
                    val surface: Surface = output.surface
                    request.setTransformationInfoListener(main) { info ->
                        if (told) return@setTransformationInfoListener
                        told = true
                        onReady(
                            mapOf(
                                "texture" to output.id(), "width" to size.width, "height" to size.height,
                                "rotation" to if (output.handlesCropAndRotation()) 0 else info.rotationDegrees,
                                "turned" to (output.handlesCropAndRotation() && info.rotationDegrees % 180 != 0),
                                "torch" to (camera?.cameraInfo?.hasFlashUnit() ?: false),
                            ),
                        )
                    }
                    request.provideSurface(surface, main) { }
                }
                val analysis = ImageAnalysis.Builder().setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                analysis.setAnalyzer(worker) { it.use(::analyze) }
                p.unbindAll()
                camera = p.bindToLifecycle(activity, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
            } catch (e: Exception) {
                stop()
                onError(e)
            }
        }, main)
    }

    private fun analyze(image: ImageProxy) {
        val plane = image.planes[0]
        val stride = plane.rowStride
        val data = ByteArray(plane.buffer.remaining()).also { plane.buffer.get(it) }
        val w = image.width
        val h = image.height
        if (data.size < stride * (h - 1) + w) return
        frames++
        // Alternate: upright, then turned a quarter for bars lying the other way, then the slow reader.
        val source = if (frames % 3 == 1) {
            val turned = ByteArray(w * h)
            for (y in 0 until h) for (x in 0 until w) turned[x * h + (h - 1 - y)] = data[y * stride + x]
            PlanarYUVLuminanceSource(turned, h, w, 0, 0, h, w, false)
        } else {
            PlanarYUVLuminanceSource(data, stride, h, 0, 0, w, h, false)
        }
        val result = QrEngine.read(if (frames % 3 == 2) hard else fast, source) ?: return
        activity.runOnUiThread { if (wanted) onCode(QrEngine.describe(result)) }
    }

    fun torch(on: Boolean) {
        camera?.cameraControl?.enableTorch(on)
    }

    fun stop() {
        wanted = false
        provider?.unbindAll()
        camera = null
        texture?.release()
        texture = null
    }
}
