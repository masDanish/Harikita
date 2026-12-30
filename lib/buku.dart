import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' show PdfViewer, PdfViewerParams;
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'asli.dart';
import 'dokumen.dart' show LayarPdf;
import 'gudang.dart';
import 'hitung.dart';
import 'kenangan.dart' show pilihKenangan;
import 'tema.dart';
import 'ukiran.dart';

/// Satu foto di halaman buku: nomornya, lebar dan tinggi kotaknya, dan ruang untuk tulisannya.
typedef Kotak = ({int i, double w, double h, double teks});
const _celah = 8.0;
double _tinggiTeks(int huruf, double lebar) => huruf == 0 ? 0 : 5 + 11.5 * min(2, (huruf * 4.7 / lebar).ceil());
final _bagian = <int, List<List<int>>>{0: [[]]};
/// Semua cara membagi [k] foto menjadi baris berisi satu sampai tiga foto.
List<List<int>> _bagi(int k) => _bagian[k] ??= [for (var a = 1; a <= min(3, k); a++) for (final x in _bagi(k - a)) [a, ...x]];

/// Membagi foto ke halaman dan baris supaya setiap halaman terisi penuh dan fotonya terpotong sesedikit mungkin.
/// [rasio] lebar dibagi tinggi tiap foto, [kepala] ruang judul di halaman pertama, [huruf] panjang tulisan di bawah foto.
List<List<List<Kotak>>> susunBuku(List<double> rasio, double lebar, double tinggi, {double kepala = 0, List<int>? huruf, Set<int> suka = const {}}) {
  final n = rasio.length, biaya = List.filled(n + 1, double.infinity), pilih = List<(int, List<List<Kotak>>)?>.filled(n + 1, null); biaya[n] = 0;
  (double, List<List<Kotak>>) halaman(int a, List<int> bagi, double T) {
    final R = <List<int>>[]; var j = a; for (final b in bagi) { R.add([for (var x = 0; x < b; x++) j++]); }
    double jumlah(List<int> r) => r.fold(0, (s, i) => s + rasio[i]); double alami(List<int> r, double w) => (w - _celah * (r.length - 1)) / jumlah(r);
    final teks = [for (final r in R) r.fold(0.0, (s, i) => max(s, _tinggiTeks(huruf?[i] ?? 0, alami(r, lebar) * rasio[i])))], sisa = T - _celah * (R.length - 1) - teks.fold(0.0, (s, x) => s + x), s = sisa / R.fold(0.0, (s, r) => s + alami(r, lebar));
    // s jauh dari 1 berarti fotonya terpotong banyak: sampai batas itu dipotong, selebihnya barisnya dipersempit atau halamannya disisakan
    final g = s.clamp(.8, 1.26), f = s < .8 ? s / .8 : 1.0; var c = .35 + 2.2 * log(g) * log(g) + 3 * (1 - f), pakai = 0.0; final out = <List<Kotak>>[];
    for (final (k, r) in R.indexed) { final w = lebar * f, h0 = alami(r, w), h = h0 * g; pakai += h; out.add([for (final i in r) (i: i, w: h0 * rasio[i], h: h, teks: teks[k])]); for (final i in r) { final luas = h0 * rasio[i] * h / (lebar * tinggi); if (luas < .1) c += (.1 - luas) * 9; if (suka.contains(i) && luas < .3) c += (.3 - luas) * .9; } }
    final kosong = max(0.0, 1 - pakai / sisa); return (c + 3 * kosong * kosong, out);
  }
  for (var a = n - 1; a >= 0; a--) { final T = a == 0 ? tinggi - kepala : tinggi; for (var k = 1; k <= min(6, n - a); k++) { for (final b in _bagi(k)) { final (c, h) = halaman(a, b, T); if (c + biaya[a + k] < biaya[a]) { biaya[a] = c + biaya[a + k]; pilih[a] = (k, h); } } } }
  final out = <List<List<Kotak>>>[]; for (var a = 0; a < n;) { final (k, h) = pilih[a]!; out.add(h); a += k; } return out;
}

