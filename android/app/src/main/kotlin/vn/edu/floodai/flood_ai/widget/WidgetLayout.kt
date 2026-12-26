package vn.edu.floodai.flood_ai.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.res.Configuration
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.math.RoundingMode
import java.text.NumberFormat
import vn.edu.floodai.flood_ai.R

internal enum class WidgetKind(val provider: Class<*>, val title: String, val registry: String) {
    WEATHER(WeatherWidgetProvider::class.java, "FloodAI Weather", "areas"),
    RAIN(RainWidgetProvider::class.java, "FloodAI Rain", "areas"),
    RIVER(RiverWidgetProvider::class.java, "FloodAI River", "points");

    fun supports(row: JSONObject) = if (this == RIVER) supportedPoint(row) else WeatherWidgetApi.supportsWeather(row)
    fun fetchCatalog() = if (this == RIVER) WeatherWidgetApi.points() else WeatherWidgetApi.areas()

    companion object {
        fun forId(context: Context, id: Int): WidgetKind? {
            val component = AppWidgetManager.getInstance(context).getAppWidgetInfo(id)?.provider
            return entries.firstOrNull { component == ComponentName(context, it.provider) }
        }
    }
}

internal data class WidgetLayout(val width: Int, val height: Int, val scale: Float) {
    val wide get() = width >= 245
    val tight get() = height < 165 || width < 305
    val inset get() = if (tight) 10 else 16
    val content get() = width - inset * 2
    val columns get() = if (width >= 350 && scale < 1.3f && height >= 160) 4 else 3

    companion object {
        fun read(context: Context, id: Int): WidgetLayout {
            val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(id)
            val config = context.resources.configuration
            val portrait = config.orientation != Configuration.ORIENTATION_LANDSCAPE
            val w = if (portrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH
            val h = if (portrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT
            val fallback = if (WidgetKind.forId(context, id) == WidgetKind.WEATHER) 175 else 300
            return WidgetLayout(options.getInt(w).takeIf { it > 0 } ?: fallback,
                options.getInt(h).takeIf { it > 0 } ?: 175, config.fontScale)
        }
    }
}

internal fun formatNumber(value: Double?, digits: Int = 0, suffix: String = ""): String {
    if (value == null || !value.isFinite()) return "—"
    return NumberFormat.getNumberInstance(vi).apply {
        // Match Flutter's Vietnamese NumberFormat at half steps (20.5 °C → 21°).
        roundingMode = RoundingMode.HALF_UP
        minimumFractionDigits = digits
        maximumFractionDigits = digits
    }.format(value) + suffix
}

internal fun RemoteViews.show(id: Int, visible: Boolean) = setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)
internal fun RemoteViews.font(id: Int, dp: Float) = setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_DIP, dp)

internal class WidePanel(val context: Context, val views: RemoteViews, val size: WidgetLayout, val now: Long) {
    private val ratio = size.scale.coerceAtMost(if (size.tight) 1.1f else if (size.height < 190) 1.2f else 1.38f)
    private val inset = (size.inset * context.resources.displayMetrics.density).toInt()
    private val caption = (if (size.tight) 10f else 11f) * ratio
    val leftWidth = (size.content - 8) * .43f

    fun header(name: String, style: WidgetWeatherStyle, stamp: String, stale: Boolean) = with(views) {
        // Hosts can reapply actions to an existing view after a failed refresh.
        show(R.id.forecast_body, true)
        show(R.id.empty_panel, false)
        show(R.id.no_forecast, false)
        show(R.id.chart, false)
        show(R.id.headline, false)
        show(R.id.temperature_range, false)
        show(R.id.chart_caption, false)
        show(R.id.flood_widget_icon, false)
        removeAllViews(R.id.hours)
        setViewPadding(R.id.content, inset, inset, inset, inset)
        setImageViewBitmap(R.id.flood_widget_backdrop, WeatherWidgetPresentation.background(style))
        setTextViewText(R.id.flood_widget_area, name)
        setInt(R.id.flood_widget_area, "setMaxLines", if (size.height >= 204) 2 else 1)
        setTextViewText(R.id.flood_widget_updated, stamp)
        setTextColor(R.id.flood_widget_updated, if (stale) context.getColor(R.color.flood_widget_stale) else style.ink)
        font(R.id.flood_widget_area, (if (size.tight) 13f else 15f) * ratio)
        font(R.id.flood_widget_updated, caption.coerceAtMost(size.content / 24f))
        font(R.id.flood_widget_condition, (if (size.tight) 12f else 14f) * ratio)
        for (id in listOf(R.id.footer, R.id.headline, R.id.detail, R.id.no_forecast,
            R.id.chart_caption, R.id.temperature_range)) font(id, caption)
    }

    fun missing(message: String) = with(views) {
        show(R.id.no_forecast, true)
        setTextViewText(R.id.no_forecast, message)
    }

