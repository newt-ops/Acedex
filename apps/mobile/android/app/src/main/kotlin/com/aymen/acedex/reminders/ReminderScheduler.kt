package com.aymen.acedex.reminders

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.aymen.acedex.MainActivity
import com.aymen.acedex.R
import java.util.Calendar
import java.util.Locale

object ReminderScheduler {
    private const val PREFS_NAME = "acedex_native_reminders"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_HOUR = "hour"
    private const val KEY_MINUTE = "minute"

    private const val CHANNEL_ID = "acedex_daily_study"
    private const val CHANNEL_NAME = "Daily Study Reminders"
    private const val ALARM_REQUEST_CODE = 4401
    private const val DAILY_NOTIFICATION_ID = 4401
    private const val WELCOME_NOTIFICATION_ID = 4402

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ENABLED, false)

    fun getHour(context: Context): Int =
        prefs(context).getInt(KEY_HOUR, 19)

    fun getMinute(context: Context): Int =
        prefs(context).getInt(KEY_MINUTE, 30)

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Scheduled daily study reminders for Acedex"
                    enableVibration(true)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    fun scheduleDaily(context: Context, hour: Int, minute: Int) {
        val safeHour = hour.coerceIn(0, 23)
        val safeMinute = minute.coerceIn(0, 59)

        prefs(context).edit()
            .putBoolean(KEY_ENABLED, true)
            .putInt(KEY_HOUR, safeHour)
            .putInt(KEY_MINUTE, safeMinute)
            .apply()

        ensureChannel(context)
        scheduleNextAlarm(context, safeHour, safeMinute, forceTomorrow = false)
    }

    fun rescheduleIfEnabled(context: Context) {
        if (!isEnabled(context)) return
        ensureChannel(context)
        scheduleNextAlarm(
            context,
            getHour(context),
            getMinute(context),
            forceTomorrow = false
        )
    }

    fun scheduleTomorrow(context: Context) {
        if (!isEnabled(context)) return
        ensureChannel(context)
        scheduleNextAlarm(
            context,
            getHour(context),
            getMinute(context),
            forceTomorrow = true
        )
    }

    private fun scheduleNextAlarm(
        context: Context,
        hour: Int,
        minute: Int,
        forceTomorrow: Boolean
    ) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

        val pendingIntent = buildAlarmPendingIntent(context)
        alarmManager.cancel(pendingIntent)

        val now = Calendar.getInstance()
        val target = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        if (forceTomorrow || target.timeInMillis <= now.timeInMillis) {
            target.add(Calendar.DAY_OF_YEAR, 1)
        }

        val triggerAt = target.timeInMillis
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent
                )
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAt,
                pendingIntent
            )
        } else {
            alarmManager.setExact(
                AlarmManager.RTC_WAKEUP,
                triggerAt,
                pendingIntent
            )
        }
    }

    fun cancel(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, false)
            .apply()

        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarmManager.cancel(buildAlarmPendingIntent(context))
    }

    private fun buildAlarmPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = "com.aymen.acedex.ACTION_DAILY_REMINDER"
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, ALARM_REQUEST_CODE, intent, flags)
    }

    private fun buildLaunchIntent(context: Context): PendingIntent {
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getActivity(context, 4405, launchIntent, flags)
    }

    fun showWelcomeNotification(context: Context, hour: Int, minute: Int) {
        val formatted = formatTime(hour, minute)
        showNotification(
            context = context,
            title = "Welcome to Acedex Study",
            body = "Daily study reminder scheduled for $formatted.",
            notificationId = WELCOME_NOTIFICATION_ID
        )
    }

    fun showDailyStudyNotification(context: Context) {
        showNotification(
            context = context,
            title = "Time to study with Acedex",
            body = "Open your daily focus tasks and EUEE prep modules.",
            notificationId = DAILY_NOTIFICATION_ID
        )
    }

    @Suppress("DEPRECATION")
    private fun showNotification(
        context: Context,
        title: String,
        body: String,
        notificationId: Int
    ) {
        ensureChannel(context)
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_HIGH)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(buildLaunchIntent(context))
            .build()

        manager.notify(notificationId, notification)
    }

    private fun formatTime(hour: Int, minute: Int): String {
        val isPm = hour >= 12
        val hour12 = if (hour % 12 == 0) 12 else hour % 12
        return String.format(
            Locale.US,
            "%02d:%02d %s",
            hour12,
            minute,
            if (isPm) "PM" else "AM"
        )
    }
}
