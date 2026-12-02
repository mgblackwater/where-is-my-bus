package com.whereismybus.where_is_my_bus

/** The quick-settings tile's subtitle, kept free of Android for JVM tests. */
object TileText {
    /** The chosen saved bus (`stop_service`), else the first. */
    fun row(snapshot: WidgetSnapshot?, favouriteKey: String?): WidgetRow? {
        val rows = snapshot?.rows.orEmpty()
        return rows.firstOrNull { "${it.busStopCode}_${it.serviceNo}" == favouriteKey } ?: rows.firstOrNull()
    }

    /** "961 · 4 min (2 min ago)", "Open app" when there is nothing to show. */
    fun subtitle(snapshot: WidgetSnapshot?, favouriteKey: String?, nowMs: Long): String {
        val r = row(snapshot, favouriteKey) ?: return "Open app"
        val s = snapshot!!
        val m = s.minutesAt(r, 0, nowMs)
        val time = when {
            m == null -> "no bus"
            m == 0 -> "Arr"
            else -> "$m min"
        } + if (m != null && r.live.getOrNull(0) != true) " sched" else ""
        val ageMin = ((nowMs - s.fetchedAtMs) / 60_000L).toInt()
        val age = if (ageMin < 1) "just now" else "$ageMin min ago"
        return "${r.serviceNo} · $time ($age)"
    }
}
