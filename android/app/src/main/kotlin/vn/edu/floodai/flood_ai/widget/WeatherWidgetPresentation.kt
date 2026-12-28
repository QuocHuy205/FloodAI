package vn.edu.floodai.flood_ai.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.text.TextPaint
import android.util.LruCache
import android.util.TypedValue
import android.widget.RemoteViews
import vn.edu.floodai.flood_ai.R

/** Shared visual primitives, independent of API, persistence and background work. */
internal object WeatherWidgetPresentation {
    private val backgrounds = object : LruCache<String, Bitmap>(2 * 1024 * 1024) {
        override fun sizeOf(key: String, value: Bitmap) = value.allocationByteCount
    }

    @Synchronized
    fun background(style: WidgetWeatherStyle): Bitmap {
        val key = "${style.top}/${style.middle}/${style.bottom}"
        backgrounds.get(key)?.let { return it }
        return Bitmap.createBitmap(360, 440, Bitmap.Config.ARGB_8888).also {
            val canvas = Canvas(it)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            paint.shader = LinearGradient(10f, 0f, 280f, 440f,
                intArrayOf(style.top, style.middle, style.bottom),
                floatArrayOf(0f, .48f, 1f), Shader.TileMode.CLAMP)
            canvas.drawPaint(paint)
            // Light falls on the illustration, away from the native text column.
            paint.shader = RadialGradient(340f, 70f, 285f,
                intArrayOf((style.glow and 0x00ffffff) or (36 shl 24), Color.TRANSPARENT),
                null, Shader.TileMode.CLAMP)
            canvas.drawPaint(paint)
            // Preserve the sky palette and keep small timestamps legible over the lightest skies.
            paint.shader = LinearGradient(0f, 0f, 0f, 240f,
                0x3005223b, Color.TRANSPARENT, Shader.TileMode.CLAMP)
            canvas.drawPaint(paint)
            backgrounds.put(key, it)
        }
    }

    fun apply(context: Context, id: Int, views: RemoteViews, code: Int, isDay: Boolean?,
        area: String, temperature: String, condition: String, updated: String, stale: Boolean,
    ) {
        val layout = WidgetLayout.read(context, id)
        val style = WidgetWeatherStyle.resolve(code, isDay)
        views.setImageViewBitmap(R.id.flood_widget_backdrop, background(style))
        views.setImageViewBitmap(R.id.flood_widget_icon, WeatherIllustration.bitmap(style))
        views.setTextViewText(R.id.flood_widget_area, area)
        views.setTextViewText(R.id.flood_widget_temperature, temperature)
        views.setTextViewText(R.id.flood_widget_condition, condition)
        views.setTextColor(R.id.flood_widget_area, style.ink)
        views.setTextColor(R.id.flood_widget_temperature, style.ink)
        views.setTextColor(R.id.flood_widget_condition, style.ink)
        views.setTextColor(R.id.flood_widget_updated,
            if (stale) context.getColor(R.color.flood_widget_stale) else style.secondaryInk)

        val small = layout.width < 156 || layout.height < 175
        val pad = if (small) 9 else 13
        val density = context.resources.displayMetrics.density
        val inset = (pad * density).toInt()
        views.setViewPadding(R.id.content, inset, inset, inset, inset)
        val width = layout.width - 2 * pad
        val scale = layout.scale.coerceAtMost(if (small) 1.15f else 1.45f)
        val twoLines = layout.height >= 192
        val caption = fitLine(updated.substringAfterLast('\n'), 12f * scale, width.toFloat())
        val inline = updated.replace("\n", " · ")
        val textPaint = TextPaint().apply { textSize = caption }
        // Keep the time and calendar date on the same line at larger font sizes.
        val stamp = if (textPaint.measureText(inline) < width - 2) inline else updated
        views.show(R.id.flood_widget_updated, updated.isNotEmpty())
        views.setTextViewText(R.id.flood_widget_updated, stamp)
        views.font(R.id.flood_widget_updated, caption)
        val areaFont = (if (small) 13f else 15f) * scale
        views.font(R.id.flood_widget_area, if (twoLines)
            fitLine(area, areaFont, width * 1.75f, "sans-serif-medium").coerceAtLeast(13f) else areaFont)
        val conditionFont = (if (small) 12f else 15f) * scale
        val wrapCondition = twoLines && scale < 1.3f
        views.font(R.id.flood_widget_condition, if (wrapCondition) conditionFont
            else fitLine(condition, conditionFont, width.toFloat()))
        views.setInt(R.id.flood_widget_area, "setMaxLines", if (twoLines) 2 else 1)
        views.setInt(R.id.flood_widget_condition, "setMaxLines", if (wrapCondition) 2 else 1)

        val art = minOf((width * .55f).toInt(), when {
            layout.height < 140 -> 36
            small -> 52
            scale >= 1.3f -> 61
            else -> 84
        })
        // RemoteViews layout size setters are Android 12+. Older launchers use XML defaults.
        if (android.os.Build.VERSION.SDK_INT >= 31) {
            views.setViewLayoutWidth(R.id.flood_widget_icon, art.toFloat(), TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutHeight(R.id.flood_widget_icon, art.toFloat(), TypedValue.COMPLEX_UNIT_DIP)
        }
        val artworkWidth = if (android.os.Build.VERSION.SDK_INT >= 31) art else 60
        textPaint.typeface = Typeface.create("sans-serif-light", Typeface.NORMAL)
        textPaint.textSize = 100f
        val available = (width - artworkWidth - 2).coerceAtLeast(30)
        val limit = minOf(48f * scale, 54f, layout.height * .30f)
        val font = minOf(limit, available * 100f / textPaint.measureText(temperature))
        views.font(R.id.flood_widget_temperature, font)
        // Close the space created by transparent padding around the illustration.
        val rise = (art - 1.2f * font).coerceIn(0f, 16f)
        views.setViewPadding(R.id.flood_widget_temperature, 0, (rise * density).toInt(), 0, 0)
        views.setContentDescription(R.id.flood_widget_root,
            listOf(area, temperature, condition, inline).filter(String::isNotEmpty).joinToString(". "))
    }
}
