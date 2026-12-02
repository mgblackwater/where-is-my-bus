package com.whereismybus.where_is_my_bus

import org.json.JSONArray
import org.json.JSONObject

/**
 * The widget data the Flutter app writes (lib/core/widget_snapshot.dart,
 * lib/services/widget_service.dart). Same JSON as ios/Shared/SnapshotParser.swift.
 */
data class WidgetRow(
    val busStopCode: String,
    val serviceNo: String,
    val title: String,
    /** Minutes to the next 2 buses at fetch time; null means no bus. */
    val minutes: List<Int?>,
    val live: List<Boolean>,
)

data class WidgetSnapshot(val fetchedAtMs: Long, val rows: List<WidgetRow>) {
    /** lib/core/constants.dart kWidgetStaleAfter (5 min). */
    fun isStale(nowMs: Long) = nowMs - fetchedAtMs > STALE_AFTER_MS

    /** Minutes still to go at [nowMs], counting down from the fetch time. */
    fun minutesAt(row: WidgetRow, index: Int, nowMs: Long): Int? {
        val m = row.minutes.getOrNull(index) ?: return null
        val elapsed = ((nowMs - fetchedAtMs) / 60_000L).toInt()
        return maxOf(0, m - elapsed)
    }

    companion object {
        const val STALE_AFTER_MS = 5 * 60_000L
    }
}

data class WidgetFavourite(val busStopCode: String, val serviceNo: String, val title: String)

object SnapshotParser {
    const val SNAPSHOT_KEY = "snapshot"
    const val FAVOURITES_KEY = "favourites"
    const val API_KEY_KEY = "lta_api_key"

    fun parse(json: String?): WidgetSnapshot? {
        if (json == null) return null
        return try {
            val o = JSONObject(json)
            val rows = o.getJSONArray("rows")
            WidgetSnapshot(
                fetchedAtMs = o.getLong("fetchedAt"),
                rows = (0 until rows.length()).map { i ->
                    val r = rows.getJSONObject(i)
                    val minutes = r.getJSONArray("minutes")
                    val live = r.getJSONArray("live")
                    WidgetRow(
                        busStopCode = r.getString("busStopCode"),
                        serviceNo = r.getString("serviceNo"),
                        title = r.getString("title"),
                        minutes = (0 until minutes.length()).map { j ->
                            if (minutes.isNull(j)) null else minutes.getInt(j)
                        },
                        live = (0 until live.length()).map { j -> live.getBoolean(j) },
                    )
                },
            )
        } catch (e: Exception) {
            null
        }
    }

    fun toJson(s: WidgetSnapshot): String {
        val rows = JSONArray()
        for (r in s.rows) {
            rows.put(
                JSONObject()
                    .put("busStopCode", r.busStopCode)
                    .put("serviceNo", r.serviceNo)
                    .put("title", r.title)
                    .put("minutes", JSONArray().apply { r.minutes.forEach { put(it ?: JSONObject.NULL) } })
                    .put("live", JSONArray().apply { r.live.forEach { put(it) } }),
            )
        }
        return JSONObject().put("fetchedAt", s.fetchedAtMs).put("rows", rows).toString()
    }

    fun parseFavourites(json: String?): List<WidgetFavourite> {
        if (json == null) return emptyList()
        return try {
            val a = JSONArray(json)
            (0 until a.length()).map { i ->
                val f = a.getJSONObject(i)
                WidgetFavourite(f.getString("busStopCode"), f.getString("serviceNo"), f.getString("title"))
            }
        } catch (e: Exception) {
            emptyList()
        }
    }
}

/**
 * The honest-ETA rule from lib/models/bus_arrival.dart: live only when LTA
 * says Monitored == 1 and the bus has a real position (not empty or 0).
 */
object ArrivalRule {
    private fun number(v: Any?): Double? = when (v) {
        is Number -> v.toDouble()
        is String -> v.trim().toDoubleOrNull()
        else -> null
    }

    fun coordinate(v: Any?): Double? {
        val n = number(v) ?: return null
        return if (n == 0.0 || n.isNaN()) null else n
    }

    fun isLive(monitored: Any?, latitude: Any?, longitude: Any?): Boolean =
        number(monitored)?.toInt() == 1 && coordinate(latitude) != null && coordinate(longitude) != null
}
