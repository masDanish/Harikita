package id.danish.danish

import android.accounts.Account
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.PersistableBundle
import android.provider.Settings
import android.util.Log
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.ClearTokenRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.common.api.Scope
import com.google.android.gms.tasks.Tasks
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.security.MessageDigest
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

/**
 * Cadangan ke Google Drive milik pengguna sendiri.
 * Harikita hanya meminta izin "drive.file": ia hanya bisa melihat berkas yang dibuatnya sendiri, bukan isi Drive yang lain.
 * Daftar berkas yang harus ada di Drive ditulis oleh bagian Dart di drive/daftar.json, lalu dikirim dari sini.
 * Bila [seluler] false, pekerjaan berhenti begitu HP lepas dari Wi-Fi.
 */
class Drive(private val c: Context, private val henti: AtomicBoolean, private val seluler: Boolean = true) {
    class Gagal(val sebab: String, pesan: String, val basi: Boolean = false) : IOException(pesan)

    private val pref = c.getSharedPreferences("drive", Context.MODE_PRIVATE)
    private val map = File(c.filesDir.parentFile, "app_flutter/drive").apply { mkdirs() }
    private val klien get() = Identity.getAuthorizationClient(c)
    @Volatile private var cek = 0L

    private fun token(): String = synchronized(gembok) {
        if (kunci.isEmpty()) {
            // hanya jawaban yang jelas meminta akun yang dianggap "perlu masuk lagi"; selebihnya gangguan sesaat
            val h = try { Tasks.await(klien.authorize(permintaan(pref.getString("akun", ""))), 40, TimeUnit.SECONDS) } catch (e: Exception) { throw Gagal(when ((e.cause as? ApiException)?.statusCode) { 4, 5 -> "masuk"; 10 -> "daftar"; else -> "jaringan" }, e.cause?.message ?: e.message ?: "tidak bisa masuk") }
            if (h.hasResolution() || h.accessToken == null) throw Gagal("masuk", "perlu masuk lagi")
            kunci = h.accessToken!!
        }
        kunci
    }
    /** Kunci yang ditolak Google dibuang dari ingatan HP, supaya berikutnya diberi yang baru. */
    private fun buangKunci(t: String) = synchronized(gembok) {
        if (t.isEmpty() || kunci != t) return@synchronized
        kunci = ""; try { Tasks.await(klien.clearToken(ClearTokenRequest.builder().setToken(t).build()), 20, TimeUnit.SECONDS) } catch (e: Exception) { Log.w("Harikita", "kunci: ${e.message}") }
    }
    private fun periksaHenti() {
        if (henti.get()) throw Gagal("henti", "dihentikan")
        val t = System.currentTimeMillis(); if (!seluler && t - cek > 2000) { cek = t; if (!lewatWifi(c)) throw Gagal("wifi", "Wi-Fi terputus") }
    }
    /** Menunggu makin lama setelah gagal berkali-kali, sambil tetap bisa dihentikan. */
    private fun tidur(gagal: Int) { if (gagal <= 0) return; val s = System.currentTimeMillis() + (500L shl minOf(gagal, 5)); while (System.currentTimeMillis() < s) { periksaHenti(); Thread.sleep(200) } }
    /** Mengulang sampai tiga kali bila jaringannya tersendat atau kuncinya sudah basi. */
    private fun <T> gigih(f: () -> T): T {
        for (jeda in longArrayOf(800, 2500, 6000)) {
            val t = kunci
            try { return f() } catch (e: Gagal) { if (e.basi) buangKunci(t) else if (e.sebab == "jaringan" && tersambung(c)) { cek = 0; Thread.sleep(jeda); periksaHenti() } else throw e }
        }
        return f()
    }

