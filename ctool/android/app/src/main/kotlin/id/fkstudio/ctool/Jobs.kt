package id.fkstudio.ctool

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import java.io.File
import java.io.FilterOutputStream
import java.io.IOException
import java.io.OutputStream
import java.util.concurrent.Executors
import java.util.concurrent.Future

/** Codes from the PRD error taxonomy (6.3). The Dart side turns them into localized text. */
object ErrorCode {
    const val UNSUPPORTED = "E_INPUT_UNSUPPORTED"
    const val CORRUPT = "E_INPUT_CORRUPT"
    const val PASSWORD = "E_PASSWORD_REQUIRED"
    const val STORAGE_FULL = "E_STORAGE_FULL"
    const val OOM = "E_OOM"
    const val NETWORK = "E_NETWORK"
    const val CANCELLED = "E_CANCELLED"
    const val OUTPUT_UNSUPPORTED = "E_OUTPUT_UNSUPPORTED"
    const val UNKNOWN = "E_UNKNOWN"
}

class ToolException(val code: String, val fileName: String? = null, cause: Throwable? = null) :
    Exception(code, cause)

/** A picked file: [path] is our sandbox copy, [name] is what the user knows it as. */
data class InputFile(val path: String, val name: String) {
    val file get() = File(path)

    /** Videos stay where they are and are read through their content address. */
    val remote get() = path.startsWith("content:")
    val uri: Uri get() = if (remote) Uri.parse(path) else Uri.fromFile(file)
    val baseName get() = name.substringBeforeLast('.', name)
    val isPdf get() = name.endsWith(".pdf", true) || path.endsWith(".pdf", true)
}

class JobContext(
    val context: Context,
    val id: String,
    val inputs: List<InputFile>,
    val options: Map<String, Any?>,
    private val parent: JobContext? = null,
    private val onProgress: (Double) -> Unit,
) {
    @Volatile
    private var stopped = false

    /** Stopping a batch stops whichever file it is working on. */
    var cancelled: Boolean
        get() = stopped || parent?.cancelled == true
        set(value) { stopped = value }

    /** One file of a batch. Shares this job's folders, so its results land with the others. */
    fun child(input: InputFile, options: Map<String, Any?>, onProgress: (Double) -> Unit) =
        JobContext(context, id, listOf(input), options, this, onProgress)

    /** Scratch space, removed when the job ends however it ends. */
    val workDir: File = File(context.cacheDir, "jobs/$id").apply { mkdirs() }

    /** Results. Removed when the job fails or is cancelled, so no partial file survives. */
    val outDir: File = File(context.filesDir, "results/$id").apply { mkdirs() }

    fun check() {
        if (cancelled) throw ToolException(ErrorCode.CANCELLED)
    }

    fun progress(value: Double) {
        check()
        onProgress(value.coerceIn(0.0, 1.0))
    }

    /** Maps a sub-task onto part of the overall bar. */
    fun step(from: Double, to: Double): (Double) -> Unit = { progress(from + (to - from) * it) }

    fun string(key: String, default: String = "") = options[key] as? String ?: default
    fun int(key: String, default: Int) = (options[key] as? Number)?.toInt() ?: default
    fun double(key: String, default: Double) = (options[key] as? Number)?.toDouble() ?: default
    fun bool(key: String) = options[key] as? Boolean ?: false

    /** Output file with a free name; appends (1), (2)... on collision. */
    fun output(name: String): File = uniqueFile(outDir, name)

    fun requireSpace(bytes: Long) {
        if (outDir.usableSpace < bytes + 20L * 1024 * 1024) throw ToolException(ErrorCode.STORAGE_FULL)
    }
}

fun uniqueFile(dir: File, name: String): File {
    val clean = name.replace(Regex("[\\\\/:*?\"<>|\\x00-\\x1f]"), "_").trim().ifEmpty { "file" }
    val dot = clean.lastIndexOf('.')
    // Filesystems cap names at 255 bytes; emoji and CJK take up to four bytes per character.
    var base = if (dot > 0) clean.substring(0, dot) else clean
    val ext = if (dot > 0) clean.substring(dot) else ""
    while (base.toByteArray().size > 180) base = base.dropLast(1)
    var file = File(dir, base + ext)
    var n = 1
    while (file.exists()) file = File(dir, "$base (${n++})$ext")
    return file
}

/** Lets a long single write, such as saving a PDF, stop as soon as the user cancels. */
class CancellableOutputStream(out: OutputStream, private val job: JobContext) : FilterOutputStream(out) {
    override fun write(b: ByteArray, off: Int, len: Int) {
        job.check()
        out.write(b, off, len)
    }

