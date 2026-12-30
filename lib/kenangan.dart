import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'asli.dart';
import 'buku.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'tema.dart';
import 'video.dart';

ImageProvider gambarBesar(BuildContext c, Doc f) => ResizeImage(FileImage(f.b('video') ? db.kecil(f) : db.besar(f)), width: (MediaQuery.sizeOf(c).longestSide * MediaQuery.devicePixelRatioOf(c)).round().clamp(800, 2600), policy: ResizeImagePolicy.fit, height: 2600);
Widget _rusak(BuildContext _, Object _, StackTrace? _) => const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 40));
String jam(Doc f) => f.b('tglKira') ? 'perkiraan tanggal' : f.s('waktu').substring(11, 16);

Future<void> bagikan(List<Doc> f) async { if (f.length > 100) return pesan('Bagikan paling banyak 100 foto sekaligus.'); await SharePlus.instance.share(ShareParams(files: [for (final x in f) XFile(db.besar(x).path)])); }
void hapusFoto(List<Doc> f) { db.buangFoto(f); pesan('${f.length} foto dihapus dari Harikita. Galeri HP tidak berubah.', urung: () => db.urungFoto(f)); }

/// Mengisi lokasi untuk satu atau banyak foto.
Future<void> ubahLokasi(BuildContext c, List<Doc> f) async {
  final satu = f.length == 1 ? f.first : null;
  final o = await isian(c, satu != null ? 'Ubah foto' : 'Lokasi untuk ${f.length} foto', [F('kota', 'Kota atau kawasan', wajib: satu == null, saran: [for (final k in db.kota) k.nama]), const F('tempat', 'Nama tempat', h: 'Contoh: Pantai Kuta'), if (satu != null) const F('ket', 'Keterangan', t: T.area), if (satu != null) const F('tgl', 'Tanggal', t: T.tanggal, wajib: true), if (db.all('trip').isNotEmpty && satu != null) F('trip', 'Album', t: T.pilih, o: {'': 'Belum masuk album', for (final t in db.all('trip')) t.s('id'): t.s('nama')})], nilai: satu == null ? null : {...satu, 'tgl': satu.s('waktu').substring(0, 10)});
  if (o == null) return; final k = db.kota.where((k) => k.nama.toLowerCase() == o.s('kota').toLowerCase()).firstOrNull;
  await db.putBanyak({for (final x in f) if (db.docs[x['id']] case final d?) x.s('id'): () {
    final beda = o['kota'] != d['kota'] || o['tempat'] != d['tempat'], r = {...d, 'kota': o['kota'], 'tempat': o['tempat'], if (beda) 'manual': true};
    if (beda && k != null && !d.b('gps')) { r['lat'] = k.lat; r['lon'] = k.lon; } if (beda && k != null) r['negara'] = k.negara; if (beda) r.remove('kira'); if (o['kota'] != d['kota']) r.remove('kotaAsli'); if (beda && k == null && !d.b('gps')) { r.remove('lat'); r.remove('lon'); }
    if (satu != null) { r['ket'] = o['ket']; if (o.containsKey('trip')) r['trip'] = o['trip']; if (o['tgl'] != d.s('waktu').substring(0, 10)) { r['waktu'] = '${o['tgl']}${d.s('waktu').substring(10)}'; r['tglKira'] = false; } }
    return r; }()});
  pesan(satu != null ? 'Foto diperbarui' : 'Lokasi ${f.length} foto diperbarui');
}

