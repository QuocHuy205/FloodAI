package vn.edu.floodai.flood_ai.widget

import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import vn.edu.floodai.flood_ai.BuildConfig
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.text.SimpleDateFormat
import java.util.Locale
import org.json.JSONArray
import org.json.JSONObject

internal object WeatherWidgetStore {
    private const val STORE = "floodai.home_widgets.v1"
    const val pending = "pending"
    val origin = BuildConfig.WIDGET_API_ORIGIN.trimEnd('/')

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE)

    private fun configKey(id: Int) = "weather.id.$id"
    private val catalogKey get() = "$origin|weather.catalog"
    private fun failureKey(areaId: Long?) = "$origin|weather.failure|${areaId ?: "catalog"}"

    fun configure(context: Context, id: Int) {
        prefs(context).edit().putString(configKey(id), pending).commit()
    }

    fun config(context: Context, id: Int): String? =
        prefs(context).getString(configKey(id), null)

    fun target(context: Context, id: Int): JSONObject? = parse(config(context, id))
        ?.takeIf { it.optString("origin") == origin }
        ?.optJSONObject("area")

    fun cachedArea(context: Context): JSONObject? =
        parse(prefs(context).getString(catalogKey, null))

    @Synchronized
    fun rememberArea(context: Context, area: JSONObject) {
        prefs(context).edit().putString(catalogKey, area.toString())
            .remove(failureKey(null)).apply()
    }

    @Synchronized
    fun assign(context: Context, id: Int, area: JSONObject) {
        val config = config(context, id) ?: return
        if (config != pending && target(context, id) != null) return
        prefs(context).edit().putString(
            configKey(id),
            JSONObject().put("origin", origin).put("area", area).toString(),
        ).apply()
    }

    @Synchronized
    fun delete(context: Context, ids: IntArray) {
        val edit = prefs(context).edit()
        ids.forEach { edit.remove(configKey(it)) }
        edit.apply()
    }

    fun select(context: Context, id: Int, target: JSONObject) {
        prefs(context).edit().putString(configKey(id),
            JSONObject().put("origin", origin).put("area", target).toString()).apply()
    }

    fun catalog(context: Context, name: String): List<JSONObject> {
        val saved = prefs(context).getString("$origin|catalog.$name", null) ?: return emptyList()
        return runCatching {
            val rows = JSONArray(saved)
            (0 until rows.length()).map { rows.getJSONObject(it) }
        }.getOrDefault(emptyList())
    }

    fun saveCatalog(context: Context, name: String, rows: List<JSONObject>) {
        prefs(context).edit().putString("$origin|catalog.$name", JSONArray(rows).toString()).apply()
    }

    fun read(context: Context, request: RequestKey) = parse(prefs(context).getString(request.key, null))

    @Synchronized
    fun write(context: Context, request: RequestKey, snapshot: JSONObject): Boolean {
        val existing = read(context, request)
        val time = snapshot.getLong("fetchedAtMs")
        if (existing != null && (existing.getLong("fetchedAtMs") > time ||
            (existing.getLong("fetchedAtMs") == time && !existing.optBoolean("isStale") &&
                snapshot.optBoolean("isStale")))) return false
        prefs(context).edit().putString(request.key, snapshot.toString()).remove(request.failure).apply()
        return true
    }

    fun failed(context: Context, request: RequestKey) = prefs(context).getBoolean(request.failure, false)

    @Synchronized
    fun markFailure(context: Context, request: RequestKey, previous: Long?) {
        if (read(context, request)?.optLong("fetchedAtMs") == previous) {
            prefs(context).edit().putBoolean(request.failure, true).apply()
        }
    }

    fun catalogFailed(context: Context) = prefs(context).getBoolean(failureKey(null), false)

    fun markCatalogFailure(context: Context) {
        prefs(context).edit().putBoolean(failureKey(null), true).apply()
    }

    private fun parse(value: String?): JSONObject? = if (value == null || value == pending) null
        else runCatching { JSONObject(value) }.getOrNull()
}

internal object WeatherWidgetApi {
    const val areaName = "Đà Nẵng"

