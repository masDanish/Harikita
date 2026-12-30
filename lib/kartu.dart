import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:share_plus/share_plus.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'tema.dart';
import 'ukiran.dart';

enum Templat { pos('Kartu pos', 3 / 2, 1), polaroid('Polaroid', 4 / 5, 1), kolase('Kolase', 1, 6), status('Status', 9 / 16, 1); const Templat(this.nama, this.rasio, this.maks); final String nama; final double rasio; final int maks; }

/// Mengubah tampilan menjadi gambar PNG selebar [lebar] titik.
Future<Uint8List> jadiGambar(GlobalKey kunci, {double lebar = 1080}) async { final b = kunci.currentContext!.findRenderObject()! as RenderRepaintBoundary, g = await b.toImage(pixelRatio: lebar / b.size.width), d = await g.toByteData(format: ui.ImageByteFormat.png); g.dispose(); return d!.buffer.asUint8List(); }
Future<void> bagikanGambar(Uint8List b, String nama) async { final f = '${nama.replaceAll(RegExp(r'[^\w ]'), '').trim().replaceAll(' ', '-').toLowerCase()}.png'; await SharePlus.instance.share(ShareParams(files: [XFile.fromData(b, mimeType: 'image/png', name: f)], fileNameOverrides: [f])); }
Future<void> simpanGambar(Uint8List b, String nama) async { try { await PhotoManager.editor.saveImage(b, filename: '${nama.replaceAll(RegExp(r'[^\w ]'), '').trim()} ${DateTime.now().millisecondsSinceEpoch}.png', title: nama); pesan('Tersimpan di galeri HP'); } catch (e) { debugPrint('galeri: $e'); pesan('Belum bisa disimpan ke galeri. Pakai tombol Bagikan.'); } }
/// Foto tajam untuk kartu, dibatasi ukurannya supaya ringan.
Widget fotoKartu(Doc f, {BoxFit fit = BoxFit.cover}) => Image(image: gambarKartu(f), fit: fit, width: double.infinity, height: double.infinity, gaplessPlayback: true, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF6B2340)));
ImageProvider gambarKartu(Doc f) => ResizeImage(FileImage(f.b('video') ? db.kecil(f) : db.besar(f)), width: 1300, height: 1300, policy: ResizeImagePolicy.fit);

/// Perangko bergerigi. [anak] gambarnya.
class Perangko extends StatelessWidget {
  const Perangko(this.anak, {super.key, this.lebar = 64}); final Widget anak; final double lebar;
  @override
  Widget build(BuildContext context) => SizedBox(width: lebar, height: lebar * 1.22, child: CustomPaint(painter: _Gerigi(), child: Padding(padding: EdgeInsets.all(lebar * .1), child: anak)));
}
class _Gerigi extends CustomPainter {
  @override
  void paint(Canvas c, Size z) { final r = z.width / 22, n = 11, m = (n * z.height / z.width).round(), l = Path(); for (var i = 0; i < n; i++) { final x = z.width * (i + .5) / n; l..addOval(Rect.fromCircle(center: Offset(x, 0), radius: r))..addOval(Rect.fromCircle(center: Offset(x, z.height), radius: r)); } for (var i = 0; i < m; i++) { final y = z.height * (i + .5) / m; l..addOval(Rect.fromCircle(center: Offset(0, y), radius: r))..addOval(Rect.fromCircle(center: Offset(z.width, y), radius: r)); } final p = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & z), l); c.drawPath(p.shift(const Offset(0, 1)), Paint()..color = const Color(0x33000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)); c.drawPath(p, Paint()..color = const Color(0xFFFFFDF8)); }
  @override
  bool shouldRepaint(_Gerigi o) => false;
}

