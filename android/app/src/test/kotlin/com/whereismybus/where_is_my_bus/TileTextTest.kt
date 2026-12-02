package com.whereismybus.where_is_my_bus

import org.junit.Assert.assertEquals
import org.junit.Test

class TileTextTest {
    private val fetched = 1_764_807_120_000L
    private val rows = listOf(
        WidgetRow("43009", "961", "To work", listOf(6, 14), listOf(true, false)),
        WidgetRow("43009", "173", "Bt Batok Int", listOf(9, null), listOf(false, false)),
    )
    private val snap = WidgetSnapshot(fetched, rows)

    @Test
    fun tileSubtitleShowsTimeAndAge() {
        // Two minutes after the fetch: 6 → 4 min, data 2 min old.
        assertEquals("961 · 4 min (2 min ago)", TileText.subtitle(snap, null, fetched + 120_000L))
    }

    @Test
    fun chosenFavouriteAndScheduled() {
        assertEquals("173 · 9 min sched (just now)", TileText.subtitle(snap, "43009_173", fetched + 20_000L))
        // An unknown choice falls back to the first saved bus.
        assertEquals("961 · 6 min (just now)", TileText.subtitle(snap, "nope", fetched))
    }

    @Test
    fun openAppWhenNoData() {
        assertEquals("Open app", TileText.subtitle(null, null, fetched))
        assertEquals("Open app", TileText.subtitle(WidgetSnapshot(fetched, emptyList()), null, fetched))
        val none = WidgetRow("1", "2", "t", listOf(null, null), listOf(false, false))
        assertEquals("2 · no bus (just now)", TileText.subtitle(WidgetSnapshot(fetched, listOf(none)), null, fetched))
    }

    @Test
    fun rowForTheTile() {
        assertEquals("43009", TileText.row(snap, "43009_173")!!.busStopCode)
        assertEquals("961", TileText.row(snap, null)!!.serviceNo)
    }
}
