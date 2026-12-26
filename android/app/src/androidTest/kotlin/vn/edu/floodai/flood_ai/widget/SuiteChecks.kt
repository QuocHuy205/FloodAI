package vn.edu.floodai.flood_ai.widget

import android.content.Context
import android.os.Bundle
import androidx.work.WorkManager
import java.util.concurrent.TimeUnit
import org.json.JSONArray
import org.json.JSONObject

/** Only for an offline emulator capture session, protected by the probe's backup. */
internal object SuiteChecks {
    private val store = WeatherWidgetStore
    private const val zone = "Asia/Ho_Chi_Minh"
    private fun iso(ms: Long) = clock(ms, "GMT", "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'")
    private fun area(id: Int, name: String) = JSONObject().put("id", id).put("name", name)
        .put("code", "qa_$id").put("level", "PROVINCE").put("weatherLatitude", 16.0).put("weatherLongitude", 108.0)

    private fun station(code: String, name: String) = JSONObject()
        .put("code", code).put("name", name).put("basinCode", "qa_basin")
        .put("status", "ACTIVE").put("provider", "GLOFAS").put("modelVersion", "qa")
        .put("gridVerificationStatus", "VERIFIED").put("thresholdStatus", "AVAILABLE")
        .put("riverBranchCode", "qa_river").put("availableCapabilities", JSONArray().put("GLOFAS_DIRECT"))

    private fun checkRiver(context: Context, code: String, now: Long, action: String) {
        val key = RequestKey(Source.RIVER, code)
        val edit = store.prefs(context).edit().remove(key.key).remove(key.failure)
        if (action == "suite-empty") edit.putBoolean(key.failure, true)
        check(edit.commit())
        if (action == "suite-empty" || action == "suite-loading") return
        val missing = action == "suite-gaps"
        val days = JSONArray()
        val first = WeatherWidgetApi.parseTimestamp("2026-12-29T00:00:00Z")
        for (i in 0..6) {
            if (missing && i == 2) continue
            val amount = when {
                missing && i == 4 -> JSONObject.NULL
                missing && i == 1 -> 0
                else -> listOf(413.5, 516.6, 493.8, 342.9, 368.3, 246.5, 170.7)[i]
            }
            days.put(JSONObject().put("targetDateUtc", clock(first + i * 24 * HOUR_MS, "GMT", "yyyy-MM-dd"))
                .put("dischargeM3s", amount))
        }
        val raw = JSONObject().put("dischargeUnit", "m3/s").put("isOfficialFloodWarning", false)
            .put("dayBasis", "GMT_PROVIDER_DAILY_LABEL").put("stationCode", code).put("basinCode", "qa_basin")
            .put("fetchedAt", iso(now)).put("dailyForecasts", days)
            .put("dataQuality", JSONObject().put("isStale", action == "suite-stale"))
            .put("summary", JSONObject().put("trend", "FALLING").put("peakDateUtc", if (missing) "2026-12-29" else "2026-12-30"))
        val data = riverSnapshot(raw)
        val window = riverWindow(data)
        check(window.size == 7 && window[3].date == "2027-01-01" && window.last().label == "04/01")
        if (missing) {
            check(riverSegments(window) == listOf(0..1, 3..3, 5..6))
            check(window[1].value == 0.0 && window[4].value == null)
        }
        check(runCatching { riverSnapshot(JSONObject(raw.toString()).put("dischargeUnit", "m")) }.isFailure)
        check(store.write(context, key, data))
        check(!store.write(context, key, JSONObject(data.toString()).put("fetchedAtMs", now - 1)))
    }

