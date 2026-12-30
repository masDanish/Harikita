package id.danish.danish

import android.Manifest
import android.accounts.Account
import android.content.ContentProviderOperation
import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.database.Cursor
import android.os.Bundle
import android.os.Handler
import android.provider.CalendarContract
import android.provider.CalendarContract.Attendees
import android.provider.CalendarContract.Calendars
import android.provider.CalendarContract.Events
import android.provider.CalendarContract.Instances
import android.provider.CalendarContract.Reminders
import java.io.IOException
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.time.temporal.ChronoUnit

/**
 * Kalender di HP. Akun Google di HP yang menyinkronkan isinya dengan Google Calendar,
 * jadi Harikita tidak pernah meminta kata sandi atau berhubungan langsung dengan Google.
 * Waktu ditukar dengan Dart sebagai tulisan: "2026-12-28" untuk seharian, "2026-12-28T15:00" untuk yang berjam.
 */
class Kalender(private val c: Context) {
    private val res: ContentResolver = c.contentResolver
    private val sini get() = ZoneId.systemDefault()

    private inline fun <T> Cursor?.baris(f: (Cursor) -> T): List<T> = this?.use { k -> ArrayList<T>(k.count).also { r -> while (k.moveToNext()) r.add(f(k)) } } ?: throw IOException("Kalender tidak terbaca")
    private fun Cursor.teks(i: Int) = getString(i) ?: ""

    fun daftar(): List<Map<String, Any?>> = res.query(Calendars.CONTENT_URI, arrayOf(Calendars._ID, Calendars.CALENDAR_DISPLAY_NAME, Calendars.ACCOUNT_NAME, Calendars.ACCOUNT_TYPE, Calendars.CALENDAR_COLOR, Calendars.CALENDAR_ACCESS_LEVEL, Calendars.IS_PRIMARY, Calendars.OWNER_ACCOUNT, Calendars.SYNC_EVENTS), null, null, Calendars._ID).baris {
        mapOf("id" to it.getLong(0), "nama" to it.teks(1), "akun" to it.teks(2), "google" to (it.teks(3) == GOOGLE), "warna" to it.getInt(4), "tulis" to (it.getInt(5) >= Calendars.CAL_ACCESS_CONTRIBUTOR),
            "utama" to (it.getInt(6) == 1 || it.teks(7).isNotEmpty() && it.teks(7) == it.teks(2)), "sinkron" to (it.getInt(8) == 1 && (it.teks(3) != GOOGLE || otomatis(it.teks(2)))))
    }
    private fun otomatis(akun: String) = try { ContentResolver.getMasterSyncAutomatically() && ContentResolver.getSyncAutomatically(Account(akun, GOOGLE), CalendarContract.AUTHORITY) } catch (e: Exception) { true }

    /** Kegiatan dari [dari] sampai [sampai] (tanggal), yang berulang sudah dijabarkan satu per satu. */
    fun acara(dari: String, sampai: String, kal: List<Number>): List<Map<String, Any?>> {
        if (kal.isEmpty()) return emptyList()
        val uri = Instances.CONTENT_URI.buildUpon().also {
            ContentUris.appendId(it, LocalDate.parse(dari).minusDays(1).atStartOfDay(sini).toInstant().toEpochMilli())
            ContentUris.appendId(it, LocalDate.parse(sampai).plusDays(2).atStartOfDay(sini).toInstant().toEpochMilli())
        }.build()
        val saring = "${Instances.CALENDAR_ID} IN (${kal.joinToString(",") { it.toLong().toString() }}) AND (${Instances.STATUS} IS NULL OR ${Instances.STATUS} != ${Events.STATUS_CANCELED}) AND (${Instances.SELF_ATTENDEE_STATUS} IS NULL OR ${Instances.SELF_ATTENDEE_STATUS} != ${Attendees.ATTENDEE_STATUS_DECLINED})"
        return res.query(uri, arrayOf(Instances.EVENT_ID, Instances.BEGIN, Instances.END, Instances.ALL_DAY, Instances.TITLE, Instances.EVENT_LOCATION, Instances.CALENDAR_ID, Instances.DISPLAY_COLOR, Instances.RRULE, Instances.CALENDAR_ACCESS_LEVEL, Instances.IS_ORGANIZER, Instances.GUESTS_CAN_MODIFY, Instances.DESCRIPTION), saring, null, Instances.BEGIN).baris {
            val penuh = it.getInt(3) == 1; val a = it.getLong(1); val z = it.getLong(2)
            mapOf("id" to it.getLong(0), "begin" to a, "mulai" to tulis(a, penuh), "akhir" to tulis(if (penuh) maxOf(a, z - 1) else z, penuh), "penuh" to penuh, "judul" to it.teks(4), "lokasi" to it.teks(5), "kal" to it.getLong(6), "warna" to it.getInt(7),
                "ulang" to it.teks(8), "ubah" to (it.getInt(9) >= Calendars.CAL_ACCESS_CONTRIBUTOR && (it.isNull(10) || it.getInt(10) == 1 || it.getInt(11) == 1)), "ket" to it.teks(12))
        }
    }

