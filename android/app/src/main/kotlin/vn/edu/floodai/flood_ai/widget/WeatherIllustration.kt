package vn.edu.floodai.flood_ai.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.util.LruCache
import kotlin.math.cos
import kotlin.math.sin

/** Transparent, original Soft 3D artwork. The native text is never rasterized. */
internal object WeatherIllustration {
    private val images = object : LruCache<String, Bitmap>(1024 * 1024) {
        override fun sizeOf(key: String, value: Bitmap) = value.allocationByteCount
    }

    @Synchronized
    fun bitmap(style: WidgetWeatherStyle, pixels: Int = 240): Bitmap {
        val key = "${style.scene}/${style.night}/$pixels"
        images.get(key)?.let { return it }
        return Bitmap.createBitmap(pixels, pixels, Bitmap.Config.ARGB_8888).also {
            val canvas = Canvas(it)
            canvas.scale(pixels / 120f, pixels / 120f)
            Artist(canvas).draw(style)
            images.put(key, it)
        }
    }

    private class Artist(val canvas: Canvas) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        private fun gradient(top: String, bottom: String, from: Float = 30f, to: Float = 90f) {
            paint.reset()
            paint.isAntiAlias = true
            paint.shader = LinearGradient(35f, from, 82f, to, Color.parseColor(top), Color.parseColor(bottom), Shader.TileMode.CLAMP)
        }

        private fun shadow(x: Float, y: Float, radius: Float, opacity: Int = 45) {
            paint.shader = RadialGradient(x, y, radius, intArrayOf(Color.argb(opacity, 5, 20, 48), Color.TRANSPARENT), null, Shader.TileMode.CLAMP)
            canvas.save()
            canvas.scale(1f, .30f, x, y)
            canvas.drawCircle(x, y, radius, paint)
            canvas.restore()
        }

        private fun sun(x: Float, y: Float, r: Float) {
            shadow(x + 2, y + r + 8, r * 1.1f, 24)
            gradient("#FFF5D4", "#EEB55D", y - r, y + r)
            paint.shader = RadialGradient(x - r * .35f, y - r * .45f, r * 1.9f,
                intArrayOf(Color.parseColor("#FFF9DE"), Color.parseColor("#FFE3A1"), Color.parseColor("#EBAA55")),
                floatArrayOf(0f, .57f, 1f), Shader.TileMode.CLAMP)
            canvas.drawCircle(x, y, r, paint)
            paint.shader = null
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 1.3f
            paint.color = Color.argb(95, 255, 254, 230)
            canvas.drawArc(RectF(x-r+2, y-r+2, x+r-2, y+r-2), 195f, 106f, false, paint)
            paint.style = Paint.Style.FILL
        }

        private fun moon(x: Float, y: Float, r: Float) {
            val moon = Path()
            moon.addCircle(x, y, r, Path.Direction.CW)
            val cutout = Path()
            cutout.addCircle(x + r * .57f, y - r * .39f, r * .92f, Path.Direction.CW)
            moon.op(cutout, Path.Op.DIFFERENCE)
            shadow(x, y + r + 8, r, 25)
            gradient("#F7F7EC", "#AFC5E6", y-r, y+r)
            canvas.drawPath(moon, paint)
            paint.shader = null
            paint.color = Color.argb(33, 80, 112, 158)
            canvas.drawCircle(x-r*.28f, y+r*.30f, r*.13f, paint)
            canvas.drawCircle(x-r*.46f, y-r*.12f, r*.07f, paint)
        }

        private fun cloud(x: Float, y: Float, width: Float, front: Boolean) {
            val height = width * .46f
            shadow(x + width*.5f, y + height*.93f, width*.48f, if(front) 45 else 22)
            val cloud = Path()
            cloud.moveTo(x+width*.23f, y+height*.86f)
            cloud.cubicTo(x-width*.08f, y+height*.86f, x-width*.02f, y+height*.27f, x+width*.22f, y+height*.32f)
            cloud.cubicTo(x+width*.22f, y-height*.10f, x+width*.71f, y-height*.15f, x+width*.73f, y+height*.28f)
            cloud.cubicTo(x+width*1.02f, y+height*.17f, x+width*1.14f, y+height*.88f, x+width*.80f, y+height*.88f)
            cloud.close()
            gradient(if(front) "#FFFFFF" else "#DCE8F3", if(front) "#B9D1E5" else "#8DAEC9", y, y+height)
            canvas.drawPath(cloud, paint)
            paint.shader = null
            paint.color = Color.argb(if(front) 92 else 37, 255, 255, 255)
            paint.style = Paint.Style.STROKE
            paint.strokeCap = Paint.Cap.ROUND
            paint.strokeWidth = 1.3f
            val highlight = Path()
            highlight.moveTo(x+width*.27f,y+height*.32f)
            highlight.cubicTo(x+width*.29f,y+height*.06f,x+width*.56f,y+height*.04f,x+width*.65f,y+height*.20f)
            canvas.drawPath(highlight,paint)
            paint.style = Paint.Style.FILL
        }