class LihatFoto extends StatefulWidget { const LihatFoto(this.ids, this.awal, {super.key}); final List<String> ids; final int awal; @override State<LihatFoto> createState() => _LihatFotoState(); }
class _LihatFotoState extends State<LihatFoto> {
  late final hal = PageController(initialPage: widget.awal); late int i = widget.awal; bool besar = false, polos = false;
  @override
  void dispose() { hal.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final L = [for (final id in widget.ids) if (db.docs.containsKey(id)) id]; if (L.isEmpty) { WidgetsBinding.instance.addPostFrameCallback((_) { if (context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context); }); return const Scaffold(backgroundColor: Colors.black); }
    if (i >= L.length) i = L.length - 1; final f = db.get(L[i])!, trip = db.docs[f['trip']];
    Widget tb(IconData k, String t, VoidCallback a, [Color? c]) => IconButton(tooltip: t, onPressed: a, icon: Icon(k, color: c ?? Colors.white));
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Scaffold(backgroundColor: Colors.black, body: Stack(children: [
      PageView.builder(controller: hal, physics: besar ? const NeverScrollableScrollPhysics() : null, itemCount: L.length, onPageChanged: (x) => setState(() { i = x; besar = false; }), itemBuilder: (_, n) { final x = db.get(L[n])!; if (x.b('video')) return GestureDetector(onTap: () => setState(() => polos = !polos), child: PemutarVideo(db.besar(x), key: ValueKey(L[n]), aktif: n == i, bawah: 170, sampul: Hero(tag: 'f${L[n]}', child: Image.file(db.kecil(x), fit: BoxFit.contain, errorBuilder: _rusak))));
        return GestureDetector(onTap: () => setState(() => polos = !polos), child: _Zum(ubah: (b) { if (b != besar) setState(() => besar = b); }, child: Hero(tag: 'f${L[n]}', child: Image(image: gambarBesar(context, x), fit: BoxFit.contain, width: double.infinity, height: double.infinity, errorBuilder: _rusak, frameBuilder: (_, ch, fr, s) => fr != null || s ? ch : Image.file(db.kecil(x), fit: BoxFit.contain, width: double.infinity, height: double.infinity, errorBuilder: _rusak))))); }),
      IgnorePointer(ignoring: polos, child: AnimatedOpacity(opacity: polos ? 0 : 1, duration: const Duration(milliseconds: 180), child: Column(children: [
        Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent])), child: SafeArea(bottom: false, child: Row(children: [tb(Icons.arrow_back, 'Kembali', () => Navigator.pop(context)), Expanded(child: Text('${i + 1} dari ${L.length}', style: const TextStyle(color: Colors.white))), tb(f.b('suka') ? Icons.favorite : Icons.favorite_border, 'Favorit', () { HapticFeedback.lightImpact(); db.put({...f, 'suka': !f.b('suka')}); }, f.b('suka') ? const Color(0xFFFF6B8B) : null), PopupMenuButton<String>(iconColor: Colors.white, tooltip: 'Lainnya', color: context.w.bg, onSelected: (x) { if (x == 'sampul') { db.put({...trip!, 'sampul': f['id']}, f.s('trip')); pesan('Jadi sampul ${trip['nama']}'); } else { hapusFoto([f]); } }, itemBuilder: (_) => [if (trip != null) const PopupMenuItem(value: 'sampul', child: Text('Jadikan sampul album')), const PopupMenuItem(value: 'hapus', child: Text('Hapus dari Harikita'))])]))),
        const Spacer(),
        Container(width: double.infinity, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.black54, Colors.transparent])), child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(18, 40, 8, 10), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(namaTempat(f).isEmpty ? 'Lokasi belum diketahui' : namaTempat(f), style: judul(22, Colors.white)), Text('${tglP(f.s('waktu'))}, ${jam(f)}${f.b('kira') ? '. Lokasi perkiraan dari foto terdekat' : ''}', style: const TextStyle(color: Colors.white70)), if (f.s('oleh').isNotEmpty) Text('Foto dari ${f['oleh']}', style: const TextStyle(color: Colors.white70)), if (f.s('ket').isNotEmpty) Text(f.s('ket'), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white))])), tb(Icons.edit_outlined, 'Ubah', () => ubahLokasi(context, [f])), tb(Icons.ios_share, 'Bagikan', () => bagikan([f]))])))),
      ]))),
    ])));
  });
}
class _Zum extends StatefulWidget { const _Zum({required this.child, required this.ubah}); final Widget child; final ValueChanged<bool> ubah; @override State<_Zum> createState() => _ZumState(); }
class _ZumState extends State<_Zum> {
  final t = TransformationController(); Offset o = Offset.zero;
  @override
  void dispose() { t.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => GestureDetector(onDoubleTapDown: (e) => o = e.localPosition, onDoubleTap: () { final b = t.value.getMaxScaleOnAxis() < 1.05; t.value = b ? (Matrix4.identity()..translateByDouble(-o.dx * 1.5, -o.dy * 1.5, 0, 1)..scaleByDouble(2.5, 2.5, 1, 1)) : Matrix4.identity(); widget.ubah(b); }, child: InteractiveViewer(transformationController: t, maxScale: 6, panEnabled: true, onInteractionEnd: (_) => widget.ubah(t.value.getMaxScaleOnAxis() > 1.05), child: widget.child));
}

/// Pemutar kenangan: layar penuh, gerak kamera pelan, berganti sendiri.
class Kenangan extends StatefulWidget { const Kenangan(this.foto, this.judulnya, {super.key}); final List<Doc> foto; final String judulnya; @override State<Kenangan> createState() => _KenanganState(); }
class _KenanganState extends State<Kenangan> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..addStatusListener((s) { if (s == AnimationStatus.completed) _ke(i + 1); }); int i = 0; bool jeda = false, habis = false;
  VideoPlayerController? musik, klip;
  @override
  void initState() { super.initState(); _layar(true); _musik(); _klip(); }
  void _layar(bool x) => WakelockPlus.toggle(enable: x).catchError((Object e) => debugPrint('layar: $e'));
  Future<void> _musik() async {
    final l = musik; musik = null; unawaited(l?.dispose());
    try { final f = await berkasMusik(); if (f == null || !mounted) { await klip?.setVolume(1); return; } final m = musik = pemutar(f); await m.initialize(); if (!mounted || musik != m) return; await m.setLooping(true); await m.setVolume(.75); await klip?.setVolume(0); if (!jeda && !habis) await m.play(); } catch (e) { debugPrint('musik: $e'); musik = null; }
  }
  /// Foto tampil 4,5 detik; video diputar paling lama 12 detik.
  void _klip() {
    final l = klip, f = widget.foto[i]; klip = null; if (l != null) { l.pause(); Future<void>.delayed(const Duration(milliseconds: 1200), l.dispose); }
    a.stop(); a.value = 0; a.duration = const Duration(milliseconds: 4500); if (!f.b('video')) { if (!jeda) a.forward(); return; }
    final k = klip = pemutar(db.besar(f));
    k.initialize().then((_) async { if (!mounted || klip != k) return; a.duration = Duration(milliseconds: k.value.duration.inMilliseconds.clamp(1000, 12000)); await k.setVolume(musik == null ? 1 : 0); if (!mounted || klip != k) return; setState(() {}); if (!jeda) { unawaited(k.play()); unawaited(a.forward(from: 0)); } }).catchError((Object e) { debugPrint('klip: $e'); if (mounted && klip == k) { klip = null; if (!jeda) a.forward(); } });
  }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); _siap(); }
  void _siap() { if (i + 1 < widget.foto.length) precacheImage(gambarBesar(context, widget.foto[i + 1]), context, onError: (_, _) {}); }
  @override
  void dispose() { a.dispose(); musik?.dispose(); klip?.dispose(); _layar(false); super.dispose(); }
  void _ke(int n) { if (n >= widget.foto.length) { klip?.pause(); musik?.pause(); a.stop(); return setState(() => habis = true); } setState(() { i = max(0, n); habis = false; }); if (!jeda) musik?.play(); _siap(); _klip(); }
  void _jeda([bool? x]) { setState(() => jeda = x ?? !jeda); if (jeda) { a.stop(); klip?.pause(); musik?.pause(); } else { if (klip == null || klip!.value.isInitialized) { a.forward(); klip?.play(); } musik?.play(); } }
  Future<void> _gantiMusik() async { final d = jeda; if (!d) _jeda(true); if (await pilihMusik(context) && mounted) await _musik(); if (!d && mounted) _jeda(false); }
  Future<void> _video() async { if (!habis && !jeda) _jeda(true); await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HalamanVideo(widget.foto, widget.judulnya))); }
  @override
  Widget build(BuildContext context) {
    final f = widget.foto[i], arah = i.isEven ? 1.0 : -1.0, kota = {for (final x in widget.foto) if (namaKota(x).isNotEmpty) namaKota(x)}.length;
    return Scaffold(backgroundColor: Colors.black, body: Stack(fit: StackFit.expand, children: [
      AnimatedSwitcher(duration: const Duration(milliseconds: 900), layoutBuilder: (c, p) => Stack(fit: StackFit.expand, children: [...p, ?c]), child: _Gerak(key: ValueKey('$i${klip?.value.isInitialized ?? false}'), arah: context.tenang || f.b('video') ? 0 : arah, child: klip != null && klip!.value.isInitialized ? FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: klip!.value.size.width, height: klip!.value.size.height, child: VideoPlayer(klip!))) : Image(image: gambarBesar(context, f), fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: _rusak))),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .25, .6, 1], colors: [Colors.black54, Colors.transparent, Colors.transparent, Colors.black87]))),
      Row(children: [Expanded(child: Semantics(button: true, label: 'Foto sebelumnya', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _ke(i - 1)))), Expanded(child: Semantics(button: true, label: jeda ? 'Lanjutkan' : 'Jeda', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _jeda()))), Expanded(child: Semantics(button: true, label: 'Foto berikutnya', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _ke(i + 1))))]),
      if (jeda) const Center(child: IgnorePointer(child: Icon(Icons.play_circle_fill, size: 78, color: Colors.white70))),
      SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedBuilder(animation: a, builder: (_, _) => ClipRRect(borderRadius: BorderRadius.circular(3), child: ExcludeSemantics(child: LinearProgressIndicator(value: (i + a.value) / widget.foto.length, minHeight: 4, color: Colors.white, backgroundColor: Colors.white24)))),
        Row(children: [Expanded(child: Text(widget.judulnya, style: tebal.copyWith(color: Colors.white, fontSize: 16))), IconButton(tooltip: 'Musik', onPressed: _gantiMusik, icon: const Icon(Icons.music_note_outlined, color: Colors.white)), if (Asli.ada) IconButton(tooltip: 'Jadikan video', onPressed: _video, icon: const Icon(Icons.movie_creation_outlined, color: Colors.white)), IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white))]), const Spacer(),
        IgnorePointer(child: AnimatedSwitcher(duration: const Duration(milliseconds: 500), child: Column(key: ValueKey('${namaKota(f)}${f['ket']}$i'), crossAxisAlignment: CrossAxisAlignment.start, children: [if (namaKota(f).isNotEmpty) Text(namaKota(f), style: judul(40, Colors.white)), Text(tglHari(f.s('waktu')), style: const TextStyle(color: Colors.white, fontSize: 16)), if (f.s('ket').isNotEmpty) Text(f.s('ket'), style: const TextStyle(color: Colors.white, fontSize: 16))]))),
      ]))),
      if (habis) ColoredBox(color: gelap.withValues(alpha: .88), child: SafeArea(child: Padding(padding: const EdgeInsets.all(28), child: Muncul(Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.judulnya, style: judul(44, Colors.white)), const SizedBox(height: 10), Text('${ribuan(widget.foto.length)} foto${kota > 0 ? ' di $kota tempat' : ''}', style: const TextStyle(color: Colors.white, fontSize: 18)), const SizedBox(height: 28), Tombol('Putar lagi', () => _ke(0), gaya: Gaya.emas, penuh: true), const SizedBox(height: 10), if (Asli.ada) ...[Tombol('Jadikan video', _video, gaya: Gaya.putih, ikon: Icons.movie_creation_outlined, penuh: true), const SizedBox(height: 10)], Tombol('Jadikan buku foto', () => bukuFoto(context, widget.foto, widget.judulnya, trip: {for (final x in widget.foto) x['trip']}.length == 1 ? db.get(widget.foto.first.s('trip')) : null), gaya: Gaya.putih, ikon: Icons.menu_book_outlined, penuh: true), const SizedBox(height: 10), Tombol('Selesai', () => Navigator.pop(context), gaya: Gaya.putih, penuh: true)]))))),
    ]));
  }
}
class _Gerak extends StatelessWidget {
  const _Gerak({super.key, required this.child, required this.arah}); final Widget child; final double arah;
  @override
  Widget build(BuildContext context) => arah == 0 ? child : TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 6200), child: child, builder: (_, t, c) => Transform.translate(offset: Offset(arah * 14 * (t * 2 - 1), 0), child: Transform.scale(scale: arah > 0 ? 1.08 + .1 * t : 1.18 - .1 * t, child: c)));
}
/// Kalau banyak, ambil contoh merata sepanjang liburan; favorit selalu ikut.
List<Doc> pilihKenangan(List<Doc> f, [int maks = 80]) { if (f.length <= maks) return f; final s = {for (final x in f) if (x.b('suka')) x['id']}, langkah = f.length / max(1, maks - s.length); for (var i = 0.0; i < f.length && s.length < maks; i += langkah) { s.add(f[i.floor()]['id']); } return [for (final x in f) if (s.contains(x['id'])) x]; }
void putar(BuildContext c, List<Doc> f, String j) => Navigator.push(c, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => Kenangan(pilihKenangan([for (final x in f) if (File(db.besar(x).path).existsSync()) x]), j)));
