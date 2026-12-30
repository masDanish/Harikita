import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'buku_tempel.dart';
import 'dokumen.dart' show LayarPdf;
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'laci_hias.dart' show BendaMini, stikerBaru;
import 'seni.dart';
import 'studio.dart';
import 'tema.dart';
import 'video.dart' show berkasMusik, musikBawaan, musikPilihan, pilihMusik;

/// Buku jadi: PDF untuk dicetak, gambar per halaman, video, dan lembar stiker.
Future<void> hasilBuku(BuildContext c, String id, {int hal = 0, String tab = 'pdf'}) async { await seni.muat(); if (c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanHasil(id, hal: hal, tab: tab))); }

// ---------- Halaman menjadi gambar ----------
/// Satu halaman selebar [lebar] piksel, dengan foto yang sudah dimuat pada ukuran yang cukup.
Future<ui.Image> jadiHalaman(Doc b, Doc hal, int lebar) async { final px = lebar / 100, j = juruBuku(b, px: px, cetak: true); await laciFoto.siapkan(fotoHalaman(hal, px)); return lukisJadi(lebar, (j.h * px).round(), (c) { c.scale(px); lukisHalaman(c, hal, j); }); }
int lebarCetak(int ukuran, int titik) => min(3508, (ukuranBuku[ukuran.clamp(0, 4)].w / 2.54 * titik).round());
Future<List<File>> gambarHalaman(Doc b, List<int> pilih, {int lebar = 1600, void Function(int, int)? maju, bool Function()? batal}) async {
  final d = await folderSementara('halaman'), H = b.ld('hal'), o = <File>[], n = namaBerkas(b.s('nama')); for (final (i, k) in pilih.indexed) { if (batal?.call() ?? false) break; maju?.call(i, pilih.length); final g = await jadiHalaman(b, H[k], b.i('ukuran') == 1 ? (lebar * 1.3).round() : lebar); try { o.add(await simpanJpeg(g, File('${d.path}/${n.isEmpty ? 'Buku' : n}-${p2(k + 1)}.jpg'), mutu: 92)); } finally { g.dispose(); } } return o;
}

