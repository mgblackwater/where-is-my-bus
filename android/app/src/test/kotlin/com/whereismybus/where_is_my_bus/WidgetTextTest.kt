package com.whereismybus.where_is_my_bus

import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetTextTest {
    private val fetched = 1_764_807_120_000L // 2026-12-04 08:12 SGT
    private val sg = ZoneId.of("Asia/Singapore")
    private val row = WidgetRow("43009", "961", "To work", listOf(4, 12), listOf(true, false))
    private val snap = WidgetSnapshot(fetched, listOf(row))

    @Test
    fun liveAndScheduledTimes() {
        assertEquals(
            listOf(WidgetText.Time("4 min", true), WidgetText.Time("12 min sched", false)),
            WidgetText.times(snap, row, fetched),
        )
        // Two minutes later the countdown has moved.
        assertEquals("2 min", WidgetText.times(snap, row, fetched + 120_000L)[0].text)
    }

    @Test
    fun arrivingAndNoBus() {
        val r = WidgetRow("1", "2", "t", listOf(0, null), listOf(true, false))
        val s = WidgetSnapshot(fetched, listOf(r))
        assertEquals(listOf(WidgetText.Time("Arr", true)), WidgetText.times(s, r, fetched))
        val none = WidgetRow("1", "2", "t", listOf(null, null), listOf(false, false))
        assertEquals(listOf(WidgetText.Time("–", false)), WidgetText.times(WidgetSnapshot(fetched, listOf(none)), none, fetched))
    }

    @Test
    fun footerSaysAsOfThenStale() {
        assertEquals("as of 08:12", WidgetText.footer(snap, fetched + 60_000L, "Tap ↻ for live times", sg))
        assertEquals("Tap ↻ for live times", WidgetText.footer(snap, fetched + 301_000L, "Tap ↻ for live times", sg))
    }

    @Test
    fun sizes() {
        assertEquals(1, WidgetText.rowsFor(110, 110))
        assertEquals(2, WidgetText.rowsFor(250, 110))
        assertEquals(4, WidgetText.rowsFor(250, 250))
    }
}
