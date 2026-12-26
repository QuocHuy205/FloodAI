package vn.edu.floodai.flood_ai.widget

import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

internal const val HOUR_MS = 3600000L
internal val vi = Locale.forLanguageTag("vi-VN")

internal fun JSONObject.number(field: String): Double? =
    (opt(field) as? Number)?.toDouble()?.takeIf { it.isFinite() }

internal fun clock(ms: Long, zone: String, pattern: String) =
    SimpleDateFormat(pattern, vi).apply { timeZone = TimeZone.getTimeZone(zone) }.format(Date(ms))

internal data class HourSlot(val end: Long, val value: JSONObject?) {
    val chance get() = value?.number("precipitationProbabilityPercent")?.takeIf { it in 0.0..100.0 }
    val start get() = end - HOUR_MS
}

// validAt is the END of the preceding hour. Keep the slots, even across a missing record.
internal fun forecastHours(data: JSONObject, now: Long, fullHours: Boolean, count: Int): List<HourSlot> {
    val hours = data.getJSONArray("hourly")
    val byEnd = (0 until hours.length()).map { hours.getJSONObject(it) }.associateBy { it.getLong("end") }
    val calendar = Calendar.getInstance(TimeZone.getTimeZone(data.getString("timeZone"))).apply {
        timeInMillis = now
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }
    val floor = calendar.timeInMillis
    val first = floor + if (fullHours && now > floor) 2 * HOUR_MS else HOUR_MS
    return List(count) { index ->
        val end = first + index * HOUR_MS
        HourSlot(end, byEnd[end])
    }
}

internal fun forecastSnapshot(raw: JSONObject): JSONObject {
    val hours = raw.getJSONArray("hourly")
    val projected = JSONArray()
    val ends = mutableSetOf<Long>()
    for (i in 0 until hours.length()) {
        val item = hours.getJSONObject(i)
        val end = WeatherWidgetApi.parseTimestamp(item.getString("validAt"))
        require(ends.add(end))
        projected.put(JSONObject().put("end", end)
            .put("temperatureC", item.number("temperatureC"))
            .put("weatherCode", item.number("weatherCode")?.toInt())
            .put("precipitationMm", item.number("precipitationMm")?.takeIf { it >= 0 })
            .put("precipitationProbabilityPercent", item.number("precipitationProbabilityPercent")?.takeIf { it in 0.0..100.0 }))
    }
    val zone = raw.getString("timeZone")
    require(zone.isNotBlank() && raw.getLong("areaId") > 0)
    return JSONObject().put("areaId", raw.getLong("areaId")).put("timeZone", zone)
        .put("fetchedAtMs", WeatherWidgetApi.parseTimestamp(raw.getString("fetchedAt")))
        .put("isStale", raw.optBoolean("isStale")).put("hourly", projected)
        .put("daily", raw.optJSONArray("daily") ?: JSONArray())
}

internal enum class Source(val cache: String) {
    CURRENT("weather.current"), HOURLY("weather.forecast"), RIVER("flow.forecast")
}

internal data class RequestKey(val source: Source, val target: String) {
    val key get() = "${WeatherWidgetStore.origin}|${source.cache}|$target"
    val failure get() = if (source == Source.CURRENT) "${WeatherWidgetStore.origin}|weather.failure|$target"
        else "$key|failed"
}

internal fun isOld(snapshot: JSONObject, failed: Boolean, now: Long) =
    failed || snapshot.optBoolean("isStale") || now - snapshot.getLong("fetchedAtMs") > 2 * HOUR_MS