    private fun panggil(cara: String, alamat: String, tipe: String? = null, isi: ByteArray? = null, tajuk: Map<String, String> = emptyMap(), panjang: Long = 0, kirim: ((OutputStream) -> Unit)? = null, baca: (HttpURLConnection) -> String = { it.inputStream.bufferedReader().readText() }): String {
        val t = token(); val k = URL(alamat).openConnection() as HttpURLConnection
        try {
            k.connectTimeout = 20_000; k.readTimeout = 90_000
            if (cara == "PATCH") { k.requestMethod = "POST"; k.setRequestProperty("X-HTTP-Method-Override", "PATCH") } else k.requestMethod = cara
            k.setRequestProperty("Authorization", "Bearer $t")
            tajuk.forEach(k::setRequestProperty)
            if (tipe != null) k.setRequestProperty("Content-Type", tipe)
            if (isi != null) { k.doOutput = true; k.setFixedLengthStreamingMode(isi.size); k.outputStream.use { it.write(isi) } } else if (kirim != null) { k.doOutput = true; k.setFixedLengthStreamingMode(panjang); k.outputStream.use(kirim) }
            val h = k.responseCode
            if (h !in 200..299) {
                val g = k.errorStream?.bufferedReader()?.readText() ?: ""
                throw Gagal(when { g.contains("storageQuotaExceeded") -> "penuh"; g.contains("accessNotConfigured") || g.contains("SERVICE_DISABLED") -> "daftar"; h == 401 || h == 403 && g.contains("insufficient") -> "masuk"; h == 404 || h == 410 -> "hilang"; h == 403 || h == 408 || h == 429 || h >= 500 -> "jaringan"; else -> "tolak" }, "$h ${g.take(200)}", basi = h == 401)
            }
            return baca(k)
        } catch (e: Gagal) { throw e } catch (e: IOException) { throw Gagal("jaringan", e.message ?: "jaringan") } finally { k.disconnect() }
    }

    private fun kode(s: String) = URLEncoder.encode(s, "UTF-8")

    /** Alamat akun dan sisa ruangnya, disimpan juga untuk ditampilkan di layar. */
    fun akun(): Map<String, Any?> {
        val j = JSONObject(gigih { panggil("GET", "$API/about?fields=" + kode("user(displayName,emailAddress),storageQuota(limit,usage)")) })
        val u = j.getJSONObject("user"); val q = j.optJSONObject("storageQuota")
        val akun = u.optString("emailAddress"); val batas = q?.optString("limit")?.toLongOrNull() ?: 0L; val pakai = q?.optString("usage")?.toLongOrNull() ?: 0L
        // akunnya berganti: catatan tentang isi Drive yang lama tidak berlaku lagi
        if (pref.getString("akun", "") != akun) { File(map, "indeks.json").delete(); pref.edit().clear().apply() }
        pref.edit().putString("akun", akun).putLong("batas", batas).putLong("pakai", pakai).apply()
        return mapOf("akun" to akun, "batas" to batas, "pakai" to pakai)
    }

    /** Semua berkas buatan Harikita di Drive: jalur di HP, lalu nomor dan ukurannya. */
    private fun tarikIndeks(): HashMap<String, JSONObject> {
        val h = HashMap<String, JSONObject>(); var hal: String? = null
        do {
            periksaHenti()
            val j = JSONObject(gigih { panggil("GET", "$API/files?pageSize=1000&spaces=drive&q=" + kode("trashed=false") + "&orderBy=createdTime&fields=" + kode("nextPageToken,files(id,name,mimeType,size,md5Checksum,modifiedTime,appProperties)") + (hal?.let { "&pageToken=" + kode(it) } ?: "")) })
            val f = j.getJSONArray("files")
            for (i in 0 until f.length()) {
                val x = f.getJSONObject(i); val s = x.optJSONObject("appProperties"); val p = s?.optString("jalur") ?: ""
                if (p.isNotEmpty()) h[p] = JSONObject().put("id", x.getString("id")).put("besar", x.optString("size").toLongOrNull() ?: 0L).put("folder", x.optString("mimeType") == FOLDER).put("nama", x.optString("name")).put("tanda", s!!.optString("tanda")).put("md5", x.optString("md5Checksum")).put("waktu", x.optString("modifiedTime"))
            }
            hal = j.optString("nextPageToken").ifEmpty { null }
        } while (hal != null)
        return h
    }

