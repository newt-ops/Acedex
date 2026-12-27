package com.aymen.acedex.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.TypedValue
import android.widget.RemoteViews
import com.aymen.acedex.MainActivity
import com.aymen.acedex.R
import java.util.Calendar
import java.util.concurrent.TimeUnit

/**
 * Native tear-off calendar home-screen widget displaying days remaining until EUEE.
 *
 * Strictly zero-glow:
 * - Solid Forest Emerald top header band (`EUEE`)
 * - Matte dark charcoal lower body with bold condensed day count + subtle `days left`
 * - Auto-refreshes at midnight, on boot, date/timezone change, and whenever Flutter syncs.
 */
class EueeCountdownWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val PREFS_NAME = "acedex_countdown_widget"
        private const val KEY_TARGET_MS = "target_date_ms"
        private const val KEY_LABEL = "header_label"
        private const val ACTION_MIDNIGHT_REFRESH = "com.aymen.acedex.widget.ACTION_MIDNIGHT_REFRESH"
        private const val REQUEST_OPEN_APP = 7710
        private const val REQUEST_MIDNIGHT_REFRESH = 7711

        fun saveTargetAndRefresh(context: Context, targetDateMs: Long, label: String?) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putLong(KEY_TARGET_MS, targetDateMs)
                .putString(KEY_LABEL, label?.trim().takeUnless { it.isNullOrEmpty() } ?: "EUEE")
                .apply()
            updateAll(context)
        }

        fun updateAll(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, EueeCountdownWidgetProvider::class.java)
            val widgetIds = appWidgetManager.getAppWidgetIds(componentName)
            if (widgetIds.isEmpty()) {
                cancelMidnightRefresh(context)
                return
            }

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val storedTargetMs = prefs.getLong(KEY_TARGET_MS, 0L)
            val label = prefs.getString(KEY_LABEL, "EUEE") ?: "EUEE"
            val daysLeft = computeDaysRemaining(storedTargetMs)

            for (appWidgetId in widgetIds) {
                val views = buildRemoteViews(context, label, daysLeft)
                appWidgetManager.updateAppWidget(appWidgetId, views)
            }

            scheduleMidnightRefresh(context)
        }

        private fun computeDaysRemaining(storedTargetMs: Long): Int {
            val nowCal = Calendar.getInstance()
            val todayCal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }

            val targetCal = Calendar.getInstance()
            if (storedTargetMs > 0L) {
                targetCal.timeInMillis = storedTargetMs
            } else {
                // Default June 8 fallback matching HeroCountdownCard
                targetCal.set(nowCal.get(Calendar.YEAR), Calendar.JUNE, 8, 9, 0, 0)
                targetCal.set(Calendar.MILLISECOND, 0)
            }

            if (targetCal.before(nowCal)) {
                targetCal.set(nowCal.get(Calendar.YEAR) + 1, Calendar.JUNE, 8, 9, 0, 0)
                targetCal.set(Calendar.MILLISECOND, 0)
            }

            val targetMidnight = Calendar.getInstance().apply {
                timeInMillis = targetCal.timeInMillis
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }

            val diffMs = targetMidnight.timeInMillis - todayCal.timeInMillis
            val days = TimeUnit.MILLISECONDS.toDays(diffMs).toInt()
            return if (days < 0) 0 else days
        }

        private fun buildRemoteViews(
            context: Context,
            label: String,
            daysLeft: Int
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_euee_countdown)
            val daysText = daysLeft.toString()

            views.setTextViewText(R.id.widget_header_label, label.uppercase())
            views.setTextViewText(R.id.widget_days_count, daysText)
            views.setTextViewText(
                R.id.widget_days_caption,
                if (daysLeft == 1) "day left" else "days left"
            )

            // Scale numeral cleanly for 1, 2, 3, or 4 digits across all Android versions
            val fontSizeSp = when {
                daysText.length >= 4 -> 38f
                daysText.length == 3 -> 48f
                else -> 58f
            }
            views.setTextViewTextSize(
                R.id.widget_days_count,
                TypedValue.COMPLEX_UNIT_SP,
                fontSizeSp
            )

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                REQUEST_OPEN_APP,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            return views
        }

        private fun scheduleMidnightRefresh(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val nextMidnight = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 1)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val intent = Intent(context, EueeCountdownWidgetProvider::class.java).apply {
                action = ACTION_MIDNIGHT_REFRESH
            }
            val pi = PendingIntent.getBroadcast(
                context,
                REQUEST_MIDNIGHT_REFRESH,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarmManager.set(AlarmManager.RTC, nextMidnight.timeInMillis, pi)
        }

        private fun cancelMidnightRefresh(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, EueeCountdownWidgetProvider::class.java).apply {
                action = ACTION_MIDNIGHT_REFRESH
            }
            val pi = PendingIntent.getBroadcast(
                context,
                REQUEST_MIDNIGHT_REFRESH,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            ) ?: return
            alarmManager.cancel(pi)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_MIDNIGHT_REFRESH,
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                updateAll(context)
            }
        }
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelMidnightRefresh(context)
    }
}
