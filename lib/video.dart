import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'kenangan.dart';
import 'tema.dart';

String lama(num ms) { final d = (ms / 1000).round(); return '${d ~/ 60}:${p2(d % 60)}'; }
VideoPlayerController pemutar(File f) => VideoPlayerController.file(f, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));

/// Video di penampil foto. Tekan tombol tengah untuk memutar.
class PemutarVideo extends StatefulWidget { const PemutarVideo(this.berkas, {super.key, this.sampul, this.aktif = true, this.bawah = 150, this.siap = false}); /// Menampilkan gambar pertamanya tanpa menunggu ditekan.
  final bool siap; final File berkas; final Widget? sampul; final bool aktif; final double bawah; @override State<PemutarVideo> createState() => _PemutarVideoState(); }
class _PemutarVideoState extends State<PemutarVideo> {
  VideoPlayerController? v; bool galat = false;
  @override
  void initState() { super.initState(); if (widget.siap) unawaited(_buka()); }
  Future<bool> _buka() async { final k = v = pemutar(widget.berkas); try { await k.initialize(); if (mounted) setState(() {}); return mounted; } catch (e) { debugPrint('video: $e'); if (mounted) setState(() => galat = true); return false; } }
  @override
  void didUpdateWidget(PemutarVideo o) { super.didUpdateWidget(o); if (!widget.aktif) v?.pause(); }
  @override
  void dispose() { v?.dispose(); super.dispose(); }
  Future<void> _tekan() async {
    HapticFeedback.selectionClick(); final x = v;
    if (x == null) { if (await _buka()) await v!.play(); return; }
    if (!x.value.isInitialized) return; if (x.value.isPlaying) { await x.pause(); } else { if (x.value.position >= x.value.duration) await x.seekTo(Duration.zero); await x.play(); }
  }
  @override
  Widget build(BuildContext context) {
    final x = v; if (galat) return const Center(child: Text('Video tidak bisa diputar di HP ini.', style: TextStyle(color: Colors.white)));
    Widget tb(bool main) => Center(child: Semantics(button: true, label: main ? 'Jeda video' : 'Putar video', child: GestureDetector(onTap: _tekan, child: AnimatedOpacity(opacity: main ? 0 : 1, duration: const Duration(milliseconds: 200), child: const Icon(Icons.play_circle_fill, size: 84, color: Colors.white, shadows: [Shadow(blurRadius: 14)])))));
    if (x == null || !x.value.isInitialized) return Stack(fit: StackFit.expand, children: [?widget.sampul, x == null ? tb(false) : const Center(child: CircularProgressIndicator(color: Colors.white))]);
    return ValueListenableBuilder(valueListenable: x, builder: (_, n, _) => Stack(fit: StackFit.expand, children: [Center(child: AspectRatio(aspectRatio: n.aspectRatio, child: VideoPlayer(x))), tb(n.isPlaying), Positioned(left: 18, right: 18, bottom: widget.bawah, child: VideoProgressIndicator(x, allowScrubbing: true, colors: const VideoProgressColors(playedColor: emas, bufferedColor: Colors.white38, backgroundColor: Colors.white24)))]));
  }
}