PdfColor _w(Color c) => PdfColor.fromInt(c.toARGB32());
void _kawung(PdfGraphics k, PdfPoint z) {
  const s = 40.0; for (var i = 0; i < 8; i++) { k..saveContext()..setGraphicState(PdfGraphicState(opacity: .2 * (1 - i / 8)))..setFillColor(PdfColors.white); for (var y = s * .3; y < z.y + s; y += s) { for (var a = 0; a < 4; a++) { k..saveContext()..setTransform(Matrix4.translationValues(z.x - i * s, y, 0)..rotateZ(pi / 4 + a * pi / 2))..drawEllipse(s * .35, 0, s * .27, s * .15)..fillPath()..restoreContext(); } } k.restoreContext(); }
}
/// Menyusun buku. [gambar] isi JPEG setiap foto, urut seperti [foto]; [sampul] nomor foto untuk halaman depan.
Future<Uint8List> susunPdf(List<Doc> foto, List<Uint8List> gambar, String judulnya, {Doc? trip, bool persegi = false, int sampul = 0}) async {
  final muat = [for (final n in ['Figtree-Regular', 'Figtree-SemiBold', 'Gabarito-Bold']) await rootBundle.load('assets/fonts/$n.ttf')], isi = pw.Font.ttf(muat[0]), semi = pw.Font.ttf(muat[1]), besar = pw.Font.ttf(muat[2]), kenal = TtfParser(muat[0]).charToGlyphIndexMap, kenalJudul = TtfParser(muat[2]).charToGlyphIndexMap;
  // huruf yang tidak ada di fon, misalnya emoji, dilewati supaya tidak tercetak sebagai kotak kosong
  String bersih(String s, [Map<int, int>? k]) => String.fromCharCodes([for (final r in s.replaceAll('\n', ' ').runes) if (r == 32 || (k ?? kenal).containsKey(r)) r]).replaceAll(RegExp(' +'), ' ').trim();
  final nama = bersih(judulnya, kenalJudul).isEmpty ? 'Kenangan' : bersih(judulnya, kenalJudul), G = [for (final b in gambar) pw.MemoryImage(b)], fmt = persegi ? const PdfPageFormat(210 * PdfPageFormat.mm, 210 * PdfPageFormat.mm) : PdfPageFormat.a4, W = fmt.width, H = fmt.height, m = 36.0, lebar = W - 2 * m, tinggi = H - m - 50;
  final tinta = _w(const Color(0xFF2A0E17)), redup = _w(const Color(0xFF735560)), warna = _w(merah), garis = _w(const Color(0xFFEFD9E0)), awal = foto.first.s('waktu').substring(0, 10), akhir = foto.last.s('waktu').substring(0, 10), hari = <String, List<int>>{}, mulai = trip?.s('mulai') ?? '';
  for (final (i, f) in foto.indexed) { (hari[f.s('waktu').substring(0, 10)] ??= []).add(i); }
  String kota(Iterable<int> I, [int maks = 4]) => ({for (final i in I) if (namaKota(foto[i]).isNotEmpty) bersih(namaKota(foto[i]))}..remove('')).take(maks).join(', '); String ke(String t) { final n = mulai.isEmpty ? 0 : selisih(mulai, t) + 1; return n < 1 || trip != null && t.compareTo(trip.s('akhir')) > 0 ? '' : 'Hari ke-$n'; }
  final tulisan = [for (final f in foto) bersih(f.s('ket').isNotEmpty ? f.s('ket') : f.s('tempat'))], tempat = {for (final f in foto) if (namaKota(f).isNotEmpty) namaKota(f)}.length;
  final buku = pw.Document(title: nama, creator: 'Harikita', theme: pw.ThemeData.withFont(base: isi, bold: semi).copyWith(defaultTextStyle: pw.TextStyle(font: isi, fontSize: 11, color: tinta))); var no = 0;
  pw.Widget foto_(int i, double w, double h) => pw.SizedBox(width: w, height: h, child: pw.ClipRect(child: pw.Image(G[i], fit: pw.BoxFit.cover, width: w, height: h)));
  pw.Widget bidang(double h, pw.Widget anak) => pw.ClipRect(child: pw.SizedBox(width: W, height: h, child: pw.Stack(children: [pw.Container(width: W, height: h, decoration: pw.BoxDecoration(gradient: pw.LinearGradient(begin: pw.Alignment.topLeft, end: pw.Alignment.bottomRight, colors: [_w(tua), _w(merah)]))), pw.CustomPaint(size: PdfPoint(W, h), painter: _kawung), pw.SizedBox(width: W, height: h, child: anak)])));
  void halaman(pw.Widget anak) { final n = ++no; buku.addPage(pw.Page(pageFormat: fmt, margin: pw.EdgeInsets.zero, build: (_) => pw.Stack(children: [pw.Positioned(left: m, top: m, child: pw.SizedBox(width: lebar, height: tinggi, child: anak)), pw.Positioned(left: m, right: m, bottom: 22, child: pw.Row(children: [pw.Expanded(child: pw.Text(nama, maxLines: 1, style: pw.TextStyle(fontSize: 8.5, color: redup))), pw.Text('$n', style: pw.TextStyle(font: semi, fontSize: 8.5, color: redup))]))]))); }

  final tf = H * (persegi ? .6 : .66); // sampul
  buku.addPage(pw.Page(pageFormat: fmt, margin: pw.EdgeInsets.zero, build: (_) => pw.Column(children: [foto_(sampul, W, tf), bidang(H - tf, pw.Padding(padding: const pw.EdgeInsets.fromLTRB(40, 34, 60, 30), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.Text(nama, maxLines: 3, style: pw.TextStyle(font: besar, fontSize: nama.length <= 14 ? 52 : nama.length <= 30 ? 38 : 28, color: PdfColors.white, lineSpacing: -2)), pw.SizedBox(height: 10), pw.Text(bersih(rentang(trip ?? {'mulai': awal, 'akhir': akhir})), style: const pw.TextStyle(fontSize: 14, color: PdfColors.white)), if (kota(foto.indexed.map((x) => x.$1)).isNotEmpty) pw.Text(kota(foto.indexed.map((x) => x.$1), 5), maxLines: 2, style: const pw.TextStyle(fontSize: 14, color: PdfColors.white)),
  ])))])));

  if (hari.length > 1) {
    final muatBaris = persegi ? 13 : 22, L = hari.entries.toList(); pw.Widget angka(String a, String b) => pw.Padding(padding: const pw.EdgeInsets.only(right: 34), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text(a, style: pw.TextStyle(font: besar, fontSize: 34, color: warna)), pw.Text(b, style: pw.TextStyle(color: redup))]));
    halaman(pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('Perjalanan ini', style: pw.TextStyle(font: besar, fontSize: 28)), pw.SizedBox(height: 14), pw.Row(children: [angka('${trip == null ? hari.length : selisih(mulai, trip.s('akhir')) + 1}', 'hari'), angka('${foto.length}', 'foto'), if (tempat > 0) angka('$tempat', 'tempat')]), pw.SizedBox(height: 18),
      for (final e in L.take(L.length > muatBaris ? muatBaris - 1 : muatBaris)) pw.Container(padding: const pw.EdgeInsets.symmetric(vertical: 6), decoration: pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: garis))), child: pw.Row(children: [pw.SizedBox(width: 150, child: pw.Text(tglHari(e.key), style: pw.TextStyle(font: semi))), pw.Expanded(child: pw.Text(kota(e.value), maxLines: 1, style: pw.TextStyle(color: redup))), pw.Text('${e.value.length} foto', style: pw.TextStyle(color: redup))])),
      if (L.length > muatBaris) pw.Padding(padding: const pw.EdgeInsets.only(top: 8), child: pw.Text('dan ${L.length - muatBaris + 1} hari lainnya', style: pw.TextStyle(color: redup)))]));
  }
  for (final e in hari.entries) {
    final I = e.value, k = kota(I), h = ke(e.key), kepala = 40.0 + (h.isEmpty ? 0 : 15) + (k.isEmpty ? 0 : 16), susun = susunBuku([for (final i in I) G[i].width! / G[i].height!], lebar, tinggi, kepala: kepala, huruf: [for (final i in I) tulisan[i].length], suka: {for (final (n, i) in I.indexed) if (foto[i].b('suka')) n});
    for (final (n, baris) in susun.indexed) {
      // letaknya dihitung sendiri: pw.Column membuang baris terakhir bila halamannya pas penuh
      final letak = <double>[]; var y = n == 0 ? kepala : 0.0; for (final b in baris) { letak.add(y); y += b.first.h + b.first.teks + _celah; }
      halaman(pw.Stack(children: [
        if (n == 0) pw.SizedBox(height: kepala, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [if (h.isNotEmpty) pw.Text(h, style: pw.TextStyle(font: semi, fontSize: 11, color: warna)), pw.Text(tglHari(e.key), style: pw.TextStyle(font: besar, fontSize: 24)), if (k.isNotEmpty) pw.Text(k, maxLines: 1, style: pw.TextStyle(color: redup))])),
        for (final (r, b) in baris.indexed) pw.Positioned(left: 0, top: letak[r], child: pw.SizedBox(width: lebar, child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, crossAxisAlignment: pw.CrossAxisAlignment.start, children: [for (final (x, q) in b.indexed) pw.Padding(padding: pw.EdgeInsets.only(left: x == 0 ? 0 : _celah), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [foto_(I[q.i], q.w, q.h), if (q.teks > 0) pw.Container(width: q.w, height: q.teks, padding: const pw.EdgeInsets.only(top: 4), child: pw.Text(tulisan[I[q.i]], maxLines: 2, style: pw.TextStyle(fontSize: 9, color: redup)))]))]))),
      ]));
    }
  }
  buku.addPage(pw.Page(pageFormat: fmt, margin: pw.EdgeInsets.zero, build: (_) => bidang(H, pw.Align(alignment: pw.Alignment.bottomLeft, child: pw.Padding(padding: const pw.EdgeInsets.all(40), child: pw.Text('Harikita', style: pw.TextStyle(font: besar, fontSize: 22, color: PdfColors.white)))))));
  return buku.save(enableEventLoopBalancing: true);
}