    fun run(context: Context, action: String, result: Bundle) {
        val now = System.currentTimeMillis()
        val base = now / HOUR_MS * HOUR_MS
        val stale = action == "suite-stale"
        val empty = action == "suite-empty" || action == "suite-loading"
        val missing = action == "suite-gaps"
        val long = action == "suite-long"
        val cities = listOf(area(901, "Huế"), area(902, "Đà Nẵng"))
        store.saveCatalog(context, "areas", cities)
        store.rememberArea(context, cities.last())
        val points = listOf(station("qa_nong_son", "Nông Sơn"), station("qa_thanh_my", "Thạnh Mỹ"))
        val hidden = station("qa_hidden", "Không hỗ trợ").put("availableCapabilities", JSONArray())
        check(points.all(::supportedPoint) && !supportedPoint(hidden))
        store.saveCatalog(context, "points", points + hidden)
        points.forEach { checkRiver(context, it.getString("code"), now, action) }
        val widgets = WeatherWidget.activeIds(context)
        check(widgets.isNotEmpty())
        val names = mutableListOf<String>()
        for (id in widgets) {
            val kind = requireNotNull(WidgetKind.forId(context, id))
            val size = WidgetLayout.read(context, id)
            names.add("$id $kind $size")
            if (kind == WidgetKind.RIVER) {
                store.select(context, id, JSONObject(points.first().toString()).apply {
                    if (long) put("name", "Sông Vu Gia – Thượng nguồn Thạnh Mỹ")
                })
                continue
            }
            val city = if (size.wide) cities[1] else cities[0]
            store.select(context, id, JSONObject(city.toString()).apply {
                if (long) put("name", "Thành phố Bà Rịa – Vũng Tàu")
            })
        }
        for (city in cities) {
            val target = city.getString("id")
            val current = RequestKey(Source.CURRENT, target)
            val hourly = RequestKey(Source.HOURLY, target)
            val prefs = store.prefs(context).edit()
            for (key in listOf(current, hourly)) {
                prefs.remove(key.key).remove(key.failure)
                if (action == "suite-empty") prefs.putBoolean(key.failure, true)
            }
            check(prefs.commit())
            if (empty) continue
            val fetchedAt = now - if (stale) 3 * HOUR_MS else 0L
            val snapshot = weatherSnapshot(JSONObject().put("areaId", target.toInt())
                .put("fetchedAtMs", fetchedAt).put("timeZone", zone)
                .put("temperatureC", if (target == "901") 24 else 28)
                .put("apparentTemperatureC", 30).put("weatherCode", if (target == "901") 51 else 2).put("isDay", true))
            check(store.write(context, current, snapshot))
            val hours = JSONArray()
            for (i in 1..8) {
                if (missing && i == 3) continue
                hours.put(JSONObject().put("validAt", iso(base + i * HOUR_MS))
                    .put("weatherCode", listOf(2, 3, 51, 80, 3, 61, 61, 2)[i-1])
                    .put("temperatureC", 29 - i / 2)
                    .put("precipitationProbabilityPercent", if (missing && i == 4) null else listOf(10, 0, 30, 55, 85, 60, 35, 5)[i-1])
                    .put("precipitationMm", if (i == 5) 1.2 else 0))
            }
            val data = forecastSnapshot(JSONObject().put("areaId", target.toInt()).put("timeZone", zone)
                .put("hourly", hours).put("fetchedAt", iso(fetchedAt))
                .put("daily", JSONArray().put(JSONObject().put("date", clock(now, zone, "yyyy-MM-dd"))
                    .put("minTemperatureC", 24).put("maxTemperatureC", 31))))
            check(store.write(context, hourly, data))
            check(!store.write(context, hourly, JSONObject(data.toString()).put("fetchedAtMs", fetchedAt - 1)))
            check(store.read(context, hourly)?.getLong("fetchedAtMs") == fetchedAt)
            val slots = forecastHours(data, base + 1, false, 4)
            check(slots.first().end == base + HOUR_MS && slots[1].chance == 0.0)
            val full = forecastHours(data, base + 1, true, 6)
            check(full.first().start == base + HOUR_MS && full.last().end == base + 7 * HOUR_MS)
            check(forecastHours(data, base, true, 6).first().start == base)
            check(peakHour(full)?.start == base + 4 * HOUR_MS)
            check(peakHour(full.take(1))?.chance == 0.0)
            check(peakHour(List(6) { HourSlot(base, null) }) == null)
            val groups = (WeatherWidget.requests(WidgetKind.WEATHER, city, true) +
                WeatherWidget.requests(WidgetKind.RAIN, city, true)).distinct()
            check(groups.size == 2 && groups.count { it.source == Source.HOURLY } == 1)
            if (missing) check(slots[2].value == null && slots[3].chance == null)
        }
        if (action == "suite-shared") {
            val plan = WeatherWidget.plan(context)
            val shared = plan.entries.single { it.key.source == Source.HOURLY && it.value.size >= 2 }
            val previous = requireNotNull(store.read(context, shared.key))
            store.markFailure(context, shared.key, previous.getLong("fetchedAtMs"))
            var calls = 0
            check(WeatherWidgetWorker.refresh(context, plan, { false }) { key ->
                check(key == shared.key)
                calls++
                throw java.io.IOException("HTTP 502")
            })
            check(calls == 1 && store.failed(context, shared.key))
            check(store.read(context, shared.key).toString() == previous.toString())
            result.putString("shared", "1 request for ${shared.value.size} widgets, HTTP 502 snapshot retained")
        }
        if (action == "suite-errors") {
            val plan = WeatherWidget.plan(context)
            check(plan.keys.map { it.source }.toSet() == Source.entries.toSet())
            val saved = plan.keys.associateWith { requireNotNull(store.read(context, it)) }
            for ((key, snapshot) in saved) {
                val time = snapshot.getLong("fetchedAtMs")
                store.markFailure(context, key, time - 1)
                check(!store.failed(context, key))
                store.markFailure(context, key, time)
            }
            for (status in listOf("HTTP 502", "timeout")) {
                val seen = mutableSetOf<RequestKey>()
                check(WeatherWidgetWorker.refresh(context, plan, { false }) { key ->
                    check(seen.add(key))
                    if (status == "timeout") throw java.net.SocketTimeoutException()
                    throw java.io.IOException(status)
                })
                check(seen == plan.keys)
                for ((key, value) in saved) {
                    check(store.failed(context, key) && store.read(context, key).toString() == value.toString())
                }
            }
            check(!WeatherWidget.publish(context, "https://other.invalid", JSONObject()))
            result.putString("failures", "502 + timeout: ${plan.size} unique keys retained, old error and other origin ignored")
        }
        if (action == "suite-schedule") {
            val work = WorkManager.getInstance(context)
            fun count(name: String) = work.getWorkInfosForUniqueWork("floodai.widget.refresh.$name")
                .get(12, TimeUnit.SECONDS).count { !it.state.isFinished }
            val provider = FloodWidgetProvider()
            val before = widgets.associateWith { requireNotNull(store.target(context, it)) }
            try {
                repeat(3) { WeatherWidget.schedule(context, immediate = false) }
                check(count("periodic") == 1)
                // Simulate the host callbacks without removing a user's launcher item.
                provider.onDeleted(context, widgets.dropLast(1).toIntArray())
                check(count("periodic") == 1)
                provider.onDeleted(context, intArrayOf(widgets.last()))
                check(count("periodic") == 0 && count("once") == 0)
            } finally {
                before.forEach { (id, target) -> store.select(context, id, target) }
                WeatherWidget.schedule(context, immediate = false)
            }
            check(count("periodic") == 1)
            result.putString("work", "Periodic counts 1 -> 1 -> 0 -> 1, last deletion also cancelled one-time work")
        }
        // Wait for apply() writes before Instrumentation.finish() terminates the process.
        check(store.prefs(context).edit().commit())
        result.putString("checks", "snapshot ordering, time slots, null/zero OK. $names")
    }
}
