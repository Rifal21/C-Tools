package id.fkstudio.ctool

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/** Keeps the process alive during long jobs and shows their progress with a working Cancel. */
class JobService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == CANCEL) {
            JobRunner.cancel()
            return START_NOT_STICKY
        }
        val type = if (Build.VERSION.SDK_INT >= 29) ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC else 0
        ServiceCompat.startForeground(this, ID, build(this, 0.0), type)
        if (!JobRunner.running) stopSelf()
        return START_NOT_STICKY
    }

    /** Swiping the app away means "stop", so nothing half-finished stays behind. */
    override fun onTaskRemoved(rootIntent: Intent?) {
        JobRunner.cancel()
        stopSelf()
    }

    companion object {
        private const val ID = 7
        private const val CHANNEL = "jobs"
        private const val CANCEL = "id.fkstudio.ctool.CANCEL"

        @Volatile
        private var active = false
        private var info: JobRunner.Notice? = null
        private var shown = -1

        fun start(context: Context, notice: JobRunner.Notice) {
            if (active) return
            info = notice
            shown = -1
            try {
                context.startForegroundService(Intent(context, JobService::class.java))
                active = true
            } catch (_: Exception) {
                // Android refuses this once the app is in the background; the job still runs.
            }
        }

        fun update(context: Context, value: Double) {
            val percent = (value * 100).toInt()
            if (!active || percent == shown) return
            shown = percent
            manager(context).notify(ID, build(context, value))
        }

        fun stop(context: Context) {
            if (!active) return
            active = false
            context.stopService(Intent(context, JobService::class.java))
            manager(context).cancel(ID)
        }

        private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

        private fun build(context: Context, value: Double): Notification {
            val notice = info
            manager(context).createNotificationChannel(
                NotificationChannel(CHANNEL, notice?.channel ?: "C-Tools", NotificationManager.IMPORTANCE_LOW),
            )
            val open = PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
            )
            val cancel = PendingIntent.getService(
                context, 1, Intent(context, JobService::class.java).setAction(CANCEL), PendingIntent.FLAG_IMMUTABLE,
            )
            return NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(notice?.title ?: "C-Tools")
                .setProgress(100, (value * 100).toInt(), value <= 0)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(open)
                .addAction(0, notice?.cancelLabel ?: "Cancel", cancel)
                .build()
        }
    }
}
