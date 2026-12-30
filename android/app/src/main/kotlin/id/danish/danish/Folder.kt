package id.danish.danish

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import java.io.File
import java.io.IOException

/** Folder pilihan pengguna. Isinya tetap ada walau aplikasi dihapus. */
class Folder(c: Context, uri: String) {
    private val res = c.contentResolver
    private val pohon: Uri = Uri.parse(uri)
    private val akar: String = DocumentsContract.getTreeDocumentId(pohon)

    private class Isi(val id: String, val ukuran: Long)

    private fun dok(id: String) = DocumentsContract.buildDocumentUriUsingTree(pohon, id)

    fun nama(): String = res.query(dok(akar), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "Folder"

    private fun isi(id: String): Map<String, Isi> {
        val r = HashMap<String, Isi>()
        val k = res.query(DocumentsContract.buildChildDocumentsUriUsingTree(pohon, id), arrayOf(Document.COLUMN_DISPLAY_NAME, Document.COLUMN_DOCUMENT_ID, Document.COLUMN_SIZE), null, null, null) ?: throw IOException("Folder tidak terbaca")
        k.use { while (it.moveToNext()) r[it.getString(0)] = Isi(it.getString(1), it.getLong(2)) }
        return r
    }

    private fun anak(induk: String, n: String, buat: Boolean): String? {
        isi(induk)[n]?.let { return it.id }
        if (!buat) return null
        val u = DocumentsContract.createDocument(res, dok(induk), Document.MIME_TYPE_DIR, n) ?: throw IOException("Folder tidak bisa ditulis")
        return DocumentsContract.getDocumentId(u)
    }

    /** Semua isi ditaruh di subfolder sendiri supaya tidak bercampur dengan berkas lain. */
    private fun sub(s: String, buat: Boolean): String? {
        // folder dari sebelum aplikasi berganti nama tetap dipakai, supaya cadangannya tidak terpecah dua
        val dasar = (if (nama() == NAMA || nama() == LAMA) akar else anak(akar, LAMA, false) ?: anak(akar, NAMA, buat)) ?: return null
        return if (s.isEmpty()) dasar else anak(dasar, s, buat)
    }

    fun daftar(s: String): Map<String, Long> = sub(s, false)?.let { isi(it).mapValues { e -> e.value.ukuran } } ?: emptyMap()

    /** nama ke jalur berkas di HP. Berkas lama bernama sama diganti. */
    fun simpan(s: String, berkas: Map<String, String>) {
        val d = sub(s, true)!!
        val ada = isi(d)
        for ((n, j) in berkas) {
            ada[n]?.let { DocumentsContract.deleteDocument(res, dok(it.id)) }
            val u = DocumentsContract.createDocument(res, dok(d), "application/octet-stream", n) ?: throw IOException("Berkas tidak bisa dibuat")
            (res.openOutputStream(u) ?: throw IOException("Berkas tidak bisa ditulis")).use { o -> File(j).inputStream().use { it.copyTo(o, 1 shl 16) } }
        }
    }

    /** Mengembalikan nama yang berhasil disalin ke HP. */
    fun ambil(s: String, berkas: Map<String, String>): List<String> {
        val ada = sub(s, false)?.let { isi(it) } ?: return emptyList()
        val r = ArrayList<String>()
        for ((n, j) in berkas) {
            val x = ada[n] ?: continue
            (res.openInputStream(dok(x.id)) ?: continue).use { i -> File(j).outputStream().use { i.copyTo(it, 1 shl 16) } }
            r.add(n)
        }
        return r
    }

    fun hapus(s: String, nama: List<String>) {
        val ada = sub(s, false)?.let { isi(it) } ?: return
        for (n in nama) ada[n]?.let { DocumentsContract.deleteDocument(res, dok(it.id)) }
    }

    private companion object { const val NAMA = "Cadangan Harikita"; const val LAMA = "Cadangan Danish" }
}

/** Gambar kecil dan lama putar sebuah video, dalam milidetik. */
fun bingkaiVideo(dari: String, ke: String): Long {
    val m = MediaMetadataRetriever()
    try {
        m.setDataSource(dari)
        val g = m.getFrameAtTime(0) ?: throw IOException("Video tidak terbaca")
        val k = minOf(1f, 900f / minOf(g.width, g.height))
        val s = if (k < 1) Bitmap.createScaledBitmap(g, (g.width * k).toInt(), (g.height * k).toInt(), true) else g
        File(ke).outputStream().use { s.compress(Bitmap.CompressFormat.JPEG, 82, it) }
        return m.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0
    } finally { m.release() }
}
