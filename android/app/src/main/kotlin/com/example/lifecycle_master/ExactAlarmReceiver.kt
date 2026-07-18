package com.example.lifecycle_master

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

/**
 * Fires when a previously scheduled exact alarm triggers. Shows a
 * notification confirming the alarm fired; the Dart side logs the
 * "triggered": true state via AlarmService.markAlarmTriggered when the
 * app is next foregrounded (or immediately if a background isolate is
 * running).
 */
class ExactAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra("alarmId") ?: "unknown"
        showNotification(context, alarmId)
    }

    private fun showNotification(context: Context, alarmId: String) {
        val channelId = "exact_alarm_channel"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Exact Alarms",
                NotificationManager.IMPORTANCE_HIGH
            )
            val manager = context.getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(context, channelId)
            .setContentTitle("Alarm triggered")
            .setContentText("Alarm $alarmId fired")
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setAutoCancel(true)
            .build()

        val manager = context.getSystemService(NotificationManager::class.java)
        manager.notify(alarmId.hashCode(), notification)
    }
}
