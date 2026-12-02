package com.whereismybus.where_is_my_bus

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Fetches fresh times for the widget with the key and saved buses the app
 * copied into private SharedPreferences. A failed fetch keeps the old
 * snapshot, which then greys out by itself.
 */
class WidgetRefreshWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        val prefs = HomeWidgetPlugin.getData(applicationContext)
        val key = prefs.getString(SnapshotParser.API_KEY_KEY, null)
        val favourites = SnapshotParser.parseFavourites(prefs.getString(SnapshotParser.FAVOURITES_KEY, null))
        if (!key.isNullOrEmpty() && favourites.isNotEmpty()) {
            try {
                val fresh = withContext(Dispatchers.IO) { LtaClient(key).snapshot(favourites) }
                prefs.edit().putString(SnapshotParser.SNAPSHOT_KEY, SnapshotParser.toJson(fresh)).commit()
            } catch (e: Exception) {
                // Keep the old snapshot; it shows its age.
            }
        }
        BusWidgetProvider.updateAll(applicationContext)
        NextBusTileService.requestUpdate(applicationContext)
        return Result.success()
    }

    companion object {
        private const val PERIODIC = "bus_widget_refresh"
        private const val NOW = "bus_widget_refresh_now"

        private val network = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

        /** Every 15 min while any widget exists (Android decides the real rate). */
        fun schedulePeriodic(context: Context) {
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                PERIODIC,
                ExistingPeriodicWorkPolicy.KEEP,
                PeriodicWorkRequestBuilder<WidgetRefreshWorker>(15, TimeUnit.MINUTES).setConstraints(network).build(),
            )
        }

        fun cancelPeriodic(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(PERIODIC)
        }

        /** ↻ on the widget. */
        fun refreshNow(context: Context) {
            WorkManager.getInstance(context).enqueueUniqueWork(
                NOW,
                ExistingWorkPolicy.REPLACE,
                OneTimeWorkRequestBuilder<WidgetRefreshWorker>().setConstraints(network).build(),
            )
        }
    }
}
