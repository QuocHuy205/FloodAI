package vn.edu.floodai.flood_ai.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.graphics.Typeface
import android.text.SpannableString
import android.text.Spanned
import android.text.style.RelativeSizeSpan
import org.json.JSONArray
import org.json.JSONObject
import vn.edu.floodai.flood_ai.R

internal const val riverNotice = "Dự báo mô hình · Không phải cảnh báo lũ."
private const val DAY = 24 * HOUR_MS
private val riverStyle = WidgetWeatherStyle(WidgetWeatherScene.UNKNOWN, false,
    0xff106777.toInt(), 0xff0c566a.toInt(), 0xff093852.toInt(), 0xff83fbe4.toInt())
private val codePattern = Regex("[a-z0-9]+(?:_[a-z0-9]+)*")

internal fun supportedPoint(row: JSONObject): Boolean {
    val capabilities = row.optJSONArray("availableCapabilities") ?: return false
    return row.optString("status") == "ACTIVE" &&
        (0 until capabilities.length()).any { capabilities.optString(it) == "GLOFAS_DIRECT" } &&
        !row.isNull("code") && !row.isNull("basinCode") && row.optString("name").isNotBlank() &&
        codePattern.matches(row.optString("code")) && codePattern.matches(row.optString("basinCode")) &&
        listOf("name", "riverBranchCode", "provider", "modelVersion", "gridVerificationStatus", "thresholdStatus")
            .all { row.opt(it) is String }
}

internal fun riverSnapshot(raw: JSONObject): JSONObject {
    require(raw.getString("dischargeUnit") == "m3/s" && !raw.getBoolean("isOfficialFloodWarning") &&
        raw.getString("dayBasis") == "GMT_PROVIDER_DAILY_LABEL")
    require(codePattern.matches(raw.getString("stationCode")) && codePattern.matches(raw.getString("basinCode")))
    val rows = raw.optJSONArray("dailyForecasts") ?: JSONArray()
    val days = JSONObject()
    for (i in 0 until rows.length()) {
        val row = rows.getJSONObject(i)
        val date = row.getString("targetDateUtc")
        val midnight = WeatherWidgetApi.parseTimestamp(date + "T00:00:00Z")
        require(clock(midnight, "GMT", "yyyy-MM-dd") == date && !days.has(date))
        val value = row.number("dischargeM3s")
        require(row.isNull("dischargeM3s") || (value != null && value >= 0))
        days.put(date, value ?: JSONObject.NULL)
    }
    return JSONObject().put("stationCode", raw.getString("stationCode"))
        .put("basinCode", raw.getString("basinCode"))
        .put("fetchedAtMs", WeatherWidgetApi.parseTimestamp(raw.getString("fetchedAt")))
        .put("isStale", raw.optJSONObject("dataQuality")?.optBoolean("isStale") == true)
        .put("trend", raw.optJSONObject("summary")?.optString("trend"))
        .put("peak", raw.optJSONObject("summary")?.optString("peakDateUtc"))
        .put("days", days)
}

internal data class RiverDay(val date: String, val value: Double?) {
    val label get() = date.takeLast(2) + "/" + date.substring(5, 7)
}

internal fun riverWindow(snapshot: JSONObject): List<RiverDay> {
    val rows = snapshot.getJSONObject("days")
    val dates = rows.keys().asSequence().sorted().toList()
    if (dates.isEmpty()) return emptyList()
    // Use consecutive provider calendar labels. Never compress a missing date.
    val first = WeatherWidgetApi.parseTimestamp(dates.first() + "T00:00:00Z")
    val last = WeatherWidgetApi.parseTimestamp(dates.last() + "T00:00:00Z")
    val peak = snapshot.optString("peak")
    val end = if (rows.has(peak)) WeatherWidgetApi.parseTimestamp(peak + "T00:00:00Z") else first
    val start = maxOf(first, end - 6 * DAY)
    return (0..6).map { start + it * DAY }.takeWhile { it <= last }.map {
        val key = clock(it, "GMT", "yyyy-MM-dd")
        RiverDay(key, rows.number(key))
    }
}

