package com.aymen.acedex

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.aymen.acedex.pdf.MockExamPdfPlugin
import com.aymen.acedex.reminders.ReminderScheduler
import com.aymen.acedex.updater.AppUpdaterPlugin
import com.aymen.acedex.widget.CountdownWidgetPlugin
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "com.aymen.acedex/reminders"
        private const val REQUEST_NOTIFICATION_PERMISSION = 4409
        private const val REQUEST_BATTERY_OPTIMIZATION = 4410
        private const val PERMISSION_POST_NOTIFICATIONS = "android.permission.POST_NOTIFICATIONS"
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingBatteryResult: MethodChannel.Result? = null
    private var initialLaunchRoute: String? = null
    private var reminderChannel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val route = intent.getStringExtra("route")
        if (!route.isNullOrBlank()) {
            reminderChannel?.invokeMethod("onNotificationRoute", route)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialLaunchRoute = intent?.getStringExtra("route")
        AppUpdaterPlugin.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        CountdownWidgetPlugin.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        // Use Activity context for PrintManager (Android requires Activity context to launch print UI)
        MockExamPdfPlugin.register(this, flutterEngine.dartExecutor.binaryMessenger)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        reminderChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> {
                    result.success(hasNotificationPermission())
                }
                "requestPermission" -> {
                    if (hasNotificationPermission()) {
                        result.success(true)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pendingPermissionResult?.success(false)
                        pendingPermissionResult = result
                        requestPermissions(
                            arrayOf(PERMISSION_POST_NOTIFICATIONS),
                            REQUEST_NOTIFICATION_PERMISSION
                        )
                    } else {
                        result.success(true)
                    }
                }
                "openNotificationSettings" -> {
                    openAppNotificationSettings()
                    result.success(true)
                }
                "scheduleDailyReminder" -> {
                    val hour = call.argument<Int>("hour") ?: 19
                    val minute = call.argument<Int>("minute") ?: 30
                    ReminderScheduler.scheduleDaily(applicationContext, hour, minute)
                    result.success(true)
                }
                "cancelDailyReminder" -> {
                    ReminderScheduler.cancel(applicationContext)
                    result.success(true)
                }
                "showWelcomeNotification" -> {
                    val hour = call.argument<Int>("hour") ?: 19
                    val minute = call.argument<Int>("minute") ?: 30
                    ReminderScheduler.showWelcomeNotification(applicationContext, hour, minute)
                    result.success(true)
                }
                "syncChallengeReminderMeta" -> {
                    val title = call.argument<String>("title")
                    val startDateKey = call.argument<String>("startDateKey")
                    val totalDays = call.argument<Int>("totalDays")
                    val lastDoneDateKey = call.argument<String>("lastDoneDateKey")
                    ReminderScheduler.syncChallengeMeta(
                        applicationContext,
                        title,
                        startDateKey,
                        totalDays,
                        lastDoneDateKey
                    )
                    result.success(true)
                }
                "setSilentBypassEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    ReminderScheduler.setSilentBypassEnabled(applicationContext, enabled)
                    result.success(true)
                }
                "getReliabilityStatus" -> {
                    result.success(
                        mapOf(
                            "notificationsEnabled" to hasNotificationPermission(),
                            "exactAlarmsAllowed" to ReminderScheduler.canScheduleExactAlarms(applicationContext),
                            "batteryUnrestricted" to ReminderScheduler.isIgnoringBatteryOptimizations(applicationContext),
                            "dndAccessGranted" to ReminderScheduler.canBypassDnd(applicationContext),
                            "silentBypassEnabled" to ReminderScheduler.isSilentBypassEnabled(applicationContext)
                        )
                    )
                }
                "requestBatteryUnrestricted" -> {
                    if (ReminderScheduler.isIgnoringBatteryOptimizations(applicationContext)) {
                        result.success(true)
                    } else {
                        pendingBatteryResult?.success(
                            ReminderScheduler.isIgnoringBatteryOptimizations(applicationContext)
                        )
                        pendingBatteryResult = result
                        val launched = ReminderScheduler.requestIgnoreBatteryOptimizations(
                            this,
                            REQUEST_BATTERY_OPTIMIZATION
                        )
                        if (!launched) {
                            pendingBatteryResult?.success(false)
                            pendingBatteryResult = null
                        }
                    }
                }
                "openDndSettings" -> {
                    ReminderScheduler.openDndSettings(applicationContext)
                    result.success(true)
                }
                "openExactAlarmSettings" -> {
                    ReminderScheduler.openExactAlarmSettings(applicationContext)
                    result.success(true)
                }
                "consumeInitialRoute" -> {
                    val route = initialLaunchRoute
                    initialLaunchRoute = null
                    result.success(route)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            checkSelfPermission(PERMISSION_POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun openAppNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_BATTERY_OPTIMIZATION) {
            val unrestricted = ReminderScheduler.isIgnoringBatteryOptimizations(applicationContext)
            pendingBatteryResult?.success(unrestricted)
            pendingBatteryResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATION_PERMISSION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }
}
