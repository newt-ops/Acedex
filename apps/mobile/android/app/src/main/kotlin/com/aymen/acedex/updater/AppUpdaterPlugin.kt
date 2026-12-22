package com.aymen.acedex.updater

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import com.aymen.acedex.R
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Lightweight native bridge for Acedex Store update checks:
 * - Reads installed versionName / versionCode / primary ABI
 * - Posts an update notification that opens the web store URL directly
 * - Launches the system browser to download the full APK from Acedex Store
 */
object AppUpdaterPlugin {
    private const val CHANNEL = "com.aymen.acedex/updater"
    private const val UPDATE_CHANNEL_ID = "acedex_app_updates"
    private const val UPDATE_CHANNEL_NAME = "App Updates"
    private const val UPDATE_NOTIFICATION_ID = 4450

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppInfo" -> {
                    try {
                        val pm = context.packageManager
                        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            pm.getPackageInfo(
                                context.packageName,
                                PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            pm.getPackageInfo(context.packageName, 0)
                        }
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            info.longVersionCode.toInt()
                        } else {
                            @Suppress("DEPRECATION")
                            info.versionCode
                        }
                        val primaryAbi = Build.SUPPORTED_ABIS.firstOrNull() ?: "universal"
                        result.success(
                            mapOf(
                                "packageName" to context.packageName,
                                "versionName" to (info.versionName ?: "1.0.0"),
                                "versionCode" to versionCode,
                                "primaryAbi" to primaryAbi
                            )
                        )
                    } catch (e: Exception) {
                        result.error("APP_INFO_ERROR", e.message, null)
                    }
                }
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        result.success(openExternalUrl(context, url))
                    }
                }
                "showUpdateNotification" -> {
                    val title = call.argument<String>("title") ?: "Acedex update available"
                    val body = call.argument<String>("body") ?: "Tap to download from Acedex Store."
                    val url = call.argument<String>("url") ?: "https://acedex.vercel.app/store/acedex"
                    showNotification(context, title, body, url)
                    result.success(true)
                }
                "showBetaTesterNotification" -> {
                    val title = call.argument<String>("title") ?: "Official Beta Tester"
                    val body = call.argument<String>("body") ?: "You're now an official Acedex Beta Tester. Thank you for helping shape Acedex!"
                    showHighPriorityStatusNotification(context, title, body)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openExternalUrl(context: Context, url: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun showNotification(context: Context, title: String, body: String, storeUrl: String) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (manager.getNotificationChannel(UPDATE_CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    UPDATE_CHANNEL_ID,
                    UPDATE_CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply {
                    description = "Notifications when a new version of Acedex is released"
                }
                manager.createNotificationChannel(channel)
            }
        }

        val viewIntent = Intent(Intent.ACTION_VIEW, Uri.parse(storeUrl)).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = PendingIntent.getActivity(
            context,
            UPDATE_NOTIFICATION_ID,
            viewIntent,
            flags
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, UPDATE_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .build()

        try {
            manager.notify(UPDATE_NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS permission not granted on Android 13+
        }
    }

    private fun showHighPriorityStatusNotification(
        context: Context,
        title: String,
        body: String
    ) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "acedex_beta_status"
        val notificationId = 4451

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (manager.getNotificationChannel(channelId) == null) {
                val channel = NotificationChannel(
                    channelId,
                    "Beta Program",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Official Beta Tester status notifications"
                    enableVibration(true)
                }
                manager.createNotificationChannel(channel)
            }
        }

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP) }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = launchIntent?.let {
            PendingIntent.getActivity(context, notificationId, it, flags)
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .apply { if (pendingIntent != null) setContentIntent(pendingIntent) }
            .setAutoCancel(true)
            .build()

        try {
            manager.notify(notificationId, notification)
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS permission not granted on Android 13+
        }
    }
}
