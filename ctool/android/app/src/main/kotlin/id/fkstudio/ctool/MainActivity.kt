package id.fkstudio.ctool

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val main = Handler(Looper.getMainLooper())
    private val files = Executors.newSingleThreadExecutor()
    private val thumbs = Executors.newFixedThreadPool(2)

    private var events: EventChannel.EventSink? = null
    private var pending: MethodChannel.Result? = null
    private var shared: List<Map<String, Any?>>? = null
    private var camera: Pair<File, Uri>? = null

    private val pickImages = registerForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(50)) { deliver(it) }
    private val pickImage = registerForActivityResult(ActivityResultContracts.PickVisualMedia()) { deliver(listOfNotNull(it)) }
    private val pickVideo = registerForActivityResult(ActivityResultContracts.PickVisualMedia()) { deliver(listOfNotNull(it)) }
    private val askCamera = registerForActivityResult(ActivityResultContracts.RequestPermission()) { afterCamera?.invoke(it) }
    private var afterCamera: ((Boolean) -> Unit)? = null
    private var qr: QrCamera? = null
    private var textures: io.flutter.view.TextureRegistry? = null
    private val pickDocuments = registerForActivityResult(ActivityResultContracts.OpenMultipleDocuments()) { deliver(it) }
    private val pickDocument = registerForActivityResult(ActivityResultContracts.OpenDocument()) { deliver(listOfNotNull(it)) }

    private val takePhoto = registerForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val file = camera?.first
        if (ok && file != null && file.length() > 0) background { listOf(Files.probe(applicationContext, file, file.name)) } else finish(emptyList<Any>())
    }

    private val pickFolder = registerForActivityResult(ActivityResultContracts.OpenDocumentTree()) { uri ->
        if (uri == null) return@registerForActivityResult finish(null)
        contentResolver.takePersistableUriPermission(
            uri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        finish(mapOf("uri" to uri.toString(), "name" to Files.folderName(uri.toString())))
    }

    private val askNotifications = registerForActivityResult(ActivityResultContracts.RequestPermission()) { finish(it) }

    private val scan = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
        val pages = if (result.resultCode == Activity.RESULT_OK) {
            GmsDocumentScanningResult.fromActivityResultIntent(result.data)?.pages.orEmpty()
        } else emptyList()
        deliver(pages.map { it.imageUri })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receive(intent)
    }

    override fun onPause() {
        // Last moment Android still allows a foreground service to start.
        JobRunner.goForeground()
        super.onPause()
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= TRIM_MEMORY_BACKGROUND && !JobRunner.running) BgEngine.release()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        textures = flutterEngine.renderer
        MethodChannel(messenger, "ctool/engine").setMethodCallHandler { call, result -> handle(call, result) }
        EventChannel(messenger, "ctool/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                events = sink
                JobRunner.listener = { events?.success(it) }
            }

            override fun onCancel(arguments: Any?) {
                events = null
                JobRunner.listener = null
            }
        })
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startup" -> async(files, result) {
                PDFBoxResourceLoader.init(applicationContext)
                val interrupted = JobRunner.recover(applicationContext)
                Files.sweep(applicationContext)
                mapOf(
                    "interrupted" to interrupted, "needsFolder" to Files.needsFolder,
                    "abi" to Build.SUPPORTED_ABIS.firstOrNull(), "installer" to installer(),
                )
            }
            "takeShared" -> result.success(shared).also { shared = null }
            "start" -> {
                val inputs = call.argument<List<Map<String, String>>>("inputs")!!
                    .map { InputFile(it["path"]!!, it["name"]!!) }
                JobRunner.start(
                    this, call.argument("id")!!, call.argument("tool")!!, inputs, call.argument("options")!!,
                    JobRunner.Notice(call.argument("title")!!, call.argument("cancel")!!, call.argument("channel")!!),
                )
                result.success(null)
            }
            "cancel" -> result.success(JobRunner.cancel(call.argument("id")))
            "pickImages" -> launch(result) {
                val request = PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                if (call.argument<Boolean>("multiple") == true) pickImages.launch(request) else pickImage.launch(request)
            }
            "pickDocuments" -> launch(result) {
                val types = call.argument<List<String>>("types")!!.toTypedArray()
                if (call.argument<Boolean>("multiple") == true) pickDocuments.launch(types) else pickDocument.launch(types)
            }
            "pickVideo" -> launch(result) {
                pickVideo.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.VideoOnly))
            }
            // Declaring the camera for QR means the system camera app may only be opened with it granted.
            "takePhoto" -> withCamera(result) {
                launch(result) { camera = Files.cameraTarget(this).also { takePhoto.launch(it.second) } }
            }
            "qrStart" -> withCamera(result) {
                var answered = false
                val scanner = qr ?: QrCamera(this, textures!!) { events?.success(it + ("type" to "qr")) }.also { qr = it }
                scanner.start(
                    onReady = { if (!answered) { answered = true; result.success(it) } },
                    onError = { if (!answered) { answered = true; result.error("E_CAMERA", null, null) } },
                )
            }
            "qrStop" -> result.success(qr?.stop())
            "qrTorch" -> result.success(qr?.torch(call.argument("on")!!))
            "qrMatrix" -> async(files, result) { QrEngine.matrix(call.argument("text")!!) }
            "qrImage" -> async(files, result) {
                val path = call.argument<String>("path")!!
                QrEngine.readImage(InputFile(path, File(path).name))
            }
            "openLink" -> open(result) { Intent(Intent.ACTION_VIEW, Uri.parse(call.argument("url")!!)) }
            "keepAwake" -> {
                val flag = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.argument<Boolean>("on") == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            }
            "device" -> result.success(mapOf("id" to License.device(applicationContext), "name" to License.deviceName(), "android" to Build.VERSION.RELEASE))
            "verifyLicense" -> result.success(License.valid(call.argument("license")!!, License.device(applicationContext)))
            "shareText" -> open(result) {
                Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, call.argument<String>("text")), null)
            }
            "signatures" -> async(files, result) {
                File(filesDir, "signatures").apply { mkdirs() }.let { dir ->
                    mapOf("dir" to dir.path, "files" to dir.listFiles().orEmpty().sortedByDescending { it.lastModified() }.map { it.path })
                }
            }
            "signaturePhoto" -> async(files, result) {
                val path = call.argument<String>("path")!!
                SignEngine.fromPhoto(InputFile(path, File(path).name), File(filesDir, "signatures/${System.currentTimeMillis()}.png"))
            }
            "scan" -> startScan(result)
            "pickFolder" -> launch(result) { pickFolder.launch(null) }
            "askNotifications" -> if (Build.VERSION.SDK_INT >= 33) {
                launch(result) { askNotifications.launch(Manifest.permission.POST_NOTIFICATIONS) }
            } else result.success(true)
            "thumbnail" -> async(thumbs, result) {
                Files.thumbnail(applicationContext, call.argument("path")!!, call.argument("page")!!, call.argument("width")!!)
            }
            "pdfFields" -> async(files, result) {
                val path = call.argument<String>("path")!!
                EditEngine.fields(InputFile(path, File(path).name), File(cacheDir, "fields").apply { mkdirs() })
            }
            "probe" -> async(files, result) {
                val file = File(call.argument<String>("path")!!)
                Files.probe(applicationContext, file, file.name)
            }
            "unlock" -> async(files, result) {
                val path = call.argument<String>("path")!!
                val name = call.argument<String>("name")!!
                val open = PdfEngine.unlock(InputFile(path, name), call.argument("password")!!, File(path).parentFile!!)
                Files.probe(applicationContext, open, name)
            }
            "refineMask" -> async(files, result) { BgEngine.refine(call.argument("raw")!!, call.argument("softness")!!) }
            "modelInfo" -> result.success(BgEngine.modelInfo(applicationContext))
            "save" -> async(files, result) {
                Files.save(applicationContext, call.argument("paths")!!, call.argument("tree"))
            }
            "share" -> open(result) { Files.shareIntent(this, call.argument("paths")!!) }
            "openWith" -> open(result) { Files.openIntent(this, call.argument("path")!!) }
            "cacheSize" -> async(files, result) { Files.cacheSize(applicationContext) }
            "clearCache" -> async(files, result) { Files.clearCache(applicationContext); null }
            else -> result.notImplemented()
        }
    }

    private fun async(pool: java.util.concurrent.Executor, result: MethodChannel.Result, work: () -> Any?) {
        pool.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: ToolException) {
                main.post { result.error(e.code, e.fileName, null) }
            } catch (e: Throwable) {
                val code = when {
                    e is OutOfMemoryError -> ErrorCode.OOM
                    "ENOSPC" in e.message.orEmpty() -> ErrorCode.STORAGE_FULL
                    else -> ErrorCode.UNKNOWN
                }
                android.util.Log.w("CTool", "call failed", e)
                main.post { result.error(code, null, null) }
            }
        }
    }

    private fun open(result: MethodChannel.Result, intent: () -> Intent) = try {
        startActivity(intent())
        result.success(true)
    } catch (_: Exception) {
        result.success(false)
    }

    /** "com.android.vending" when the app came from Google Play, which then handles updates itself. */
    @Suppress("DEPRECATION")
    private fun installer(): String? = runCatching {
        if (Build.VERSION.SDK_INT >= 30) packageManager.getInstallSourceInfo(packageName).installingPackageName
        else packageManager.getInstallerPackageName(packageName)
    }.getOrNull()

    private fun withCamera(result: MethodChannel.Result, action: () -> Unit) {
        val permission = Manifest.permission.CAMERA
        if (checkSelfPermission(permission) == android.content.pm.PackageManager.PERMISSION_GRANTED) return action()
        if (afterCamera != null) return result.success(null)
        afterCamera = { granted ->
            afterCamera = null
            if (granted) action() else result.error("E_CAMERA_DENIED", null, null)
        }
        askCamera.launch(permission)
    }

    override fun onDestroy() {
        qr?.stop()
        super.onDestroy()
    }

    /** One system screen at a time; a second request while one is open is answered with nothing. */
    private fun launch(result: MethodChannel.Result, action: () -> Unit) {
        if (pending != null) return result.success(null)
        pending = result
        try {
            action()
        } catch (e: Exception) {
            pending = null
            result.error(ErrorCode.UNKNOWN, e.message, null)
        }
    }

    private fun finish(value: Any?) {
        pending?.success(value)
        pending = null
    }

    private fun background(work: () -> Any?) = files.execute {
        val value = work()
        main.post { finish(value) }
    }

    private fun deliver(uris: List<Uri>) {
        if (uris.isEmpty()) return finish(emptyList<Any>())
        background { uris.map { Files.import(applicationContext, it) } }
    }

    private fun startScan(result: MethodChannel.Result) {
        if (pending != null) return result.success(null)
        pending = result
        // Phones without Google Play services, or with too little RAM, have no scanner.
        fun unavailable(e: Exception) {
            android.util.Log.w("CTool", "scanner unavailable", e)
            pending?.error("E_SCANNER_UNAVAILABLE", null, null)
            pending = null
        }
        try {
            val options = GmsDocumentScannerOptions.Builder()
                .setGalleryImportAllowed(true)
                .setPageLimit(50)
                .setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_JPEG)
                .setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
                .build()
            GmsDocumentScanning.getClient(options).getStartScanIntent(this)
                .addOnSuccessListener {
                    try {
                        scan.launch(IntentSenderRequest.Builder(it).build())
                    } catch (e: Exception) {
                        unavailable(e)
                    }
                }
                .addOnFailureListener { unavailable(it) }
        } catch (e: Exception) {
            unavailable(e)
        }
    }

    @Suppress("DEPRECATION")
    private fun receive(intent: Intent?) {
        val uris: List<Uri> = when (intent?.action) {
            Intent.ACTION_VIEW -> listOfNotNull(intent.data)
            Intent.ACTION_SEND -> listOfNotNull(intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri)
            Intent.ACTION_SEND_MULTIPLE -> intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty()
            else -> return
        }
        // ctool://pro only brings the app to the front; the Pro screen checks the payment by itself.
        if (uris.isEmpty() || uris.first().scheme == "ctool") return
        val source = if (intent?.action == Intent.ACTION_VIEW) "open_with" else "share"
        // A rotated or restored activity must not import the same files twice.
        intent?.action = Intent.ACTION_MAIN
        files.execute {
            val items = uris.take(50).map { Files.import(applicationContext, it) + ("source" to source) }
            main.post {
                shared = items
                events?.success(mapOf("type" to "shared"))
            }
        }
    }
}
