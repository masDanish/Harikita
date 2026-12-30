package id.danish.danish

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Log
import android.webkit.MimeTypeMap
import androidx.core.content.IntentCompat
import java.io.File

/** Berkas yang dibagikan dari aplikasi lain, misalnya bukti transfer atau mutasi. */
object Kiriman {
    private const val PALING_BESAR = 80L * 1024 * 1024
    /** Album bersama berisi banyak foto, disalin sedikit demi sedikit. */
    private const val ALBUM_BESAR = 4000000000L

    /** Null bila bukan kiriman. Alamat berkas milik Harikita sendiri ditolak supaya aplikasi lain tidak bisa menunjuk ke data pribadi. */
    fun dari(k: Context, i: Intent): List<Uri>? {
        val u = when (i.action) {
            Intent.ACTION_SEND -> listOfNotNull(IntentCompat.getParcelableExtra(i, Intent.EXTRA_STREAM, Uri::class.java))
            Intent.ACTION_SEND_MULTIPLE -> IntentCompat.getParcelableArrayListExtra(i, Intent.EXTRA_STREAM, Uri::class.java).orEmpty()
            Intent.ACTION_VIEW -> listOfNotNull(i.data)
            else -> return null
        }
        return u.filter { it.scheme == "content" && it.authority.orEmpty().substringAfterLast('@').startsWith(k.packageName).not() }.take(60)
    }

    fun salin(k: Context, uri: List<Uri>): List<Map<String, String>> {
        val tuju = File(k.cacheDir, "bagi").apply { deleteRecursively(); mkdirs() }
        return uri.mapIndexedNotNull { i, u ->
            var f: File? = null
            try {
                val mime = k.contentResolver.getType(u).orEmpty()
                val nama = nama(k, u)
                val akhir = nama.substringAfterLast('.', "").lowercase().takeIf { it.length in 1..5 && it.all(Char::isLetterOrDigit) } ?: MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: "bin"
                f = File(tuju, "$i.$akhir")
                k.contentResolver.openInputStream(u)!!.use { a -> f.outputStream().use { b ->
                    val isi = ByteArray(64 * 1024); var n = 0L; val batas = if (akhir == "zip") ALBUM_BESAR else PALING_BESAR
                    while (true) { val x = a.read(isi); if (x < 0) break; n += x; check(n <= batas) { "terlalu besar" }; b.write(isi, 0, x) }
                } }
                mapOf("path" to f.path, "mime" to mime, "nama" to nama)
            } catch (e: Exception) { Log.w("Harikita", "kiriman $i: ${e.message}"); f?.delete(); null }
        }
    }

    private fun nama(k: Context, u: Uri): String = try {
        k.contentResolver.query(u, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
    } catch (e: Exception) { null }.orEmpty().substringAfterLast('/').replace(Regex("[\\\\:*?\"<>|\\p{Cntrl}]"), " ").trim().take(100)
}