// ---------- Musik ----------
const musikBawaan = {'': 'Tanpa musik', 'tenang': 'Tenang', 'cerah': 'Cerah', 'petualang': 'Petualang'};
String get musikPilihan => db.lokal['musik'] as String? ?? 'tenang';
File? get _laguSendiri { final n = db.lokal.s('lagu'); if (n.isEmpty) return null; final f = File(p.join(db.dasar.path, 'musik', n)); return f.existsSync() ? f : null; }
/// Berkas lagu yang dipilih, null bila tanpa musik.
Future<File?> berkasMusik() async {
  final m = musikPilihan; if (m.isEmpty) return null; if (m == 'sendiri') return _laguSendiri; if (!musikBawaan.containsKey(m)) return null;
  final f = File(p.join((await getTemporaryDirectory()).path, 'lagu_$m.m4a')); if (!f.existsSync()) { final d = await rootBundle.load('assets/musik/$m.m4a'); await f.writeAsBytes(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes)); } return f;
}
Future<bool> pilihMusik(BuildContext c) async {
  final s = db.lokal.s('laguJudul');
  final x = await showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Musik latar', style: judul(26, c.w.ink)), const SizedBox(height: 8),
    for (final e in {...musikBawaan, if (_laguSendiri != null) 'sendiri': s}.entries) Baris(ikon: e.key == musikPilihan ? Icons.check_rounded : e.key.isEmpty ? Icons.music_off_outlined : Icons.music_note_outlined, biru: e.key == musikPilihan, judulnya: e.value, onTap: () => Navigator.pop(c, e.key)), Baris(ikon: Icons.folder_open_outlined, judulnya: 'Pilih lagu dari HP', onTap: () => Navigator.pop(c, 'cari'))]))));
  if (x == null) return false; if (x != 'cari') { await db.setelLokal({'musik': x}); return true; }
  try {
    final f = await FilePicker.pickFiles(type: FileType.audio), j = f.firstOrNull?.path; if (j == null) return false;
    final d = await Directory(p.join(db.dasar.path, 'musik')).create(), n = 'lagu_${db.baru()}${p.extension(j)}', lama = _laguSendiri; await File(j).copy(p.join(d.path, n)); await db.setelLokal({'musik': 'sendiri', 'lagu': n, 'laguJudul': p.basenameWithoutExtension(j)}); if (lama != null) await lama.delete(); return true;
  } catch (e) { debugPrint('lagu: $e'); pesan('Lagu itu tidak bisa dibuka.'); return false; }
}

