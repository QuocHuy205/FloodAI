package vn.edu.floodai.flood_ai.widget

import android.graphics.Color

internal enum class WidgetWeatherScene {
    CLEAR, PARTLY_CLOUDY, CLOUDY, DRIZZLE, RAIN, STORM, FOG, SNOW, UNKNOWN;

    companion object {
        fun fromWmo(code: Int): WidgetWeatherScene = when (code) {
            0 -> CLEAR
            1, 2 -> PARTLY_CLOUDY
            3 -> CLOUDY
            45, 48 -> FOG
            51, 53, 55, 56, 57 -> DRIZZLE
            61, 63, 65, 66, 67, 80, 81, 82 -> RAIN
            95, 96, 99 -> STORM
            71, 73, 75, 77, 85, 86 -> SNOW
            else -> UNKNOWN
        }
    }
}

/** Presentation tokens only. Neither scene nor palette alters the API data or its freshness. */
internal data class WidgetWeatherStyle(
    val scene: WidgetWeatherScene,
    val night: Boolean,
    val top: Int,
    val middle: Int,
    val bottom: Int,
    val glow: Int,
) {
    val ink: Int = Color.rgb(247, 251, 255)
    val secondaryInk: Int = Color.rgb(223, 237, 249)

    companion object {
        fun resolve(code: Int, isDay: Boolean?): WidgetWeatherStyle {
            val scene = WidgetWeatherScene.fromWmo(code)
            val night = isDay == false && scene != WidgetWeatherScene.UNKNOWN
            val colors = when {
                night -> when (scene) {
                    WidgetWeatherScene.CLEAR -> listOf("#293A6B", "#1D2A50", "#101B38", "#758DCE")
                    WidgetWeatherScene.PARTLY_CLOUDY -> listOf("#34476E", "#253556", "#142139", "#8DA5D0")
                    WidgetWeatherScene.CLOUDY -> listOf("#3D4C69", "#2B3A53", "#1B2B41", "#A2B6D1")
                    WidgetWeatherScene.DRIZZLE, WidgetWeatherScene.RAIN -> listOf("#2E4869", "#203754", "#122A43", "#8BCCE4")
                    WidgetWeatherScene.STORM -> listOf("#3C3D65", "#282D4E", "#171F39", "#9C9BCB")
                    WidgetWeatherScene.FOG -> listOf("#43586B", "#33485B", "#21394B", "#B5CBD6")
                    WidgetWeatherScene.SNOW -> listOf("#3E5772", "#2D435E", "#1B304A", "#D2E5F3")
                    else -> error("Unknown scenes do not imply night")
                }
                scene == WidgetWeatherScene.CLEAR -> listOf("#3678AD", "#235D91", "#16446F", "#A9DFF7")
                scene == WidgetWeatherScene.PARTLY_CLOUDY -> listOf("#42749F", "#315F8C", "#21486F", "#C3E3F1")
                scene == WidgetWeatherScene.CLOUDY -> listOf("#5A748F", "#415E7C", "#2B4663", "#CADDE9")
                scene == WidgetWeatherScene.DRIZZLE -> listOf("#4E7891", "#345C7B", "#234460", "#A9DDE8")
                scene == WidgetWeatherScene.RAIN -> listOf("#456D91", "#2B5277", "#183C61", "#98D8F0")
                scene == WidgetWeatherScene.STORM -> listOf("#53577F", "#3B4269", "#252F50", "#B6B6E4")
                scene == WidgetWeatherScene.FOG -> listOf("#4F6D80", "#486878", "#32515F", "#D2E3E8")
                scene == WidgetWeatherScene.SNOW -> listOf("#4D7390", "#3C6182", "#294B6A", "#D5ECF7")
                else -> listOf("#627487", "#465D71", "#30475C", "#B5CFDF")
            }.map(Color::parseColor)
            // Weather owns its palette; launcher light/dark mode must not imply day/night.
            return WidgetWeatherStyle(scene, night, colors[0], colors[1], colors[2], colors[3])
        }
    }
}
