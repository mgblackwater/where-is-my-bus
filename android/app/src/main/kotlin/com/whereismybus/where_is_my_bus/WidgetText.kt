package com.whereismybus.where_is_my_bus

import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/** The widget's words, kept free of Android so JVM tests can check them. */
object WidgetText {
    data class Time(val text: String, val live: Boolean)

    /** The next 2 buses: "4 min", "12 min sched", "Arr", or "–". */
    fun times(snapshot: WidgetSnapshot, row: WidgetRow, nowMs: Long): List<Time> =
        (0 until 2).mapNotNull { i ->
            val m = snapshot.minutesAt(row, i, nowMs) ?: return@mapNotNull if (i == 0) Time("–", false) else null
            val live = row.live.getOrNull(i) ?: false
            Time((if (m == 0) "Arr" else "$m min") + if (live) "" else " sched", live)
        }

    /** "as of 08:12", or the stale message after 5 minutes. */
    fun footer(snapshot: WidgetSnapshot, nowMs: Long, staleText: String, zone: ZoneId = ZoneId.systemDefault()): String =
        if (snapshot.isStale(nowMs)) {
            staleText
        } else {
            "as of " + DateTimeFormatter.ofPattern("HH:mm").withZone(zone).format(Instant.ofEpochMilli(snapshot.fetchedAtMs))
        }

    /** How many rows fit: 2×2 → 1, 4×2 → 2, 4×4 → 4. */
    fun rowsFor(minWidthDp: Int, minHeightDp: Int): Int = when {
        minHeightDp >= 200 -> 4
        minWidthDp >= 200 -> 2
        else -> 1
    }
}
