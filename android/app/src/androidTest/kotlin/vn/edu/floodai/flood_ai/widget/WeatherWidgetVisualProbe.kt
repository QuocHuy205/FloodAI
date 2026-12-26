package vn.edu.floodai.flood_ai.widget

import android.app.Activity
import android.app.Instrumentation
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.graphics.Color
import android.os.Bundle
import org.json.JSONObject
import kotlin.math.pow

/** Emulator-only probe. This source set and its fixtures never enter the application APK. */
class WeatherWidgetVisualProbe : Instrumentation() {
    private lateinit var args: Bundle

    override fun onCreate(arguments: Bundle?) {
        super.onCreate(arguments)
        args = arguments ?: Bundle()
        start()
    }

    override fun onStart() {
        val result = Bundle()
        try {
            val context = targetContext
            val prefs = WeatherWidgetStore.prefs(context)
            val backup = context.getSharedPreferences("widget_visual_probe_backup", 0)
            val action = args.getString("scene", "verify")
            if (action.startsWith("suite-")) {
                check(backup.contains("state"))
                SuiteChecks.run(context, action, result)
            } else when (action) {
                "backup" -> {
                    check(!backup.contains("state")) { "Restore the previous capture session first" }
                    check(backup.edit().putString("state", JSONObject(prefs.all).toString()).commit())
                }
                "restore" -> {
                    val saved = JSONObject(requireNotNull(backup.getString("state", null)))
                    val edit = prefs.edit().clear()
                    saved.keys().forEach { key ->
                        when (val value = saved.get(key)) {
                            is Boolean -> edit.putBoolean(key, value)
                            is String -> edit.putString(key, value)
                            is Int -> edit.putInt(key, value)
                            is Long -> edit.putLong(key, value)
                            else -> error("Unsupported widget preference type")
                        }
                    }
                    check(edit.commit())
                    check(backup.edit().clear().commit())
                    context.deleteSharedPreferences("widget_visual_probe_backup")
                }
                "verify" -> {
                    val sunny = WidgetWeatherStyle.resolve(0, true)
                    val night = WidgetWeatherStyle.resolve(0, false)
                    check(sunny.top != night.top && night.night)
                    check(!WidgetWeatherStyle.resolve(0, null).night)
                    for (code in listOf(51, 55, 61, 65, 80, 82, 95, 99, 45, 48, 71)) {
                        val day = WidgetWeatherStyle.resolve(code, true)
                        val dark = WidgetWeatherStyle.resolve(code, false)
                        check(day.scene == dark.scene && dark.night) { "Night lost WMO=$code" }
                        check(day.top != dark.top)
                        check(WeatherIllustration.bitmap(day).allocationByteCount <= 240 * 240 * 4)
                        check(WeatherWidgetPresentation.background(day).allocationByteCount <= 360 * 440 * 4)
                    }
                    check(WidgetWeatherStyle.resolve(-1, false).scene == WidgetWeatherScene.UNKNOWN)
                    for (code in listOf(0, 2, 3, 51, 81, 95, 45, 73, -1)) {
                        for (isDay in listOf(true, false)) {
                            run {
                                val style = WidgetWeatherStyle.resolve(code, isDay)
                                val image = WeatherWidgetPresentation.background(style)
                                for (x in 28..320 step 28) {
                                    for (y in 28..100 step 18) {
                                        val contrast = (luminance(style.ink) + .05) / (luminance(image.getPixel(x, y)) + .05)
                                        check(contrast >= 4.5) { "Header contrast $contrast for WMO=$code day=$isDay" }
                                    }
                                }
                            }
                        }
                    }
                    result.putString("checks", "WMO/night/null/memory/header contrast passed")
                }
                "render" -> Unit
                else -> {
                    check(backup.contains("state")) { "Back up real widget state before applying fixtures" }
                    val id = AppWidgetManager.getInstance(context)
                        .getAppWidgetIds(ComponentName(context, WeatherWidgetProvider::class.java)).first()
                    val area = JSONObject(requireNotNull(WeatherWidgetStore.target(context, id)).toString())
                    args.getString("area")?.let { area.put("name", it) }
                    val areaId = area.getLong("id")
                    val origin = WeatherWidgetStore.origin
                    val code = when (action) {
                        "sun", "night", "long", "large" -> 0
                        "partly" -> 2
                        "cloud" -> 3
                        "drizzle", "stale" -> 51
                        "rain", "night-rain" -> 81
                        "storm" -> 95
                        "fog" -> 45
                        "snow" -> 73
                        "empty" -> -1
                        else -> error("Unknown scene: $action")
                    }
                    val edit = prefs.edit().putString("weather.id.$id",
                        JSONObject().put("origin", origin).put("area", area).toString())
                        .remove("$origin|weather.failure|$areaId")
                    if (action == "empty") {
                        edit.remove("$origin|weather.current|$areaId")
                            .putBoolean("$origin|weather.failure|$areaId", true)
                    } else {
                        val snapshot = JSONObject().put("areaId", areaId)
                            .put("fetchedAtMs", System.currentTimeMillis() - if (action == "stale") 10800000 else 0)
                            .put("timeZone", "Asia/Ho_Chi_Minh")
                            .put("temperatureC", if (args.containsKey("temperature")) args.getString("temperature")!!.toDouble() else if (action == "sun") 32 else 27)
                            .put("weatherCode", code).put("isDay", !action.startsWith("night"))
                            .put("isStale", action == "stale")
                        edit.putString("$origin|weather.current|$areaId", snapshot.toString())
                    }
                    check(edit.commit())
                }
            }
            runOnMainSync { WeatherWidget.activeIds(context).forEach { WeatherWidget.render(context, it) } }
            result.putString("result", "OK: $action")
            finish(Activity.RESULT_OK, result)
        } catch (error: Throwable) {
            result.putString("error", error.stackTraceToString())
            finish(Activity.RESULT_CANCELED, result)
        }
    }

    private fun luminance(color: Int): Double {
        fun linear(value: Int): Double {
            val v = value / 255.0
            return if (v <= .04045) v / 12.92 else ((v + .055) / 1.055).pow(2.4)
        }
        return .2126 * linear(Color.red(color)) + .7152 * linear(Color.green(color)) + .0722 * linear(Color.blue(color))
    }
}
