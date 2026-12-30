package id.danish.danish

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.OverlaySettings
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.CanvasOverlay
import androidx.media3.effect.MatrixTransformation
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.RgbMatrix
import androidx.media3.effect.StaticOverlaySettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import io.flutter.plugin.common.MethodCall
import java.io.File
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Menggabungkan foto, video, judul, dan musik menjadi satu berkas MP4, sepenuhnya di HP. */
@OptIn(UnstableApi::class)
class VideoKenangan(private val c: Context, private val m: MethodCall, private val maju: (Int) -> Unit, private val selesai: (String?) -> Unit) {
    private var t: Transformer? = null
    private val h = Handler(Looper.getMainLooper())
    private var beres = false
    private val huruf: Typeface = Typeface.createFromAsset(c.assets, "flutter_assets/assets/fonts/Gabarito-Bold.ttf")

    fun mulai() {
        val lebar = m.argument<Int>("lebar")!!
        val tinggi = m.argument<Int>("tinggi")!!
        val buku = m.argument<Map<String, Any?>>("buku")
        val isi = if (buku != null) listOf(bukunya(buku, lebar, tinggi)) else m.argument<List<Map<String, Any?>>>("klip")!!.mapIndexed { n, k -> satu(k, n, lebar, tinggi) }
        val foto = EditedMediaItemSequence.Builder(isi).build()
        val urutan = arrayListOf(foto)
        m.argument<String>("musik")?.let {
            val lagu = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(File(it)))).setRemoveVideo(true).build()
            urutan.add(EditedMediaItemSequence.Builder(lagu).setIsLooping(true).build())
        }
        // Bunyi kertas saat halaman dibalik, sudah disusun sepanjang videonya
        m.argument<String>("bunyi")?.let { urutan.add(EditedMediaItemSequence.Builder(EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(File(it)))).build()).build()) }
        val susunan = Composition.Builder(urutan).setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL).build()
        val x = Transformer.Builder(c).setVideoMimeType(MimeTypes.VIDEO_H264).setAudioMimeType(MimeTypes.AUDIO_AAC).addListener(object : Transformer.Listener {
            override fun onCompleted(s: Composition, r: ExportResult) = akhiri(null)
            override fun onError(s: Composition, r: ExportResult, e: ExportException) { Log.e("Harikita", "video", e); akhiri(e.errorCodeName) }
        }).build()
        t = x
        x.start(susunan, m.argument<String>("ke")!!)
        val p = ProgressHolder()
        h.post(object : Runnable {
            override fun run() {
                if (beres) return
                if (x.getProgress(p) == Transformer.PROGRESS_STATE_AVAILABLE) maju(p.progress)
                h.postDelayed(this, 400)
            }
        })
    }

    fun batal() { if (beres) return; t?.cancel(); akhiri("batal") }

    private fun akhiri(g: String?) { if (beres) return; beres = true; h.removeCallbacksAndMessages(null); selesai(g) }

    private fun satu(k: Map<String, Any?>, n: Int, lebar: Int, tinggi: Int): EditedMediaItem {
        val video = k["video"] == true
        val lamaMs = (k["ms"] as Number).toLong()
        val lamaUs = lamaMs * 1000
        val b = MediaItem.Builder().setUri(Uri.fromFile(File(k["jalur"] as String)))
        if (video) b.setClippingConfiguration(MediaItem.ClippingConfiguration.Builder().setEndPositionMs(lamaMs).build()) else b.setImageDurationMs(lamaMs)
        // Waktu dihitung dari bingkai pertama klip ini
        var awal = -1L
        val kini = { us: Long -> if (awal < 0 || us < awal) awal = us; us - awal }
        val efek = arrayListOf<Effect>(Presentation.createForWidthAndHeight(lebar, tinggi, Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP))
        // Klip diam dipakai strip bergerak: gambarnya berganti seketika, tanpa membesar dan tanpa memudar
        val diam = k["diam"] == true
        if (!video && !diam) efek.add(MatrixTransformation { us ->
            val f = (kini(us).toFloat() / lamaUs).coerceIn(0f, 1f)
            val s = if (n % 2 == 0) 1.02f + .1f * f else 1.12f - .1f * f
            Matrix().apply { setScale(s, s) }
        })
        if (!diam) efek.add(object : RgbMatrix {
            override fun getMatrix(us: Long, hdr: Boolean): FloatArray {
                val x = kini(us)
                val g = minOf(x / 300_000f, (lamaUs - x) / 300_000f).coerceIn(0f, 1f)
                return floatArrayOf(g, 0f, 0f, 0f, 0f, g, 0f, 0f, 0f, 0f, g, 0f, 0f, 0f, 0f, 1f)
            }
        })
        val judul = k["judul"] as String
        val ket = k["ket"] as String
        if (judul.isNotEmpty() || ket.isNotEmpty()) efek.add(OverlayEffect(listOf(Tulisan(judul, ket, lebar, n == 0))))
        val e = EditedMediaItem.Builder(b.build()).setEffects(Effects(emptyList(), efek))
        if (video) e.setRemoveAudio(true) else e.setFrameRate(30)
        return e.build()
    }

    /** Buku yang terbuka halaman demi halaman. Gambar halamannya sudah jadi, di sini hanya dibalik. */
    private fun bukunya(b: Map<String, Any?>, lebar: Int, tinggi: Int): EditedMediaItem {
        val l = LembarBuku(b)
        val dasar = MediaItem.Builder().setUri(Uri.fromFile(File(b["dasar"] as String))).setImageDurationMs(l.lama).build()
        val efek = listOf(Presentation.createForWidthAndHeight(lebar, tinggi, Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP), OverlayEffect(listOf(l)))
        return EditedMediaItem.Builder(dasar).setEffects(Effects(emptyList(), efek)).setFrameRate(25).build()
    }

    private class LembarBuku(b: Map<String, Any?>) : CanvasOverlay(true) {
        private val hal = (b["hal"] as List<*>).map { it as String }
        private val tiap = (b["tiap"] as Number).toLong() * 1000
        private val balik = (b["balik"] as Number).toLong() * 1000
        private val latar = (b["latar"] as Number).toInt()
        private val belakang = (b["kertas"] as Number).toInt()
        private val jilid: Bitmap? = BitmapFactory.decodeFile(b["jilid"] as String)
        val lama = (tiap * hal.size + balik * (hal.size - 1)) / 1000
        private val ada = HashMap<Int, Bitmap>()
        private var alas: Bitmap? = null
        private var awal = -1L
        private var terakhir = -1L
        private val halus = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
        private val cat = Paint(Paint.ANTI_ALIAS_FLAG)

        private fun gambar(k: Int): Bitmap {
            ada.keys.filter { it < k - 1 }.forEach { ada.remove(it)?.recycle() }
            return ada.getOrPut(k) { BitmapFactory.decodeFile(hal[k]) ?: Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888) }
        }

        override fun onDraw(c: Canvas, us: Long) {
            if (awal < 0 || us < awal) awal = us
            val x = us - awal
            val k = (x / (tiap + balik)).toInt().coerceIn(0, hal.size - 1)
            val sisa = x - k * (tiap + balik)
            val p = if (k == hal.size - 1 || sisa <= tiap) 0f else ((sisa - tiap).toFloat() / balik).coerceIn(0f, 1f)
            val t = p * p * (3 - 2 * p)
            // Halaman yang diam tidak perlu digambar ulang
            val kunci = k * 100_000L + (t * 99_999).toLong()
            if (kunci == terakhir) return
            terakhir = kunci
            val atas = gambar(k)
            val w = atas.width.toFloat()
            val h = atas.height.toFloat()
            val x0 = (c.width - w) / 2
            val y0 = (c.height - h) / 2
            c.drawBitmap(alas ?: siapkanAlas(c.width, c.height, x0, y0, w, h).also { alas = it }, 0f, 0f, null)
            c.save()
            c.translate(x0, y0)
            if (t <= 0f) c.drawBitmap(atas, 0f, 0f, halus) else {
                c.drawBitmap(gambar(k + 1), 0f, 0f, halus)
                balikkan(c, atas, w, h, t)
            }
            jilid?.let { c.drawBitmap(it, null, RectF(0f, 0f, w, h), halus) }
            c.restore()
        }

        /** Meja dan bayangan bukunya sama di setiap bingkai. */
        private fun siapkanAlas(l: Int, t: Int, x0: Float, y0: Float, w: Float, h: Float): Bitmap {
            val b = Bitmap.createBitmap(l, t, Bitmap.Config.ARGB_8888)
            val c = Canvas(b)
            c.drawColor(latar)
            val u = w / 100
            c.drawRect(x0 + u, y0 + 3 * u, x0 + w - u, y0 + h + 2 * u, Paint().apply { color = 0x99000000.toInt(); maskFilter = BlurMaskFilter(5 * u, BlurMaskFilter.Blur.NORMAL) })
            for (n in 3 downTo 1) { cat.color = gelapkan(belakang, .12f + .07f * n); c.drawRect(x0 + n * .5f * u, y0 + n * .45f * u, x0 + w + n * .5f * u, y0 + h + n * .45f * u, cat) }
            return b
        }
        private fun gelapkan(w: Int, x: Float) = Color.rgb((Color.red(w) * (1 - x)).toInt(), (Color.green(w) * (1 - x)).toInt(), (Color.blue(w) * (1 - x)).toInt())

        /** Rumus lengkungnya sama dengan pembaca buku di aplikasi: kertas dibagi menjadi bilah tegak yang diputar bertahap. */
        private fun balikkan(c: Canvas, g: Bitmap, w: Float, h: Float, t: Float) {
            val n = 26
            val a = PI.toFloat() * t
            val lengkung = sin(a) * .95f
            val jauh = w * 4.2f
            val sw = w / n
            val tengah = w / 2
            fun sudut(i: Int) = (a + lengkung * ((i + .5f) / n - .4f)).coerceIn(0f, PI.toFloat())
            var x = 0f
            var z = 0f
            for (i in 0 until n) { x += sw * cos(sudut(i)); z += sw * sin(sudut(i)) }
            val tepi = max(w * .02f, tengah + (x - tengah) * jauh / (jauh - z))
            val b0 = max(0f, tepi - w * .1f)
            cat.shader = LinearGradient(b0, 0f, tepi + w * .22f, 0f, Color.argb((87 * sin(a)).toInt().coerceIn(0, 255), 0, 0, 0), Color.TRANSPARENT, Shader.TileMode.CLAMP)
            cat.color = Color.BLACK
            c.drawRect(0f, 0f, min(w, tepi + w * .22f), h, cat)
            cat.shader = null
            x = 0f
            z = 0f
            val m = Matrix()
            val asal = Rect()
            val ke = RectF()
            for (i in 0 until n) {
                val q = sudut(i)
                val ct = cos(q)
                val st = sin(q)
                m.setValues(floatArrayOf(ct - tengah * st / jauh, 0f, x - tengah * z / jauh, -(h / 2) * st / jauh, 1f, -(h / 2) * z / jauh, -st / jauh, 0f, (jauh - z) / jauh))
                val lebih = if (i == n - 1) 0f else 1.2f
                ke.set(0f, 0f, sw + lebih, h)
                c.save()
                c.concat(m)
                if (-st * (tengah - x - ct * sw / 2) + ct * (jauh - z - st * sw / 2) > 0) {
                    asal.set((i * sw).toInt(), 0, min(g.width, ((i + 1) * sw + lebih).toInt() + 1), g.height)
                    ke.set(asal.left - i * sw, 0f, asal.right - i * sw, h)
                    c.drawBitmap(g, asal, ke, halus)
                    cat.color = Color.argb((255 * (.34f * (1 - ct)).coerceIn(0f, .5f)).toInt(), 0, 0, 0)
                } else {
                    cat.color = belakang
                    c.drawRect(ke, cat)
                    cat.color = Color.argb((255 * (.05f + .22f * st)).toInt(), 0, 0, 0)
                }
                c.drawRect(ke, cat)
                c.restore()
                x += sw * ct
                z += sw * st
            }
        }

        override fun release() { super.release(); ada.values.forEach { it.recycle() }; ada.clear(); alas?.recycle(); alas = null; jilid?.recycle() }
    }

    private inner class Tulisan(val judul: String, val ket: String, val lebar: Int, val besar: Boolean) : BitmapOverlay() {
        private var g: Bitmap? = null
        private val letak = StaticOverlaySettings.Builder().setBackgroundFrameAnchor(0f, -.88f).setOverlayFrameAnchor(0f, -1f).build()
        override fun getOverlaySettings(us: Long): OverlaySettings = letak
        override fun getBitmap(us: Long): Bitmap = g ?: gambar().also { g = it }
        private fun baris(s: String, u: Float, maks: Int): StaticLayout {
            val p = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply { typeface = huruf; textSize = u; color = Color.WHITE; setShadowLayer(u * .22f, 0f, u * .04f, 0xCC000000.toInt()) }
            return StaticLayout.Builder.obtain(s, 0, s.length, p, (lebar * .86f).toInt()).setAlignment(Layout.Alignment.ALIGN_NORMAL).setMaxLines(maks).setEllipsize(TextUtils.TruncateAt.END).build()
        }
        private fun gambar(): Bitmap {
            val a = baris(judul, lebar.coerceAtMost(1080) * if (besar) .1f else .07f, 3)
            val b = baris(ket, lebar.coerceAtMost(1080) * .038f, 1)
            val t = 24
            val r = Bitmap.createBitmap((lebar * .86f).toInt() + 2 * t, a.height + b.height + 2 * t, Bitmap.Config.ARGB_8888)
            Canvas(r).apply { translate(t.toFloat(), t.toFloat()); a.draw(this); translate(0f, a.height.toFloat()); b.draw(this) }
            return r
        }
    }
}
