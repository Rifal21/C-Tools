package id.fkstudio.ctool

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException
import java.util.UUID

/** Sandbox copies, thumbnails, saving and sharing. Originals are only ever read. */
object Files {
    fun mime(name: String): String = when (val ext = name.substringAfterLast('.', "").lowercase()) {
        "pdf" -> "application/pdf"
        "jpg", "jpeg" -> "image/jpeg"
        "heic", "heif" -> "image/heic"
        "bmp" -> "image/bmp"
        "mp4", "m4v" -> "video/mp4"
        "m4a" -> "audio/mp4"
        "txt" -> "text/plain"
        "docx" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        "xlsx" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        else -> MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: "application/octet-stream"
    }

    fun describe(file: File): Map<String, Any?> =
        mapOf("path" to file.path, "name" to file.name, "size" to file.length(), "mime" to mime(file.name))

    /** Copies a picked item into the cache and reads what the list needs to show. */
    fun import(context: Context, uri: Uri): Map<String, Any?> {
        val resolver = context.contentResolver
        var name: String? = null
        runCatching {
            resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) name = it.getString(0)
            }
        }
        val type = resolver.getType(uri)
        var label = name ?: uri.lastPathSegment?.substringAfterLast('/') ?: "file"
        if (!label.contains('.')) {
            MimeTypeMap.getSingleton().getExtensionFromMimeType(type)?.let { label += ".$it" }
        }
        if (type == "application/pdf" && !label.endsWith(".pdf", true)) label += ".pdf"
        if (type?.startsWith("video/") == true || mime(label).startsWith("video/")) {
            return probeVideo(context, InputFile(uri.toString(), label))
        }
        val dir = File(context.cacheDir, "input/${UUID.randomUUID()}").apply { mkdirs() }
        val file = uniqueFile(dir, label)
        try {
            (resolver.openInputStream(uri) ?: throw IOException("no stream")).use { input ->
                file.outputStream().use { input.copyTo(it, 1 shl 16) }
            }
        } catch (e: Exception) {
            dir.deleteRecursively()
            val full = "ENOSPC" in e.message.orEmpty()
            return mapOf("name" to label, "error" to if (full) ErrorCode.STORAGE_FULL else ErrorCode.CORRUPT)
        }
        return probe(context, file, label)
    }

    private fun probeVideo(context: Context, input: InputFile): Map<String, Any?> {
        val base = mutableMapOf<String, Any?>("path" to input.path, "name" to input.name, "kind" to "video", "size" to 0L)
        try {
            val info = MediaEngine.info(context, input)
            base["size"] = MediaEngine.size(context, input)
            base["width"] = info.width
            base["height"] = info.height
            base["seconds"] = (info.durationMs / 1000.0)
        } catch (e: Exception) {
            base["error"] = (e as? ToolException)?.code ?: ErrorCode.CORRUPT
        }
        return base
    }

    fun probe(context: Context, file: File, label: String): Map<String, Any?> {
        if (mime(label).startsWith("video/")) return probeVideo(context, InputFile(file.path, label))
        val input = InputFile(file.path, label)
        val base = mutableMapOf<String, Any?>(
            "path" to file.path, "name" to label, "size" to file.length(),
            "kind" to if (input.isPdf) "pdf" else "image",
        )
        try {
            if (input.isPdf) {
                PdfEngine.renderer(input).use { base["pages"] = it.pageCount }
            } else {
                val size = ImageEngine.size(input)
                base["width"] = size.width
                base["height"] = size.height
            }
        } catch (e: ToolException) {
            base["error"] = e.code
        } catch (_: Exception) {
            base["error"] = ErrorCode.CORRUPT
        }
        return base
    }

    /** Renders once, then serves the cached picture. [page] is zero-based. */
    /** For videos [page] is a moment in milliseconds. */
    fun thumbnail(context: Context, path: String, page: Int, width: Int): String {
        val source = File(path)
        val key = "${path.hashCode()}-${source.lastModified()}-${source.length()}-$page-$width"
        val file = File(context.cacheDir, "thumbs/$key.webp")
        if (file.exists()) return file.path
        file.parentFile!!.mkdirs()
        val input = InputFile(path, source.name)
        val bitmap = if (input.remote || mime(path).startsWith("video/")) {
            MediaEngine.frame(context, input.uri, width, if (page == 0) -1 else page.toLong()) ?: throw ToolException(ErrorCode.CORRUPT, source.name)
        } else if (input.isPdf) {
            PdfEngine.renderer(input).use { pdf ->
                pdf.openPage(page).use { PdfEngine.render(it, width.toDouble() / it.width, 8e6) }
            }
        } else {
            val size = ImageEngine.size(input)
            val longest = (width.toDouble() * maxOf(1.0, size.height.toDouble() / size.width)).toInt().coerceAtMost(4096)
            ImageEngine.decode(input, maxSide = longest)
        }
        val temp = File(file.path + ".tmp")
        @Suppress("DEPRECATION")
        temp.outputStream().use { bitmap.compress(Bitmap.CompressFormat.WEBP, 85, it) }
        bitmap.recycle()
        temp.renameTo(file)
        return file.path
    }

    private fun shareUri(context: Context, file: File) =
        FileProvider.getUriForFile(context, "${context.packageName}.files", file)

    fun cameraTarget(context: Context): Pair<File, Uri> {
        val dir = File(context.cacheDir, "input/${UUID.randomUUID()}").apply { mkdirs() }
        val stamp = java.text.SimpleDateFormat("yyyyMMdd_HHmmss", java.util.Locale.US).format(java.util.Date())
        val file = File(dir, "Foto_$stamp.jpg")
        return file to shareUri(context, file)
    }

    fun shareIntent(context: Context, paths: List<String>): Intent {
        val uris = ArrayList(paths.map { shareUri(context, File(it)) })
        val types = paths.map { mime(it) }.distinct()
        val intent = if (uris.size == 1) {
            Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, uris[0])
        } else {
            Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
        }
        intent.type = types.singleOrNull() ?: "*/*"
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Without clip data some share targets lose the read grant.
        intent.clipData = android.content.ClipData.newUri(context.contentResolver, "C-Tools", uris[0]).apply {
            uris.drop(1).forEach { addItem(android.content.ClipData.Item(it)) }
        }
        return Intent.createChooser(intent, null)
    }

    fun openIntent(context: Context, path: String): Intent {
        val intent = Intent(Intent.ACTION_VIEW).setDataAndType(shareUri(context, File(path)), mime(path))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return Intent.createChooser(intent, null)
    }

    val needsFolder get() = Build.VERSION.SDK_INT < 29

    /** Saves to the chosen folder, or to Download/C-Tools through MediaStore. No storage permission. */
    fun save(context: Context, paths: List<String>, tree: String?): Int {
        val resolver = context.contentResolver
        for (path in paths) {
            val file = File(path)
            if (tree != null) {
                val root = Uri.parse(tree)
                val parent = DocumentsContract.buildDocumentUriUsingTree(root, DocumentsContract.getTreeDocumentId(root))
                val target = DocumentsContract.createDocument(resolver, parent, mime(file.name), file.name)
                    ?: throw IOException("create failed")
                copy(context, file, target)
            } else {
                if (needsFolder) throw ToolException("E_NEEDS_FOLDER")
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
                    put(MediaStore.MediaColumns.MIME_TYPE, mime(file.name))
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/C-Tools")
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }
                val target = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: throw IOException("insert failed")
                try {
                    copy(context, file, target)
                } catch (e: Exception) {
                    resolver.delete(target, null, null)
                    throw e
                }
                resolver.update(target, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
            }
        }
        return paths.size
    }

    private fun copy(context: Context, file: File, target: Uri) {
        (context.contentResolver.openOutputStream(target) ?: throw IOException("no stream")).use { out ->
            file.inputStream().use { it.copyTo(out, 1 shl 16) }
        }
    }

    fun folderName(tree: String): String = try {
        DocumentsContract.getTreeDocumentId(Uri.parse(tree)).substringAfterLast(':').ifEmpty { "/" }
    } catch (_: Exception) {
        tree
    }

    fun cacheSize(context: Context) = context.cacheDir.walkBottomUp().filter { it.isFile }.sumOf { it.length() }

    fun clearCache(context: Context) {
        if (JobRunner.running) return
        listOf("input", "thumbs", "jobs").forEach { File(context.cacheDir, it).deleteRecursively() }
    }

    /** Picked copies live at most a day; thumbnails a week. */
    fun sweep(context: Context) {
        val day = 24L * 3600 * 1000
        val now = System.currentTimeMillis()
        File(context.cacheDir, "input").listFiles()?.forEach { if (now - it.lastModified() > day) it.deleteRecursively() }
        File(context.cacheDir, "thumbs").listFiles()?.forEach { if (now - it.lastModified() > 7 * day) it.delete() }
    }
}
