package id.danish.danish

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/** Mencatat notifikasi dari aplikasi bank dan e-wallet yang dipilih. Notifikasi aplikasi lain tidak dibaca. */
class DengarNotif : NotificationListenerService() {
    override fun onListenerConnected() { try { activeNotifications?.forEach(::simpan) } catch (e: Exception) { Log.w("Harikita", "notif: ${e.message}") } }
    override fun onNotificationPosted(n: StatusBarNotification?) { try { n?.let(::simpan) } catch (e: Exception) { Log.w("Harikita", "notif: ${e.message}") } }

    private fun simpan(n: StatusBarNotification) {
        if (!Antrean.boleh(this, n.packageName)) return
        val x = n.notification ?: return
        if (x.flags and (Notification.FLAG_GROUP_SUMMARY or Notification.FLAG_ONGOING_EVENT or Notification.FLAG_FOREGROUND_SERVICE) != 0) return
        val e = x.extras
        fun teks(k: String) = e.getCharSequence(k)?.toString()?.trim().orEmpty()
        val judul = teks(Notification.EXTRA_TITLE)
        val isi = listOf(teks(Notification.EXTRA_BIG_TEXT), teks(Notification.EXTRA_TEXT)).maxBy { it.length }.ifEmpty { e.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.lastOrNull()?.toString()?.trim().orEmpty() }
        if (isi.isNotEmpty() || judul.isNotEmpty()) Antrean.tambah(this, n.packageName, judul, isi, n.postTime)
    }
}
