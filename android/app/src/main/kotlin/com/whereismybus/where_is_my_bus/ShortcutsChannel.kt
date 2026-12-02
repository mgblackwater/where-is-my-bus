package com.whereismybus.where_is_my_bus

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Method channel "whereismybus/shortcuts": pin a saved bus to the home screen. */
object ShortcutsChannel {
    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "whereismybus/shortcuts").setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPin" -> {
                    val stop = call.argument<String>("stopCode")
                    val service = call.argument<String>("serviceNo")
                    val label = call.argument<String>("label")
                    if (stop == null || service == null || label == null) {
                        result.error("ARGS", "stopCode, serviceNo and label are needed", null)
                    } else {
                        result.success(requestPin(context, stop, service, label))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** False when the launcher can't pin shortcuts. */
    private fun requestPin(context: Context, stop: String, service: String, label: String): Boolean {
        if (!ShortcutManagerCompat.isRequestPinShortcutSupported(context)) return false
        val intent = Intent(context, MainActivity::class.java)
            .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
            .setData(Uri.parse("whereismybus://stop/$stop?homeWidget"))
        val info = ShortcutInfoCompat.Builder(context, "stop_${stop}_$service")
            .setShortLabel(label)
            .setLongLabel(label)
            .setIcon(IconCompat.createWithResource(context, R.drawable.bus_icon))
            .setIntent(intent)
            .build()
        return ShortcutManagerCompat.requestPinShortcut(context, info, null)
    }
}
