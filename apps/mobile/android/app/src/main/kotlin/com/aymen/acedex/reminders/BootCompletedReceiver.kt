package com.aymen.acedex.reminders

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.aymen.acedex.widget.EueeCountdownWidgetProvider

class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> {
                ReminderScheduler.rescheduleIfEnabled(context)
                EueeCountdownWidgetProvider.updateAll(context)
            }
        }
    }
}