// ---------- Kenangan jadi video ----------
/// Susunan klip untuk pembuat video. Judul muncul di awal, lalu setiap berpindah tempat.
List<Map<String, Object?>> susunKlip(List<Doc> f, String judulnya, String Function(Doc) jalur) {
  var kota = '', tgl = ''; final r = <Map<String, Object?>>[];
  for (final (n, x) in f.indexed) {
    final k = namaKota(x), t = x.s('waktu').substring(0, 10), pindah = k.isNotEmpty && k != kota, ganti = pindah || t != tgl;
    r.add({'jalur': jalur(x), 'video': x.b('video'), 'ms': x.b('video') ? x.i('dur').clamp(500, 6000) : 3000, 'judul': n == 0 ? judulnya : pindah ? k : '', 'ket': n == 0 ? [if (k.isNotEmpty) k, tglP(t)].join(', ') : ganti ? tglHari(t) : ''});
    if (k.isNotEmpty) kota = k; tgl = t;
  }
  return r;
}
class HalamanVideo extends StatefulWidget { const HalamanVideo(this.foto, this.judulnya, {super.key}); final List<Doc> foto; final String judulnya; @override State<HalamanVideo> createState() => _HalamanVideoState(); }
class _HalamanVideoState extends State<HalamanVideo> {
  int n = 20; bool tegak = true, jalan = false, simpan = false; File? hasil;
  List<Doc> get _isi => [for (final x in widget.foto) if (!x.b('video') || x.i('dur') >= 500) x];
  @override
  void dispose() { if (jalan) Asli.batalVideo(); if (jalan) unawaited(WakelockPlus.disable().catchError((_) {})); super.dispose(); }
  Future<void> _buat() async {
    final f = pilihKenangan(_isi, n).take(n + 10).toList(); if (f.isEmpty) return; setState(() { jalan = true; hasil = null; }); Asli.kemajuan.value = 0; unawaited(WakelockPlus.enable().catchError((_) {}));
    try {
      final d = Directory(p.join((await getTemporaryDirectory()).path, 'video')); if (d.existsSync()) await d.delete(recursive: true); await d.create(recursive: true);
      final o = p.join(d.path, 'Harikita-${widget.judulnya.replaceAll(RegExp(r'[^\w ]'), '').trim().replaceAll(' ', '-')}.mp4');
      await Asli.buatVideo({'klip': susunKlip(f, widget.judulnya, (x) => db.besar(x).path), 'lebar': tegak ? 1080 : 1920, 'tinggi': tegak ? 1920 : 1080, 'musik': (await berkasMusik())?.path, 'ke': o}); if (mounted) setState(() => hasil = File(o));
    } on PlatformException catch (e) { if (e.message != 'batal') pesan('Video gagal dibuat (${e.message}). Coba pilihan yang lebih pendek.'); } catch (e) { debugPrint('video: $e'); pesan('Video gagal dibuat. Periksa sisa memori HP.'); }
    unawaited(WakelockPlus.disable().catchError((_) {})); if (mounted) setState(() => jalan = false);
  }
  Future<void> _galeri() async {
    setState(() => simpan = true);
    try { if (!(await PhotoManager.requestPermissionExtend()).hasAccess) throw Exception('izin'); await PhotoManager.editor.saveVideo(hasil!, title: p.basename(hasil!.path), relativePath: 'Movies/Harikita'); pesan('Video tersimpan di galeri'); } catch (e) { debugPrint('galeri: $e'); pesan('Belum bisa menyimpan ke galeri. Izinkan akses galeri, atau pakai Bagikan.'); }
    if (mounted) setState(() => simpan = false);
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, h = hasil, j = min(n, _isi.length), m = j * 3;
    return PopScope(canPop: !jalan, onPopInvokedWithResult: (d, _) async { if (d) return; if (await yakin(context, 'Batalkan pembuatan video?', 'Video yang sedang dibuat akan hilang.', 'Batalkan')) { await Asli.batalVideo(); } }, child: Scaffold(appBar: AppBar(title: const Text('Jadikan video')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      if (h != null) ...[ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 430, child: ColoredBox(color: Colors.black, child: PemutarVideo(h, key: ValueKey(h.path), bawah: 14, sampul: _isi.isEmpty ? null : Image.file(db.kecil(_isi.first), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()))))), const SizedBox(height: 14), Tombol('Bagikan', () => SharePlus.instance.share(ShareParams(files: [XFile(h.path, mimeType: 'video/mp4')])), ikon: Icons.ios_share, penuh: true), const SizedBox(height: 10), Tombol(simpan ? 'Menyimpan…' : 'Simpan ke galeri', simpan ? null : _galeri, gaya: Gaya.lembut, ikon: Icons.download_outlined, penuh: true), const Kepala('Ubah lalu buat lagi', kecil: true)]
      else Padding(padding: const EdgeInsets.only(bottom: 14), child: Text('Foto dan klip dari ${widget.judulnya} dirangkai dengan judul, nama tempat, dan musik. Semua diproses di HP ini.', style: TextStyle(color: w.redup, height: 1.45))),
      if (jalan) Panel(child: ValueListenableBuilder(valueListenable: Asli.kemajuan, builder: (_, x, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Membuat video, $x%', style: judul(22, w.ink)), const SizedBox(height: 12), Batang(x / 100), const SizedBox(height: 12), const Text('Biarkan aplikasi terbuka sampai selesai.'), const SizedBox(height: 12), Tombol('Batalkan', Asli.batalVideo, gaya: Gaya.putih)])))
      else ...[
        const Text('Panjang', style: tebal), const SizedBox(height: 8), Segmen(const {10: '10 foto', 20: '20 foto', 40: '40 foto'}, n, (x) => setState(() => n = x)), const SizedBox(height: 18),
        const Text('Bentuk', style: tebal), const SizedBox(height: 8), Segmen(const {true: 'Tegak', false: 'Mendatar'}, tegak, (x) => setState(() => tegak = x)), const SizedBox(height: 10),
        Baris(ikon: Icons.music_note_outlined, judulnya: 'Musik', ket: musikPilihan == 'sendiri' ? db.lokal.s('laguJudul') : musikBawaan[musikPilihan], onTap: () async { if (await pilihMusik(context) && mounted) setState(() {}); }), const SizedBox(height: 18),
        Tombol('Buat video, sekitar ${m < 60 ? '$m detik' : '${(m / 60).toStringAsFixed(m % 60 == 0 ? 0 : 1).replaceAll('.', ',')} menit'}', _isi.isEmpty ? null : _buat, ikon: Icons.movie_creation_outlined, penuh: true),
      ],
    ])));
  }
}