/// Buku kenangan dalam PDF, dari foto yang diperkecil dulu supaya berkasnya wajar. Null bila dibatalkan atau tidak ada foto yang terbaca.
Future<File?> buatBuku(List<Doc> foto, String judulnya, {Doc? trip, bool persegi = false, void Function(double)? maju, bool Function()? batal}) async {
  final d = Directory(p.join((await getTemporaryDirectory()).path, 'buku')); if (d.existsSync()) await d.delete(recursive: true); await d.create(recursive: true);
  final F = <Doc>[], G = <Uint8List>[]; for (final (n, x) in foto.indexed) {
    if (batal?.call() ?? false) return null; final k = File(p.join(d.path, '$n.jpg'));
    try { final ok = await Asli.perkecil(db.besar(x).path, k.path, 1700), b = await (ok ? k : db.besar(x)).readAsBytes(); PdfJpegInfo(b); F.add(x); G.add(b); if (ok) await k.delete(); } catch (e) { debugPrint('buku: $e'); } maju?.call((n + 1) / foto.length * .92);
  }
  if (F.isEmpty) return null; final s = F.indexWhere((x) => x['id'] == trip?['sampul']), suka = F.indexWhere((x) => x.b('suka')), b = await susunPdf(F, G, judulnya, trip: trip, persegi: persegi, sampul: s >= 0 ? s : max(0, suka)); if (batal?.call() ?? false) return null;
  final f = File(p.join(d.path, '${judulnya.replaceAll(RegExp(r'[^\w ]'), '').trim().isEmpty ? 'Kenangan' : judulnya.replaceAll(RegExp(r'[^\w ]'), '').trim()}.pdf')); await f.writeAsBytes(b); maju?.call(1); return f;
}

