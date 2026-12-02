package com.whereismybus.where_is_my_bus

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Reads the same fixture the Dart and Swift tests read (test/fixtures). */
class SnapshotParserTest {
    private fun fixture(name: String) = File("../../test/fixtures/$name").readText()

    @Test
    fun readsTheDartSnapshotJson() {
        val snap = SnapshotParser.parse(fixture("widget_snapshot.json"))!!
        assertEquals(1_764_807_120_000L, snap.fetchedAtMs)
        assertEquals(2, snap.rows.size)
        val row = snap.rows[0]
        assertEquals("44229", row.busStopCode)
        assertEquals("961M", row.serviceNo)
        assertEquals("Home", row.title)
        assertEquals(listOf(3, null), row.minutes)
        assertEquals(listOf(true, false), row.live)
    }

    @Test
    fun roundTrips() {
        val snap = SnapshotParser.parse(fixture("widget_snapshot.json"))!!
        assertEquals(snap, SnapshotParser.parse(SnapshotParser.toJson(snap)))
    }

    @Test
    fun badJsonIsNull() {
        assertNull(SnapshotParser.parse(null))
        assertNull(SnapshotParser.parse("not json"))
    }

    @Test
    fun staleAfterFiveMinutes() {
        val snap = WidgetSnapshot(fetchedAtMs = 1_000_000L, rows = emptyList())
        assertFalse(snap.isStale(1_000_000L + 300_000L))
        assertTrue(snap.isStale(1_000_000L + 300_001L))
    }

    @Test
    fun countsDownFromTheFetchTime() {
        val row = WidgetRow("1", "2", "t", listOf(3, null), listOf(true, false))
        val snap = WidgetSnapshot(1_000_000L, listOf(row))
        assertEquals(1, snap.minutesAt(row, 0, 1_000_000L + 120_000L))
        assertEquals(0, snap.minutesAt(row, 0, 1_000_000L + 600_000L))
        assertNull(snap.minutesAt(row, 1, 1_000_000L))
    }

    @Test
    fun favouritesListFromDart() {
        val favs = SnapshotParser.parseFavourites(
            """[{"busStopCode":"43009","serviceNo":"961","title":"To work"}]""",
        )
        assertEquals(listOf(WidgetFavourite("43009", "961", "To work")), favs)
        assertEquals(emptyList<WidgetFavourite>(), SnapshotParser.parseFavourites(null))
    }
}
