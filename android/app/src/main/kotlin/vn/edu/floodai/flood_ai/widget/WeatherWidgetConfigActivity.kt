package vn.edu.floodai.flood_ai.widget

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView
import androidx.core.widget.doAfterTextChanged
import org.json.JSONObject
import java.text.Normalizer

class WeatherWidgetConfigActivity : Activity() {
    private var request: Thread? = null

    override fun onDestroy() {
        request?.interrupt()
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val result = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
        setResult(RESULT_CANCELED, result)
        val kind = WidgetKind.forId(this, id) ?: return finish()
        val store = WeatherWidgetStore
        val selected = store.target(this, id)
        val registry = kind.registry
        val inset = (20 * resources.displayMetrics.density).toInt()
        val search = EditText(this).apply {
            hint = if (kind == WidgetKind.RIVER) "Tìm điểm dự báo" else "Tìm khu vực"
            setSingleLine()
        }
        val status = TextView(this).apply { setPadding(0, inset / 2, 0, inset / 2) }
        val list = ListView(this)
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(inset, 0, inset, 0)
            addView(search)
            addView(status)
            addView(list, LinearLayout.LayoutParams(-1, 0, 1f))
        }
        val choices = ArrayAdapter<String>(this, android.R.layout.simple_list_item_single_choice)
        list.choiceMode = ListView.CHOICE_MODE_SINGLE
        list.adapter = choices
        val fallback = if (kind == WidgetKind.RIVER) null else store.cachedArea(this)
        var rows = (store.catalog(this, registry) + listOfNotNull(selected, fallback))
            .filter(kind::supports).distinctBy { it.getString("code") }
        var visible = rows
        var chosen = selected
        val dialog = AlertDialog.Builder(this)
            .setTitle(kind.title)
            .setView(panel)
            .setNegativeButton("Hủy") { _, _ -> finish() }
            .setPositiveButton(if (selected == null) "Thêm" else "Lưu") { _, _ ->
                val target = chosen
                if (target != null && kind.supports(target) && WidgetKind.forId(this, id) == kind) {
                    store.select(this, id, target)
                    WeatherWidget.render(this, id)
                    WeatherWidget.schedule(this, immediate = true)
                    setResult(RESULT_OK, result)
                }
                finish()
            }
            .setNeutralButton("Tải lại", null)
            .setOnCancelListener { finish() }.show()
        fun normalized(s: String) = Normalizer.normalize(s.lowercase(), Normalizer.Form.NFD)
            .replace(Regex("\\p{Mn}+"), "").replace('đ', 'd')
        fun refresh() {
            val term = normalized(search.text.toString().trim())
            visible = rows.filter { normalized(it.getString("name") + " " + it.getString("code")).contains(term) }
            choices.clear()
            val counts = rows.groupingBy { it.getString("name") }.eachCount()
            choices.addAll(visible.map {
                val name = it.getString("name")
                if (counts[name] == 1) name else "$name · ${it.getString("code")}"
            })
            list.clearChoices()
            val index = visible.indexOfFirst { it.optString("code") == chosen?.optString("code") }
            if (index >= 0) list.setItemChecked(index, true)
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).isEnabled = index >= 0
        }
        search.doAfterTextChanged { refresh() }
        list.setOnItemClickListener { _, _, position, _ ->
            chosen = visible[position]
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).isEnabled = true
        }
        fun load() {
            val retry = dialog.getButton(AlertDialog.BUTTON_NEUTRAL)
            retry.isEnabled = false
            status.text = "Đang tải danh mục…"
            request = Thread {
                val fetched = runCatching { kind.fetchCatalog() }.getOrNull()
                runOnUiThread {
                    if (isDestroyed || isFinishing) return@runOnUiThread
                    if (fetched != null) {
                        rows = fetched
                        store.saveCatalog(this, registry, rows)
                        chosen = rows.find { it.optString("code") == chosen?.optString("code") }
                    }
                    status.text = when {
                        fetched == null && rows.isEmpty() -> "Chưa tải được danh mục. Kiểm tra mạng và thử lại."
                        fetched == null -> "Đang dùng danh mục đã lưu."
                        rows.isEmpty() -> "Chưa có mục được hỗ trợ."
                        else -> "Chọn nơi muốn theo dõi"
                    }
                    retry.isEnabled = true
                    refresh()
                }
            }.also { it.start() }
        }
        dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener { load() }
        refresh()
        load()
    }
}
