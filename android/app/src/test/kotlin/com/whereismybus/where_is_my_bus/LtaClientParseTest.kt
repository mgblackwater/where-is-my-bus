package com.whereismybus.where_is_my_bus

import java.io.File
import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LtaClientParseTest {
    private fun resource(name: String) =
        javaClass.classLoader!!.getResource(name)!!.readText()

    @Test
    fun parsesARecordedResponseWithTheLiveRule() {
        val buses = LtaClient.parse(resource("bus_arrival_sample.json"), "961")
        assertEquals(2, buses.size)
        assertTrue(buses[0].live)
        // Monitored 0 at 0.0,0.0: scheduled.
        assertFalse(buses[1].live)
        assertTrue(buses[0].estimatedArrivalMs < buses[1].estimatedArrivalMs)
    }

    @Test
    fun otherServiceAndMissingService() {
        assertEquals(1, LtaClient.parse(resource("bus_arrival_sample.json"), "173").size)
        assertEquals(0, LtaClient.parse(resource("bus_arrival_sample.json"), "999").size)
        assertEquals(0, LtaClient.parse("garbage", "961").size)
    }

    /** test/fixtures/arrival_rule_cases.json is shared with Dart and Swift. */
    @Test
    fun kotlinParserMatchesTheDartRule() {
        val cases = JSONArray(File("../../test/fixtures/arrival_rule_cases.json").readText())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val live = ArrivalRule.isLive(c.opt("Monitored"), c.opt("Latitude"), c.opt("Longitude"))
            assertEquals(c.getString("note"), c.getBoolean("live"), live)
        }
    }

    @Test
    fun minutesLikeDart() {
        assertEquals(0, LtaClient.minutes(1_000L, 2_000L))
        assertEquals(2, LtaClient.minutes(1_000L + 150_000L, 1_000L))
        assertEquals(1, LtaClient.minutes(1_000L + 60_000L, 1_000L))
    }

    @Test
    fun rowForAFavourite() {
        val now = 1_000_000L
        val row = LtaClient.row(
            WidgetFavourite("43009", "961", "To work"),
            listOf(LtaClient.Bus(now + 4 * 60_000L + 20_000L, true)),
            now,
        )
        assertEquals(listOf(4, null), row.minutes)
        assertEquals(listOf(true, false), row.live)
    }
}