/// Kartunya sendiri. Semua ukuran mengikuti lebarnya supaya hasil cetaknya sama dengan pratinjau.
class Kartu extends StatelessWidget {
  const Kartu(this.jenis, this.foto, this.judulnya, this.tulisan, {super.key, this.salam = 'Salam dari', this.ket = '', this.kota = '', this.negara = '', this.tgl = ''}); final Templat jenis; final List<Doc> foto; final String judulnya, tulisan, salam, ket, kota, negara, tgl;
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(child: AspectRatio(aspectRatio: jenis.rasio, child: LayoutBuilder(builder: (_, b) { final u = b.maxWidth / 100; return DefaultTextStyle(style: TextStyle(fontFamily: 'Figtree', color: const Color(0xFF231519), fontSize: u * 3.4, height: 1.4), child: switch (jenis) { Templat.pos => _pos(u), Templat.polaroid => _polaroid(u), Templat.kolase => _kolase(u), Templat.status => _status(u) }); })));
  Widget _cap(double s) => kota.isEmpty ? const SizedBox() : CapKota(kota, (negara.isEmpty ? 'Harikita' : negara).toUpperCase(), tgl.isEmpty ? '' : bulanCap(tgl), sisi: s, gelapnya: false);
  Widget _pos(double u) => ColoredBox(color: const Color(0xFFFFFBF3), child: Padding(padding: EdgeInsets.all(u * 3), child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Expanded(flex: 58, child: ClipRRect(borderRadius: BorderRadius.circular(u), child: fotoKartu(foto.first))), SizedBox(width: u * 3),
    Expanded(flex: 42, child: CustomPaint(painter: const Guilloche(warna: Color(0xFF9A6B1E), kuat: .12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(height: u * 19, child: Stack(clipBehavior: Clip.none, children: [Positioned(right: 0, top: 0, child: Perangko(fotoKartu(foto.length > 1 ? foto[1] : foto.first), lebar: u * 13)), Positioned(right: u * 9, top: u * 1, child: _cap(u * 18))])),
      const Spacer(), Text(salam, style: TextStyle(fontSize: u * 3.4, color: const Color(0xFF685A5E))), FittedBox(fit: BoxFit.scaleDown, child: Text(judulnya, style: judul(u * 8, merah))), SizedBox(height: u * 1.6), Text(tulisan, maxLines: 5, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: u * 3.1, height: 1.5)), const Spacer(), Container(height: u * .2, color: const Color(0xFFE5D9C6)), SizedBox(height: u * 1.4), Text(ket, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: u * 2.6, color: const Color(0xFF685A5E))),
    ])))])));
  Widget _polaroid(double u) => DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: kulitKartu)), child: CustomPaint(painter: const Guilloche(warna: emas, kuat: .3), child: Center(child: Transform.rotate(angle: -.035, child: Container(width: u * 80, height: u * 98, padding: EdgeInsets.fromLTRB(u * 4, u * 4, u * 4, u * 3), decoration: BoxDecoration(color: const Color(0xFFFFFDF8), borderRadius: BorderRadius.circular(u * .8), boxShadow: [BoxShadow(color: const Color(0x66000000), blurRadius: u * 6, offset: Offset(0, u * 2.4))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [ClipRRect(borderRadius: BorderRadius.circular(u * .6), child: fotoKartu(foto.first)), Positioned(right: -u * 2, bottom: -u * 7, child: _cap(u * 24))])), SizedBox(height: u * 3), FittedBox(fit: BoxFit.scaleDown, child: Text(judulnya, style: judul(u * 6.4, const Color(0xFF231519)))), SizedBox(height: u * .6), Text(tulisan.isEmpty ? ket : tulisan, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: u * 3.2, height: 1.4, color: const Color(0xFF685A5E)))]))))));
  Widget _kolase(double u) {
    final n = foto.length, s = SizedBox(width: u, height: u); Widget k(int i) => Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(u), child: fotoKartu(foto[i]))); Widget baris(List<int> i) => Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (a, x) in i.indexed) ...[if (a > 0) s, k(x)]])); Widget kol(List<int> i) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (a, x) in i.indexed) ...[if (a > 0) s, k(x)]]));
    final isi = switch (n) { 1 => [baris([0])], 2 => [baris([0, 1])], 3 => [Expanded(flex: 3, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 2, child: Row(children: [k(0)])), s, kol([1, 2])]))], 4 => [baris([0, 1]), s, baris([2, 3])], 5 => [baris([0, 1]), s, baris([2, 3, 4])], _ => [baris([0, 1, 2]), s, baris([3, 4, 5])] };
    return ColoredBox(color: const Color(0xFFFFFBF3), child: Padding(padding: EdgeInsets.all(u * 3), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: isi)), SizedBox(height: u * 3), Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, child: Text(judulnya, style: judul(u * 7, merah))), SizedBox(height: u * .6), Text(tulisan.isEmpty ? ket : tulisan, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: u * 3.2, height: 1.4, color: const Color(0xFF685A5E)))])), SizedBox(width: u * 2), _cap(u * 17)])])));
  }
  Widget _status(double u) => Stack(fit: StackFit.expand, children: [fotoKartu(foto.first), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .3, .55, 1], colors: [Color(0x662A0713), Color(0x002A0713), Color(0x002A0713), Color(0xF02A0713)]))),
    Padding(padding: EdgeInsets.fromLTRB(u * 7, u * 10, u * 7, u * 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Spacer(), if (kota.isNotEmpty && kota != judulnya) Text(kota, style: TextStyle(fontSize: u * 5, color: emas, fontWeight: FontWeight.w600)), Text(judulnya, maxLines: 3, style: judul(u * (judulnya.length > 18 ? 12 : 15), Colors.white)), SizedBox(height: u * 2), if (tulisan.isNotEmpty) Padding(padding: EdgeInsets.only(bottom: u * 2), child: Text(tulisan, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: u * 4.6, height: 1.45, color: Colors.white))), Text(ket, style: TextStyle(fontSize: u * 4, color: const Color(0xE6FFFFFF)))]))]);
}
const kulitKartu = [Color(0xFF2E0712), Color(0xFF7D1230)];