// ---------- PDF ----------
/// Menulis PDF satu gambar per halaman langsung ke berkas, supaya buku yang tebal tidak memenuhi memori HP.
class PenulisPdf {
  PenulisPdf._(this._f, this._judul); final RandomAccessFile _f; final String _judul; final _letak = <int, int>{}, _hal = <int>[]; int _n = 3;
  static Future<PenulisPdf> buka(File f, String judul) async { final r = await f.open(mode: FileMode.write); await r.writeFrom([...latin1.encode('%PDF-1.4\n%'), 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]); return PenulisPdf._(r, judul); }
  Future<void> _obj(int n, String kepala, [List<int>? isi]) async { _letak[n] = await _f.position(); await _f.writeString('$n 0 obj\n$kepala\n', encoding: latin1); if (isi != null) { await _f.writeString('stream\n', encoding: latin1); await _f.writeFrom(isi); await _f.writeString('\nendstream\n', encoding: latin1); } await _f.writeString('endobj\n', encoding: latin1); }
  static String _a(double x) => x.toStringAsFixed(2);
  /// [lebar] dan [tinggi] kertas dalam sentimeter. [kiri] ruang kosong di tepi kiri untuk dijilid.
  Future<void> halaman(Uint8List g, int w, int h, double lebar, double tinggi, {double kiri = 0}) async {
    const t = 72 / 2.54; final jpeg = g.length > 2 && g[0] == 0xFF && g[1] == 0xD8, W = lebar * t, H = tinggi * t, k = (lebar - kiri) / lebar, gb = _n++, is_ = _n++, hl = _n++, lw = W * k, lh = H * k; var isi = g as List<int>;
    if (!jpeg) { final c = await ui.instantiateImageCodec(g), x = (await c.getNextFrame()).image, r = (await x.toByteData())!.buffer.asUint8List(), o = Uint8List(w * h * 3); for (var i = 0, j = 0; i < r.length; i += 4) { o[j++] = r[i]; o[j++] = r[i + 1]; o[j++] = r[i + 2]; } x.dispose(); c.dispose(); isi = zlib.encode(o); }
    await _obj(gb, '<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /${jpeg ? 'DCTDecode' : 'FlateDecode'} /Length ${isi.length} >>', isi);
    final s = latin1.encode('q ${_a(lw)} 0 0 ${_a(lh)} ${_a(kiri * t)} ${_a((H - lh) / 2)} cm /G Do Q'); await _obj(is_, '<< /Length ${s.length} >>', s); await _obj(hl, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${_a(W)} ${_a(H)}] /Resources << /XObject << /G $gb 0 R >> >> /Contents $is_ 0 R >>'); _hal.add(hl);
  }
  Future<void> tutup() async {
    await _obj(1, '<< /Type /Catalog /Pages 2 0 R >>'); await _obj(2, '<< /Type /Pages /Count ${_hal.length} /Kids [${_hal.map((x) => '$x 0 R').join(' ')}] >>'); final info = _n++, j = 'FEFF${_judul.codeUnits.map((x) => x.toRadixString(16).padLeft(4, '0')).join()}'; await _obj(info, '<< /Title <$j> /Creator (Harikita) >>');
    final x = await _f.position(); await _f.writeString('xref\n0 $_n\n0000000000 65535 f \n${[for (var i = 1; i < _n; i++) '${'${_letak[i] ?? 0}'.padLeft(10, '0')} 00000 ${_letak.containsKey(i) ? 'n' : 'f'} \n'].join()}trailer\n<< /Size $_n /Root 1 0 R /Info $info 0 R >>\nstartxref\n$x\n%%EOF\n', encoding: latin1); await _f.close();
  }
  Future<void> batal() => _f.close();
}
Future<File?> pdfBuku(Doc b, {int titik = 300, double jilid = 0, void Function(int, int)? maju, bool Function()? batal}) async {
  final n = namaBerkas(b.s('nama')), d = await folderSementara('pdf'), f = File('${d.path}/${n.isEmpty ? 'Buku' : n}.pdf'), u = ukuranBuku[b.i('ukuran').clamp(0, 4)], H = b.ld('hal'), P = await PenulisPdf.buka(f, b.s('nama')); try {
    for (final (i, h) in H.indexed) { if (batal?.call() ?? false) { await P.batal(); return null; } maju?.call(i, H.length); final g = await jadiHalaman(b, h, lebarCetak(b.i('ukuran'), titik)), w = g.width, t = g.height; File x; try { x = await simpanJpeg(g, File('${d.path}/satu.jpg'), mutu: titik > 200 ? 90 : 80); } finally { g.dispose(); } await P.halaman(await x.readAsBytes(), w, t, u.w.toDouble(), u.h.toDouble(), kiri: jilid); } await P.tutup(); return f;
  } catch (_) { try { await P.batal(); } catch (_) { /* sudah tertutup */ } rethrow; }
}