    override fun write(b: Int) = out.write(b)
}

object JobRunner {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    var listener: ((Map<String, Any?>) -> Unit)? = null

    @Volatile
    private var current: JobContext? = null
    private var future: Future<*>? = null

    @Volatile
    private var appContext: Context? = null

    private var notice: Notice? = null
    private val showService = Runnable { goForeground() }

    class Notice(val title: String, val cancelLabel: String, val channel: String)

    val running get() = current != null

    fun start(
        context: Context,
        id: String,
        tool: String,
        inputs: List<InputFile>,
        options: Map<String, Any?>,
        notice: Notice,
    ) {
        val app = context.applicationContext
        appContext = app
        this.notice = notice
        var lastSent = 0L
        var lastValue = -1.0
        val job = JobContext(app, id, inputs, options) { value ->
            val now = System.currentTimeMillis()
            if (value - lastValue >= 0.01 && now - lastSent >= 40) {
                lastSent = now
                lastValue = value
                emit(mapOf("id" to id, "type" to "progress", "value" to value))
                JobService.update(app, value)
            }
        }
        current = job
        marker(app).apply { parentFile?.mkdirs() }.writeText(tool)
        main.postDelayed(showService, 2500)
        future = worker.submit { run(app, job, tool) }
    }

    /** Long work gets a notification; also called when the user leaves the app mid-job. */
    fun goForeground() {
        val app = appContext ?: return
        val info = notice ?: return
        if (running) JobService.start(app, info)
    }

    fun cancel(id: String? = null) {
        current?.let { if (id == null || it.id == id) it.cancelled = true }
    }

    private fun run(app: Context, job: JobContext, tool: String) {
        val started = System.currentTimeMillis()
        val event: Map<String, Any?> = try {
            val extra = Tools.execute(tool, job)
            job.check()
            val files = job.outDir.listFiles().orEmpty().sortedWith(compareBy(naturalOrder) { it.name })
            mapOf(
                "id" to job.id,
                "type" to "success",
                "ms" to System.currentTimeMillis() - started,
                "dir" to job.outDir.path,
                "outputs" to files.map { Files.describe(it) },
                "extra" to extra,
            )
        } catch (t: Throwable) {
            val e = classify(t, job)
            job.outDir.deleteRecursively()
            if (e.code == ErrorCode.CANCELLED) {
                mapOf("id" to job.id, "type" to "cancelled")
            } else {
                android.util.Log.w("CTool", "job failed: ${e.code}", t)
                mapOf("id" to job.id, "type" to "error", "code" to e.code, "file" to e.fileName)
            }
        }
        job.workDir.deleteRecursively()
        if (job.outDir.list()?.isEmpty() == true) job.outDir.delete()
        current = null
        marker(app).delete()
        main.removeCallbacks(showService)
        JobService.stop(app)
        emit(event)
    }

    private fun classify(t: Throwable, job: JobContext): ToolException {
        if (job.cancelled) return ToolException(ErrorCode.CANCELLED)
        var cause: Throwable? = t
        while (cause != null) {
            if (cause is ToolException) return cause
            if (cause is OutOfMemoryError) return ToolException(ErrorCode.OOM)
            val text = cause.message.orEmpty()
            if ("ENOSPC" in text || "No space left" in text) return ToolException(ErrorCode.STORAGE_FULL)
            cause = cause.cause
        }
        if (t is IOException && job.outDir.usableSpace < 5L * 1024 * 1024) {
            return ToolException(ErrorCode.STORAGE_FULL)
        }
        return ToolException(ErrorCode.UNKNOWN, null, t)
    }

    private fun emit(event: Map<String, Any?>) {
        main.post { listener?.invoke(event) }
    }

    private fun marker(context: Context) = File(context.filesDir, "state/running")

    /**
     * Removes what a killed process left behind and reports the tool it was running,
     * or null when the last run ended cleanly.
     */
    fun recover(context: Context): String? {
        if (running) return null
        File(context.cacheDir, "jobs").listFiles()?.forEach { dir ->
            dir.deleteRecursively()
            File(context.filesDir, "results/${dir.name}").deleteRecursively()
        }
        val marker = marker(context)
        val tool = if (marker.exists()) marker.readText() else null
        marker.delete()
        return tool
    }
}

