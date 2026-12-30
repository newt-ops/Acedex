package com.aymen.acedex.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Lightweight native bridge exposing the EUEE tear-off calendar home widget
 * to Flutter without third-party dependencies.
 */
object CountdownWidgetPlugin {
    private const val CHANNEL = "com.aymen.acedex/countdown_widget"

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "syncTargetDate" -> {
                    val targetMs = call.argument<Number>("targetDateMs")?.toLong() ?: 0L
                    val label = call.argument<String>("label") ?: "EUEE"
                    EueeCountdownWidgetProvider.saveTargetAndRefresh(context, targetMs, label)
                    result.success(true)
                }

                "isPinSupported" -> {
                    result.success(isPinSupported(context))
                }

                "isWidgetAdded" -> {
                    result.success(isWidgetAdded(context))
                }

                "requestPinWidget" -> {
                    result.success(requestPinWidget(context))
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun isWidgetAdded(context: Context): Boolean {
        return try {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val provider = ComponentName(context, EueeCountdownWidgetProvider::class.java)
            appWidgetManager.getAppWidgetIds(provider).isNotEmpty()
        } catch (_: Exception) {
            false
        }
    }

    private fun isPinSupported(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val appWidgetManager = AppWidgetManager.getInstance(context)
        return appWidgetManager.isRequestPinAppWidgetSupported
    }

    private fun requestPinWidget(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            if (!appWidgetManager.isRequestPinAppWidgetSupported) {
                return false
            }
            val provider = ComponentName(context, EueeCountdownWidgetProvider::class.java)
            appWidgetManager.requestPinAppWidget(provider, null, null)
        } catch (_: Exception) {
            false
        }
    }
}
