package vn.edu.floodai.flood_ai.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Shader
import android.graphics.Typeface
import org.json.JSONObject
import vn.edu.floodai.flood_ai.R

internal val rainStyle = WidgetWeatherStyle(WidgetWeatherScene.RAIN, true,
    0xff304e83.toInt(), 0xff252f62.toInt(), 0xff142448.toInt(), 0xffaea5ff.toInt())

internal fun peakHour(slots: List<HourSlot>) =
    slots.filter { it.chance != null }.maxByOrNull { it.chance!! }

internal fun WidePanel.rain(name: String, data: JSONObject?, failed: Boolean) {
    val zone = data?.getString("timeZone") ?: "GMT"
    val stale = data != null && isOld(data, failed, now)
    val stamp = timestamp(data?.getLong("fetchedAtMs"), zone, stale)
    header(name, rainStyle, stamp, stale)
    val slots = data?.let { forecastHours(it, now, true, 6) }.orEmpty()
    val peak = peakHour(slots)
    if (peak == null) {
        empty(name, "Dự báo mưa", if (data == null) unavailable(failed) else "Chưa có xác suất mưa", stamp, rainStyle)
        return
    }
    val valid = slots.count { it.chance != null }
    val period = clock(peak.start, zone, "HH:mm") + " – " + clock(peak.end, zone, "HH:mm")
    val amount = peak.value?.number("precipitationMm")?.let {
        formatNumber(it, 1, " mm") + " trong khung này"
    }
    val value = formatNumber(peak.chance, suffix = "%")
    val footer = when (valid) {
        6 -> "Dự báo mưa · 6 giờ tới"
        else -> "Dự báo mưa · $valid/6 giờ"
    }
    val label = when {
        valid < 6 -> "Cao nhất đã có"
        size.scale > 1.1f || leftWidth < 132 -> "Xác suất cao nhất"
        else -> "Xác suất mưa cao nhất"
    }
    val axis = "Giờ kết thúc"
    val accent = context.getColor(R.color.flood_widget_water)
    with(views) {
        show(R.id.headline, true)
        setTextViewText(R.id.headline, label)
        setTextColor(R.id.headline, accent)
        font(R.id.headline, minOf(12f * size.scale, leftWidth / 8.5f))
        setTextViewText(R.id.flood_widget_temperature, value)
        font(R.id.flood_widget_temperature, minOf(if (size.tight) 32f else 48f,
            leftWidth / (value.length * .62f)))
        setTextViewText(R.id.flood_widget_condition, period)
        font(R.id.flood_widget_condition, minOf(15f * size.scale, leftWidth / 6.8f))
        setTextViewText(R.id.detail, amount)
        font(R.id.detail, minOf(11f * size.scale, leftWidth / 11.7f))
        show(R.id.detail, amount != null && !size.tight && size.scale < 1.5f)
        show(R.id.footer, true)
        setTextViewText(R.id.footer, footer)
        setTextColor(R.id.footer, accent)
        show(R.id.chart_caption, true)
        setTextViewText(R.id.chart_caption, axis)
        show(R.id.chart, true)
        setImageViewBitmap(R.id.chart, rainChart(slots, peak, zone, size.scale))
        val times = slots.joinToString(". ") {
            clock(it.start, zone, "HH:mm") + " đến " + clock(it.end, zone, "HH:mm") +
                " " + (it.chance?.let { v -> formatNumber(v, suffix = "%") } ?: "thiếu dữ liệu")
        }
        setContentDescription(R.id.flood_widget_root,
            listOfNotNull(name, footer, if (peak == null) unavailable(failed) else "Xác suất mưa cao nhất $value",
                period, amount, times, stamp).joinToString(". "))
    }
}

// All columns share one absolute scale. Missing values have a dash instead of a zero bar.
private fun rainChart(slots: List<HourSlot>, peak: HourSlot, zone: String, scale: Float): Bitmap {
    val bitmap = Bitmap.createBitmap(504, 322, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        textAlign = Paint.Align.CENTER
    }
    val normal = Typeface.create("sans-serif", Typeface.NORMAL)
    val medium = Typeface.create("sans-serif-medium", Typeface.NORMAL)
    val baseline = 252f
    val height = 184f
    for (i in 0..2) {
        val y = baseline - i * height / 2
        paint.color = Color.argb(if (i == 0) 60 else 21, 196, 225, 255)
        paint.strokeWidth = 2f
        canvas.drawLine(2f, y, 502f, y, paint)
    }
    for ((index, slot) in slots.withIndex()) {
        val x = index * 84f + 42f
        val chance = slot.chance
        val active = slot == peak
        val top = baseline - (chance ?: 0.0).toFloat() * height / 100f
        if (chance != null && chance > 0) {
            val radius = if (active) 21f else 18f
            paint.shader = LinearGradient(x, top, x, baseline,
                if (active) 0xffd6ffff.toInt() else 0xff96dfff.toInt(),
                if (active) 0xff52c2ff.toInt() else 0xff478be0.toInt(), Shader.TileMode.CLAMP)
            canvas.drawRoundRect(x - radius, top, x + radius, baseline, radius, radius, paint)
            paint.shader = null
        }
        paint.typeface = if (active) medium else normal
        paint.color = when {
            chance == null -> 0xffaabbda.toInt()
            active -> 0xffbcf6ff.toInt()
            else -> Color.WHITE
        }
        val percent = formatNumber(chance, suffix = "%")
        paint.textSize = minOf(34f, (if (active) 32f else 29f) * scale)
        if (paint.measureText(percent) > 76f) paint.textSize *= 76f / paint.measureText(percent)
        canvas.drawText(percent, x, top - 15f, paint)
        paint.color = if (active) 0xffbcf6ff.toInt() else 0xffcedfff.toInt()
        paint.textSize = minOf(34f, 29f * scale)
        // Use the same validAt label as Weather. The headline shows both interval bounds.
        canvas.drawText(clock(slot.end, zone, "HH") + "h", x, 300f, paint)
    }
    return bitmap
}
