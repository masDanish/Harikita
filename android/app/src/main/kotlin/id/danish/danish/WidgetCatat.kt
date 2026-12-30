package id.danish.danish

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Widget layar utama: catat pengeluaran, pemasukan, struk, atau ucapan dengan satu sentuhan. */
class WidgetCatat : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = ids.forEach { m.updateAppWidget(it, tampilan(c)) }

    companion object {
        fun segarkan(c: Context) {
            val m = AppWidgetManager.getInstance(c) ?: return
            val n = ComponentName(c, WidgetCatat::class.java)
            if (m.getAppWidgetIds(n).isNotEmpty()) m.updateAppWidget(n, tampilan(c))
        }

        private fun tampilan(c: Context) = RemoteViews(c.packageName, R.layout.widget_catat).apply {
            setTextViewText(R.id.teks, c.getSharedPreferences("widget", Context.MODE_PRIVATE).getString("teks", null) ?: "Catat uang Anda")
            fun buka(a: String?, kode: Int) = PendingIntent.getActivity(c, kode, Intent(c, MainActivity::class.java).setAction("id.danish.widget.$a").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).apply { if (a != null) putExtra("aksi", a) }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            setOnClickPendingIntent(R.id.atas, buka(null, 0))
            setOnClickPendingIntent(R.id.keluar, buka("keluar", 1))
            setOnClickPendingIntent(R.id.masuk, buka("masuk", 2))
            setOnClickPendingIntent(R.id.struk, buka("struk", 3))
            setOnClickPendingIntent(R.id.suara, buka("suara", 4))
        }
    }
}
