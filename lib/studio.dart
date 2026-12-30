import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'asli.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'tema.dart';
import 'video.dart' show PemutarVideo;

// Alat bersama untuk kamera, strip, dan halaman buku: membuka, menggambar, menyimpan, dan membagikan gambar.

/// Berkas di folder buku: jepretan photobooth, potongan foto, dan rekaman suara.
File berkasBukuNya(String nama) => File(p.join(db.dasar.path, 'buku', nama));
String namaBerkas(String s) => s.replaceAll(RegExp(r'[^\w\- ]'), '').trim().replaceAll(RegExp(r'\s+'), '-');

Future<ui.Image> bacaGambar(File f, {int? maks}) async {
  final b = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes()), d = await ui.ImageDescriptor.encoded(b), k = maks == null ? 1.0 : min(1.0, maks / max(d.width, d.height)), c = await d.instantiateCodec(targetWidth: max(1, (d.width * k).round()), targetHeight: max(1, (d.height * k).round())), g = (await c.getNextFrame()).image;
  c.dispose(); d.dispose(); b.dispose(); return g;
}
/// Menggambar di kanvas berukuran [w] x [h] piksel.
Future<ui.Image> lukisJadi(int w, int h, void Function(Canvas c) f) async { final r = ui.PictureRecorder(); f(Canvas(r)); final x = r.endRecording(), g = await x.toImage(w, h); x.dispose(); return g; }
Future<File> simpanPng(ui.Image g, File ke) async { await ke.writeAsBytes((await g.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); return ke; }
/// JPEG lewat kode Android karena jauh lebih kecil dari PNG. Di luar Android isinya PNG.
Future<File> simpanJpeg(ui.Image g, File ke, {int mutu = 90}) async {
  final d = await g.toByteData(); if (d != null && await Asli.jpeg(d.buffer.asUint8List(), g.width, g.height, ke.path, mutu: mutu)) return ke; return simpanPng(g, ke);
}
/// Jepretan kamera menjadi foto tegak di folder buku. Foto dari kamera depan dibalik seperti di cermin, sama dengan yang tadi terlihat di layar.
Future<String> rapikanJepretan(File f, {required bool cermin, String awalan = 'jepret', int maks = 1600, List<double>? saring}) async {
  final g = await bacaGambar(f, maks: maks); try {
    final n = '${awalan}_${db.baru()}.jpg', x = await lukisJadi(g.width, g.height, (c) { if (cermin) { c..translate(g.width.toDouble(), 0)..scale(-1, 1); } c.drawImage(g, Offset.zero, Paint()..colorFilter = saring == null ? null : ColorFilter.matrix(saring)); });
    try { await simpanJpeg(x, berkasBukuNya(n), mutu: 88); } finally { x.dispose(); } return n;
  } finally { g.dispose(); }
}
/// Ukuran gambar tanpa membuka seluruh isinya.
Future<Size> ukuranGambar(File f) async { final b = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes()), d = await ui.ImageDescriptor.encoded(b), s = Size(d.width.toDouble(), d.height.toDouble()); d.dispose(); b.dispose(); return s; }

/// Hasil dari Harikita ikut masuk album Harikita di galeri HP, kecuali dimatikan di pengaturan.
Future<bool> keGaleri(File f, {String nama = 'Harikita', bool paksa = false}) async {
  if (!paksa && db.setelan['galeri'] == false) return false; final e = p.extension(f.path).toLowerCase(), video = e == '.mp4', png = e == '.png', n = '${namaBerkas(nama)}-${DateTime.now().millisecondsSinceEpoch}$e';
  if (await Asli.keGaleri(f.path, n, video ? 'video/mp4' : png ? 'image/png' : 'image/jpeg')) return true; if (!paksa || !Asli.ada) return false;
  // Android 9 ke bawah masih butuh izin
  if (!(await PhotoManager.requestPermissionExtend()).hasAccess) return false; return Asli.keGaleri(f.path, n, video ? 'video/mp4' : png ? 'image/png' : 'image/jpeg');
}
Future<void> simpanKeGaleri(List<File> f, {String nama = 'Harikita'}) async { var n = 0; for (final x in f) { if (await keGaleri(x, nama: nama, paksa: true)) n++; } pesan(n == 0 ? 'Belum bisa disimpan ke galeri. Pakai tombol Bagikan.' : n == 1 ? 'Tersimpan di album Harikita di galeri' : '$n gambar tersimpan di album Harikita di galeri'); }
Future<void> bagikanBerkas(List<File> f, {String mime = 'image/jpeg'}) => SharePlus.instance.share(ShareParams(files: [for (final x in f) XFile(x.path, mimeType: mime)]));
Future<Directory> folderSementara(String nama, {bool kosongkan = true}) async { final d = Directory(p.join((await getTemporaryDirectory()).path, nama)); if (kosongkan && d.existsSync()) await d.delete(recursive: true); return d.create(recursive: true); }