    /** Google membatasi catatan kecil pada berkas sampai 124 huruf, jadi nama folder yang panjang diringkas. */
    private fun kunciFolder(jalur: String): String {
        val x = if (jalur.isEmpty()) "folder:/" else "folder:$jalur"; if (x.toByteArray().size <= 100) return x
        return "folder:" + jalur.filter { it.code in 32..126 }.take(40) + "~" + MessageDigest.getInstance("MD5").digest(jalur.toByteArray()).joinToString("") { "%02x".format(it) }
    }
    private fun folder(indeks: MutableMap<String, JSONObject>, jalur: String): String {
        val k = kunciFolder(jalur); indeks[k]?.let { return it.getString("id") }
        val induk = if (jalur.isEmpty()) "root" else folder(indeks, jalur.substringBeforeLast('/', ""))
        val b = JSONObject().put("name", if (jalur.isEmpty()) "Harikita" else jalur.substringAfterLast('/')).put("mimeType", FOLDER).put("parents", JSONArray().put(induk)).put("appProperties", JSONObject().put("jalur", k))
        val id = JSONObject(gigih { panggil("POST", "$API/files?fields=id", JSON, b.toString().toByteArray()) }).getString("id")
        indeks[k] = JSONObject().put("id", id).put("besar", 0L).put("folder", true); return id
    }

    /** Mengirim satu berkas. Yang kecil sekali jalan bersama keterangannya; yang besar sepotong demi sepotong dan bisa disambung lagi. */
    private fun unggah(f: File, x: JSONObject, induk: String, lama: String?, terkirim: (Long) -> Unit): JSONObject {
        val jalur = x.getString("jalur"); val mime = x.getString("mime"); val n = f.length()
        val b = JSONObject().put("name", x.getString("nama")).put("appProperties", JSONObject().put("jalur", jalur).put("tanda", x.optString("tanda"))); if (lama == null) b.put("parents", JSONArray().put(induk))
        val cara = if (lama == null) "POST" else "PATCH"; val alamat = if (lama == null) "$UNGGAH/files" else "$UNGGAH/files/$lama"
        if (n >= POTONG) return unggahBesar(f, cara, "$alamat?uploadType=resumable&fields=id,md5Checksum", b.toString(), mime, "sesi:$jalur", "$n|$induk|${lama ?: ""}|", terkirim)
        val batas = "danish${System.nanoTime()}"; val a = "--$batas\r\nContent-Type: $JSON\r\n\r\n$b\r\n--$batas\r\nContent-Type: $mime\r\n\r\n".toByteArray(); val z = "\r\n--$batas--\r\n".toByteArray()
        val h = gigih { panggil(cara, "$alamat?uploadType=multipart&fields=id,md5Checksum", "multipart/related; boundary=$batas", panjang = a.size + n + z.size, kirim = { o -> o.write(a); f.inputStream().use { salin(it, o, n) }; o.write(z) }) }
        terkirim(n); return JSONObject(h)
    }
    private fun sidik(f: File): String { val d = MessageDigest.getInstance("MD5"); f.inputStream().use { i -> val p = ByteArray(1 shl 16); while (true) { periksaHenti(); val n = i.read(p); if (n < 0) break; d.update(p, 0, n) } }; return d.digest().joinToString("") { "%02x".format(it) } }
    private fun salin(i: InputStream, o: OutputStream, n: Long) { val p = ByteArray(1 shl 16); var sisa = n; while (sisa > 0) { periksaHenti(); val m = i.read(p, 0, minOf(p.size.toLong(), sisa).toInt()); if (m < 0) break; o.write(p, 0, m); sisa -= m } }