// ---------- Lembar stiker ----------
const _cm = 100 / 21;
/// Berapa stiker berukuran [cm] yang muat di satu lembar A4 dengan tepi satu sentimeter.
(int, int) muatStiker(double cm) => (((19 + .5) / (cm + .5)).floor(), ((27.7 + .5) / (cm + .5)).floor());
/// Lembar A4 berisi stiker siap gunting. [penuh] mengulang pilihan sampai lembar terakhirnya penuh.
List<Doc> lembarStiker(List<Doc> S, double cm, {bool penuh = true, bool garis = true}) {
  if (S.isEmpty) return const []; final (k, b) = muatStiker(cm); final satu = k * b, n = penuh ? (S.length / satu).ceil() * satu : S.length, jx = (21 - k * (cm + .5) + .5) / 2, jy = (29.7 - b * (cm + .5) + .5) / 2, sel = cm * _cm, o = <Doc>[];
  for (var h = 0; h * satu < n; h++) { o.add({'id': 'lembar$h', 'latar': '#ffffff', 'plat': false, 'item': [for (var i = h * satu; i < min(n, (h + 1) * satu); i++) ...() { final it = S[i % S.length], x = (jx + (i % satu % k) * (cm + .5) + cm / 2) * _cm, y = (jy + (i % satu ~/ k) * (cm + .5) + cm / 2) * _cm, m = sel * .84 / max(it.n('w'), it.n('h')); return <Doc>[if (garis) {'id': 'g$i', 'j': 'potonggaris', 'x': x, 'y': y, 'w': sel, 'h': sel, 'r': 0}, {...it, 'id': 's$i', 'x': x, 'y': y, 'r': 0, 'w': it.n('w') * m, 'h': it.n('h') * m}]; }()]}); } return o;
}
/// Semua stiker, kata, cap, dan guntingan foto yang dipakai di buku, ditambah guntingan dan kapsul dari liburannya.
List<Doc> stikerBuku(Doc b) {
  final t = temaBuku(b.s('tema')), r = <String, Doc>{}; void tambah(String k, Doc d) => r.putIfAbsent(k, () => d); for (final h in b.ld('hal')) { for (final it in isiHal(h)) { switch (it.s('j')) { case 'stiker': final s = stikerNya(it, t); tambah('s:$s', stikerBaru(s)); case 'kata': tambah('k:${it['t']}', {...it, 'op': null}); case 'cap': tambah('c:${it['s']}${it['kt']}${it['tg']}', {...it, 'op': null}); case 'gambar': tambah('g:${it['f']}', {...it, 'op': null}); case 'label': tambah('l:${it['t']}', {...it, 'h': it.n('w') * bidang(it).h / bidang(it).w}); } } }
  for (final d in db.all('potong')) { if (d['trip'] == b['trip']) tambah('g:b:${d['a']}', {'j': 'gambar', 'f': 'b:${d['a']}', 'w': 38.0, 'h': 38.0 * d.n('h') / max(1, d.n('w'))}); } for (final x in db.docs['kapsul_${b['trip']}']?.ld('isi') ?? const <Doc>[]) { tambah('s:${x['s']}', stikerBaru(x.s('s'))); } for (final s in t.stiker) { tambah('s:$s', stikerBaru(s)); } return r.values.toList();
}

// ---------- Video buku ----------
const lajuVideo = {'pelan': ('Pelan', 3400, 900), 'sedang': ('Sedang', 2300, 760), 'cepat': ('Cepat', 1400, 600)};
int lamaVideo(int hal, String laju) { final (_, a, b) = lajuVideo[laju]!; return hal * a + max(0, hal - 1) * b; }
/// Bunyi kertas di setiap halaman yang dibalik, disusun menjadi satu rekaman sepanjang videonya.
Uint8List susunBunyi(Uint8List wav, int hal, int tiap, int balik) {
  final d = ByteData.sublistView(wav), laju = d.getUint32(24, Endian.little); var o = 12; while (o + 8 < wav.length && latin1.decode(wav.sublist(o, o + 4)) != 'data') { o += 8 + d.getUint32(o + 4, Endian.little); } final isi = wav.sublist(o + 8, min(wav.length, o + 8 + d.getUint32(o + 4, Endian.little))), total = max(isi.length, (hal * tiap + (hal - 1) * balik - 120) * laju ~/ 1000 * 2), r = Uint8List(44 + total), h = ByteData.sublistView(r);
  void tulis(int k, String s) => r.setRange(k, k + 4, latin1.encode(s)); tulis(0, 'RIFF'); h.setUint32(4, 36 + total, Endian.little); tulis(8, 'WAVE'); tulis(12, 'fmt '); h..setUint32(16, 16, Endian.little)..setUint16(20, 1, Endian.little)..setUint16(22, 1, Endian.little)..setUint32(24, laju, Endian.little)..setUint32(28, laju * 2, Endian.little)..setUint16(32, 2, Endian.little)..setUint16(34, 16, Endian.little); tulis(36, 'data'); h.setUint32(40, total, Endian.little);
  for (var k = 0; k < hal - 1; k++) { final m = 44 + ((k + 1) * tiap + k * balik + balik ~/ 6) * laju ~/ 1000 * 2; r.setRange(m, min(r.length, m + isi.length), isi); } return r;
}
Future<File?> videoBuku(Doc b, {String laju = 'sedang', bool bunyi = true, void Function(int, int)? maju, bool Function()? batal}) async {
  final u = b.i('ukuran').clamp(0, 4); final (L, T) = u == 1 ? (1920, 1080) : u == 2 ? (1080, 1350) : (1080, 1920); final (_, tiap, balik) = lajuVideo[laju]!;
  final d = await folderSementara('videobuku'), h = ukuranBuku[u].t, s = min(L * .88 / 100, T * .84 / h), w = (100 * s).round() ~/ 2 * 2, t = temaBuku(b.s('tema')), H = b.ld('hal'), G = <String>[];
  for (final (i, x) in H.indexed) { if (batal?.call() ?? false) return null; maju?.call(i, H.length); final g = await jadiHalaman(b, x, w); try { G.add((await simpanJpeg(g, File('${d.path}/h$i.jpg'), mutu: 92)).path); } finally { g.dispose(); } }
  final j = await lukisJadi(w, (h * s).round(), (c) { c.scale(w / 100); lukisJilid(c, b.i('jilid'), h, t); }), jl = await simpanPng(j, File('${d.path}/jilid.png')); j.dispose(); final a = await lukisJadi(L, T, (c) => c.drawColor(_meja, BlendMode.src)), al = await simpanJpeg(a, File('${d.path}/alas.jpg')); a.dispose(); String? sfx; if (bunyi && H.length > 1) { sfx = '${d.path}/kertas.wav'; await File(sfx).writeAsBytes(susunBunyi((await rootBundle.load('assets/bunyi/kertas.wav')).buffer.asUint8List(), H.length, tiap, balik)); }
  if (batal?.call() ?? false) return null; final n = namaBerkas(b.s('nama')), o = File('${d.path}/${n.isEmpty ? 'Buku' : n}.mp4'); maju?.call(H.length, H.length); await Asli.buatVideo({'buku': {'dasar': al.path, 'hal': G, 'jilid': jl.path, 'tiap': tiap, 'balik': balik, 'latar': _meja.toARGB32(), 'kertas': Color.lerp(t.k['q'], const Color(0xFFEFE6D8), .4)!.toARGB32()}, 'lebar': L, 'tinggi': T, 'musik': (await berkasMusik())?.path, 'bunyi': sfx, 'ke': o.path}); return o;
}
const _meja = Color(0xFF2B2226);

