package vn.edu.floodai.flood_ai.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.util.Log
import android.widget.RemoteViews
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.TimeUnit
import org.json.JSONObject
import vn.edu.floodai.flood_ai.MainActivity
import vn.edu.floodai.flood_ai.R

class WeatherWidgetProvider : FloodWidgetProvider()
class RainWidgetProvider : FloodWidgetProvider()
class RiverWidgetProvider : FloodWidgetProvider()

open class FloodWidgetProvider : AppWidgetProvider() {
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        if (WeatherWidgetStore.config(context, id) == null) return
        WeatherWidget.render(context, id)
        if (WidgetKind.forId(context, id) == WidgetKind.WEATHER && WidgetLayout.read(context, id).wide) {
            val area = WeatherWidgetStore.target(context, id) ?: return
            val request = RequestKey(Source.HOURLY, area.getLong("id").toString())
            val data = WeatherWidgetStore.read(context, request)
            if (data == null || isOld(data, WeatherWidgetStore.failed(context, request), System.currentTimeMillis())) {
                WeatherWidget.schedule(context, immediate = true)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { WeatherWidget.render(context, it) }
        WeatherWidget.schedule(context, immediate = false)
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        WeatherWidgetStore.delete(context, ids)
        if (WeatherWidget.activeIds(context).isEmpty()) WeatherWidget.cancel(context)
    }

    override fun onDisabled(context: Context) {
        if (WeatherWidget.activeIds(context).isEmpty()) WeatherWidget.cancel(context)
    }
}

internal object WeatherWidget {
    const val openAction = "vn.edu.floodai.flood_ai.OPEN_WEATHER_WIDGET"
    private const val period = "floodai.widget.refresh.periodic"
    private const val refresh = "floodai.widget.refresh.once"
    private val network = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

    fun activeIds(context: Context): List<Int> {
        val manager = AppWidgetManager.getInstance(context)
        return WidgetKind.entries.flatMap { kind ->
            manager.getAppWidgetIds(ComponentName(context, kind.provider)).filter {
                WeatherWidgetStore.config(context, it) != null
            }
        }
    }

    fun requests(kind: WidgetKind, target: JSONObject, wide: Boolean): List<RequestKey> {
        if (kind == WidgetKind.RIVER) return if (supportedPoint(target))
            listOf(RequestKey(Source.RIVER, target.getString("code"))) else emptyList()
        val id = target.getLong("id").toString()
        if (kind == WidgetKind.RAIN) return listOf(RequestKey(Source.HOURLY, id))
        return listOfNotNull(RequestKey(Source.CURRENT, id), if (wide) RequestKey(Source.HOURLY, id) else null)
    }

    fun plan(context: Context): Map<RequestKey, List<Int>> {
        val groups = mutableMapOf<RequestKey, MutableList<Int>>()
        for (id in activeIds(context)) {
            val target = WeatherWidgetStore.target(context, id) ?: continue
            val kind = WidgetKind.forId(context, id) ?: continue
            for (request in requests(kind, target, WidgetLayout.read(context, id).wide)) {
                groups.getOrPut(request) { mutableListOf() }.add(id)
            }
        }
        return groups
    }

    fun schedule(context: Context, immediate: Boolean) {
        if (activeIds(context).isEmpty()) return
        val work = WorkManager.getInstance(context)
        val periodic = PeriodicWorkRequestBuilder<WeatherWidgetWorker>(60, TimeUnit.MINUTES)
            .setInitialDelay(60, TimeUnit.MINUTES)
            .setConstraints(network)
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
            .build()
        work.enqueueUniquePeriodicWork(period, ExistingPeriodicWorkPolicy.KEEP, periodic)
        if (immediate) {
            val once = OneTimeWorkRequestBuilder<WeatherWidgetWorker>()
                .setConstraints(network)
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
                .build()
            // One queued job reads all active configurations when connectivity returns.
            work.enqueueUniqueWork(refresh, ExistingWorkPolicy.KEEP, once)
        }
    }

    fun cancel(context: Context) {
        WorkManager.getInstance(context).apply {
            cancelUniqueWork(period)
            cancelUniqueWork(refresh)
        }
    }