    /** Alamat kirimnya diingat, jadi video panjang yang terputus dilanjutkan dari potongan terakhir, bukan dari awal. */
    private fun unggahBesar(f: File, cara: String, alamat: String, ket: String, mime: String, ingat: String, tanda: String, terkirim: (Long) -> Unit): JSONObject {
        // alamat lama hanya dipakai bila berkas dan folder tujuannya masih sama
        val n = f.length(); var sesi = pref.getString(ingat, null)?.takeIf { it.startsWith(tanda) }?.removePrefix(tanda); var mulai = 0L; var jawab: JSONObject? = null; var sial = 0
        /** Satu permintaan: mengirim [banyak] byte mulai dari [mulai], atau hanya bertanya sudah sampai mana bila nol. */
        fun minta(banyak: Long) {
            val t = token(); val k = URL(sesi).openConnection() as HttpURLConnection
            try {
                k.requestMethod = "PUT"; k.instanceFollowRedirects = false; k.connectTimeout = 20_000; k.readTimeout = 90_000; k.setRequestProperty("Authorization", "Bearer $t")
                k.setRequestProperty("Content-Range", if (banyak == 0L) "bytes */$n" else "bytes $mulai-${mulai + banyak - 1}/$n"); k.doOutput = true; k.setFixedLengthStreamingMode(banyak)
                k.outputStream.use { o -> if (banyak > 0) f.inputStream().use { i -> i.channel.position(mulai); salin(i, o, banyak) } }
                when (val h = k.responseCode) {
                    308 -> { val sampai = k.getHeaderField("Range")?.substringAfterLast('-')?.toLongOrNull()?.plus(1) ?: 0L; if (sampai > mulai) terkirim(sampai - mulai); mulai = sampai }
                    200, 201 -> { jawab = JSONObject(k.inputStream.bufferedReader().readText()); terkirim(n - mulai); mulai = n }
                    else -> { val g = k.errorStream?.bufferedReader()?.readText() ?: ""; throw Gagal(if (g.contains("storageQuotaExceeded")) "penuh" else if (h == 404 || h == 410) "basi" else if (h == 401) "masuk" else if (h == 403 || h == 408 || h == 429 || h >= 500) "jaringan" else "tolak", "$h ${g.take(200)}", basi = h == 401) }
                }
            } catch (e: Gagal) { throw e } catch (e: IOException) { throw Gagal("jaringan", e.message ?: "jaringan") } finally { k.disconnect() }
        }
        if (sesi != null) try { gigih { minta(0) } } catch (e: Gagal) { if (e.sebab != "basi" && e.sebab != "tolak") throw e; sesi = null; mulai = 0 }
        if (sesi == null) { sesi = gigih { panggil(cara, alamat, JSON, ket.toByteArray(), mapOf("X-Upload-Content-Type" to mime, "X-Upload-Content-Length" to "$n"), baca = { it.getHeaderField("Location") ?: throw Gagal("jaringan", "tanpa alamat") }) }; pref.edit().putString(ingat, tanda + sesi).apply() }
        while (jawab == null) {
            periksaHenti(); val tadi = mulai
            try {
                // yang terputus di tengah potongan ditanyakan dulu sampai mana, baru diteruskan dari sana
                try { minta(minOf(POTONG, n - mulai)) } catch (e: Gagal) { if (e.sebab != "jaringan" && !e.basi || ++sial > 3) throw e; cek = 0; periksaHenti(); gigih { minta(0) } }
                if (jawab == null && mulai <= tadi && ++sial > 3) throw Gagal("jaringan", "potongannya tidak diterima")
            } catch (e: Gagal) { if (e.sebab == "basi" || e.sebab == "tolak") pref.edit().remove(ingat).apply(); if (e.sebab == "basi") throw Gagal("jaringan", "alamat kirimnya kedaluwarsa"); throw e }
        }
        pref.edit().remove(ingat).apply(); return jawab!!
    }

