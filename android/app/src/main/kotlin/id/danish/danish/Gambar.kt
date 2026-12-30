package id.danish.danish

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/** Menyalin foto sebagai JPEG yang sudah tegak, dengan sisi terpanjang paling besar [sisi]. */
fun perkecilFoto(dari: String, ke: String, sisi: Int) {
    val g = if (Build.VERSION.SDK_INT >= 28) ImageDecoder.decodeBitmap(ImageDecoder.createSource(File(dari))) { d, i, _ ->
        val k = minOf(1f, sisi.toFloat() / maxOf(i.size.width, i.size.height))
        d.setTargetSize(maxOf(1, (i.size.width * k).toInt()), maxOf(1, (i.size.height * k).toInt())); d.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
    } else bacaLama(dari, sisi)
    val datar = if (!g.hasAlpha()) g else Bitmap.createBitmap(g.width, g.height, Bitmap.Config.ARGB_8888).also { Canvas(it).apply { drawColor(Color.WHITE); drawBitmap(g, 0f, 0f, null) } }
    File(ke).outputStream().use { if (!datar.compress(Bitmap.CompressFormat.JPEG, 86, it)) throw IOException("Foto tidak tersimpan") }
    datar.recycle(); g.recycle()
}

/** Android 8 belum punya ImageDecoder. */
private fun bacaLama(dari: String, sisi: Int): Bitmap {
    val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }; BitmapFactory.decodeFile(dari, o)
    var s = 1; while (maxOf(o.outWidth, o.outHeight) / (s * 2) >= sisi) s *= 2
    val b = BitmapFactory.decodeFile(dari, BitmapFactory.Options().apply { inSampleSize = s }) ?: throw IOException("Foto tidak terbaca")
    val putar = when (ExifInterface(dari).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)) { 3 -> 180f; 6 -> 90f; 8 -> 270f; else -> 0f }
    val k = minOf(1f, sisi.toFloat() / maxOf(b.width, b.height))
    return Bitmap.createBitmap(b, 0, 0, b.width, b.height, Matrix().apply { postScale(k, k); postRotate(putar) }, true)
}

/** Membuka layar cetak bawaan HP untuk satu berkas PDF. */
fun cetak(a: Activity, f: File, nama: String): Boolean = try {
    a.getSystemService(PrintManager::class.java).print(nama, object : PrintDocumentAdapter() {
        override fun onLayout(lama: PrintAttributes?, baru: PrintAttributes, batal: CancellationSignal, k: LayoutResultCallback, x: Bundle?) {
            if (batal.isCanceled) k.onLayoutCancelled() else k.onLayoutFinished(PrintDocumentInfo.Builder("$nama.pdf").setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(), lama != baru)
        }
        override fun onWrite(hal: Array<out PageRange>, ke: ParcelFileDescriptor, batal: CancellationSignal, k: WriteResultCallback) {
            try { f.inputStream().use { i -> FileOutputStream(ke.fileDescriptor).use { i.copyTo(it) } }; k.onWriteFinished(arrayOf(PageRange.ALL_PAGES)) } catch (e: Exception) { k.onWriteFailed(e.message) }
        }
    }, PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build())
    true
} catch (e: Exception) { Log.w("Harikita", "cetak: ${e.message}"); false }

/** Menyalin hasil dari Harikita ke album Harikita di galeri HP. Android 10 ke atas tidak perlu izin untuk ini; di bawahnya jawabannya false bila izinnya belum ada. */
fun keGaleri(c: Context, f: File, nama: String, mime: String): Boolean {
    val video = mime.startsWith("video"); val induk = if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
    if (Build.VERSION.SDK_INT >= 29) {
        val r = c.contentResolver
        val tempat = if (video) MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY) else MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val u = r.insert(tempat, ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, nama); put(MediaStore.MediaColumns.MIME_TYPE, mime); put(MediaStore.MediaColumns.RELATIVE_PATH, "$induk/Harikita"); put(MediaStore.MediaColumns.IS_PENDING, 1)
        }) ?: return false
        try {
            r.openOutputStream(u)!!.use { o -> f.inputStream().use { it.copyTo(o) } }
            r.update(u, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) { r.delete(u, null, null); throw e }
        return true
    }
    if (c.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) return false
    val k = File(File(Environment.getExternalStoragePublicDirectory(induk), "Harikita").apply { mkdirs() }, nama); f.copyTo(k, true)
    MediaScannerConnection.scanFile(c, arrayOf(k.path), arrayOf(mime), null); return true
}
