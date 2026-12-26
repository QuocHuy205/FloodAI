package vn.edu.floodai.flood_ai

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import vn.edu.floodai.flood_ai.widget.WeatherWidget
import vn.edu.floodai.flood_ai.widget.Source

class MainActivity : FlutterActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetArea: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) pendingWidgetArea = WeatherWidget.areaToOpen(this, intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "floodai/weather_widget")
        widgetChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "takeArea" -> {
                    val area = pendingWidgetArea
                    pendingWidgetArea = null
                    result.success(area)
                }
                "publish", "publishForecast", "publishRiver" -> {
                    try {
                        val origin = requireNotNull(call.argument<String>("origin"))
                        val data = JSONObject(requireNotNull(call.argument<String>("snapshot")))
                        val source = when (call.method) {
                            "publishForecast" -> Source.HOURLY
                            "publishRiver" -> Source.RIVER
                            else -> Source.CURRENT
                        }
                        result.success(WeatherWidget.publish(this, origin, data, source))
                    } catch (error: Exception) {
                        result.error("widget_publish", "Invalid weather snapshot", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        WeatherWidget.areaToOpen(this, intent)?.let {
            pendingWidgetArea = it
            widgetChannel?.invokeMethod("areaAvailable", null)
        }
    }
}
