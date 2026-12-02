package com.whereismybus.where_is_my_bus

import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.OffsetDateTime
import org.json.JSONObject

/**
 * Bus arrivals from LTA DataMall for the widget, with the same endpoint and
 * live rule as the app. The key is copied into private SharedPreferences by
 * the app at runtime; it is never logged.
 */
class LtaClient(private val apiKey: String) {
    data class Bus(val estimatedArrivalMs: Long, val live: Boolean)

    fun arrivals(stop: String, service: String): List<Bus> {
        val url = URL(
            "$BASE?BusStopCode=${URLEncoder.encode(stop, "UTF-8")}" +
                "&ServiceNo=${URLEncoder.encode(service, "UTF-8")}",
        )
        val c = url.openConnection() as HttpURLConnection
        try {
            c.connectTimeout = 10_000
            c.readTimeout = 10_000
            c.setRequestProperty("AccountKey", apiKey)
            c.setRequestProperty("accept", "application/json")
            if (c.responseCode != 200) throw java.io.IOException("LTA ${c.responseCode}")
            return parse(c.inputStream.bufferedReader().use { it.readText() }, service)
        } finally {
            c.disconnect()
        }
    }

    /**
     * A fresh snapshot for the first 4 favourites. Throws if any fetch fails,
     * so the caller keeps the old snapshot, which then goes stale honestly.
     */
    fun snapshot(favourites: List<WidgetFavourite>, nowMs: Long = System.currentTimeMillis()): WidgetSnapshot =
        WidgetSnapshot(
            fetchedAtMs = nowMs,
            rows = favourites.take(4).map { row(it, arrivals(it.busStopCode, it.serviceNo), nowMs) },
        )

    companion object {
        const val BASE = "https://datamall2.mytransport.sg/ltaodataservice/v3/BusArrival"

        fun parse(json: String, service: String): List<Bus> = try {
            val services = JSONObject(json).getJSONArray("Services")
            val match = (0 until services.length())
                .map { services.getJSONObject(it) }
                .firstOrNull { it.optString("ServiceNo") == service }
            if (match == null) {
                emptyList()
            } else {
                listOf("NextBus", "NextBus2", "NextBus3").mapNotNull { key ->
                    val b = match.optJSONObject(key) ?: return@mapNotNull null
                    val time = b.optString("EstimatedArrival")
                    if (time.isEmpty()) return@mapNotNull null
                    val ms = try {
                        OffsetDateTime.parse(time).toInstant().toEpochMilli()
                    } catch (e: Exception) {
                        return@mapNotNull null
                    }
                    Bus(ms, ArrivalRule.isLive(b.opt("Monitored"), b.opt("Latitude"), b.opt("Longitude")))
                }
            }
        } catch (e: Exception) {
            emptyList()
        }

        /** Same rounding as ArrivalInfo.minutesAway in Dart. */
        fun minutes(etaMs: Long, nowMs: Long): Int {
            val s = (etaMs - nowMs) / 1000
            return if (s <= 0) 0 else ((s + 1) / 60).toInt()
        }

        fun row(fav: WidgetFavourite, buses: List<Bus>, nowMs: Long): WidgetRow {
            val next = buses.take(2)
            return WidgetRow(
                busStopCode = fav.busStopCode,
                serviceNo = fav.serviceNo,
                title = fav.title,
                minutes = (0 until 2).map { i -> next.getOrNull(i)?.let { minutes(it.estimatedArrivalMs, nowMs) } },
                live = (0 until 2).map { i -> next.getOrNull(i)?.live ?: false },
            )
        }
    }
}
