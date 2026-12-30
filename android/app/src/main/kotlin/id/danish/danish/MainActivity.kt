package id.danish.danish

import android.app.Activity
import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.CalendarContract
import android.provider.DocumentsContract
import android.provider.Settings
import android.speech.RecognizerIntent
import android.util.Log
import com.google.android.gms.auth.api.identity.AuthorizationResult
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.ApiException
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/** Jembatan untuk hal yang hanya ada di Android: folder cadangan, video, widget, berkas kiriman, suara, kalender, dan notifikasi bank. */
class MainActivity : FlutterFragmentActivity() {
    private var kanal: MethodChannel? = null
    private var aksi: String? = null
    private var kiriman: List<Uri> = emptyList()
    private val tunggu = HashMap<Int, MethodChannel.Result>()
    private val kerja = Executors.newSingleThreadExecutor()
    private val utama = Handler(Looper.getMainLooper())
    private var video: VideoKenangan? = null
    private var izinKal: MethodChannel.Result? = null
    private var pemantau: ContentObserver? = null
    private val awan = Executors.newFixedThreadPool(4)
    private val kabarDrive: (Map<String, Any?>) -> Unit = { m -> utama.post { kanal?.invokeMethod("drive", m) } }
    private var izinSuara: MethodChannel.Result? = null
    private var masukDrive: MethodChannel.Result? = null
    private val studio by lazy { Studio(this) { n, x -> utama.post { kanal?.invokeMethod(n, x) } } }

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        if (s == null && intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) aksi = perintah(intent)
    }

    private fun perintah(i: Intent): String? { val k = Kiriman.dari(this, i) ?: return i.getStringExtra("aksi"); kiriman = k; return "bagi" }

    override fun onNewIntent(i: Intent) {
        super.onNewIntent(i)
        perintah(i)?.let { aksi = it; kanal?.invokeMethod("aksi", null) }
    }

    override fun configureFlutterEngine(e: FlutterEngine) {
        super.configureFlutterEngine(e)
        kanal = MethodChannel(e.dartExecutor.binaryMessenger, "danish/asli").also { it.setMethodCallHandler(::layani) }
        Antrean.kabar = { utama.post { kanal?.invokeMethod("notif", null) } }
        Drive.kabar = kabarDrive
    }

    private fun layani(c: MethodCall, r: MethodChannel.Result) {
        when (c.method) {
            "ambilAksi" -> { r.success(aksi); aksi = null }
            "sembunyikan" -> { if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(c.arguments != true); r.success(null) }
            "pilihFolder" -> {
                minta(r, FOLDER, Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(IZIN or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                    .putExtra(DocumentsContract.EXTRA_INITIAL_URI, DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:Documents")))
            }
            "ucapkan" -> minta(r, SUARA, Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, "id-ID").putExtra(RecognizerIntent.EXTRA_PROMPT, c.arguments as String).putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5))
            "ambilBagi" -> { val u = kiriman; kiriman = emptyList(); latar(r) { Kiriman.salin(this, u) } }
            "pendengar" -> r.success(Antrean.keadaan(this, c.arguments()!!))
            "aturNotif" -> { Antrean.izinkan(this, c.arguments()!!); r.success(null) }
            "ambilNotif" -> latar(r) { Antrean.ambil(this) }
            "selesaiNotif" -> latar(r) { Antrean.selesai(this); null }
            "bukaIzinNotif" -> { bukaIzinNotif(); r.success(null) }
            "izinKalender" -> if (Kalender.boleh(this)) { pantau(); r.success(true) } else if (c.arguments != true) r.success(false) else { izinKal?.success(false); izinKal = r; requestPermissions(Kalender.IZIN, KALENDER) }
            "kalender" -> latar(r) { Kalender(this).daftar() }
            "acara" -> latar(r) { Kalender(this).acara(c.argument("dari")!!, c.argument("sampai")!!, c.argument("kal")!!) }
            "ingatAcara" -> latar(r) { Kalender(this).pengingat((c.arguments as Number).toLong()) }
            "simpanAcara" -> latar(r) { Kalender(this).simpan(c.arguments()!!) }
            "hapusAcara" -> latar(r) { Kalender(this).hapus(c.argument<Number>("id")!!.toLong(), c.argument<Number>("begin")!!.toLong(), c.argument("satu")!!); null }
            "acaraBertanda" -> latar(r) { Kalender(this).bertanda(c.argument<Number>("kal")!!.toLong(), c.argument("tanda")!!) }
            "sinkronKalender" -> latar(r) { Kalender(this).sinkron(); null }
            "bukaAcara" -> r.success(buka(Intent(Intent.ACTION_VIEW, ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, c.argument<Number>("id")!!.toLong())).putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, c.argument<Number>("begin")!!.toLong())))
            "bukaAkun" -> r.success(buka(Intent(Settings.ACTION_SYNC_SETTINGS)))
            "peta" -> r.success(buka(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(c.arguments as String)))))
            "tautan" -> { val u = Uri.parse(c.arguments as String); if (u.scheme == "https") buka(Intent(Intent.ACTION_VIEW, u)); r.success(null) }
            "infoAplikasi" -> { buka(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null))); r.success(null) }
            "daftar" -> latar(r) { Folder(this, c.argument("uri")!!).daftar(c.argument("sub")!!) }
            "simpan" -> latar(r) { Folder(this, c.argument("uri")!!).simpan(c.argument("sub")!!, c.argument("berkas")!!); null }
            "ambil" -> latar(r) { Folder(this, c.argument("uri")!!).ambil(c.argument("sub")!!, c.argument("berkas")!!) }
            "hapus" -> latar(r) { Folder(this, c.argument("uri")!!).hapus(c.argument("sub")!!, c.argument("nama")!!); null }
            "perkecil" -> latar(r) { perkecilFoto(c.argument("dari")!!, c.argument("ke")!!, c.argument("sisi")!!); true }
            "cetak" -> r.success(cetak(this, File(c.argument<String>("jalur")!!), c.argument("nama")!!))
            "bingkai" -> latar(r) { bingkaiVideo(c.argument("dari")!!, c.argument("ke")!!) }
            "buatVideo" -> {
                video?.batal()
                val v = VideoKenangan(this, c, { p -> kanal?.invokeMethod("kemajuan", p) }) { galat -> video = null; if (galat == null) r.success(true) else r.error("video", galat, null) }
                video = v
                try { v.mulai() } catch (e: Exception) { Log.e("Harikita", "video", e); video = null; r.error("video", e.message, null) }
            }
            "batalVideo" -> { video?.batal(); video = null; r.success(null) }
            "widget" -> {
                getSharedPreferences("widget", Context.MODE_PRIVATE).edit().apply { listOf("teks", "liburan", "foto", "anggaran").forEach { k -> c.argument<String>(k)?.let { putString(k, it) } } }.apply()
                WidgetCatat.segarkan(this); WidgetHari.segarkan(this); r.success(null)
            }
            "pasangWidget" -> {
                val m = getSystemService(AppWidgetManager::class.java)
                r.success(m != null && m.isRequestPinAppWidgetSupported && m.requestPinAppWidget(ComponentName(this, when (c.arguments) { "liburan" -> WidgetLiburan::class.java; "foto" -> WidgetFoto::class.java; "anggaran" -> WidgetAnggaran::class.java; else -> WidgetCatat::class.java }), null, null))
            }
            "jpeg" -> latar(r) { studio.jpeg(c.argument("titik")!!, c.argument("lebar")!!, c.argument("tinggi")!!, c.argument("ke")!!, c.argument("mutu")!!); true }
            "keGaleri" -> latar(r) { keGaleri(this, File(c.argument<String>("jalur")!!), c.argument("nama")!!, c.argument("mime")!!) }
            "gunting" -> studio.gunting(c.argument("dari")!!, c.argument("ke")!!) { h, g -> if (g == null) r.success(h) else r.error("gunting", g, null) }
            "izinSuara" -> if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) r.success(true) else { izinSuara?.success(false); izinSuara = r; requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REKAM) }
            "rekam" -> coba(r) { studio.mulaiRekam(c.arguments as String); true }
            "keras" -> r.success(studio.keras())
            "rekamSelesai" -> r.success(studio.selesaiRekam())
            "putarSuara" -> coba(r) { studio.putar(c.arguments as String); true }
            "hentiSuara" -> { studio.berhenti(); r.success(null) }
            "bunyi" -> { studio.bunyi(c.arguments as String); r.success(null) }
            "terang" -> { studio.terang(c.arguments == true); r.success(null) }
            "goyang" -> r.success(studio.goyang(c.arguments == true))
            "sidik" -> r.success(sidik())
            "driveMasuk" -> masukDrive(r)
            // membaca dua daftar berkas, jadi tidak dikerjakan di jalur layar
            "driveKeadaan" -> Thread { val k = try { Drive.keadaan(applicationContext) } catch (e: Exception) { Log.w("Harikita", "keadaan: ${e.message}"); emptyMap<String, Any?>() }; utama.post { r.success(k) } }.start()
            "driveJadwal" -> { Drive.jadwal(this, c.argument("hidup")!!, c.argument("seluler")!!); r.success(null) }
            "driveCadangkan" -> if (!Drive.jalan.compareAndSet(false, true)) r.error("drive", "Cadangan lain sedang berjalan", "sibuk") else {
                Drive.dariLayar = true; Drive.hentiKirim.set(false); Drive.batalLanjut(this)
                diAwan(r, Drive.hentiKirim, c.argument("seluler") ?: false) { try { it.cadangkan() } finally { Drive.dariLayar = false; Drive.jalan.set(false) } }
            }
            "driveHenti" -> { Drive.hentiKirim.set(true); Drive.hentiAmbil.set(true); r.success(null) }
            "driveLanjut" -> { val s = c.argument<Boolean>("seluler")!!; latar(r) { Drive.lanjut(applicationContext, s); null } }
            "driveIsi" -> { Drive.hentiAmbil.set(false); diAwan(r) { it.isi() } }
            "driveUnduh" -> diAwan(r) { it.unduh(c.argument("id")!!, c.argument("ke")!!); true }
            "driveKeluar" -> diAwan(r) { it.keluar(); null }
            else -> r.notImplemented()
        }
    }

    private fun coba(r: MethodChannel.Result, f: () -> Any?) = try { r.success(f()) } catch (e: Exception) { Log.e("Harikita", "studio", e); r.error("studio", e.message, null) }

    // ---------- Google Drive ----------
    /** Nama paket dan sidik jari SHA-1 tanda tangan aplikasi ini, dua hal yang diminta Google saat Harikita didaftarkan. */
    private fun sidik(): Map<String, String> {
        val t = if (Build.VERSION.SDK_INT >= 28) packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES).signingInfo?.apkContentsSigners else @Suppress("DEPRECATION") packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES).signatures
        val h = t?.firstOrNull()?.let { MessageDigest.getInstance("SHA-1").digest(it.toByteArray()).joinToString(":") { b -> "%02X".format(b) } } ?: ""
        return mapOf("paket" to packageName, "sha1" to h)
    }
    private fun diAwan(r: MethodChannel.Result, henti: AtomicBoolean = Drive.hentiAmbil, seluler: Boolean = true, f: (Drive) -> Any?) = awan.execute {
        try { val x = f(Drive(applicationContext, henti, seluler)); utama.post { r.success(x) } }
        catch (e: Exception) { Log.w("Harikita", "drive: ${e.message}"); utama.post { r.error("drive", e.message, (e as? Drive.Gagal)?.sebab ?: "jaringan") } }
    }
    /** Membuka layar pilih akun Google. Kata sandinya diketik di layar milik Google, Harikita tidak pernah melihatnya. */
    private fun masukDrive(r: MethodChannel.Result) {
        masukDrive?.error("drive", "batal", "batal"); masukDrive = r
        Identity.getAuthorizationClient(this).authorize(Drive.permintaan()).addOnSuccessListener { h ->
            val p = h.pendingIntent
            if (h.hasResolution() && p != null) try { @Suppress("DEPRECATION") startIntentSenderForResult(p.intentSender, DRIVE, null, 0, 0, 0) } catch (e: Exception) { gagalMasuk(e) } else sudahMasuk(h)
        }.addOnFailureListener(::gagalMasuk)
    }
    private fun sudahMasuk(h: AuthorizationResult) { val r = masukDrive ?: return; masukDrive = null; Drive.pakaiKunci(h.accessToken); Drive.hentiAmbil.set(false); diAwan(r) { it.akun() } }
    /** Kode 10 dan 8 datang kalau aplikasi ini belum didaftarkan di Google Cloud. */
    private fun gagalMasuk(e: Exception) { Log.w("Harikita", "masuk: ${e.message}"); val k = (e as? ApiException)?.statusCode; masukDrive?.error("drive", e.message, when (k) { 16, 12501 -> "batal"; 10, 8, 17 -> "daftar"; 7 -> "jaringan"; else -> "masuk" }); masukDrive = null }

    private fun pantau() { if (pemantau == null) pemantau = Kalender.pantau(applicationContext, utama) { kanal?.invokeMethod("kalender", null) } }

    override fun onRequestPermissionsResult(kode: Int, izin: Array<String>, hasil: IntArray) {
        super.onRequestPermissionsResult(kode, izin, hasil)
        if (kode == KALENDER) { val ya = Kalender.boleh(this); if (ya) pantau(); izinKal?.success(ya); izinKal = null }
        if (kode == REKAM) { izinSuara?.success(hasil.firstOrNull() == PackageManager.PERMISSION_GRANTED); izinSuara = null }
    }

    private fun latar(r: MethodChannel.Result, f: () -> Any?) = kerja.execute {
        try { val x = f(); utama.post { r.success(x) } } catch (e: Exception) { Log.e("Harikita", "asli", e); utama.post { r.error("asli", e.message, null) } }
    }

    private fun buka(i: Intent) = try { startActivity(i); true } catch (e: Exception) { Log.w("Harikita", "buka: ${e.message}"); false }
    private fun bukaIzinNotif() {
        val c = Antrean.layanan(this) ?: return
        if (Build.VERSION.SDK_INT >= 30 && buka(Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, c.flattenToString()))) return
        buka(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }

    /** Membuka layar aplikasi lain dan menunggu jawabannya di onActivityResult. */
    private fun minta(r: MethodChannel.Result, kode: Int, i: Intent) {
        tunggu.remove(kode)?.success(null); tunggu[kode] = r
        try { @Suppress("DEPRECATION") startActivityForResult(i, kode) } catch (e: Exception) { tunggu.remove(kode); r.error("buka", e.message, null) }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(kode: Int, hasil: Int, data: Intent?) {
        super.onActivityResult(kode, hasil, data)
        if (kode == DRIVE) { try { sudahMasuk(Identity.getAuthorizationClient(this).getAuthorizationResultFromIntent(data)) } catch (e: Exception) { gagalMasuk(e) }; return }
        val r = tunggu.remove(kode) ?: return
        if (kode == SUARA) return r.success(if (hasil == Activity.RESULT_OK) data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS) else null)
        val u = data?.data
        if (hasil != Activity.RESULT_OK || u == null) return r.success(null)
        try {
            contentResolver.takePersistableUriPermission(u, IZIN)
            latar(r) { mapOf("uri" to u.toString(), "nama" to Folder(this, u.toString()).nama()) }
        } catch (e: Exception) { r.error("folder", e.message, null) }
    }

    override fun onDestroy() { Antrean.kabar = null; pemantau?.let { contentResolver.unregisterContentObserver(it) }; video?.batal(); studio.tutup(); Drive.hentiAmbil.set(true); if (Drive.kabar === kabarDrive) Drive.kabar = null; kerja.shutdown(); awan.shutdown(); super.onDestroy() }

    companion object {
        private const val FOLDER = 7301
        private const val SUARA = 7302
        private const val KALENDER = 7303
        private const val REKAM = 7304
        private const val DRIVE = 7305
        private const val IZIN = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