    private fun kirimSemua(antre: List<JSONObject>, akar: File, indeks: MutableMap<String, JSONObject>, simpan: () -> Unit): Int {
        val besar = antre.sumOf { File(akar, it.getString("jalur")).length() }; val kirim = AtomicLong(); val n = AtomicInteger(); val galat = AtomicReference<Gagal?>(); val q = ConcurrentLinkedQueue(antre)
        fun kemajuan(nama: String) { kabar?.invoke(mapOf("selesai" to n.get(), "total" to antre.size, "kirim" to kirim.get(), "besar" to besar, "nama" to nama)) }
        kemajuan("")
        // dicatat dari awal: kalau Harikita mati di tengah jalan, sisanya diteruskan begitu dibuka lagi
        pref.edit().putInt("sisa", antre.size).apply()
        // foldernya dibuat dulu satu per satu, supaya tidak ada yang kembar
        for (x in antre.map { it.getString("folder") }.distinct()) { periksaHenti(); folder(indeks, x) }
        val sial = AtomicInteger()
        val kerja = List(minOf(3, antre.size)) { Thread {
            while (galat.get() == null) {
                val x = q.poll() ?: break; val jalur = x.getString("jalur"); val f = File(akar, jalur); if (!f.exists()) continue; var terhitung = 0L
                try {
                    tidur(sial.get()); periksaHenti(); val nama = x.getString("nama"); val lama = indeks[jalur]?.getString("id")
                    val j = unggah(f, x, indeks[kunciFolder(x.getString("folder"))]!!.getString("id"), lama) { terhitung += it; kirim.addAndGet(it); kemajuan(nama) }; val id = j.getString("id")
                    // salinannya harus sama persis; yang berbeda dibuang lalu dikirim lagi
                    if (j.optString("md5Checksum").let { it.isNotEmpty() && it != sidik(f) }) { if (lama == null) gigih { panggil("DELETE", "$API/files/$id") }; throw Gagal("jaringan", "salinannya berbeda") }
                    indeks[jalur] = JSONObject().put("id", id).put("besar", f.length()).put("tanda", x.optString("tanda")); sial.set(0); if (n.incrementAndGet() % 10 == 0) simpan(); kemajuan(nama)
                } catch (e: Exception) {
                    val g = e as? Gagal ?: Gagal("jaringan", "$e"); kirim.addAndGet(-terhitung); cek = 0
                    when {
                        !f.exists() -> {}
                        // satu berkas yang ditolak Google tidak boleh menahan yang lain
                        g.sebab == "tolak" -> Log.w("Harikita", "ditolak: ${g.message}")
                        // Google sedang tersendat: berkasnya kembali ke antrean, dan jedanya makin panjang
                        g.sebab == "jaringan" && tersambung(c) && sial.incrementAndGet() <= 12 -> q.add(x)
                        else -> galat.compareAndSet(null, g)
                    }
                }
            }
        } }
        kerja.forEach { it.start() }; kerja.forEach { it.join() }
        galat.get()?.let { throw it }
        return n.get()
    }

    /** Menjalankan cadangan. Mengembalikan jumlah berkas yang baru terkirim. */
    fun cadangkan(): Map<String, Any?> {
        val daftar = File(map, "daftar.json"); if (!daftar.exists()) return mapOf("baru" to 0)
        val d = JSONObject(daftar.readText()); val akar = File(d.getString("dasar")); val L = d.getJSONArray("berkas"); val simpanan = File(map, "indeks.json"); val indeks = ConcurrentHashMap<String, JSONObject>()
        fun simpanIndeks() = synchronized(simpanan) { val t = File(map, "indeks.baru"); t.writeText(JSONObject(indeks as Map<*, *>).toString()); t.renameTo(simpanan) }
        fun tarik() { val x = tarikIndeks(); indeks.clear(); indeks.putAll(x); pref.edit().putLong("tarik", System.currentTimeMillis()).apply() }
        fun perlu() = (0 until L.length()).map { L.getJSONObject(it) }.filter { x -> val i = indeks[x.getString("jalur")]; (i == null || x.optBoolean("ubah") && i.optString("tanda") != x.optString("tanda")) && File(akar, x.getString("jalur")).exists() }
        val lama = try { if (simpanan.exists()) JSONObject(simpanan.readText()) else null } catch (e: Exception) { null }; lama?.keys()?.forEach { indeks[it] = lama.getJSONObject(it) }
        try {
            if (lama == null || System.currentTimeMillis() - pref.getLong("tarik", 0) > 3 * HARI) tarik()
            // folder atau berkasnya dihapus pengguna dari Drive: baca ulang isinya, lalu coba sekali lagi
            val n = try { kirimSemua(perlu(), akar, indeks) { simpanIndeks() } } catch (e: Gagal) { if (e.sebab != "hilang") throw e; tarik(); kirimSemua(perlu(), akar, indeks) { simpanIndeks() } }
            // catatan harian HP ini yang sudah lama dibuang, sepuluh terbaru dipertahankan. Catatan dari HP lain tidak disentuh.
            val milik = "-${d.optString("perangkat")}.json"
            for (x in indeks.keys.filter { it.startsWith("drive/catatan-") && it.endsWith(milik) }.sortedDescending().drop(10)) { try { gigih { panggil("DELETE", "$API/files/${indeks[x]!!.getString("id")}") } } catch (e: Gagal) { if (e.sebab != "hilang") throw e }; indeks.remove(x) }
            pref.edit().putLong("akhir", System.currentTimeMillis()).putString("galat", "").putInt("sisa", 0).putInt("lewat", perlu().size).apply()
            try { akun() } catch (e: Gagal) { Log.w("Harikita", "ruang: ${e.message}") }
            return mapOf("baru" to n)
        } catch (e: Gagal) { pref.edit().putString("galat", if (e.sebab == "henti" || e.sebab == "wifi") "" else e.sebab).putInt("sisa", perlu().size).apply(); throw e } finally { if (indeks.isNotEmpty()) simpanIndeks() }
    }

