package com.example.lifecycle_master

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val foregroundServiceChannel = "com.example.lifecycle_master/foreground_service"
    private val alarmServiceChannel = "com.example.lifecycle_master/alarm_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, foregroundServiceChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startForegroundService" -> {
                        val intent = Intent(this, LifecycleMasterForegroundService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }
                    "stopForegroundService" -> {
                        stopService(Intent(this, LifecycleMasterForegroundService::class.java))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, alarmServiceChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleExactAlarm" -> {
                        val alarmId = call.argument<String>("alarmId") ?: ""
                        val triggerAtMillis = call.argument<Long>("triggerAtMillis") ?: 0L

                        val alarmManager = getSystemService(ALARM_SERVICE) as AlarmManager
                        val intent = Intent(this, ExactAlarmReceiver::class.java).apply {
                            putExtra("alarmId", alarmId)
                        }
                        val pendingIntent = PendingIntent.getBroadcast(
                            this,
                            alarmId.hashCode(),
                            intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                        )

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            alarmManager.setExactAndAllowWhileIdle(
                                AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent
                            )
                        } else {
                            alarmManager.setExact(
                                AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent
                            )
                        }
                        result.success(true)
                    }
                    "cancelExactAlarm" -> {
                        val alarmId = call.argument<String>("alarmId") ?: ""
                        val alarmManager = getSystemService(ALARM_SERVICE) as AlarmManager
                        val intent = Intent(this, ExactAlarmReceiver::class.java)
                        val pendingIntent = PendingIntent.getBroadcast(
                            this,
                            alarmId.hashCode(),
                            intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                        )
                        alarmManager.cancel(pendingIntent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
