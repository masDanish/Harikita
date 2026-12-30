package id.danish.danish

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService
import androidx.core.app.NotificationManagerCompat
import org.json.JSONObject
import java.io.File

/** Notifikasi bank yang menunggu dibaca Harikita. Hanya ditulis di penyimpanan pribadi aplikasi, dan hanya dari aplikasi yang dipilih pemilik HP. */
object Antrean {
    private const val MAKS = 500
    private const val IZIN = "android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
    /** Kode sekali pakai tidak pernah disimpan. */
    private val rahasia = Regex("\\botp\\b|\\bcvv\\b|kode (?:verifikasi|rahasia|otorisasi|aktivasi|akses|sekali)|verification code|one.?time|passcode|kata sandi|password", RegexOption.IGNORE_CASE)
    private val jadi = Regex("berhasil|sukses|telah|sudah|diterima|menerima|success|received|debited|credited", RegexOption.IGNORE_CASE)
    private val kode = Regex("(?<![\\d.,])(?<!rp)(?<!rp )(?<!rp\\. )\\d{4,8}(?!\\d|[.,]\\d)", RegexOption.IGNORE_CASE)
    @Volatile var kabar: (() -> Unit)? = null

    private fun prefs(k: Context) = k.getSharedPreferences("notif", Context.MODE_PRIVATE)
    private fun baru(k: Context) = File(k.filesDir, "notif.jsonl")
    private fun dibaca(k: Context) = File(k.filesDir, "notif-dibaca.jsonl")

    /** Layanan pembaca notifikasi, hanya ada di versi "notif". */
    fun layanan(k: Context): ComponentName? = try {
        k.packageManager.getPackageInfo(k.packageName, PackageManager.GET_SERVICES).services?.firstOrNull { it.permission == IZIN }?.let { ComponentName(k.packageName, it.name) }
    } catch (e: Exception) { null }
    fun keadaan(k: Context, kenal: List<String>): Map<String, Any> {
        val c = layanan(k) ?: return mapOf("ada" to false, "izin" to false, "aplikasi" to emptyList<String>())
        val izin = NotificationManagerCompat.getEnabledListenerPackages(k).contains(k.packageName)
        if (izin) try { NotificationListenerService.requestRebind(c) } catch (e: Exception) { /* sudah tersambung */ }
        return mapOf("ada" to true, "izin" to izin, "aplikasi" to kenal.filter { p -> try { k.packageManager.getPackageInfo(p, 0); true } catch (e: PackageManager.NameNotFoundException) { false } })
    }

    fun izinkan(k: Context, paket: List<String>) = prefs(k).edit().putStringSet("paket", paket.toSet()).apply()
    fun boleh(k: Context, paket: String) = prefs(k).getStringSet("paket", null)?.contains(paket) == true

    @Synchronized
    fun tambah(k: Context, paket: String, judul: String, isi: String, w: Long) {
        val teks = "$judul $isi"; val adaKode = rahasia.containsMatchIn(teks)
        if (teks.none { it.isDigit() } || adaKode && !jadi.containsMatchIn(teks)) return
        // "Transfer Rp50.000 berhasil. Jangan bagikan OTP": transaksinya dicatat, angka yang mirip kode ditutup
        fun aman(s: String) = if (adaKode) kode.replace(s, "••••") else s
        // Aplikasi sering menampilkan ulang notifikasi yang sama
        val sidik = "$paket|$teks".hashCode().toString()
        val lihat = prefs(k).getString("lihat", "").orEmpty().split('\n').filter { it.isNotEmpty() }
        if (lihat.any { val (s, t) = it.split(' '); s == sidik && kotlin.math.abs(t.toLong() - w) < 120_000 }) return
        prefs(k).edit().putString("lihat", (lihat.takeLast(299) + "$sidik $w").joinToString("\n")).apply()
        val f = baru(k)
        if (f.exists() && f.length() > 512 * 1024) f.writeText(f.readLines().takeLast(MAKS / 2).joinToString("\n", postfix = "\n"))
        f.appendText(JSONObject().put("app", paket).put("judul", aman(judul).take(200)).put("isi", aman(isi).take(1000)).put("w", w).toString() + "\n")
        kabar?.invoke()
    }

    /** Isi antrean tetap disimpan sampai [selesai] dipanggil, jadi tidak hilang kalau aplikasi mati di tengah jalan. */
    @Synchronized
    fun ambil(k: Context): List<Map<String, Any>> {
        val a = baru(k); val b = dibaca(k)
        if (a.exists()) { b.appendText(a.readText()); a.delete() }
        if (!b.exists()) return emptyList()
        return b.readLines().takeLast(MAKS).mapNotNull { try { val j = JSONObject(it); mapOf("app" to j.getString("app"), "judul" to j.getString("judul"), "isi" to j.getString("isi"), "w" to j.getLong("w")) } catch (e: Exception) { null } }
    }
    @Synchronized
    fun selesai(k: Context) { dibaca(k).delete() }
}
