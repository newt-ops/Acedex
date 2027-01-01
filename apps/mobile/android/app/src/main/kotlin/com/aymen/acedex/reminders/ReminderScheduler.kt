package com.aymen.acedex.reminders

import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.aymen.acedex.MainActivity
import com.aymen.acedex.R
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.concurrent.TimeUnit

object ReminderScheduler {
    private const val PREFS_NAME = "acedex_native_reminders"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_HOUR = "hour"
    private const val KEY_MINUTE = "minute"
    private const val KEY_SILENT_BYPASS = "silent_bypass"
    private const val KEY_CHALLENGE_TITLE = "challenge_title"
    private const val KEY_CHALLENGE_START = "challenge_start_date"
    private const val KEY_CHALLENGE_DAYS = "challenge_total_days"
    private const val KEY_CHALLENGE_LAST_DONE = "challenge_last_done_date"

    private const val CHANNEL_STANDARD_ID = "acedex_daily_challenge_v2"
    private const val CHANNEL_STANDARD_NAME = "Daily Study Reminders"
    private const val CHANNEL_ALARM_ID = "acedex_daily_challenge_alarm_v1"
    private const val CHANNEL_ALARM_NAME = "Daily Challenge Alarms"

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

    fun isSilentBypassEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SILENT_BYPASS, false)

    fun setSilentBypassEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_SILENT_BYPASS, enabled).apply()
        ensureChannels(context)
    }

    fun syncChallengeMeta(
        context: Context,
        title: String?,
        startDateKey: String?,
        totalDays: Int?,
        lastDoneDateKey: String?
    ) {
        val editor = prefs(context).edit()
        if (title.isNullOrBlank()) {
            editor.remove(KEY_CHALLENGE_TITLE)
            editor.remove(KEY_CHALLENGE_START)
            editor.remove(KEY_CHALLENGE_DAYS)
            editor.remove(KEY_CHALLENGE_LAST_DONE)
        } else {
            editor.putString(KEY_CHALLENGE_TITLE, title.trim())
            if (!startDateKey.isNullOrBlank()) {
                editor.putString(KEY_CHALLENGE_START, startDateKey.trim())
            }
            if (totalDays != null && totalDays > 0) {
                editor.putInt(KEY_CHALLENGE_DAYS, totalDays)
            }
            if (lastDoneDateKey.isNullOrBlank()) {
                editor.remove(KEY_CHALLENGE_LAST_DONE)
            } else {
                editor.putString(KEY_CHALLENGE_LAST_DONE, lastDoneDateKey.trim())
            }
        }
        editor.apply()
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        return alarmManager.canScheduleExactAlarms()
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun canBypassDnd(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val nm =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
        return nm.isNotificationPolicyAccessGranted
    }

    fun requestIgnoreBatteryOptimizations(
        context: Context,
        requestCode: Int? = null
    ): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        if (isIgnoringBatteryOptimizations(context)) return true

        val directIntent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:${context.packageName}")
            if (context !is Activity) {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        try {
            if (context is Activity && requestCode != null) {
                context.startActivityForResult(directIntent, requestCode)
            } else {
                context.startActivity(directIntent)
            }
            return true
        } catch (_: Exception) {
            // Fallback 1: Battery optimization list
            try {
                val listIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    if (context !is Activity) {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                }
                if (context is Activity && requestCode != null) {
                    context.startActivityForResult(listIntent, requestCode)
                } else {
                    context.startActivity(listIntent)
                }
                return true
            } catch (_: Exception) {
                // Fallback 2: App info screen where user can set Battery -> Unrestricted
                try {
                    val detailsIntent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", context.packageName, null)
                        if (context !is Activity) {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    }
                    if (context is Activity && requestCode != null) {
                        context.startActivityForResult(detailsIntent, requestCode)
                    } else {
                        context.startActivity(detailsIntent)
                    }
                    return true
                } catch (_: Exception) {
                    return false
                }
            }
        }
    }

    fun openDndSettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            // Ignored on devices without DND policy settings screen
        }
    }

    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
            data = Uri.parse("package:${context.packageName}")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            // Ignored if unavailable
        }
    }

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (manager.getNotificationChannel(CHANNEL_STANDARD_ID) == null) {
            val standard = NotificationChannel(
                CHANNEL_STANDARD_ID,
                CHANNEL_STANDARD_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Daily study & challenge reminders (fires offline & killed)"
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 220, 120, 220)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(standard)
        }

        if (manager.getNotificationChannel(CHANNEL_ALARM_ID) == null) {
            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val alarm = NotificationChannel(
                CHANNEL_ALARM_ID,
                CHANNEL_ALARM_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "High-priority alarm channel for daily challenges"
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 350, 180, 350, 180, 350)
                setSound(alarmUri, attrs)
                setBypassDnd(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(alarm)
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

        ensureChannels(context)
        scheduleNextAlarm(context, safeHour, safeMinute, forceTomorrow = false)
    }

    fun rescheduleIfEnabled(context: Context) {
        if (!isEnabled(context)) return
        ensureChannels(context)
        scheduleNextAlarm(
            context,
            getHour(context),
            getMinute(context),
            forceTomorrow = false
        )
    }

    fun scheduleTomorrow(context: Context) {
        if (!isEnabled(context)) return
        ensureChannels(context)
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

        // Prefer AlarmClock API: wakes CPU from deep Doze immediately, works offline & killed.
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms())
            ) {
                val info = AlarmManager.AlarmClockInfo(triggerAt, buildLaunchIntent(context, "/challenges"))
                alarmManager.setAlarmClock(info, pendingIntent)
                return
            }
        } catch (_: SecurityException) {
            // Fall through to exact/inexact idle alarm
        }

        try {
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
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent
                )
            }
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

    private fun buildLaunchIntent(context: Context, route: String? = null): PendingIntent {
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (!route.isNullOrBlank()) {
                putExtra("route", route)
            }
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
            title = "Daily reminder active",
            body = "Scheduled daily for $formatted.",
            notificationId = WELCOME_NOTIFICATION_ID,
            route = "/challenges",
            useAlarmChannel = false
        )
    }

    fun showDailyStudyNotification(context: Context) {
        val p = prefs(context)
        val titleMeta = p.getString(KEY_CHALLENGE_TITLE, null)
        val startStr = p.getString(KEY_CHALLENGE_START, null)
        val totalDays = p.getInt(KEY_CHALLENGE_DAYS, 0)
        val lastDoneStr = p.getString(KEY_CHALLENGE_LAST_DONE, null)

        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val alreadyDoneToday = !lastDoneStr.isNullOrBlank() && lastDoneStr == todayStr

        val notifTitle: String
        val notifBody: String
        val route: String

        if (!titleMeta.isNullOrBlank() && !startStr.isNullOrBlank() && totalDays > 0) {
            val dayNum = computeDayNumber(startStr, todayStr).coerceIn(1, totalDays)
            notifTitle = "Day $dayNum of $totalDays · $titleMeta"
            notifBody = if (alreadyDoneToday) {
                "Day $dayNum checked — review or keep pushing."
            } else {
                "Open your card and check off Day $dayNum."
            }
            route = "/challenges"
        } else {
            notifTitle = "Time to study"
            notifBody = "Open Acedex and complete today's plan."
            route = "/challenges"
        }

        val useAlarm = isSilentBypassEnabled(context) && canBypassDnd(context)
        showNotification(
            context = context,
            title = notifTitle,
            body = notifBody,
            notificationId = DAILY_NOTIFICATION_ID,
            route = route,
            useAlarmChannel = useAlarm
        )
    }

    private fun computeDayNumber(startDateKey: String, todayDateKey: String): Int {
        return try {
            val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            val start = fmt.parse(startDateKey) ?: return 1
            val today = fmt.parse(todayDateKey) ?: return 1
            val diffMs = today.time - start.time
            val days = TimeUnit.MILLISECONDS.toDays(diffMs).toInt()
            days + 1
        } catch (_: Exception) {
            1
        }
    }

    @Suppress("DEPRECATION")
    private fun showNotification(
        context: Context,
        title: String,
        body: String,
        notificationId: Int,
        route: String?,
        useAlarmChannel: Boolean
    ) {
        ensureChannels(context)
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        val channelId = if (useAlarmChannel) CHANNEL_ALARM_ID else CHANNEL_STANDARD_ID
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_MAX)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder.setCategory(
                if (useAlarmChannel) Notification.CATEGORY_ALARM else Notification.CATEGORY_REMINDER
            )
            builder.setVisibility(Notification.VISIBILITY_PUBLIC)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setWhen(System.currentTimeMillis())
            .setShowWhen(true)
            .setAutoCancel(true)
            .setContentIntent(buildLaunchIntent(context, route))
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