    /** Daftar cadangan yang ada di Drive, untuk HP baru. */
    fun isi(): List<Map<String, Any?>> = tarikIndeks().filter { !it.value.optBoolean("folder") }.onEach { sidikAwan[it.value.getString("id")] = it.value.optString("md5") }.map { mapOf("jalur" to it.key, "id" to it.value.getString("id"), "besar" to it.value.optLong("besar"), "nama" to it.value.optString("nama"), "waktu" to it.value.optString("waktu")) }
    /** Mengambil satu berkas. Yang terputus di tengah jalan dilanjutkan dari byte terakhir, juga bila baru diteruskan besok. Hasilnya dicocokkan dengan yang ada di Drive. */
    fun unduh(id: String, ke: String) {
        val t = File(c.cacheDir, "unduh/$id"); t.parentFile?.mkdirs(); val tuju = File(ke); tuju.parentFile?.mkdirs()
        if (ke.endsWith(".json")) t.delete() // catatan bisa berubah isinya, jadi selalu diambil utuh
        gigih {
            val ada = t.length(); val tajuk = HashMap<String, String>().apply { put("Accept-Encoding", "identity"); if (ada > 0) put("Range", "bytes=$ada-") }
            try {
                panggil("GET", "$API/files/$id?alt=media", tajuk = tajuk, baca = { k -> FileOutputStream(t, k.responseCode == 206).use { o -> k.inputStream.use { i -> val x = ByteArray(1 shl 16); while (true) { periksaHenti(); val n = i.read(x); if (n < 0) break; o.write(x, 0, n) } } }; "" })
            } catch (e: Gagal) { if (ada > 0 && e.sebab == "tolak") { t.delete(); throw Gagal("jaringan", "sambungannya diulang dari awal") }; throw e }
            if (sidikAwan[id].let { !it.isNullOrEmpty() && it != sidik(t) }) { Log.w("Harikita", "isinya berbeda, diambil ulang: ${t.length()}"); t.delete(); throw Gagal("jaringan", "isinya berbeda") }
        }
        if (!t.renameTo(tuju)) { t.copyTo(tuju, true); t.delete() }
    }

    /**
     * Berhenti memakai akun ini. Izinnya sengaja tidak dicabut dari sini: begitu dicabut, Google juga bisa mencabut hak Harikita
     * atas berkas yang pernah dibuatnya, dan cadangan lama tidak terbaca lagi saat disambungkan kembali.
     */
    fun keluar() { buangKunci(kunci); pref.edit().clear().apply(); File(map, "indeks.json").delete(); File(map, "daftar.json").delete(); File(c.cacheDir, "unduh").deleteRecursively(); jadwal(c, false, false) }