Future<void> bukuFoto(BuildContext c, List<Doc> f, String judulnya, {Doc? trip}) async { final F = [for (final x in f) if (!x.b('video')) x]; if (F.isEmpty) return pesan('Buku foto butuh paling sedikit satu foto.'); await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanBuku(F, judulnya, trip: trip))); }
class HalamanBuku extends StatefulWidget { const HalamanBuku(this.foto, this.judulnya, {super.key, this.trip}); final List<Doc> foto; final String judulnya; final Doc? trip; @override State<HalamanBuku> createState() => _HalamanBukuState(); }
class _HalamanBukuState extends State<HalamanBuku> {
  late int n = widget.foto.length > 60 ? 60 : 0; bool persegi = false, jalan = false, stop = false; double maju = 0; File? hasil;
  List<Doc> get _isi => n == 0 ? widget.foto : pilihKenangan(widget.foto, n);
  void _layar(bool x) => unawaited(WakelockPlus.toggle(enable: x).catchError((_) {}));
  @override
  void dispose() { stop = true; if (jalan) _layar(false); super.dispose(); }
  Future<void> _buat() async {
    setState(() { jalan = true; stop = false; maju = 0; hasil = null; }); _layar(true);
    try { final f = await buatBuku(_isi, widget.judulnya, trip: widget.trip, persegi: persegi, maju: (x) { if (mounted) setState(() => maju = x); }, batal: () => stop); if (mounted) setState(() => hasil = f); if (f == null && !stop) pesan('Fotonya tidak ada yang bisa dibaca.'); } catch (e) { debugPrint('buku: $e'); pesan('Buku gagal dibuat. Coba dengan foto lebih sedikit, dan periksa sisa memori HP.'); }
    _layar(false); if (mounted) setState(() => jalan = false);
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, h = hasil, F = widget.foto, s = F.where((x) => x['id'] == widget.trip?['sampul']).firstOrNull ?? F.where((x) => x.b('suka')).firstOrNull ?? F.first, pilihan = {if (F.length > 30) 30: '30 foto', if (F.length > 60) 60: '60 foto', if (F.length > 120) 120: '120 foto', if (F.length <= 200) 0: 'Semua (${F.length})'};
    return PopScope(canPop: !jalan, onPopInvokedWithResult: (d, _) async { if (d) return; if (await yakin(context, 'Batalkan pembuatan buku?', 'Buku yang sedang disusun akan hilang.', 'Batalkan')) stop = true; }, child: Scaffold(appBar: AppBar(title: const Text('Buku kenangan')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      if (h != null) ...[ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 460, child: PdfViewer.file(h.path, key: ValueKey('${h.path}${h.lastModifiedSync()}'), params: PdfViewerParams(backgroundColor: w.tint)))), const SizedBox(height: 14), Tombol('Bagikan', () => SharePlus.instance.share(ShareParams(files: [XFile(h.path, mimeType: 'application/pdf')])), ikon: Icons.ios_share, penuh: true), const SizedBox(height: 10), Tombol('Cetak', () async { if (!await Asli.cetak(h.path, widget.judulnya)) pesan('Layanan cetak tidak ditemukan di HP ini. Bagikan bukunya ke tempat cetak.'); }, gaya: Gaya.lembut, ikon: Icons.print_outlined, penuh: true), const SizedBox(height: 10), Tombol('Lihat satu layar penuh', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LayarPdf(h, widget.judulnya))), gaya: Gaya.lembut, ikon: Icons.fullscreen, penuh: true), const Kepala('Ubah lalu buat lagi', kecil: true)]
      else ...[Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Center(child: SampulBuku(s, widget.judulnya, widget.trip ?? {'mulai': F.first.s('waktu').substring(0, 10), 'akhir': F.last.s('waktu').substring(0, 10)}, persegi))), const SizedBox(height: 8), Text('Foto disusun per hari dengan tanggal, tempat, dan keterangannya. Hasilnya PDF yang bisa dicetak sendiri atau dibawa ke tempat cetak.', style: TextStyle(color: w.redup, height: 1.45)), const SizedBox(height: 18)],
      if (jalan) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Menyusun buku, ${(maju * 100).round()}%', style: judul(22, w.ink)), const SizedBox(height: 12), Batang(maju), const SizedBox(height: 12), Tombol('Batalkan', () => stop = true, gaya: Gaya.putih)]))
      else ...[
        const Text('Ukuran', style: tebal), const SizedBox(height: 8), Segmen(const {false: 'A4 tegak', true: 'Persegi 21 cm'}, persegi, (x) => setState(() => persegi = x)), const SizedBox(height: 18),
        if (pilihan.length > 1) ...[const Text('Jumlah foto', style: tebal), const SizedBox(height: 8), Segmen(pilihan, n, (x) => setState(() => n = x)), const SizedBox(height: 18)],
        Tombol(h == null ? 'Buat buku' : 'Buat lagi', _buat, ikon: Icons.menu_book_outlined, penuh: true),
      ],
    ])));
  }
}
/// Contoh sampul sebelum bukunya dibuat.
class SampulBuku extends StatelessWidget {
  const SampulBuku(this.f, this.nama, this.trip, this.persegi, {super.key}); final Doc f, trip; final String nama; final bool persegi;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: MediaQuery.withNoTextScaling(child: AnimatedContainer(duration: Duration(milliseconds: context.tenang ? 0 : 320), curve: Curves.easeOutCubic, width: persegi ? 236 : 206, height: persegi ? 236 : 291, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: tua, borderRadius: const BorderRadius.only(topLeft: Radius.circular(3), bottomLeft: Radius.circular(3), topRight: Radius.circular(8), bottomRight: Radius.circular(8)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 22, offset: const Offset(6, 12))]), child: Stack(fit: StackFit.expand, children: [
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: persegi ? 60 : 66, child: Image.file(db.kecil(f), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: merah))), Expanded(flex: persegi ? 40 : 34, child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [tua, merah])), child: CustomPaint(painter: const Guilloche(), child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Flexible(child: Text(nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: judul(nama.length <= 14 ? 24 : 18, Colors.white))), const SizedBox(height: 3), Text(rentang(trip), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white))])))))]),
    // punggung buku
    Align(alignment: Alignment.centerLeft, child: Container(width: 9, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x55000000), Color(0x10000000)])))),
  ]))));
}
