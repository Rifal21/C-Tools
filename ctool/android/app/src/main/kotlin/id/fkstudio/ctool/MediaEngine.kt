package id.fkstudio.ctool

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.InAppMp4Muxer
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** MED-01 and MED-02, on the phone's own codecs through Media3. Videos are read in place, never copied. */
@OptIn(UnstableApi::class)
object MediaEngine {
    class Info(
        val durationMs: Long, val width: Int, val height: Int, val hasVideo: Boolean, val hasAudio: Boolean,
        val audioBitrate: Int, val frameRate: Int,
    )

    fun info(context: Context, input: InputFile): Info {
        val retriever = MediaMetadataRetriever()
        val extractor = MediaExtractor()
        try {
            retriever.setDataSource(context, input.uri)
            extractor.setDataSource(context, input.uri, null)
            fun meta(key: Int) = retriever.extractMetadata(key)?.toLongOrNull() ?: 0L
            var audio = 0
            var hasAudio = false
            var fps = 0
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                val mime = f.getString(MediaFormat.KEY_MIME).orEmpty()
                if (mime.startsWith("audio/")) {
                    hasAudio = true
                    audio = if (f.containsKey(MediaFormat.KEY_BIT_RATE)) f.getInteger(MediaFormat.KEY_BIT_RATE) else 128_000
                } else if (mime.startsWith("video/") && f.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                    fps = f.getInteger(MediaFormat.KEY_FRAME_RATE)
                }
            }
            val turned = meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180 != 0L
            val w = meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH).toInt()
            val h = meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT).toInt()
            return Info(
                meta(MediaMetadataRetriever.METADATA_KEY_DURATION), if (turned) h else w, if (turned) w else h,
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_VIDEO) == "yes", hasAudio, audio, fps,
            )
        } catch (e: Exception) {
            throw ToolException(ErrorCode.CORRUPT, input.name, e)
        } finally {
            retriever.release()
            extractor.release()
        }
    }

    /** The frame at [ms], or a representative one when negative. */
    fun frame(context: Context, uri: Uri, width: Int, ms: Long = -1): Bitmap? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, uri)
            if (Build.VERSION.SDK_INT >= 27) {
                retriever.getScaledFrameAtTime(
                    if (ms < 0) -1 else ms * 1000,
                    if (ms < 0) MediaMetadataRetriever.OPTION_CLOSEST_SYNC else MediaMetadataRetriever.OPTION_CLOSEST, width, width,
                )
            } else {
                retriever.getFrameAtTime(if (ms < 0) -1 else ms * 1000)
            }
        } finally {
            retriever.release()
        }
    }

    fun compress(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val info = info(job.context, input)
        if (!info.hasVideo || info.durationMs <= 0 || info.width <= 0) throw ToolException(ErrorCode.UNSUPPORTED, input.name)
        val original = size(job.context, input)
        val seconds = info.durationMs / 1000.0
        val mode = job.string("mode", "target")
        val short = min(info.width, info.height)
        val sourceRate = (original * 8 / seconds).toInt()
        val audio = if (info.hasAudio) info.audioBitrate else 0
        val out = job.output(job.string("name") + ".mp4")
        val attempt = File(job.workDir, "try.mp4")
        val target = (job.double("target_mb", 0.0) * 1024 * 1024).toLong()

        if (mode == "target") {
            if (original in 1..target) {
                copy(job, input, out)
                return mapOf("already_small" to true, "target" to target)
            }
            job.requireSpace(target * 2)
            // 4% is left for the container; the encoder may still overshoot, hence the retries.
            var video = max(MIN_VIDEO, (target * 8 * 0.96 / seconds - audio).toInt())
            var strict = true
            for (pass in 0..2) {
                val from = if (pass == 0) 0.0 else 0.8 + 0.07 * pass
                val to = if (pass == 0) 0.85 else from + 0.07
                // A retry also drops a size: some encoders have a floor below which they ignore the bitrate.
                val side = sideFor(if (pass == 0) video else video * 6 / 10, short)
                try {
                    encode(job, input, info, attempt, side, video, strict, job.step(from, to))
                } catch (e: ToolException) {
                    // Not every phone can hold a constant bitrate. The retries cover for it.
                    if (e.code != NO_ENCODER || !strict) throw e
                    strict = false
                    encode(job, input, info, attempt, side, video, false, job.step(from, to))
                }
                if (attempt.length() <= target || video == MIN_VIDEO) break
                video = max(MIN_VIDEO, (video * (target.toDouble() / attempt.length()) * 0.9).toInt())
            }
        } else {
            val side = min(short, mode.toIntOrNull() ?: 720)
            val wanted = when {
                side > 720 -> 4_000_000
                side > 480 -> 2_000_000
                else -> 1_000_000
            }
            job.requireSpace((wanted + audio) / 8 * seconds.toLong())
            val ceiling = if (sourceRate > 0) ((sourceRate - audio) * 0.8).toInt() else wanted
            encode(job, input, info, attempt, side, min(wanted, max(MIN_VIDEO, ceiling)), false, job.step(0.0, 0.98))
        }

        val larger = original in 1..attempt.length()
        if (larger) copy(job, input, out) else if (!attempt.renameTo(out)) attempt.copyTo(out, overwrite = true)
        return mapOf(
            "kept_original" to larger,
            "target_missed" to (mode == "target" && out.length() > target),
            "target" to target,
        )
    }

    private const val MIN_VIDEO = 110_000
    private const val NO_ENCODER = "E_VIDEO_ENCODER"

    /** The largest short side a bitrate can carry without turning into blocks. Never enlarges. */
    private fun sideFor(bitrate: Int, source: Int) = min(
        source,
        when {
            bitrate >= 3_200_000 -> 1080
            bitrate >= 1_200_000 -> 720
            bitrate >= 550_000 -> 480
            bitrate >= 260_000 -> 360
            else -> 240
        },
    )

    private fun encode(
        job: JobContext, input: InputFile, info: Info, out: File, side: Int, bitrate: Int, strict: Boolean, step: (Double) -> Unit,
    ) {
        val effects = ArrayList<Effect>()
        val short = min(info.width, info.height)
        if (side < short) {
            // Encoders need even sizes.
            val height = (info.height.toDouble() * side / short / 2).roundToInt() * 2
            effects.add(Presentation.createForHeight(height))
        }
        if (info.frameRate > 33 && side <= 720) effects.add(FrameDropEffect.createDefaultFrameDropEffect(30f))
        val item = EditedMediaItem.Builder(MediaItem.fromUri(input.uri)).setEffects(Effects(emptyList(), effects)).build()
        transform(job, input, info, item, out, step) {
            setVideoMimeType(MimeTypes.VIDEO_H264)
            setAudioMimeType(MimeTypes.AUDIO_AAC)
            setEncoderFactory(
                DefaultEncoderFactory.Builder(job.context)
                    .setRequestedVideoEncoderSettings(VideoEncoderSettings.Builder().setBitrate(bitrate).apply {
                            if (strict) setBitrateMode(MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR)
                        }.build())
                    .setEnableFallback(true)
                    .build(),
            )
        }
    }

    /** MED-03. Cuts without re-encoding wherever the codec allows; only the first moments are redone. */
    fun trim(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val info = info(job.context, input)
        if (!info.hasVideo || info.durationMs <= 0) throw ToolException(ErrorCode.UNSUPPORTED, input.name)
        val start = (job.double("start", 0.0) * 1000).toLong().coerceIn(0, info.durationMs)
        val end = (job.double("end", 0.0) * 1000).toLong().coerceIn(start + 100, info.durationMs)
        job.requireSpace((size(job.context, input) * (end - start) / info.durationMs))
        val clip = MediaItem.Builder().setUri(input.uri).setClippingConfiguration(
            MediaItem.ClippingConfiguration.Builder().setStartPositionMs(start)
                .setEndPositionMs(if (end >= info.durationMs) androidx.media3.common.C.TIME_END_OF_SOURCE else end).build(),
        ).build()
        val mute = job.bool("mute") && info.hasAudio
        val item = EditedMediaItem.Builder(clip).setRemoveAudio(mute).build()
        val out = job.output(job.string("name") + ".mp4")
        // Any encoder setting at all makes Media3 re-encode the lot, so the first try has none: it copies
        // what it can and redoes only the stretch before the first key frame.
        transform(job, input, info, item, out, job.step(0.0, 0.9), keep = true) { experimentalSetTrimOptimizationEnabled(true) }
        val share = size(job.context, input).toDouble() * (end - start) / info.durationMs
        if (out.length() > share * 1.4 + 400_000) {
            // This phone had to redo everything, and at a higher rate than the original had.
            val audio = if (info.hasAudio && !mute) info.audioBitrate else 0
            val rate = (share * 8000 / (end - start) - audio).toLong().coerceIn(400_000, 40_000_000).toInt()
            transform(job, input, info, item, out, job.step(0.9, 1.0), keep = true) {
                setEncoderFactory(
                    DefaultEncoderFactory.Builder(job.context)
                        .setRequestedVideoEncoderSettings(VideoEncoderSettings.Builder().setBitrate(rate).build()).build(),
                )
            }
        }
        return emptyMap()
    }

    fun extractAudio(job: JobContext): Map<String, Any?> {
        val input = job.inputs.first()
        val info = info(job.context, input)
        if (!info.hasAudio) throw ToolException("E_NO_AUDIO", input.name)
        job.requireSpace(info.audioBitrate / 8 * (info.durationMs / 1000 + 1))
        val item = EditedMediaItem.Builder(MediaItem.fromUri(input.uri)).setRemoveVideo(true).build()
        // AAC sound is copied bit for bit; anything else is converted to it.
        transform(job, input, info, item, job.output(job.string("name") + ".m4a"), job::progress) {
            setAudioMimeType(MimeTypes.AUDIO_AAC)
        }
        return emptyMap()
    }

    /** Transformer lives on a looper thread; this worker waits for it and passes on cancel and progress. */
    private fun transform(
        job: JobContext, input: InputFile, info: Info, item: EditedMediaItem, out: File, step: (Double) -> Unit, keep: Boolean = false,
        setup: Transformer.Builder.() -> Unit,
    ) {
        out.delete()
        val index = (info.durationMs * 1.2).toInt().coerceIn(4_096, 400_000)
        val thread = HandlerThread("media").apply { start() }
        val handler = Handler(thread.looper)
        val done = CountDownLatch(1)
        var failure: Throwable? = null
        var transformer: Transformer? = null
        val percent = AtomicInteger()
        try {
            handler.post {
                try {
                    val t = Transformer.Builder(job.context).setLooper(thread.looper).apply(setup)
                        // The default sets aside 400 KB for the index, which is more than a short recording.
                        .setMuxerFactory(InAppMp4Muxer.Factory().setFreeSpaceAfterFileTypeBoxBytes(index))
                        .addListener(object : Transformer.Listener {
                            override fun onCompleted(composition: Composition, exportResult: ExportResult) = done.countDown()
                            override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                                failure = exportException
                                done.countDown()
                            }
                        }).build()
                    transformer = t
                    val sequence = EditedMediaItemSequence.Builder(item).build()
                    t.start(
                        // Asking for tone mapping re-encodes every video, so it is left out when only cutting.
                        Composition.Builder(sequence).setHdrMode(
                            if (keep) Composition.HDR_MODE_KEEP_HDR else Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL,
                        ).build(),
                        out.path,
                    )
                } catch (e: Throwable) {
                    failure = e
                    done.countDown()
                }
            }
            val holder = ProgressHolder()
            while (!done.await(150, TimeUnit.MILLISECONDS)) {
                handler.post {
                    if (transformer?.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) percent.set(holder.progress)
                }
                step(percent.get() / 100.0)
            }
        } catch (e: ToolException) {
            val stopped = CountDownLatch(1)
            handler.post { runCatching { transformer?.cancel() }; stopped.countDown() }
            stopped.await(5, TimeUnit.SECONDS)
            throw e
        } finally {
            thread.quitSafely()
        }
        failure?.let { throw translate(it, input) }
    }

    private fun translate(e: Throwable, input: InputFile): Throwable = when ((e as? ExportException)?.errorCode) {
        ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        ExportException.ERROR_CODE_DECODER_INIT_FAILED,
        -> ToolException(ErrorCode.UNSUPPORTED, input.name, e)
        ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
        ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
        -> ToolException(NO_ENCODER, input.name, e)
        ExportException.ERROR_CODE_IO_UNSPECIFIED,
        ExportException.ERROR_CODE_IO_FILE_NOT_FOUND,
        ExportException.ERROR_CODE_IO_NO_PERMISSION,
        ExportException.ERROR_CODE_DECODING_FAILED,
        -> ToolException(ErrorCode.CORRUPT, input.name, e)
        else -> e
    }

    fun size(context: Context, input: InputFile): Long =
        if (input.remote) context.contentResolver.openFileDescriptor(input.uri, "r")?.use { it.statSize } ?: 0 else input.file.length()

    private fun copy(job: JobContext, input: InputFile, out: File) {
        job.requireSpace(size(job.context, input))
        val source = job.context.contentResolver.openInputStream(input.uri) ?: throw ToolException(ErrorCode.CORRUPT, input.name)
        source.use { s -> CancellableOutputStream(out.outputStream().buffered(1 shl 16), job).use { s.copyTo(it, 1 shl 16) } }
    }
}