    companion object {
        private const val API = "https://www.googleapis.com/drive/v3"
        private const val UNGGAH = "https://www.googleapis.com/upload/drive/v3"
        private const val FOLDER = "application/vnd.google-apps.folder"
        private const val JSON = "application/json; charset=UTF-8"
        private const val HARI = 86_400_000L
        private const val POTONG = 4L shl 20
        private const val TUGAS = 7401
        const val LANJUT = 7402
        /** Satu cadangan saja yang berjalan, entah dari layar atau dari jadwal. */
        val jalan = AtomicBoolean(false)
        /** Sidik isi tiap berkas di Drive, dibaca saat akan memulihkan. */
        private val sidikAwan = ConcurrentHashMap<String, String>()
        /** Yang sedang mengirim adalah layar Harikita, bukan tugas terjadwal. */
        @Volatile var dariLayar = false
        /** Kiriman dan ambilan dihentikan sendiri-sendiri, supaya meninggalkan Harikita tidak memutus pemulihan. */
        val hentiKirim = AtomicBoolean(false)
        val hentiAmbil = AtomicBoolean(false)
        /** Kabar kemajuan untuk layar yang sedang terbuka, juga saat yang bekerja tugas terjadwal. */
        @Volatile var kabar: ((Map<String, Any?>) -> Unit)? = null
        private val gembok = Any()
        @Volatile private var kunci = ""
        fun pakaiKunci(t: String?) = synchronized(gembok) { kunci = t ?: "" }

        /** Tanpa [akun], Google menampilkan pilihan akun. Dengan [akun], izinnya diperbarui diam-diam untuk akun itu saja. */
        fun permintaan(akun: String? = null): AuthorizationRequest = AuthorizationRequest.builder().setRequestedScopes(listOf(Scope("https://www.googleapis.com/auth/drive.file"))).apply { if (akun.isNullOrEmpty()) setPrompt(AuthorizationRequest.Prompt.SELECT_ACCOUNT) else setAccount(Account(akun, "com.google")) }.build()
        fun keadaan(c: Context): Map<String, Any?> {
            val p = c.getSharedPreferences("drive", Context.MODE_PRIVATE); val (belum, beda) = antrean(c)
            return mapOf("akhir" to p.getLong("akhir", 0), "galat" to p.getString("galat", ""), "sisa" to if (jalan.get()) p.getInt("sisa", 0) else maxOf(p.getInt("sisa", 0), belum - p.getInt("lewat", 0)), "beda" to (beda && !jalan.get()), "pernah" to File(c.filesDir.parentFile, "app_flutter/drive/indeks.json").exists(), "lewat" to p.getInt("lewat", 0), "akun" to p.getString("akun", ""), "batas" to p.getLong("batas", 0), "pakai" to p.getLong("pakai", 0), "jalan" to jalan.get(), "wifi" to lewatWifi(c), "hp" to (Settings.Global.getString(c.contentResolver, "device_name")?.trim().takeUnless { it.isNullOrEmpty() } ?: Build.MODEL))
        }
        private fun tersambung(c: Context) = c.getSystemService(ConnectivityManager::class.java).activeNetwork != null
        fun lewatWifi(c: Context): Boolean { val m = c.getSystemService(ConnectivityManager::class.java); return m.getNetworkCapabilities(m.activeNetwork)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == true }

        private fun tugas(c: Context, nomor: Int, seluler: Boolean) = JobInfo.Builder(nomor, ComponentName(c, TugasDrive::class.java)).setRequiredNetworkType(if (seluler) JobInfo.NETWORK_TYPE_ANY else JobInfo.NETWORK_TYPE_UNMETERED).setRequiresBatteryNotLow(true).setPersisted(true).setExtras(PersistableBundle().apply { putBoolean("seluler", seluler) })
        /** Memasang atau mencabut jadwal dua kali sehari. Jalan saat HP tersambung Wi-Fi, juga setelah HP dinyalakan ulang. Tidak langsung jalan saat dipasang, karena kiriman pertama dikerjakan dari layar. */
        fun jadwal(c: Context, hidup: Boolean, seluler: Boolean) {
            val j = c.getSystemService(JobScheduler::class.java)
            if (!hidup) { j.cancel(TUGAS); j.cancel(LANJUT); return }
            if (j.getPendingJob(TUGAS)?.extras?.getBoolean("seluler") != seluler) j.schedule(tugas(c, TUGAS, seluler).setPeriodic(HARI / 2, HARI / 4).build())
        }
        /** Meneruskan sisa kiriman di belakang layar begitu Harikita ditinggal. Catatan dan buku yang berubah dikirim paling sering sejam sekali. Diam saja bila semuanya sudah terkirim. */
        fun lanjut(c: Context, seluler: Boolean) {
            val tadi = dariLayar; if (tadi) hentiKirim.set(true) else { if (jalan.get()) return; val (belum, beda) = antrean(c); if (belum == 0 && !(beda && System.currentTimeMillis() - c.getSharedPreferences("drive", Context.MODE_PRIVATE).getLong("akhir", 0) > HARI / 24)) return }
            c.getSystemService(JobScheduler::class.java).schedule(tugas(c, LANJUT, seluler).setMinimumLatency(1000).build())
        }
        fun batalLanjut(c: Context) = c.getSystemService(JobScheduler::class.java).cancel(LANJUT)
        /** Berapa berkas di daftar yang belum pernah terkirim, dan apakah catatan atau berkas buku berubah sejak terakhir terkirim. Catatan yang hanya berganti hari, isinya sama, tidak dihitung berubah. */
        private fun antrean(c: Context): Pair<Int, Boolean> = try {
            val m = File(c.filesDir.parentFile, "app_flutter/drive"); val i = File(m, "indeks.json").let { if (it.exists()) JSONObject(it.readText()) else JSONObject() }; val d = JSONObject(File(m, "daftar.json").readText()); val L = d.getJSONArray("berkas"); val akar = File(d.getString("dasar"))
            val catatan = i.keys().asSequence().filter { it.startsWith("drive/catatan-") }.map { i.getJSONObject(it).optString("tanda") }.toSet(); var belum = 0; var beda = false
            for (n in 0 until L.length()) { val x = L.getJSONObject(n); val p = x.getString("jalur"); val t = x.optString("tanda"); if (p.startsWith("drive/")) { if (t !in catatan) beda = true } else if (!i.has(p)) { if (File(akar, p).exists()) belum++ } else if (x.optBoolean("ubah") && i.getJSONObject(p).optString("tanda") != t && File(akar, p).exists()) beda = true }
            belum to beda
        } catch (e: Exception) { 0 to false }
    }
}

