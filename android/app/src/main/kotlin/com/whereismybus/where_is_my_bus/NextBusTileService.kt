package com.whereismybus.where_is_my_bus

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Quick-settings tile "Next bus" (spec F4, Android): its subtitle shows the
 * chosen saved bus from the widget snapshot, and tapping it opens that stop.
 */
class NextBusTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        render()
        // Freshen the times while the shade is open.
        WidgetRefreshWorker.refreshNow(applicationContext)
    }

    override fun onClick() {
        super.onClick()
        val row = currentRow()
        val uri = Uri.parse(
            if (row == null) "whereismybus://home?homeWidget" else "whereismybus://stop/${row.busStopCode}?homeWidget",
        )
        if (Build.VERSION.SDK_INT >= 34) {
            startActivityAndCollapse(HomeWidgetLaunchIntent.getActivity(this, MainActivity::class.java, uri))
        } else {
            @Suppress("DEPRECATION")
            @SuppressLint("StartActivityAndCollapseDeprecated")
            startActivityAndCollapse(
                Intent(this, MainActivity::class.java)
                    .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
                    .setData(uri)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }

    private fun currentRow(): WidgetRow? {
        val prefs = HomeWidgetPlugin.getData(this)
        return TileText.row(
            SnapshotParser.parse(prefs.getString(SnapshotParser.SNAPSHOT_KEY, null)),
            prefs.getString(CONTROL_FAVOURITE_KEY, null),
        )
    }

    private fun render() {
        val tile = qsTile ?: return
        val prefs = HomeWidgetPlugin.getData(this)
        val snapshot = SnapshotParser.parse(prefs.getString(SnapshotParser.SNAPSHOT_KEY, null))
        tile.label = "Next bus"
        tile.state = Tile.STATE_INACTIVE
        if (Build.VERSION.SDK_INT >= 29) {
            tile.subtitle = TileText.subtitle(
                snapshot,
                prefs.getString(CONTROL_FAVOURITE_KEY, null),
                System.currentTimeMillis(),
            )
        }
        tile.updateTile()
    }

    companion object {
        /** Settings → "Quick-settings tile bus" (shared with iOS's control). */
        const val CONTROL_FAVOURITE_KEY = "control_favourite"

        /** Ask the system to redraw the tile (after a widget refresh). */
        fun requestUpdate(context: Context) {
            try {
                requestListeningState(context, ComponentName(context, NextBusTileService::class.java))
            } catch (e: Exception) {
                // No tile added; nothing to update.
            }
        }
    }
}