// ---------- Layar ----------
class HalamanHasil extends StatefulWidget { const HalamanHasil(this.id, {super.key, this.hal = 0, this.tab = 'pdf'}); final String id, tab; final int hal; @override State<HalamanHasil> createState() => HalamanHasilState(); }
class HalamanHasilState extends State<HalamanHasil> {
  late final Doc? buku = bukuUtuh(widget.id); late String tab = widget.tab; bool cetak = true, tepi = false, jalan = false, _batal = false, bunyi = true, penuh = true; int kini = 0, total = 0; String laju = 'sedang'; double cm = 4.5; late final pilih = <int>{for (var i = 0; i < (buku?.ld('hal').length ?? 0); i++) i}; late final S = buku == null ? const <Doc>[] : stikerBuku(buku!); late final ambil = <int>{for (var i = 0; i < min(12, S.length); i++) i}; File? pdf;
  List<Doc> get H => buku!.ld('hal'); Tema get tm => temaBuku(buku!.s('tema')); double get tinggi => ukuranBuku[buku!.i('ukuran').clamp(0, 4)].t; bool get _sentuh => H.any((h) => isiHal(h).any((x) => jenisSentuh.containsKey(x['j'])));
  @override void dispose() { if (jalan) { _batal = true; unawaited(Asli.batalVideo()); layarMenyala(false); } super.dispose(); }
  Future<void> _kerja(Future<void> Function() f, String gagal) async { if (jalan) return; setState(() { jalan = true; _batal = false; kini = 0; total = 0; }); Asli.kemajuan.value = 0; layarMenyala(true); try { await f(); } on PlatformException catch (e) { if (e.message != 'batal' && !_batal) { debugPrint('hasil: $e'); pesan(gagal); } } catch (e) { debugPrint('hasil: $e'); pesan(gagal); } layarMenyala(false); if (mounted) setState(() => jalan = false); }
  void _maju(int a, int b) { if (mounted) setState(() { kini = a; total = b; }); }
  Future<void> buatPdf() => _kerja(() async { final f = await pdfBuku(buku!, titik: cetak ? 300 : 144, jilid: tepi ? 1 : 0, maju: _maju, batal: () => _batal); if (f != null && mounted) setState(() => pdf = f); }, 'PDF belum bisa dibuat. Periksa sisa memori HP, atau pilih yang ringan.');
  Future<void> _gambar(bool bagi) => _kerja(() async { final f = await gambarHalaman(buku!, pilih.toList()..sort(), maju: _maju, batal: () => _batal); if (_batal || f.isEmpty) return; bagi ? await bagikanBerkas(f) : await simpanKeGaleri(f, nama: buku!.s('nama')); }, 'Gambarnya belum bisa dibuat. Periksa sisa memori HP.');
  Future<void> _video() => _kerja(() async { final f = await videoBuku(buku!, laju: laju, bunyi: bunyi, maju: _maju, batal: () => _batal); if (f != null && mounted) unawaited(Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HasilVideo(f, nama: buku!.s('nama'))))); }, 'Videonya belum bisa dibuat. Periksa sisa memori HP.');
  List<Doc> get _lembar => lembarStiker([for (final i in ambil.toList()..sort()) S[i]], cm, penuh: penuh);
  Future<void> _stiker(bool jadiPdf) => _kerja(() async {
    final L = _lembar, d = await folderSementara('stiker'), b = {...buku!, 'ukuran': 0}, o = <File>[]; for (final (i, h) in L.indexed) { if (_batal) return; _maju(i, L.length); final g = await jadiHalaman(b, h, 2480); try { o.add(await simpanJpeg(g, File('${d.path}/Lembar-stiker-${i + 1}.jpg'), mutu: 93)); } finally { g.dispose(); } }
    if (!jadiPdf) return simpanKeGaleri(o, nama: 'Lembar stiker'); final f = File('${d.path}/Lembar-stiker.pdf'), P = await PenulisPdf.buka(f, 'Lembar stiker'); for (final x in o) { await P.halaman(await x.readAsBytes(), 2480, (141.4 * 24.8).round(), 21, 29.7); } await P.tutup(); if (mounted) await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LayarPdf(f, 'Lembar stiker', bawah: Row(children: [Expanded(child: Tombol('Cetak', () => _cetak(f, 'Lembar stiker'), gaya: Gaya.lembut, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Bagikan', () => bagikanBerkas([f], mime: 'application/pdf'), penuh: true))]))));
  }, 'Lembar stikernya belum bisa dibuat. Periksa sisa memori HP.');
  static String lama(int ms) { final s = (ms / 1000).round(); return s < 60 ? '$s detik' : '${s ~/ 60} menit${s % 60 == 0 ? '' : ' ${s % 60} detik'}'; }

  @override
  Widget build(BuildContext context) {
    final w = context.w, b = buku; if (b == null) return Scaffold(appBar: AppBar(), body: const Kosong('Buku ini sudah tidak ada', 'Mungkin sudah dihapus.', ikon: Icons.menu_book_outlined));
    return PopScope(canPop: !jalan, onPopInvokedWithResult: (d, _) async { if (d) return; if (await yakin(context, 'Hentikan pembuatannya?', 'Yang sedang dibuat akan hilang. Bukunya tetap aman.', 'Hentikan')) { _batal = true; unawaited(Asli.batalVideo()); } }, child: Scaffold(appBar: AppBar(title: const Text('Simpan atau bagikan')), body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: IgnorePointer(ignoring: jalan, child: Segmen(const {'pdf': 'PDF', 'gambar': 'Gambar', 'video': 'Video', 'stiker': 'Stiker'}, tab, (x) => setState(() => tab = x)))),
      Expanded(child: ListView(key: ValueKey(tab), padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: switch (tab) { 'gambar' => _isiGambar(w), 'video' => _isiVideo(w), 'stiker' => _isiStiker(w), _ => _isiPdf(w) })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: jalan ? _progres(w) : switch (tab) {
        'gambar' => Row(children: [Expanded(child: Tombol('Bagikan', pilih.isEmpty ? null : () => _gambar(true), gaya: Gaya.lembut, ikon: Icons.ios_share, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Simpan', pilih.isEmpty ? null : () => _gambar(false), ikon: Icons.download_rounded, penuh: true))]),
        'video' => Tombol('Buat video, ${lama(lamaVideo(H.length, laju))}', _video, ikon: Icons.movie_creation_outlined, penuh: true), 'stiker' => Row(children: [Expanded(child: Tombol('Simpan gambar', ambil.isEmpty ? null : () => _stiker(false), gaya: Gaya.lembut, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Buat PDF', ambil.isEmpty ? null : () => _stiker(true), penuh: true))]),
        _ => pdf == null ? Tombol('Buat PDF', buatPdf, ikon: Icons.picture_as_pdf_outlined, penuh: true) : Column(mainAxisSize: MainAxisSize.min, children: [Tombol('Bagikan PDF', () => bagikanBerkas([pdf!], mime: 'application/pdf'), ikon: Icons.ios_share, penuh: true), const SizedBox(height: 8), Row(children: [Expanded(child: Tombol('Lihat', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LayarPdf(pdf!, b.s('nama')))), gaya: Gaya.lembut, penuh: true)), const SizedBox(width: 8), Expanded(child: Tombol('Cetak', () => _cetak(pdf!, b.s('nama')), gaya: Gaya.lembut, penuh: true))])]),
      })),
    ])));
  }
  Future<void> _cetak(File f, String nama) async { if (!await Asli.cetak(f.path, nama)) pesan('Layanan cetak tidak ditemukan di HP ini. Bagikan PDF-nya ke tempat cetak.'); }
  Widget _progres(Warna w) => ValueListenableBuilder(valueListenable: Asli.kemajuan, builder: (_, x, _) { final v = tab == 'video' ? (total == 0 ? 0.0 : .3 * kini / total + .7 * x / 100) : total == 0 ? 0.0 : (kini + .5) / total; return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(_batal ? 'Menghentikan' : tab == 'video' && kini >= total && total > 0 ? 'Merangkai video, ${(v * 100).round()}%' : total == 0 ? 'Menyiapkan' : 'Halaman ${min(kini + 1, total)} dari $total', style: tebal)), Tautan('Batalkan', () { setState(() => _batal = true); unawaited(Asli.batalVideo()); })]), const SizedBox(height: 8), Batang(v), const SizedBox(height: 8), Text('Biarkan Harikita terbuka sampai selesai.', style: TextStyle(color: w.redup, fontSize: 14))]); });
  Widget _sampul(double t, {bool jilid = false}) => SizedBox(height: t, child: Center(child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 20, offset: Offset(0, 8))]), child: CustomPaint(foregroundPainter: jilid ? PelukisJilid(buku!.i('jilid'), tinggi, tm) : null, child: HalamanMini(H[min(widget.hal, H.length - 1)], tm, tinggi, cariTema: temaBuku)))));
  List<Widget> _isiPdf(Warna w) { final u = ukuranBuku[buku!.i('ukuran').clamp(0, 4)]; return [_sampul(240), const SizedBox(height: 16), Center(child: Text('${H.length} halaman, ${u.nama} ${u.ket.contains('cm') ? u.ket : ''}'.trim(), textAlign: TextAlign.center, style: TextStyle(color: w.redup))), const SizedBox(height: 20), Segmen(const {true: 'Untuk dicetak', false: 'Untuk dikirim'}, cetak, (x) => setState(() { cetak = x; pdf = null; })), const SizedBox(height: 8), Text(cetak ? 'Tajam sampai dicetak di kertas. Berkasnya sekitar ${max(1, (H.length * 1.7).round())} MB.' : 'Lebih ringan untuk WhatsApp, sekitar ${max(1, (H.length * .4).round())} MB.', style: TextStyle(color: w.redup, height: 1.4)), const SizedBox(height: 12), Saklar('Sisakan tepi untuk jilid', tepi, (x) => setState(() { tepi = x; pdf = null; }), ket: 'Tepi kiri kosong satu sentimeter'), if (_sentuh) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Amplop, foto lipat, dan kantong dicetak tertutup. Kartu gosok dicetak terbuka.', style: TextStyle(color: w.redup, height: 1.4)))]; }
  List<Widget> _isiGambar(Warna w) => [Row(children: [Expanded(child: Text(pilih.length == H.length ? 'Semua halaman' : '${pilih.length} halaman dipilih', style: tebal)), Tautan(pilih.length == H.length ? 'Kosongkan' : 'Pilih semua', () => setState(() { if (pilih.length == H.length) { pilih.clear(); } else { pilih.addAll([for (var i = 0; i < H.length; i++) i]); } }))]), const SizedBox(height: 8), _kisi(H.length, 3, 100 / tinggi, (i) => HalamanMini(H[i], tm, tinggi, cariTema: temaBuku), pilih, (i) => i == 0 && H[0].b('sampul') ? 'Sampul' : 'Halaman ${i + 1}'), const SizedBox(height: 16), Text('Disimpan ke album Harikita di galeri HP, atau dibagikan sebagai gambar biasa.', style: TextStyle(color: w.redup, height: 1.4))];
  List<Widget> _isiVideo(Warna w) => [Container(height: 300, decoration: BoxDecoration(color: _meja, borderRadius: BorderRadius.circular(20)), padding: const EdgeInsets.all(24), child: _sampul(252, jilid: true)), const SizedBox(height: 16), Text('Bukunya terbuka halaman demi halaman, dengan musik dan bunyi kertas.', style: TextStyle(color: w.redup, height: 1.4)), const SizedBox(height: 20), const Text('Kecepatan', style: tebal), const SizedBox(height: 8), Segmen({for (final e in lajuVideo.entries) e.key: e.value.$1}, laju, (x) => setState(() => laju = x)), const SizedBox(height: 12), Baris(ikon: Icons.music_note_outlined, judulnya: 'Musik', ket: musikPilihan == 'sendiri' ? db.lokal.s('laguJudul') : musikBawaan[musikPilihan], onTap: () async { if (await pilihMusik(context) && mounted) setState(() {}); }), Saklar('Bunyi kertas', bunyi, (x) => setState(() => bunyi = x), ikon: const KotakIkon(Icons.volume_up_outlined))];
  List<Widget> _isiStiker(Warna w) { final L = _lembar; final (k, b) = muatStiker(cm); return [SizedBox(height: 300, child: L.isEmpty ? const Kosong('Belum ada yang dipilih', 'Ketuk stiker di bawah untuk memasukkannya ke lembar A4.') : PageView(controller: PageController(viewportFraction: .72), children: [for (final h in L) Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 20), child: Center(child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 16, offset: Offset(0, 6))]), child: HalamanMini(h, tm, 141.4, cariTema: temaBuku))))])), Center(child: Text(L.isEmpty ? '' : '${L.length} lembar A4, $k × $b stiker', style: TextStyle(color: w.redup))), const SizedBox(height: 16), Segmen({3.0: '3 cm', 4.5: '4,5 cm', 6.0: '6 cm'}, cm, (x) => setState(() => cm = x)), const SizedBox(height: 8), Saklar('Penuhi lembar', penuh, (x) => setState(() => penuh = x), ket: 'Pilihan diulang sampai lembarnya penuh'), const SizedBox(height: 12), const Text('Isi lembar', style: tebal), const SizedBox(height: 8), _kisi(S.length, 4, 1, (i) => Padding(padding: const EdgeInsets.all(8), child: BendaMini(S[i], tm, isian: 1)), ambil, (i) => 'Stiker ${i + 1}'), const SizedBox(height: 12), Text('Cetak di kertas stiker A4, lalu gunting mengikuti garis putus-putus.', style: TextStyle(color: w.redup, height: 1.4))]; }
  Widget _kisi(int n, int kolom, double rasio, Widget Function(int) isi, Set<int> P, String Function(int) nama) => GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: EdgeInsets.zero, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: kolom, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: rasio), itemCount: n, itemBuilder: (c, i) { final ya = P.contains(i), w = c.w; return Semantics(selected: ya, child: Tekan(label: nama(i), onTap: jalan ? null : () { HapticFeedback.selectionClick(); setState(() => ya ? P.remove(i) : P.add(i)); }, child: Stack(fit: StackFit.expand, children: [Container(foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: ya ? w.aksen : w.garis, width: ya ? 2 : 1)), decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(8)), clipBehavior: Clip.antiAlias, child: isi(i)), if (ya) Positioned(right: 6, top: 6, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: w.utama, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 16, color: Colors.white)))]))); });
}