    fun publish(context: Context, origin: String, raw: JSONObject, source: Source = Source.CURRENT): Boolean {
        if (origin.trimEnd('/') != WeatherWidgetStore.origin) return false
        val request = RequestKey(source, if (source == Source.RIVER) raw.getString("stationCode")
            else raw.getLong("areaId").toString())
        val widgets = plan(context)[request] ?: return false
        val data = when (source) {
            Source.CURRENT -> weatherSnapshot(raw)
            Source.HOURLY -> forecastSnapshot(raw)
            Source.RIVER -> riverSnapshot(raw)
        }
        if (source == Source.RIVER && !matchesPoint(context, widgets, data)) return false
        if (!WeatherWidgetStore.write(context, request, data)) return false
        widgets.forEach { render(context, it) }
        return true
    }

    fun matchesPoint(context: Context, ids: List<Int>, data: JSONObject) = ids.any {
        val point = WeatherWidgetStore.target(context, it)
        point?.optString("code") == data.getString("stationCode") &&
            point.optString("basinCode") == data.getString("basinCode")
    }

    fun areaToOpen(context: Context, launch: Intent): String? {
        if (launch.action != openAction) return null
        val id = launch.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        if (!activeIds(context).contains(id)) return null
        val target = WeatherWidgetStore.target(context, id)
        if (WidgetKind.forId(context, id) == WidgetKind.RIVER) {
            return target?.takeIf(::supportedPoint)?.let { JSONObject().put("river", it).toString() }
        }
        return target?.toString() ?: "{}"
    }