internal fun WidePanel.river(name: String, data: JSONObject?, failed: Boolean) {
    val stale = data != null && isOld(data, failed, now)
    val stamp = timestamp(data?.getLong("fetchedAtMs"), "Asia/Ho_Chi_Minh", stale)
    header(name, riverStyle, stamp, stale)
    val days = data?.let(::riverWindow).orEmpty()
    val peak = days.firstOrNull { it.date == data?.optString("peak") && it.value != null }
    val day = peak ?: days.firstOrNull { it.value != null }
    val trend = when (data?.optString("trend")) {
        "RISING" -> "Xu hướng tăng"
        "FALLING" -> "Xu hướng giảm"
        "STABLE" -> "Tương đối ổn định"
        "FLUCTUATING" -> "Biến động"
        else -> null
    }
    val title = "Lưu lượng dự báo"
    if (day == null) {
        empty(name, title, if (data == null) unavailable(failed) else "Chưa có lưu lượng", stamp, riverStyle, riverNotice)
        return
    }
    val amount = formatNumber(day.value, 1)
    val value = SpannableString("$amount m³/s").apply {
        setSpan(RelativeSizeSpan(.42f), amount.length, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
    }
    val date = (if (peak != null) "Đỉnh " else "") + day.label + " GMT"
    val accent = context.getColor(R.color.flood_widget_stream)
    val labels = days.joinToString(". ") { it.label + " " + formatNumber(it.value, 1, " m³/s") }
    with(views) {
        show(R.id.headline, true)
        setTextViewText(R.id.headline, title)
        setTextColor(R.id.headline, accent)
        font(R.id.headline, minOf(12f * size.scale, leftWidth / 8.5f))
        val fontSize = minOf(if (size.tight) 30f else 44f, (leftWidth - 3) / (amount.length * .50f + 1.10f))
        font(R.id.flood_widget_temperature, fontSize)
        setTextViewText(R.id.flood_widget_temperature, value)
        setTextViewText(R.id.flood_widget_condition, date)
        font(R.id.flood_widget_condition, minOf(14f * size.scale, leftWidth / 7.6f))
        setTextViewText(R.id.detail, trend)
        setTextColor(R.id.detail, accent)
        font(R.id.detail, minOf(12f * size.scale, leftWidth / 8.7f))
        show(R.id.detail, trend != null)
        show(R.id.footer, true)
        font(R.id.footer, minOf(11.5f * size.scale, size.content / 18.8f))
        setTextViewText(R.id.footer, riverNotice)
        show(R.id.chart, true)
        setImageViewBitmap(R.id.chart, riverChart(days, peak, size.scale))
        setContentDescription(R.id.flood_widget_root,
            listOfNotNull(name, title, date, value, trend, labels, stamp, riverNotice).joinToString(". "))
    }
}

// Split each contiguous run before drawing either the line or its translucent fill.
internal fun riverSegments(days: List<RiverDay>): List<IntRange> {
    val segments = mutableListOf<IntRange>()
    var start = 0
    for (i in 0..days.size) {
        if (i == days.size || days[i].value == null) {
            if (i > start) segments.add(start until i)
            start = i + 1
        }
    }
    return segments
}

private fun riverChart(days: List<RiverDay>, peak: RiverDay?, scale: Float): Bitmap {
    val image = Bitmap.createBitmap(504, 322, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(image)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    val maxValue = days.mapNotNull { it.value }.max().coerceAtLeast(0.01)
    val mint = 0xff9effec.toInt()
    val bottom = 252f
    val step = 404f / (days.size - 1).coerceAtLeast(1)
    fun x(i: Int) = if (days.size == 1) 252f else 50f + step * i
    fun y(i: Int) = bottom - 200f * (days[i].value!! / maxValue).toFloat()
    paint.color = 0x214ae2d5
    paint.strokeWidth = 2f
    for (i in 0..2) canvas.drawLine(14f, bottom - 100 * i, 490f, bottom - 100 * i, paint)
    for (segment in riverSegments(days)) {
        // Shape-preserving tangents keep extrema at observed days. Each gap starts a new path.
        fun slope(i: Int): Float {
            if (i == segment.first) return y(i + 1) - y(i)
            if (i == segment.last) return y(i) - y(i - 1)
            val left = y(i) - y(i - 1)
            val right = y(i + 1) - y(i)
            return if (left * right <= 0f) 0f else 2f * left * right / (left + right)
        }
        val line = Path().apply {
            moveTo(x(segment.first), y(segment.first))
            for (i in segment.drop(1)) {
                cubicTo(x(i - 1) + step / 3, y(i - 1) + slope(i - 1) / 3,
                    x(i) - step / 3, y(i) - slope(i) / 3, x(i), y(i))
            }
        }
        val fill = Path(line).apply {
            lineTo(x(segment.last), bottom)
            lineTo(x(segment.first), bottom)
            close()
        }
        paint.shader = LinearGradient(0f, 50f, 0f, bottom, 0x7283ffdf, 0x0483ffdf, Shader.TileMode.CLAMP)
        canvas.drawPath(fill, paint)
        paint.shader = null
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 6f
        paint.strokeJoin = Paint.Join.ROUND
        paint.color = mint
        canvas.drawPath(line, paint)
        paint.style = Paint.Style.FILL
        for (i in segment) {
            val active = days[i] == peak
            if (active) {
                paint.color = 0x439effec
                canvas.drawCircle(x(i), y(i), 25f, paint)
            }
            paint.color = mint
            canvas.drawCircle(x(i), y(i), if (active) 15f else 8f, paint)
            paint.color = if (active) Color.WHITE else 0xff105761.toInt()
            canvas.drawCircle(x(i), y(i), if (active) 8f else 4f, paint)
        }
    }
    paint.typeface = Typeface.create("sans-serif", Typeface.NORMAL)
    paint.textSize = minOf(34f, 29f * scale)
    paint.color = 0xffcdf7f4.toInt()
    paint.textAlign = Paint.Align.CENTER
    for (i in days.indices) {
        if (i == 0 || i == days.lastIndex || (days.size >= 5 && i == days.size / 2))
            canvas.drawText(days[i].label, x(i), 300f, paint)
    }
    return image
}
