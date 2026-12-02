package com.whereismybus.where_is_my_bus

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.net.Uri
import android.os.Bundle
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Home-screen widget (spec F7, Android): the app's saved buses with their
 * next 2 times, live or scheduled, from the snapshot the app writes. Times
 * grey out after 5 minutes with "Tap ↻ for live times"; it never shows old
 * times as current. Rows open the stop in the app.
 */
class BusWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        render(context, manager, id)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.schedulePeriodic(context)
    }

    override fun onDisabled(context: Context) {
        WidgetRefreshWorker.cancelPeriodic(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) WidgetRefreshWorker.refreshNow(context)
    }

    companion object {
        const val ACTION_REFRESH = "com.whereismybus.where_is_my_bus.REFRESH_WIDGET"

        private val rowIds = listOf(R.id.row_1, R.id.row_2, R.id.row_3, R.id.row_4)
        private val badgeIds = listOf(R.id.badge_1, R.id.badge_2, R.id.badge_3, R.id.badge_4)
        private val titleIds = listOf(R.id.title_1, R.id.title_2, R.id.title_3, R.id.title_4)
        private val timeIds = listOf(R.id.times_1, R.id.times_2, R.id.times_3, R.id.times_4)

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, BusWidgetProvider::class.java))
            for (id in ids) render(context, manager, id)
        }

        fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val prefs = HomeWidgetPlugin.getData(context)
            val snapshot = SnapshotParser.parse(prefs.getString(SnapshotParser.SNAPSHOT_KEY, null))
            val options = manager.getAppWidgetOptions(id)
            val rows = WidgetText.rowsFor(
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110),
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110),
            )
            val now = System.currentTimeMillis()
            val views = RemoteViews(context.packageName, R.layout.bus_widget)

            val shown = snapshot?.rows?.take(rows).orEmpty()
            val empty = shown.isEmpty()
            views.setViewVisibility(R.id.empty, if (empty) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.spacer, if (empty) View.GONE else View.VISIBLE)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("whereismybus://home?homeWidget")),
            )

            val stale = snapshot?.isStale(now) ?: true
            val muted = ContextCompat.getColor(context, R.color.widget_muted)
            val greyed = ContextCompat.getColor(context, R.color.widget_stale)
            for (i in 0 until 4) {
                val row = shown.getOrNull(i)
                views.setViewVisibility(rowIds[i], if (row == null) View.GONE else View.VISIBLE)
                if (row == null || snapshot == null) continue
                views.setTextViewText(badgeIds[i], row.serviceNo)
                views.setTextViewText(titleIds[i], row.title)
                views.setTextViewText(timeIds[i], timesText(snapshot, row, now, stale, muted, greyed))
                views.setOnClickPendingIntent(
                    rowIds[i],
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("whereismybus://stop/${row.busStopCode}?homeWidget"),
                    ),
                )
            }

            views.setTextViewText(
                R.id.footer,
                if (snapshot == null || empty) "" else WidgetText.footer(snapshot, now, context.getString(R.string.widget_stale)),
            )
            views.setTextColor(R.id.footer, if (stale && !empty) ContextCompat.getColor(context, android.R.color.holo_orange_dark) else muted)

            val refresh = Intent(context, BusWidgetProvider::class.java).setAction(ACTION_REFRESH)
            views.setOnClickPendingIntent(
                R.id.refresh,
                android.app.PendingIntent.getBroadcast(
                    context,
                    0,
                    refresh,
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            manager.updateAppWidget(id, views)
        }

        /** Live times bold; scheduled ones plain and grey; all grey when stale. */
        private fun timesText(
            snapshot: WidgetSnapshot,
            row: WidgetRow,
            now: Long,
            stale: Boolean,
            muted: Int,
            greyed: Int,
        ): CharSequence {
            val out = SpannableStringBuilder()
            for ((i, t) in WidgetText.times(snapshot, row, now).withIndex()) {
                if (i > 0) out.append("  ·  ")
                val start = out.length
                out.append(t.text)
                val end = out.length
                when {
                    stale -> out.setSpan(ForegroundColorSpan(greyed), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    t.live -> out.setSpan(StyleSpan(Typeface.BOLD), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    else -> out.setSpan(ForegroundColorSpan(muted), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                }
            }
            return out
        }
    }
}
