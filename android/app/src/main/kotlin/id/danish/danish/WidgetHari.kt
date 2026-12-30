package id.danish.danish

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.os.Bundle
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit

/** Widget yang isinya bergantung pada tanggal, jadi digambar ulang setiap lewat tengah malam. */
abstract class WidgetHari : AppWidgetProvider() {
    abstract fun gambar(c: Context, m: AppWidgetManager, id: Int): RemoteViews

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        ids.forEach { try { m.updateAppWidget(it, gambar(c, m, it)) } catch (e: Exception) { Log.w("Harikita", "widget: ${e.message}") } }
        if (ids.isNotEmpty()) jadwalkan(c)
    }

    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: Bundle) = onUpdate(c, m, intArrayOf(id))

    /** Tidak membangunkan HP: dijalankan saat layar menyala pertama kali setelah tengah malam. */
    private fun jadwalkan(c: Context) {
        val n = ComponentName(c, javaClass)
        val i = Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE).setComponent(n).putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, AppWidgetManager.getInstance(c).getAppWidgetIds(n))
        val besok = LocalDate.now().plusDays(1).atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli() + 5000
        c.getSystemService(AlarmManager::class.java)?.set(AlarmManager.RTC, besok, PendingIntent.getBroadcast(c, 0, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
    }

    companion object {
        val SEMUA = listOf(WidgetLiburan::class.java, WidgetFoto::class.java, WidgetAnggaran::class.java)

        fun segarkan(c: Context) {
            val m = AppWidgetManager.getInstance(c) ?: return
            SEMUA.forEach { k -> val n = m.getAppWidgetIds(ComponentName(c, k)); if (n.isNotEmpty()) k.getDeclaredConstructor().newInstance().onUpdate(c, m, n) }
        }

        fun isi(c: Context, k: String): String = c.getSharedPreferences("widget", Context.MODE_PRIVATE).getString(k, null).orEmpty()

        fun buka(c: Context, a: String?): PendingIntent = PendingIntent.getActivity(c, 10, Intent(c, MainActivity::class.java).setAction("id.danish.widget.$a").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).apply { if (a != null) putExtra("aksi", a) }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
}

class WidgetLiburan : WidgetHari() {
    override fun gambar(c: Context, m: AppWidgetManager, id: Int): RemoteViews {
        val kini = LocalDate.now()
        val a = JSONArray(isi(c, "liburan").ifEmpty { "[]" })
        val t = (0 until a.length()).map(a::getJSONObject).firstOrNull { LocalDate.parse(it.getString("akhir")) >= kini }
        return RemoteViews(c.packageName, R.layout.widget_liburan).apply {
            if (t == null) {
                setViewVisibility(R.id.angka, View.GONE); setTextViewText(R.id.satuan, "Belum ada liburan"); setTextViewText(R.id.nama, "Tekan untuk merencanakan")
            } else {
                val mulai = LocalDate.parse(t.getString("mulai")); val n = ChronoUnit.DAYS.between(kini, mulai)
                setTextViewText(R.id.nama, t.getString("nama")); setViewVisibility(R.id.angka, if (n == 1L) View.GONE else View.VISIBLE)
                if (n > 0) { setTextViewText(R.id.angka, "$n"); setTextViewText(R.id.satuan, if (n == 1L) "Besok berangkat" else "hari lagi") }
                else { setTextViewText(R.id.angka, "${1 - n}"); setTextViewText(R.id.satuan, "hari ke-${1 - n} dari ${ChronoUnit.DAYS.between(mulai, LocalDate.parse(t.getString("akhir"))) + 1}"); setViewVisibility(R.id.angka, View.GONE) }
            }
            setOnClickPendingIntent(android.R.id.background, buka(c, if (t == null) "liburan" else "liburan:${t.getString("id")}"))
        }
    }
}

class WidgetAnggaran : WidgetHari() {
    override fun gambar(c: Context, m: AppWidgetManager, id: Int): RemoteViews {
        val o = JSONObject(isi(c, "anggaran").ifEmpty { "{}" })
        val kunci = o.optBoolean("kunci"); val ada = o.has("sisa"); val basi = ada && LocalDate.parse(o.getString("sampai")) < LocalDate.now()
        return RemoteViews(c.packageName, R.layout.widget_anggaran).apply {
            val penuh = ada && !basi
            setViewVisibility(R.id.batang, if (penuh) View.VISIBLE else View.GONE); setViewVisibility(R.id.dari, if (penuh) View.VISIBLE else View.GONE)
            if (penuh) {
                setTextViewText(R.id.judul, o.getString("judul")); setTextViewText(R.id.sisa, (if (o.getBoolean("lewat")) "Lewat " else "Sisa ") + o.getString("sisa"))
                setTextViewText(R.id.dari, o.getString("dari")); setProgressBar(R.id.batang, 1000, (o.getDouble("f") * 1000).toInt(), false)
            } else {
                setTextViewText(R.id.judul, "Sisa anggaran"); setTextViewText(R.id.sisa, if (kunci) "Terkunci" else if (basi) "Buka untuk memperbarui" else "Atur batas belanja")
            }
            setOnClickPendingIntent(android.R.id.background, buka(c, if (penuh) o.getString("aksi") else if (ada || kunci) null else "batas"))
        }
    }
}

class WidgetFoto : WidgetHari() {
    override fun gambar(c: Context, m: AppWidgetManager, id: Int): RemoteViews {
        val kini = LocalDate.now(); val a = JSONArray(isi(c, "foto").ifEmpty { "[]" }); val semua = (0 until a.length()).map(a::getJSONObject)
        val sama = semua.filter { it.getString("tgl").substring(5) == kini.toString().substring(5) && it.getString("tgl") < kini.toString() }
        val f = sama.ifEmpty { semua }.let { if (it.isEmpty()) null else it[(kini.toEpochDay() % it.size).toInt()] }
        val g = f?.let { potong(c, m, id, it.getString("p")) }
        return RemoteViews(c.packageName, R.layout.widget_foto).apply {
            setViewVisibility(R.id.foto, if (g == null) View.GONE else View.VISIBLE); if (g != null) setImageViewBitmap(R.id.foto, g)
            setTextViewText(R.id.nama, if (g == null) "Foto kenangan muncul di sini" else f.getString("t"))
            setOnClickPendingIntent(android.R.id.background, buka(c, if (g == null) null else "foto:${f.getString("id")}"))
        }
    }

    /** Dipotong seukuran widget dengan sudut bulat, dan digelapkan di bawah supaya tulisannya terbaca. */
    private fun potong(c: Context, m: AppWidgetManager, id: Int, jalur: String): Bitmap? {
        val o = m.getAppWidgetOptions(id); val d = c.resources.displayMetrics.density
        val lebar = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180).coerceAtLeast(80) * d; val tinggi = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 180).coerceAtLeast(80) * d
        val k = minOf(1f, 800f / maxOf(lebar, tinggi)); val w = (lebar * k).toInt(); val h = (tinggi * k).toInt()
        val b = BitmapFactory.Options().apply { inJustDecodeBounds = true }; BitmapFactory.decodeFile(jalur, b); if (b.outWidth <= 0) return null
        var s = 1; while (minOf(b.outWidth, b.outHeight) / (s * 2) >= maxOf(w, h)) s *= 2
        val g = BitmapFactory.decodeFile(jalur, BitmapFactory.Options().apply { inSampleSize = s }) ?: return null
        val r = maxOf(w.toFloat() / g.width, h.toFloat() / g.height); val pw = (w / r).toInt(); val ph = (h / r).toInt(); val x = (g.width - pw) / 2; val y = (g.height - ph) / 2
        return Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also { hasil ->
            Canvas(hasil).apply {
                clipPath(Path().apply { addRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), 22 * d * k, 22 * d * k, Path.Direction.CW) })
                drawBitmap(g, Rect(x, y, x + pw, y + ph), Rect(0, 0, w, h), Paint(Paint.FILTER_BITMAP_FLAG))
                drawRect(0f, h * .5f, w.toFloat(), h.toFloat(), Paint().apply { shader = LinearGradient(0f, h * .5f, 0f, h.toFloat(), 0, 0xB3000000.toInt(), Shader.TileMode.CLAMP) })
            }
            g.recycle()
        }
    }
}
