package id.danish.danish

import android.app.Activity
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Rect
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.SoundPool
import android.os.Build
import android.util.Log
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation
import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.sqrt

/** Alat untuk buku tempel: gunting otomatis, rekaman suara, bunyi kecil, lampu layar, dan menyimpan halaman sebagai JPEG. */
class Studio(private val a: Activity, private val kabar: (String, Any?) -> Unit) {
    private var rekam: MediaRecorder? = null
    private var putar: MediaPlayer? = null
    private var pool: SoundPool? = null
    private val suara = HashMap<String, Int>()

    // ---------- Gambar ----------
    /** Menyimpan titik warna RGBA dari Flutter sebagai JPEG. */
    fun jpeg(titik: ByteArray, lebar: Int, tinggi: Int, ke: String, mutu: Int) {
        val b = Bitmap.createBitmap(lebar, tinggi, Bitmap.Config.ARGB_8888)
        try {
            b.copyPixelsFromBuffer(ByteBuffer.wrap(titik))
            File(ke).outputStream().use { if (!b.compress(Bitmap.CompressFormat.JPEG, mutu, it)) throw IOException("Gambar tidak tersimpan") }
        } finally { b.recycle() }
    }

    /** Memisahkan orang atau benda dari latarnya. Jawabannya "ya", "kosong" (tidak ada yang bisa dipisahkan), atau "unduh" (komponennya sedang disiapkan Google Play). */
    fun gunting(dari: String, ke: String, selesai: (String?, String?) -> Unit) {
        val s = SubjectSegmentation.getClient(SubjectSegmenterOptions.Builder().enableForegroundBitmap().build())
        ModuleInstall.getClient(a).areModulesAvailable(s).addOnSuccessListener { ada ->
            if (!ada.areModulesAvailable()) {
                ModuleInstall.getClient(a).installModules(ModuleInstallRequest.newBuilder().addApi(s).build())
                    .addOnSuccessListener { selesai("unduh", null) }.addOnFailureListener { selesai(null, it.message ?: "Layanan Google Play tidak tersedia") }
                return@addOnSuccessListener
            }
            val g = BitmapFactory.decodeFile(dari) ?: return@addOnSuccessListener selesai(null, "Foto tidak terbaca")
            s.process(InputImage.fromBitmap(g, 0)).addOnSuccessListener { h ->
                val b = h.foregroundBitmap
                val k = b?.let { tepi(it) }
                if (b == null || k == null) selesai("kosong", null) else Thread {
                    try {
                        val p = Bitmap.createBitmap(b, k.left, k.top, k.width(), k.height())
                        File(ke).outputStream().use { p.compress(Bitmap.CompressFormat.PNG, 100, it) }
                        a.runOnUiThread { selesai("ya", null) }
                    } catch (e: Exception) { a.runOnUiThread { selesai(null, e.message) } }
                }.start()
                s.close()
            }.addOnFailureListener { selesai(null, it.message); s.close() }
        }.addOnFailureListener { selesai(null, it.message ?: "Layanan Google Play tidak tersedia") }
    }

    /** Kotak terkecil yang masih memuat semua titik yang tidak bening. */
    private fun tepi(b: Bitmap): Rect? {
        val w = b.width; val h = b.height; val x = IntArray(w); var l = w; var t = h; var r = -1; var d = -1
        for (y in 0 until h) { b.getPixels(x, 0, w, 0, y, w, 1); for (i in 0 until w) if (x[i] ushr 24 > 40) { if (i < l) l = i; if (i > r) r = i; if (y < t) t = y; d = y } }
        return if (r - l < 12 || d - t < 12) null else Rect(l, t, r + 1, d + 1)
    }

    // ---------- Kaset suara ----------
    fun mulaiRekam(ke: String) {
        berhenti()
        rekam = (if (Build.VERSION.SDK_INT >= 31) MediaRecorder(a) else @Suppress("DEPRECATION") MediaRecorder()).apply {
            setAudioSource(MediaRecorder.AudioSource.MIC); setOutputFormat(MediaRecorder.OutputFormat.MPEG_4); setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setAudioSamplingRate(44100); setAudioEncodingBitRate(96000); setMaxDuration(60_000); setOutputFile(ke)
            setOnInfoListener { _, w, _ -> if (w == MediaRecorder.MEDIA_RECORDER_INFO_MAX_DURATION_REACHED) kabar("rekamPenuh", null) }
            prepare(); start()
        }
    }
    /** Keras suara 0 sampai 100, untuk gambar gelombang saat merekam. */
    fun keras(): Int = try { ((rekam?.maxAmplitude ?: 0) * 100 / 32767).coerceIn(0, 100) } catch (_: Exception) { 0 }
    fun selesaiRekam(): Boolean { val r = rekam ?: return false; rekam = null; return try { r.stop(); true } catch (e: RuntimeException) { Log.w("Harikita", "rekam: ${e.message}"); false } finally { r.release() } }
    fun putar(jalur: String) {
        berhenti()
        putar = MediaPlayer().apply { setDataSource(jalur); setOnCompletionListener { berhenti(); kabar("suaraSelesai", null) }; prepare(); start() }
    }
    fun berhenti() { putar?.let { try { it.stop() } catch (_: IllegalStateException) { }; it.release() }; putar = null }

    // ---------- Bunyi kecil ----------
    fun bunyi(nama: String) {
        val p = pool ?: SoundPool.Builder().setMaxStreams(3).setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build().also { x ->
            pool = x; x.setOnLoadCompleteListener { q, id, s -> if (s == 0) q.play(id, .7f, .7f, 1, 0, 1f) }
        }
        val id = suara[nama]
        if (id != null) p.play(id, .7f, .7f, 1, 0, 1f)
        else try { a.assets.openFd("flutter_assets/assets/bunyi/$nama.wav").use { suara[nama] = p.load(it, 1) } } catch (e: IOException) { Log.w("Harikita", "bunyi: ${e.message}") }
    }

    /** Layar seterang mungkin supaya bisa jadi lampu saat berfoto. */
    fun terang(x: Boolean) { a.window.attributes = a.window.attributes.apply { screenBrightness = if (x) 1f else -1f } }

    // ---------- Goyangan HP ----------
    private var getar: SensorEventListener? = null
    /** Mengabarkan seberapa kuat HP digoyang, 0 sampai 1, paling sering sepuluh kali sedetik. False bila HP tidak punya sensornya. */
    fun goyang(x: Boolean): Boolean {
        val m = a.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        getar?.let { m.unregisterListener(it) }; getar = null
        if (!x) return true
        val s = m.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return false
        val p = object : SensorEventListener {
            private var akhir = 0L; private var puncak = 0f
            override fun onSensorChanged(e: SensorEvent) {
                val g = abs(sqrt(e.values[0] * e.values[0] + e.values[1] * e.values[1] + e.values[2] * e.values[2]) - SensorManager.GRAVITY_EARTH)
                if (g > puncak) puncak = g
                val kini = System.currentTimeMillis(); if (kini - akhir < 100) return
                akhir = kini; if (puncak > 2.5f) kabar("goyang", ((puncak - 2.5f) / 14f).coerceIn(0f, 1f).toDouble()); puncak = 0f
            }
            override fun onAccuracyChanged(s: Sensor?, n: Int) {}
        }
        getar = p; return m.registerListener(p, s, SensorManager.SENSOR_DELAY_GAME)
    }

    fun tutup() { selesaiRekam(); berhenti(); goyang(false); pool?.release(); pool = null }
}