        private fun rain(drizzle: Boolean) {
            for (index in 0..2) {
                val x = 36f + index * 22f
                val y = 84f + if(index==1) 5 else 0
                gradient("#ACEBFF", "#52B4E0", y, y+17)
                val drop = Path()
                drop.moveTo(x+4,y)
                drop.cubicTo(x+4,y+5,x+6,y+10,x+1,y+13)
                drop.cubicTo(x-6,y+15,x-5,y+7,x+4,y)
                if (drizzle) {
                    canvas.save()
                    canvas.scale(.65f,.65f,x,y)
                    canvas.drawPath(drop,paint)
                    canvas.restore()
                } else canvas.drawPath(drop,paint)
            }
        }

        private fun stars() {
            paint.shader = null
            paint.color = Color.rgb(221, 236, 255)
            for ((x, y, r) in listOf(Triple(89f,25f,2.2f), Triple(26f,37f,1.5f),Triple(101f,48f,1.1f))) {
                val star = Path()
                star.moveTo(x,y-r*2); star.lineTo(x+r*.6f,y-r*.6f)
                star.lineTo(x+r*2,y); star.lineTo(x+r*.6f,y+r*.6f)
                star.lineTo(x,y+r*2); star.lineTo(x-r*.6f,y+r*.6f)
                star.lineTo(x-r*2,y); star.lineTo(x-r*.6f,y-r*.6f);star.close()
                canvas.drawPath(star,paint)
            }
        }

        fun draw(style: WidgetWeatherStyle) {
            val scene = style.scene
            if (style.night) stars()
            when (scene) {
                WidgetWeatherScene.CLEAR -> if(style.night) moon(62f,58f,28f) else sun(61f,58f,29f)
                WidgetWeatherScene.PARTLY_CLOUDY -> {
                    if(style.night) moon(74f,42f,24f) else sun(77f,42f,23f)
                    cloud(11f,58f,86f,true)
                }
                WidgetWeatherScene.CLOUDY -> {
                    cloud(34f,36f,66f,false)
                    cloud(12f,59f,84f,true)
                }
                WidgetWeatherScene.DRIZZLE, WidgetWeatherScene.RAIN -> {
                    cloud(39f,30f,59f,false)
                    cloud(12f,46f,86f,true)
                    rain(scene==WidgetWeatherScene.DRIZZLE)
                }
                WidgetWeatherScene.STORM -> {
                    cloud(33f,30f,65f,false)
                    cloud(12f,45f,86f,true)
                    shadow(65f,105f,15f,18)
                    gradient("#FFF2B4","#EFBD58",80f,110f)
                    val bolt=Path()
                    bolt.moveTo(65f,76f);bolt.lineTo(52f,94f);bolt.lineTo(63f,94f)
                    bolt.lineTo(56f,112f);bolt.lineTo(81f,86f);bolt.lineTo(68f,86f);bolt.lineTo(75f,76f);bolt.close()
                    canvas.drawPath(bolt,paint)
                }
                WidgetWeatherScene.FOG -> {
                    cloud(19f,36f,79f,true)
                    paint.shader=null
                    paint.strokeCap=Paint.Cap.ROUND
                    paint.strokeWidth=4f
                    for (i in 0..2) {
                        paint.color=Color.argb(230-i*28,219,240,247)
                        val start=if(i==1) 34f else 24f
                        canvas.drawLine(start,83f+i*9,if(i==1) 100f else 83f,83f+i*9,paint)
                    }
                }
                WidgetWeatherScene.SNOW -> {
                    cloud(14f,37f,85f,true)
                    paint.shader=null
                    paint.color=Color.rgb(223,246,255)
                    paint.strokeWidth=1.8f
                    for (x in listOf(36f,61f,85f)) {
                        for (angle in 0..2) {
                            val radians=angle*Math.PI/3
                            val dx=cos(radians).toFloat()*4.5f
                            val dy=sin(radians).toFloat()*4.5f
                            canvas.drawLine(x-dx,94f-dy,x+dx,94f+dy,paint)
                        }
                    }
                }
                WidgetWeatherScene.UNKNOWN -> cloud(21f,48f,77f,true)
            }
        }
    }
}