    private fun tulis(ms: Long, penuh: Boolean): String = if (penuh) Instant.ofEpochMilli(ms).atOffset(ZoneOffset.UTC).toLocalDate().toString() else LocalDateTime.ofInstant(Instant.ofEpochMilli(ms), sini).truncatedTo(ChronoUnit.MINUTES).toString()
    private fun baca(s: String, penuh: Boolean): Long = if (penuh) LocalDate.parse(s.take(10)).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli() else LocalDateTime.parse(s).atZone(sini).toInstant().toEpochMilli()

    fun pengingat(id: Long): Int? = res.query(Reminders.CONTENT_URI, arrayOf(Reminders.MINUTES), "${Reminders.EVENT_ID} = ?", arrayOf("$id"), Reminders.MINUTES).baris { it.getInt(0) }.firstOrNull { it >= 0 }

    private class Dasar(val mulai: Long, val akhir: Long, val penuh: Boolean, val ulang: String, val zona: String, val pengecualian: Boolean)
    private fun dasar(id: Long) = res.query(ContentUris.withAppendedId(Events.CONTENT_URI, id), arrayOf(Events.DTSTART, Events.DTEND, Events.ALL_DAY, Events.RRULE, Events.EVENT_TIMEZONE, Events.ORIGINAL_ID), null, null, null)
        .baris { Dasar(it.getLong(0), it.getLong(1), it.getInt(2) == 1, it.teks(3), it.teks(4), !it.isNull(5)) }.firstOrNull() ?: throw IOException("Acaranya sudah tidak ada")