    @Synchronized
    fun render(context: Context, id: Int) {
        val kind = WidgetKind.forId(context, id) ?: return
        val area = WeatherWidgetStore.target(context, id)
        val size = WidgetLayout.read(context, id)
        val views = RemoteViews(context.packageName, if (kind != WidgetKind.WEATHER || size.wide) R.layout.flood_widget_wide else R.layout.flood_weather_widget)
        val launch = Intent(context, MainActivity::class.java).apply {
            action = openAction
            data = Uri.parse("floodai-widget://weather/$id")
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        views.setOnClickPendingIntent(R.id.flood_widget_root, PendingIntent.getActivity(
            context, id, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        ))
        if (kind == WidgetKind.RIVER) {
            val request = area?.let { requests(kind, it, true).firstOrNull() }
            val river = request?.let { WeatherWidgetStore.read(context, it) }
                ?.takeIf { matchesPoint(context, listOf(id), it) }
            WidePanel(context, views, size, System.currentTimeMillis()).river(
                area?.optString("name") ?: "Sông ngòi", river,
                request?.let { WeatherWidgetStore.failed(context, it) } ?: true)
            AppWidgetManager.getInstance(context).updateAppWidget(id, views)
            return
        }
        val areaName = area?.optString("name") ?: WeatherWidgetApi.areaName
        val key = area?.let { RequestKey(Source.CURRENT, it.getLong("id").toString()) }
        if (kind == WidgetKind.RAIN) {
            val request = key?.copy(source = Source.HOURLY)
            WidePanel(context, views, size, System.currentTimeMillis()).rain(areaName,
                request?.let { WeatherWidgetStore.read(context, it) },
                request?.let { WeatherWidgetStore.failed(context, it) } ?: true)
            AppWidgetManager.getInstance(context).updateAppWidget(id, views)
            return
        }
        val snapshot = key?.let { WeatherWidgetStore.read(context, it) }
        val failed = key?.let { WeatherWidgetStore.failed(context, it) } ?: WeatherWidgetStore.catalogFailed(context)
        if (size.wide) {
            val hourly = key?.copy(source = Source.HOURLY)
            WidePanel(context, views, size, System.currentTimeMillis()).weather(areaName, snapshot,
                hourly?.let { WeatherWidgetStore.read(context, it) }, failed,
                hourly?.let { WeatherWidgetStore.failed(context, it) } ?: failed)
        } else if (snapshot == null) {
            WeatherWidgetPresentation.apply(context, id, views, -1, null, areaName, "—",
                if (failed) "Chưa có dữ liệu" else "Đang chờ dữ liệu",
                "Mở FloodAI để cập nhật", false)
        } else {
            val temperature = snapshot.optDouble("temperatureC")
            val temperatureText = formatNumber(temperature, suffix = "°")
            val code = snapshot.optInt("weatherCode", -1)
            val fetchedAt = snapshot.getLong("fetchedAtMs")
            val stale = failed || snapshot.optBoolean("isStale") ||
                System.currentTimeMillis() - fetchedAt > TimeUnit.HOURS.toMillis(2)
            val clock = SimpleDateFormat("HH:mm · dd/MM", Locale.forLanguageTag("vi-VN")).apply {
                timeZone = TimeZone.getTimeZone(snapshot.getString("timeZone"))
            }.format(Date(fetchedAt))
            WeatherWidgetPresentation.apply(context, id, views, code,
                if (snapshot.isNull("isDay")) null else snapshot.getBoolean("isDay"),
                areaName, temperatureText, conditionLabel(code),
                (if (stale) "Dữ liệu cũ" else "Cập nhật") + "\n" + clock, stale)
        }
        AppWidgetManager.getInstance(context).updateAppWidget(id, views)
    }

    fun conditionLabel(code: Int): String = when (code) {
        0 -> "Trời quang"
        1 -> "Ít mây"
        2 -> "Mây rải rác"
        3 -> "Nhiều mây"
        45, 48 -> "Sương mù"
        51, 53, 55 -> "Mưa phùn"
        56, 57 -> "Mưa phùn đóng băng"
        61 -> "Mưa nhẹ"
        63 -> "Mưa vừa"
        65 -> "Mưa lớn"
        66, 67 -> "Mưa đóng băng"
        71, 73, 75, 77 -> "Tuyết rơi"
        80, 81, 82 -> "Mưa rào"
        85, 86 -> "Mưa tuyết"
        95 -> "Dông"
        96, 99 -> "Dông kèm mưa đá"
        else -> "Chưa có thông tin"
    }
}

class WeatherWidgetWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result = synchronized(refreshLock) {
        val context = applicationContext
        val widgets = WeatherWidget.activeIds(context)
        if (widgets.isEmpty() || isStopped) return@synchronized Result.success()
        val unresolved = widgets.filter {
            WeatherWidgetStore.config(context, it) == WeatherWidgetStore.pending &&
                WidgetKind.forId(context, it) == WidgetKind.WEATHER
        }
        var retry = false
        if (unresolved.isNotEmpty()) {
            try {
                val area = WeatherWidgetStore.cachedArea(context) ?: WeatherWidgetApi.findArea().also {
                    WeatherWidgetStore.rememberArea(context, it)
                }
                unresolved.forEach { WeatherWidgetStore.assign(context, it, area) }
            } catch (error: Exception) {
                WeatherWidgetStore.markCatalogFailure(context)
                unresolved.forEach { WeatherWidget.render(context, it) }
                retry = true
            }
        }
        val completed = mutableSetOf<RequestKey>()
        // Pick up newly configured targets if the user added a widget during a fetch.
        while (!isStopped) {
            val plan = WeatherWidget.plan(context).filterKeys { it !in completed }
            if (plan.isEmpty()) break
            completed.addAll(plan.keys)
            retry = refresh(context, plan, { isStopped }) { request ->
                when (request.source) {
                    Source.CURRENT -> WeatherWidgetApi.current(request.target.toLong())
                    Source.HOURLY -> WeatherWidgetApi.forecast(request.target.toLong())
                    Source.RIVER -> WeatherWidgetApi.river(request.target).also {
                        require(WeatherWidget.matchesPoint(context, plan.getValue(request), it))
                    }
                }
            } || retry
        }
        if (!isStopped) WeatherWidget.activeIds(context).forEach { WeatherWidget.render(context, it) }
        if (retry && runAttemptCount < 3) Result.retry() else Result.success()
    }

    companion object {
        private val refreshLock = Any()

        internal fun refresh(context: Context, plan: Map<RequestKey, List<Int>>, stopped: () -> Boolean,
            fetch: (RequestKey) -> JSONObject): Boolean {
            var retry = false
            for (key in plan.keys) {
                if (stopped()) break
                val last = WeatherWidgetStore.read(context, key)
                val fetched = last?.getLong("fetchedAtMs")
                if (last != null && !last.optBoolean("isStale") && !WeatherWidgetStore.failed(context, key) &&
                    System.currentTimeMillis() - fetched!! < TimeUnit.MINUTES.toMillis(10)) continue
                try {
                    val next = fetch(key)
                    if (!stopped()) WeatherWidgetStore.write(context, key, next)
                } catch (error: Exception) {
                    if (stopped()) break
                    WeatherWidgetStore.markFailure(context, key, fetched)
                    Log.w("FloodWeatherWidget", "Refresh failed for ${key.source}: ${error.message}")
                    retry = true
                }
            }
            return retry
        }
    }
}