    fun empty(name: String, title: String, message: String, stamp: String, style: WidgetWeatherStyle,
        notice: String? = null) = with(views) {
        show(R.id.forecast_body, false)
        show(R.id.empty_panel, true)
        show(R.id.footer, notice != null)
        setTextViewText(R.id.footer, notice)
        setTextViewText(R.id.empty_title, title)
        setTextViewText(R.id.empty_message, message)
        font(R.id.empty_title, minOf(17f * ratio, (size.content - 86) / 8.7f))
        font(R.id.empty_message, minOf(13f * ratio, (size.content - 86) / 9f))
        if (notice != null) setImageViewResource(R.id.empty_art, R.drawable.flood_widget_waves)
        else setImageViewBitmap(R.id.empty_art, WeatherIllustration.bitmap(style))
        setContentDescription(R.id.flood_widget_root,
            listOfNotNull(name, title, message, stamp, notice).filter(String::isNotEmpty).joinToString(". "))
    }

    fun weather(name: String, current: JSONObject?, forecast: JSONObject?, failed: Boolean, forecastFailed: Boolean) {
        val style = WidgetWeatherStyle.resolve(current?.optInt("weatherCode", -1) ?: -1,
            current?.opt("isDay") as? Boolean)
        val source = current ?: forecast
        val zone = forecast?.getString("timeZone") ?: current?.getString("timeZone") ?: "GMT"
        val stale = source != null && ((current != null && failed) || (forecast != null && forecastFailed) ||
            listOfNotNull(current, forecast).any { isOld(it, false, now) })
        val fetched = listOfNotNull(current, forecast).minOfOrNull { it.getLong("fetchedAtMs") }
        val stamp = timestamp(fetched, zone, stale)
        header(name, style, stamp, stale)
        val temp = formatNumber(current?.number("temperatureC"), suffix = "°")
        val condition = when {
            current != null -> WeatherWidget.conditionLabel(current.optInt("weatherCode", -1))
            forecast == null -> "Thời tiết"
            else -> unavailable(failed)
        }
        val feels = current?.number("apparentTemperatureC")?.let { "Cảm giác " + formatNumber(it, suffix = "°") }
        val today = clock(now, zone, "yyyy-MM-dd")
        val daily = forecast?.optJSONArray("daily")
        val day = daily?.let { rows -> (0 until rows.length()).mapNotNull { rows.optJSONObject(it) }.find { it.optString("date") == today } }
        val low = day?.number("minTemperatureC")
        val high = day?.number("maxTemperatureC")
        val range = if (low != null && high != null && low <= high && !size.tight)
            "Cao " + formatNumber(high, suffix = "°") + "  ·  Thấp " + formatNumber(low, suffix = "°") else ""
        val slots = forecast?.let { forecastHours(it, now, false, size.columns) }.orEmpty()
        if (current == null && slots.none { it.value != null } && range.isEmpty()) {
            empty(name, "Thời tiết", unavailable(failed || forecastFailed), stamp, style)
            return
        }
        val labels = mutableListOf(name, temp, condition, feels.orEmpty(), range, stamp)
        with(views) {
            show(R.id.flood_widget_icon, true)
            setImageViewBitmap(R.id.flood_widget_icon, WeatherIllustration.bitmap(style))
            setTextViewText(R.id.flood_widget_temperature, temp)
            font(R.id.flood_widget_temperature, ((size.content * .43f - 65) / (temp.length * .55f)).coerceIn(21f, 48f))
            setTextViewText(R.id.flood_widget_condition, condition)
            setTextViewText(R.id.detail, feels)
            show(R.id.detail, feels != null && size.height >= 142)
            show(R.id.footer, false)
            setTextViewText(R.id.temperature_range, range)
            font(R.id.temperature_range, minOf(caption, leftWidth / 9.7f))
            show(R.id.temperature_range, range.isNotEmpty())
            if (slots.none { it.value != null }) missing(if (forecast == null) unavailable(forecastFailed || failed) else "Chưa có dự báo giờ")
            else for (slot in slots) {
                val item = slot.value
                val hour = clock(slot.end, zone, "HH")
                val degrees = formatNumber(item?.number("temperatureC"), suffix = "°")
                val rain = formatNumber(slot.chance, suffix = "%")
                val code = item?.optInt("weatherCode", -1) ?: -1
                val label = "$hour giờ, " + WeatherWidget.conditionLabel(code) + ", $degrees, mưa $rain"
                labels.add(label)
                val child = RemoteViews(context.packageName, R.layout.flood_widget_hour)
                child.setTextViewText(R.id.hour, hour + "h")
                child.font(R.id.hour, caption)
                child.setTextViewText(R.id.hour_temp, degrees)
                child.font(R.id.hour_temp, 15f * ratio)
                child.setTextViewText(R.id.hour_rain, rain)
                child.font(R.id.hour_rain, (caption + .5f).coerceAtMost(size.content * .20f / size.columns))
                child.setImageViewBitmap(R.id.hour_icon, if (code < 0) null else
                    WeatherIllustration.bitmap(WidgetWeatherStyle.resolve(code, hour.toInt() in 6..17), 112))
                addView(R.id.hours, child)
            }
            setContentDescription(R.id.flood_widget_root, labels.filter(String::isNotEmpty).joinToString(". "))
        }
    }
}

internal fun timestamp(ms: Long?, zone: String, stale: Boolean): String = if (ms == null) ""
    else (if (stale) "Dữ liệu cũ " else "Cập nhật ") + clock(ms, zone, "HH:mm · dd/MM")

internal fun unavailable(failed: Boolean) = if (failed) "Chưa có dữ liệu" else "Đang chờ dữ liệu"