    /**
     * Membuat atau mengubah acara dan mengembalikan nomornya. "ulang": aturan pengulangan, kosong bila sekali saja, null bila dibiarkan.
     * "ingat": menit sebelumnya, -1 tanpa pengingat, null bila dibiarkan. "satu": hanya kejadian pada "begin" yang diubah.
     */
    fun simpan(a: Map<String, Any?>): Long {
        val penuh = a["penuh"] == true; val mulai = baca(a["mulai"] as String, penuh)
        val akhir = if (penuh) baca(a["akhir"] as String, true) + HARI else baca(a["akhir"] as String, false)
        val lama = if (penuh) "P${(akhir - mulai) / HARI}D" else "P${(akhir - mulai) / 1000}S"
        val id = (a["id"] as Number?)?.toLong(); val begin = (a["begin"] as Number?)?.toLong() ?: 0; val v = ContentValues()
        v.put(Events.TITLE, a["judul"] as String); v.put(Events.EVENT_LOCATION, a["lokasi"] as String? ?: ""); v.put(Events.DESCRIPTION, a["ket"] as String? ?: ""); v.put(Events.ALL_DAY, if (penuh) 1 else 0)
        val zona = if (penuh) "UTC" else sini.id
        if (id == null) {
            val ulang = a["ulang"] as String? ?: ""
            v.put(Events.CALENDAR_ID, (a["kal"] as Number).toLong()); v.put(Events.DTSTART, mulai); v.put(Events.EVENT_TIMEZONE, zona)
            if (ulang.isEmpty()) v.put(Events.DTEND, akhir) else { v.put(Events.RRULE, ulang); v.put(Events.DURATION, lama) }
            val ops = arrayListOf(ContentProviderOperation.newInsert(Events.CONTENT_URI).withValues(v).build())
            (a["ingat"] as Number?)?.toInt()?.takeIf { it >= 0 }?.let { ops.add(ContentProviderOperation.newInsert(Reminders.CONTENT_URI).withValueBackReference(Reminders.EVENT_ID, 0).withValue(Reminders.MINUTES, it).withValue(Reminders.METHOD, Reminders.METHOD_ALERT).build()) }
            return ContentUris.parseId(res.applyBatch(CalendarContract.AUTHORITY, ops)[0].uri ?: throw IOException("Acaranya tidak tersimpan"))
        }
        val d = dasar(id)
        if (d.ulang.isNotEmpty() && a["satu"] == true) {
            v.put(Events.ORIGINAL_INSTANCE_TIME, begin); v.put(Events.DTSTART, mulai); v.put(Events.DURATION, lama); v.put(Events.EVENT_TIMEZONE, zona); v.put(Events.STATUS, Events.STATUS_CONFIRMED)
            val u = res.insert(ContentUris.withAppendedId(Events.CONTENT_EXCEPTION_URI, id), v) ?: throw IOException("Acaranya tidak tersimpan")
            return ContentUris.parseId(u).also { aturIngat(it, a["ingat"]) }
        }
        val ulang = a["ulang"] as String? ?: d.ulang
        // Untuk rangkaian, hari pertamanya ikut bergeser sejauh kejadian yang diubah.
        val awal = if (d.ulang.isEmpty() || ulang.isEmpty()) mulai else if (d.penuh == penuh) d.mulai + (mulai - begin) else {
            val geser = ChronoUnit.DAYS.between(LocalDate.parse(tulis(begin, d.penuh).take(10)), LocalDate.parse((a["mulai"] as String).take(10)))
            val hari = LocalDate.parse(tulis(d.mulai, d.penuh).take(10)).plusDays(geser); baca(if (penuh) "$hari" else "$hari${(a["mulai"] as String).drop(10)}", penuh)
        }
        v.put(Events.DTSTART, awal); if (d.penuh != penuh) v.put(Events.EVENT_TIMEZONE, zona)
        if (ulang.isEmpty()) { v.put(Events.DTEND, awal + (akhir - mulai)); v.putNull(Events.DURATION); v.putNull(Events.RRULE) } else { v.putNull(Events.DTEND); v.put(Events.DURATION, lama); v.put(Events.RRULE, ulang) }
        if (res.update(ContentUris.withAppendedId(Events.CONTENT_URI, id), v, null, null) == 0) throw IOException("Acaranya sudah tidak ada")
        if (d.ulang.isNotEmpty() && ulang.isNotEmpty() && (awal != d.mulai || penuh != d.penuh)) tutupLagi(id, d, penuh, awal)
        aturIngat(id, a["ingat"]); return id
    }

    /** Setelah jam seluruh rangkaian bergeser, tanggal yang pernah dihapus atau diubah sendiri tidak boleh muncul lagi pada jam barunya. */
    private fun tutupLagi(id: Long, d: Dasar, penuh: Boolean, awal: Long) {
        val khusus = res.query(Events.CONTENT_URI, arrayOf(Events.ORIGINAL_INSTANCE_TIME), "${Events.ORIGINAL_ID} = ? AND ${Events.DELETED} = 0", arrayOf("$id"), null).baris { it.getLong(0) }.toSet()
        val baru = tulis(awal, penuh); val geser = ChronoUnit.DAYS.between(LocalDate.parse(tulis(d.mulai, d.penuh).take(10)), LocalDate.parse(baru.take(10)))
        for (t in khusus) {
            val kini = baca("${LocalDate.parse(tulis(t, d.penuh).take(10)).plusDays(geser)}${baru.drop(10)}", penuh); if (kini in khusus) continue
            res.insert(ContentUris.withAppendedId(Events.CONTENT_EXCEPTION_URI, id), ContentValues().apply { put(Events.STATUS, Events.STATUS_CANCELED); put(Events.ORIGINAL_INSTANCE_TIME, kini) })
        }
    }