/// Menyala terus selama kamera dipakai atau berkas besar dibuat.
void layarMenyala(bool x) { unawaited((x ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((_) {})); }

/// Memilih beberapa foto sekaligus, dari liburan ini, dari semua foto di Harikita, atau langsung dari galeri HP. Jawabannya kunci untuk [laciFoto].
Future<List<String>?> pilihFotoBanyak(BuildContext c, String trip, int n, {String jdl = 'Pilih foto'}) => showModalBottomSheet<List<String>>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (_) => _PilihBanyak(trip, n, jdl));
class _PilihBanyak extends StatefulWidget { const _PilihBanyak(this.trip, this.n, this.jdl); final String trip, jdl; final int n; @override State<_PilihBanyak> createState() => _PilihBanyakState(); }
class _PilihBanyakState extends State<_PilihBanyak> {
  late bool semua = !db.foto().any((f) => f['trip'] == widget.trip && !f.b('video')); final pilih = <String>[]; bool sibuk = false;
  Future<void> _galeri() async {
    try {
      final f = widget.n == 1 ? [?await ImagePicker().pickImage(source: ImageSource.gallery)] : await ImagePicker().pickMultiImage(limit: widget.n); if (f.isEmpty || !mounted) return; setState(() => sibuk = true); final o = <String>[]; for (final x in f.take(widget.n)) { o.add('b:${await rapikanJepretan(File(x.path), cermin: false, awalan: 'galeri')}'); } if (mounted) Navigator.pop(context, o);
    } catch (e) { debugPrint('galeri: $e'); if (mounted) setState(() => sibuk = false); pesan('Foto itu belum bisa dibuka. Coba foto lain.'); }
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, F = [for (final f in db.foto()) if (!f.b('video') && (semua || f['trip'] == widget.trip)) f].reversed.toList(), ada = widget.trip.isNotEmpty && db.foto().any((f) => f['trip'] == widget.trip && !f.b('video'));
    return SizedBox(height: MediaQuery.sizeOf(context).height * .78, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text(widget.jdl, style: judul(24, w.ink))),
      SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [Cip('Galeri HP', _galeri, ikon: Icons.photo_library_outlined), const SizedBox(width: 8), if (ada) ...[Cip('Liburan ini', () => setState(() => semua = false), aktif: !semua), const SizedBox(width: 8)], Cip('Semua di Harikita', () => setState(() => semua = true), aktif: semua)])), const SizedBox(height: 12),
      Expanded(child: sibuk ? const Center(child: CircularProgressIndicator()) : F.isEmpty ? Kosong('Belum ada foto di Harikita', 'Pilih langsung dari galeri HP.', aksi: Tombol('Buka galeri HP', _galeri, gaya: Gaya.lembut)) : GridView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 116, mainAxisSpacing: 6, crossAxisSpacing: 6), itemCount: F.length, itemBuilder: (c, i) {
        final id = F[i].s('id'), k = pilih.indexOf(id); return Semantics(selected: k >= 0, child: Tekan(label: 'Foto ${tglPendek(F[i].s('waktu').substring(0, 10))}', onTap: () { if (widget.n == 1) return Navigator.pop(context, [id]); setState(() { if (k >= 0) { pilih.removeAt(k); } else if (pilih.length < widget.n) { pilih.add(id); } else { pesan('Sudah ${widget.n} foto. Ketuk salah satu untuk membatalkannya.'); } }); }, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Stack(fit: StackFit.expand, children: [Image.file(db.kecil(F[i]), fit: BoxFit.cover, cacheWidth: 300, errorBuilder: (_, _, _) => ColoredBox(color: w.tint)), if (k >= 0) ...[DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: w.utama, width: 3))), Positioned(top: 6, right: 6, child: Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: w.utama, shape: BoxShape.circle), child: Text('${k + 1}', style: tebal.copyWith(color: Colors.white, fontSize: 13))))]]))));
      })),
      if (widget.n > 1) SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Tombol(pilih.isEmpty ? 'Pilih sampai ${widget.n} foto' : 'Pakai ${pilih.length} foto', pilih.isEmpty ? null : () => Navigator.pop(context, pilih), penuh: true))),
    ]));
  }
}

/// Menampilkan video yang baru dibuat, lalu menyimpan atau membagikannya.
class HasilVideo extends StatelessWidget {
  const HasilVideo(this.f, {super.key, required this.nama}); final File f; final String nama;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(nama)), body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), child: Column(children: [
    Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: ColoredBox(color: Colors.black, child: PemutarVideo(f, bawah: 14, siap: true)))), const SizedBox(height: 16),
    Row(children: [Expanded(child: Tombol('Simpan', () => simpanKeGaleri([f], nama: nama), gaya: Gaya.lembut, ikon: Icons.download_rounded, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Bagikan', () => bagikanBerkas([f], mime: 'video/mp4'), ikon: Icons.ios_share, penuh: true))]),
  ]))));
}
