package com.aymen.acedex.reminders

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val powerManager =
            context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = powerManager?.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "acedex:daily_reminder_wakelock"
        )
        wakeLock?.acquire(10_000L)
        try {
            if (ReminderScheduler.isEnabled(context)) {
                ReminderScheduler.showDailyStudyNotification(context)
                ReminderScheduler.scheduleTomorrow(context)
            }
        } finally {
            if (wakeLock?.isHeld == true) {
                wakeLock.release()
            }
        }
    }
}
