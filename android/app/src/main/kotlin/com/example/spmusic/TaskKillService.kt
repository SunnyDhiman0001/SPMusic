package com.example.spmusic

import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.IBinder
import android.os.Process
import com.ryanheise.audioservice.AudioService

/**
 * Native safety net for "swipe from Recents": Android calls [onTaskRemoved]
 * here even when the Flutter engine / Dart isolate is already gone, so the
 * playback service, its notification and the whole process are torn down
 * without depending on Dart code running.
 */
class TaskKillService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_NOT_STICKY

    override fun onTaskRemoved(rootIntent: Intent?) {
        stopService(Intent(this, AudioService::class.java))
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancelAll()
        stopSelf()
        Process.killProcess(Process.myPid())
    }
}