    fun findArea(): JSONObject {
        val query = Uri.Builder().appendQueryParameter("search", areaName)
            .appendQueryParameter("hasWeatherLocation", "true").build().encodedQuery
        val areas = JSONArray(get("/api/v1/areas?$query"))
        for (index in 0 until areas.length()) {
            val area = areas.getJSONObject(index)
            val name = area.getString("name")
            if ((name.equals(areaName, ignoreCase = true) ||
                    name.equals("Thành phố $areaName", ignoreCase = true)) &&
                area.getLong("id") > 0 && area.getString("code").isNotBlank() &&
                !area.isNull("weatherLatitude") && !area.isNull("weatherLongitude")
            ) {
                return area
            }
        }
        throw IOException("Configured area unavailable in the weather catalog")
    }

    fun current(areaId: Long): JSONObject {
        val response = JSONObject(get("/api/v1/weather/current?areaId=$areaId"))
        require(response.getLong("areaId") == areaId)
        response.put("fetchedAtMs", parseTimestamp(response.getString("fetchedAt")))
        return weatherSnapshot(response)
    }

    fun forecast(id: Long): JSONObject {
        val raw = JSONObject(get("/api/v1/weather/forecast?areaId=$id"))
        require(raw.getLong("areaId") == id)
        return forecastSnapshot(raw)
    }

    fun points(): List<JSONObject> {
        val rows = JSONArray(get("/api/v1/forecast-locations"))
        return (0 until rows.length()).map { rows.getJSONObject(it) }.filter(::supportedPoint)
    }

    fun river(code: String): JSONObject {
        val raw = JSONObject(get("/api/v1/flow-forecasts/${Uri.encode(code)}"))
        require(raw.getString("stationCode") == code)
        return riverSnapshot(raw)
    }

    fun areas(): List<JSONObject> {
        val rows = JSONArray(get("/api/v1/areas?hasWeatherLocation=true"))
        return (0 until rows.length()).map { rows.getJSONObject(it) }.filter(::supportsWeather)
    }

    fun supportsWeather(item: JSONObject) = item.optLong("id") > 0 &&
        item.optString("name").isNotBlank() && item.optString("code").isNotBlank() &&
        item.optString("level").isNotBlank() && item.number("weatherLatitude") != null &&
        item.number("weatherLongitude") != null

    private fun get(path: String): String {
        val base = URI(WeatherWidgetStore.origin)
        require(base.host != null && base.userInfo == null &&
            base.rawPath.isNullOrEmpty() && base.rawQuery == null && base.rawFragment == null)
        require(base.scheme == "https" || (BuildConfig.DEBUG && base.scheme == "http"))
        val connection = base.resolve(path).toURL().openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 10_000
            connection.readTimeout = 10_000
            connection.instanceFollowRedirects = false
            connection.setRequestProperty("Accept", "application/json")
            val status = connection.responseCode
            if (status != HttpURLConnection.HTTP_OK) throw IOException("HTTP $status")
            return connection.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            connection.disconnect()
        }
    }

    private val isoInstant = Regex(
        """(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(?:\.(\d{1,9}))?(Z|[+-]\d{2}:\d{2})""",
    )

    fun parseTimestamp(value: String): Long {
        val (date, fraction, offset) = requireNotNull(isoInstant.matchEntire(value)).destructured
        val millis = fraction.take(3).padEnd(3, '0')
        val zone = if (offset == "Z") "+0000" else offset.replace(":", "")
        return requireNotNull(SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSZ", Locale.ROOT)
            .apply { isLenient = false }
            .parse("$date.$millis$zone")).time
    }
}

// Keep only the public fields the launcher needs. Flutter and the worker use the same projection.
internal fun weatherSnapshot(raw: JSONObject): JSONObject {
    val areaId = raw.getLong("areaId")
    val fetchedAt = raw.getLong("fetchedAtMs")
    val zone = raw.getString("timeZone")
    require(areaId > 0 && fetchedAt > 0 && zone.isNotBlank())
    val temperature = if (raw.isNull("temperatureC")) null else raw.getDouble("temperatureC")
    require(temperature == null || temperature.isFinite())
    return JSONObject()
        .put("areaId", areaId)
        .put("fetchedAtMs", fetchedAt)
        .put("timeZone", zone)
        .put("temperatureC", temperature ?: JSONObject.NULL)
        .put("apparentTemperatureC", raw.number("apparentTemperatureC"))
        .put("weatherCode", if (raw.isNull("weatherCode")) JSONObject.NULL else raw.getInt("weatherCode"))
        .put("isDay", if (raw.isNull("isDay")) JSONObject.NULL else raw.getBoolean("isDay"))
        .put("isStale", raw.optBoolean("isStale"))
}