/** Orders "hal-2" before "hal-10". */
val naturalOrder = Comparator<String> { a, b ->
    val number = Regex("\\d+|\\D+")
    val x = number.findAll(a).map { it.value }.toList()
    val y = number.findAll(b).map { it.value }.toList()
    for (i in 0 until minOf(x.size, y.size)) {
        val m = x[i].toBigIntegerOrNull()
        val n = y[i].toBigIntegerOrNull()
        val c = if (m != null && n != null) m.compareTo(n) else x[i].compareTo(y[i])
        if (c != 0) return@Comparator c
    }
    x.size - y.size
}

/** Engine side of the tool registry: one line per tool id. */
object Tools {
    /** Tools that take several files and treat each on its own. */
    private val batch = setOf("doc.pdf_to_word", "doc.pdf_to_excel", "doc.compress_pdf", "img.compress", "img.convert")

    fun execute(tool: String, job: JobContext): Map<String, Any?> =
        if (tool in batch && job.inputs.size > 1) each(tool, job) else one(tool, job)

    /** One bad file does not spoil the rest: it is named at the end, and the others are done. */
    private fun each(tool: String, job: JobContext): Map<String, Any?> {
        val failed = ArrayList<String>()
        val notes = HashMap<String, Any?>()
        var first: Throwable? = null
        job.inputs.forEachIndexed { i, input ->
            job.progress(i.toDouble() / job.inputs.size)
            val before = job.outDir.list().orEmpty().toSet()
            val options = job.options + ("name" to "${input.baseName}_hasil")
            try {
                val extra = one(tool, job.child(input, options, job.step(i.toDouble() / job.inputs.size, (i + 1.0) / job.inputs.size)))
                // Worth knowing when true of any file; the rest only makes sense about a single one.
                for (key in listOf("target_missed", "reduced", "scanned", "rasterized")) if (extra[key] == true) notes[key] = true
                extra["target"]?.let { notes["target"] = it }
            } catch (t: Throwable) {
                job.check()
                // With the storage full every next file would fail the same way.
                if (t is ToolException && t.code == ErrorCode.STORAGE_FULL || "ENOSPC" in t.message.orEmpty()) throw t
                android.util.Log.w("CTool", "one of a batch failed", t)
                job.outDir.listFiles().orEmpty().filter { it.name !in before }.forEach { it.delete() }
                failed += input.name
                first = first ?: t
            }
            job.workDir.listFiles()?.forEach { it.deleteRecursively() }
        }
        if (failed.size == job.inputs.size) throw first!!
        return notes + ("failed" to failed)
    }

    private fun one(tool: String, job: JobContext): Map<String, Any?> = when (tool) {
        "doc.merge_pdf" -> PdfEngine.merge(job)
        "doc.split_pdf" -> PdfEngine.split(job)
        "doc.image_to_pdf", "doc.scan" -> PdfEngine.imagesToPdf(job)
        "doc.compress_pdf" -> PdfCompressor.run(job)
        "doc.pdf_to_image" -> PdfEngine.toImages(job)
        "doc.organize_pdf" -> PdfEngine.organize(job)
        "job.application" -> ApplicationEngine.run(job)
        "job.letter" -> LetterEngine.letter(job)
        "job.cv" -> LetterEngine.cv(job)
        "doc.letters" -> if (job.string("kind_id") == "cover") LetterEngine.cover(job) else LetterEngine.letter(job)
        "doc.stamp_pdf" -> StampEngine.run(job)
        "doc.lock_pdf" -> LockEngine.run(job)
        "doc.ocr" -> OcrEngine.run(job)
        "doc.pdf_to_word" -> WordEngine.run(job)
        "doc.pdf_to_excel" -> ExcelEngine.run(job)
        "doc.edit_pdf" -> EditEngine.run(job)
        "img.card" -> CardEngine.run(job)
        "img.collage" -> CollageEngine.run(job)
        "med.trim_video" -> MediaEngine.trim(job)
        "doc.sign_pdf" -> SignEngine.run(job)
        "img.compress" -> ImageEngine.compress(job)
        "img.resize" -> ImageEngine.resize(job)
        "img.convert" -> ImageEngine.convert(job)
        "img.remove_bg" -> BgEngine.export(job)
        "img.passport" -> PassportEngine.run(job)
        "img.protect" -> ProtectEngine.run(job)
        "med.compress_video" -> MediaEngine.compress(job)
        "med.video_to_audio" -> MediaEngine.extractAudio(job)
        "util.qr" -> QrEngine.make(job)
        "internal.matte" -> BgEngine.matte(job)
        "internal.download_model" -> BgEngine.downloadModel(job)
        else -> throw ToolException(ErrorCode.UNSUPPORTED)
    }
}