    private fun aturIngat(id: Long, ingat: Any?) {
        val n = (ingat as Number?)?.toInt() ?: return; if (pengingat(id) == n.takeIf { it >= 0 }) return
        res.delete(Reminders.CONTENT_URI, "${Reminders.EVENT_ID} = ?", arrayOf("$id"))
        if (n >= 0) res.insert(Reminders.CONTENT_URI, ContentValues().apply { put(Reminders.EVENT_ID, id); put(Reminders.MINUTES, n); put(Reminders.METHOD, Reminders.METHOD_ALERT) })
    }

    /** [satu] menghapus kejadian pada [begin] saja dari rangkaian yang berulang. */
    fun hapus(id: Long, begin: Long, satu: Boolean) {
        val d = dasar(id); val uri = ContentUris.withAppendedId(Events.CONTENT_URI, id); val batal = ContentValues().apply { put(Events.STATUS, Events.STATUS_CANCELED) }
        if (d.ulang.isNotEmpty() && satu) { batal.put(Events.ORIGINAL_INSTANCE_TIME, begin); res.insert(ContentUris.withAppendedId(Events.CONTENT_EXCEPTION_URI, id), batal) ?: throw IOException("Acaranya tidak terhapus"); return }
        if (d.pengecualian) res.update(uri, batal, null, null) else res.delete(uri, null, null)
    }

    /** Acara kiriman Harikita di kalender [kal], dikenali dari tandanya di keterangan. */
    fun bertanda(kal: Long, tanda: String): List<Map<String, Any?>> = res.query(Events.CONTENT_URI, arrayOf(Events._ID, Events.DTSTART, Events.DTEND, Events.TITLE, Events.DESCRIPTION, Events.EVENT_LOCATION), "${Events.CALENDAR_ID} = ? AND ${Events.DELETED} = 0 AND ${Events.ALL_DAY} = 1 AND ${Events.DESCRIPTION} LIKE ?", arrayOf("$kal", "%$tanda%"), null).baris {
        mapOf("id" to it.getLong(0), "mulai" to tulis(it.getLong(1), true), "akhir" to tulis(maxOf(it.getLong(1), it.getLong(2) - 1), true), "judul" to it.teks(3), "ket" to it.teks(4), "lokasi" to it.teks(5))
    }

    /** Meminta HP menyamakan kalender dengan Google sekarang juga. */
    fun sinkron() = res.query(Calendars.CONTENT_URI, arrayOf(Calendars.ACCOUNT_NAME), "${Calendars.ACCOUNT_TYPE} = ?", arrayOf(GOOGLE), null).baris { it.teks(0) }.toSet().forEach {
        ContentResolver.requestSync(Account(it, GOOGLE), CalendarContract.AUTHORITY, Bundle().apply { putBoolean(ContentResolver.SYNC_EXTRAS_MANUAL, true); putBoolean(ContentResolver.SYNC_EXTRAS_EXPEDITED, true) })
    }

    companion object {
        const val GOOGLE = "com.google"
        private const val HARI = 86_400_000L
        val IZIN = arrayOf(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR)
        fun boleh(c: Context) = IZIN.all { c.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }

        /** Memanggil [kabar] sebentar setelah isi kalender berubah, sekali saja untuk perubahan yang beruntun. */
        fun pantau(c: Context, utama: Handler, kabar: () -> Unit): ContentObserver {
            val tunda = Runnable { kabar() }
            val p = object : ContentObserver(utama) { override fun onChange(self: Boolean) { utama.removeCallbacks(tunda); utama.postDelayed(tunda, 900) } }
            c.contentResolver.registerContentObserver(CalendarContract.CONTENT_URI, true, p); return p
        }
    }
}