/** Cadangan terjadwal. Berjalan walau Harikita sedang tidak dibuka. */
class TugasDrive : JobService() {
    private val berhenti = ConcurrentHashMap.newKeySet<Int>()
    @Volatile private var pemegang = 0
    override fun onStartJob(p: JobParameters): Boolean {
        berhenti.remove(p.jobId)
        Thread {
            // kiriman dari layar yang baru ditinggal diberi waktu berhenti dulu
            var giliran = false; for (i in 0 until 20) { giliran = !berhenti.contains(p.jobId) && Drive.jalan.compareAndSet(false, true); if (giliran || berhenti.contains(p.jobId)) break; Thread.sleep(500) }
            if (!giliran) { jobFinished(p, p.jobId == Drive.LANJUT); return@Thread }
            var ulang = false; pemegang = p.jobId; Drive.hentiKirim.set(false)
            try { Drive(applicationContext, Drive.hentiKirim).cadangkan() } catch (e: Drive.Gagal) { Log.w("Harikita", "drive: ${e.message}"); ulang = e.sebab == "jaringan" } catch (e: Exception) { Log.e("Harikita", "drive", e) } finally { pemegang = 0; Drive.jalan.set(false); Drive.kabar?.invoke(mapOf("usai" to true)) }
            jobFinished(p, ulang)
        }.start()
        return true
    }
    override fun onStopJob(p: JobParameters): Boolean { berhenti.add(p.jobId); if (pemegang == p.jobId) Drive.hentiKirim.set(true); return true }
}