void buatKartu(BuildContext c, List<Doc> foto, {Doc? trip}) { if (foto.isEmpty) return pesan('Tambahkan foto dulu, lalu buat kartunya.'); Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanKartu(foto, trip: trip))); }
/// Membuat kartu dari foto liburan, lalu membagikannya sebagai gambar.
class HalamanKartu extends StatefulWidget { const HalamanKartu(this.foto, {super.key, this.trip}); final List<Doc> foto; final Doc? trip; @override State<HalamanKartu> createState() => _HalamanKartuState(); }
class _HalamanKartuState extends State<HalamanKartu> {
  final kunci = GlobalKey(); Templat jenis = Templat.pos; bool sibuk = false; late final L = [for (final f in widget.foto) if (f.b('suka')) f, for (final f in widget.foto) if (!f.b('suka')) f];
  late List<Doc> pilih = _awal(); late final teks = TextEditingController(text: _tulisan());
  List<Doc> _awal() { final n = min(4, L.length); return [for (var i = 0; i < n; i++) L[L.length <= 4 || L[i].b('suka') ? i : (i * L.length / n).floor()]]; }
  String _tulisan() { final h = pilih.first.s('waktu').substring(0, 10), c = widget.trip?.ld('cerita').where((c) => c['tgl'] == h).firstOrNull?.s('teks') ?? ''; if (pilih.first.s('ket').isNotEmpty) return pilih.first.s('ket'); final k = RegExp(r'^.{12,110}?[.!?](?=\s|$)', dotAll: true).firstMatch(c.trim())?[0]; return k ?? (c.length <= 120 ? c : ''); }
  @override
  void dispose() { teks.dispose(); super.dispose(); }
  Doc get f => pilih.first; final _ganti = <String, String>{};
  Future<void> _nama(String jdl, String kota, String negara) async { final o = await isian(context, 'Judul dan cap', [const F('jd', 'Judul kartu'), if (jenis == Templat.pos) const F('sl', 'Tulisan di atas judul'), F('kt', jenis == Templat.status ? 'Nama tempat' : 'Nama tempat di cap', h: 'Kosongkan bila tidak ingin tampil'), if (jenis != Templat.status) const F('ng', 'Tulisan kecil di cap')], nilai: {'jd': jdl, 'sl': _ganti['sl'] ?? 'Salam dari', 'kt': kota, 'ng': negara}); if (o != null) setState(() { for (final k in const ['jd', 'sl', 'kt', 'ng']) { if (o.containsKey(k)) _ganti[k == 'jd' ? 'jd${jenis.name}' : k] = o.s(k).trim(); } }); }
  void _tekan(Doc x) { HapticFeedback.selectionClick(); setState(() { if (jenis.maks == 1) { final i = pilih.indexWhere((p) => p['id'] == x['id']); if (i > 0) pilih.removeAt(i); if (i != 0) { if (i < 0 && pilih.length >= 6) pilih.removeLast(); pilih.insert(0, x); } } else { final i = pilih.indexWhere((p) => p['id'] == x['id']); if (i >= 0) { if (pilih.length > 1) pilih.removeAt(i); } else { if (pilih.length >= jenis.maks) pilih.removeAt(0); pilih.add(x); } } }); }
  Future<void> _hasil(Future<void> Function(Uint8List, String) f) async { setState(() => sibuk = true); try { FocusScope.of(context).unfocus(); for (final p in pilih) { await precacheImage(gambarKartu(p), context, onError: (_, _) {}); if (!mounted) return; } await WidgetsBinding.instance.endOfFrame; await f(await jadiGambar(kunci, lebar: jenis == Templat.pos ? 1500 : 1080), '${widget.trip?.s('nama') ?? namaKota(this.f)} ${jenis.nama}'); } catch (e) { debugPrint('kartu: $e'); pesan('Kartunya belum bisa dibuat. Coba lagi.'); } if (mounted) setState(() => sibuk = false); }
  @override
  Widget build(BuildContext context) {
    final w = context.w, t = widget.trip, kota = _ganti['kt'] ?? namaKota(f), n = {for (final x in widget.foto) if (namaKota(x).isNotEmpty) namaKota(x)}.length, judulnya = _ganti['jd${jenis.name}'] ?? (jenis == Templat.pos ? (kota.isEmpty ? t?.s('nama') ?? 'liburan' : kota) : t?.s('nama') ?? (kota.isEmpty ? 'Liburan' : kota)), ket = jenis == Templat.status && t != null ? [rentang(t), if (n > 1) '$n kota'].join(', ') : jenis == Templat.kolase && t != null ? rentang(t) : [tglP(f.s('waktu')), if (f.s('tempat').isNotEmpty && f['tempat'] != kota) f.s('tempat')].join(', ');
    return Scaffold(appBar: AppBar(title: const Text('Buat kartu')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
      Segmen({for (final x in Templat.values) x: x.nama}, jenis, (x) => setState(() => jenis = x)), const SizedBox(height: 20),
      Center(child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .5), child: AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 260), switchInCurve: kurva, child: DecoratedBox(key: ValueKey(jenis), decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8))]), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ListenableBuilder(listenable: teks, builder: (_, _) => RepaintBoundary(key: kunci, child: Kartu(jenis, pilih.take(jenis.maks == 1 ? 2 : jenis.maks).toList(), judulnya, teks.text.trim(), ket: ket, salam: _ganti['sl'] ?? 'Salam dari', kota: kota, negara: _ganti['ng'] ?? f.s('negara'), tgl: f.s('waktu').substring(0, 10))))))))),
      const SizedBox(height: 24), Text(jenis.maks > 1 ? 'Pilih sampai ${jenis.maks} foto' : 'Pilih fotonya', style: tebal), const SizedBox(height: 8),
      SizedBox(height: 72, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: L.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (_, i) { final x = L[i], a = jenis.maks == 1 ? x['id'] == f['id'] : pilih.any((p) => p['id'] == x['id']); return Semantics(selected: a, child: Tekan(label: 'Foto ${namaKota(x)} ${tglP(x.s('waktu'))}', onTap: () => _tekan(x), child: AnimatedContainer(duration: const Duration(milliseconds: 160), width: 72, padding: EdgeInsets.all(a ? 3 : 0), decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: a ? Border.all(color: w.aksen, width: 2) : null), child: ClipRRect(borderRadius: BorderRadius.circular(a ? 9 : 12), child: Image.file(db.kecil(x), fit: BoxFit.cover, cacheWidth: 220, errorBuilder: (_, _, _) => ColoredBox(color: w.tint)))))); })),
      const SizedBox(height: 16), Grup([Baris(ikon: Icons.edit_location_alt_outlined, warna: Warnanya.emas, judulnya: 'Judul dan nama tempat', ket: [judulnya, if (kota.isNotEmpty && kota != judulnya) kota].where((x) => x.isNotEmpty).join(', '), aksi: Icon(Icons.edit_outlined, size: 20, color: w.redup), onTap: () => _nama(judulnya, kota, _ganti['ng'] ?? f.s('negara')))]),
      const SizedBox(height: 20), const Text('Tulisan', style: tebal), const SizedBox(height: 8), TextField(controller: teks, minLines: 2, maxLines: 4, maxLength: 160, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Tulis pesan singkat', counterText: '')),
      const SizedBox(height: 20), Row(children: [Expanded(child: Tombol('Simpan', sibuk ? null : () => _hasil(simpanGambar), gaya: Gaya.lembut, ikon: Icons.download_rounded, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol(sibuk ? 'Menyiapkan' : 'Bagikan', sibuk ? null : () => _hasil(bagikanGambar), ikon: Icons.ios_share, penuh: true))]),
    ]));
  }
}
/// Berkas foto yang benar-benar masih ada.
List<Doc> fotoAda(Iterable<Doc> f) => [for (final x in f) if (File((x.b('video') ? db.kecil(x) : db.besar(x)).path).existsSync()) x];
