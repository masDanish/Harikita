import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'cerita.dart' show rasa;
import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'kartu.dart';
import 'lukisan.dart';
import 'paspor.dart' show jumlahProvinsi, kulitPaspor;
import 'tema.dart';
import 'ukiran.dart';

/// Tahun terbaru yang cukup isinya untuk dikilas. Null bila belum ada.
String? tahunKilas() => tahunJalan(db.foto(), db.all('trip'), hariIni).where((t) => kilasTahun(t, db.foto(), db.all('trip'), db.kota, hariIni).foto >= 3).firstOrNull;
void putarKilas(BuildContext c, Kilas k) => Navigator.push(c, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => LayarKilas(k)));

/// Ajakan di halaman Liburan.
class KartuKilas extends StatelessWidget {
  const KartuKilas(this.k, {super.key}); final Kilas k;
  @override
  Widget build(BuildContext context) => Tekan(label: 'Putar kilas ${k.judul}', onTap: () => putarKilas(context, k), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 132 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5), child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Expanded(flex: 5, child: LatarUkir(r: 0, padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Kilas ${k.judul}', maxLines: 1, style: judul(24, Colors.white)), const SizedBox(height: 4), Expanded(child: Text('${k.hari > 0 ? '${k.hari} hari liburan, ' : ''}${k.kota.length} kota, ${ribuan(k.foto)} foto', style: const TextStyle(color: Colors.white, height: 1.35))), const Row(children: [Icon(Icons.play_circle_fill_rounded, color: emas, size: 28), SizedBox(width: 8), Flexible(child: Text('Putar', style: TextStyle(color: emas, fontWeight: FontWeight.w600)))])]))),
    for (final f in fotoAda(k.pilihan).take(2)) Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(left: 3), child: Image.file(db.kecil(f), fit: BoxFit.cover, cacheWidth: 300, errorBuilder: (_, _, _) => const ColoredBox(color: gelap)))),
  ]))));
}

/// Kilas balik bergaya cerita: ketuk kanan untuk lanjut, kiri untuk kembali, tahan untuk berhenti.
class LayarKilas extends StatefulWidget { const LayarKilas(this.k, {super.key}); final Kilas k; @override State<LayarKilas> createState() => _LayarKilasState(); }
class _LayarKilasState extends State<LayarKilas> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200))..addStatusListener((s) { if (s == AnimationStatus.completed) _ke(i + 1); }); final kunci = GlobalKey(); int i = 0; bool sibuk = false; late final F = fotoAda(widget.k.pilihan); late final H = _susun();
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if (!a.isAnimating && a.value == 0) _mulai(); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  void _mulai() { a.stop(); a.value = 0; if (!context.tenang && i < H.length - 1) a.forward(); }
  void _ke(int n) { if (n < 0 || n >= H.length) return; HapticFeedback.selectionClick(); setState(() => i = n); _mulai(); }
  Future<void> _hasil(Future<void> Function(Uint8List, String) f) async { setState(() => sibuk = true); try { for (final p in F.take(6)) { await precacheImage(gambarKartu(p), context, onError: (_, _) {}); if (!mounted) return; } await WidgetsBinding.instance.endOfFrame; await f(await jadiGambar(kunci), 'Kilas ${widget.k.judul}'); } catch (e) { debugPrint('kilas: $e'); pesan('Gambarnya belum bisa dibuat. Coba lagi.'); } if (mounted) setState(() => sibuk = false); }

  Widget _angka(num n, String kata, {String ket = '', List<Color> warna = const [tua, merah], Widget? bawah}) => _bidang(warna, [AngkaNaik(n, judul(104, Colors.white), format: (x) => ribuan(x)), Text(kata, style: judul(32, Colors.white)), if (ket.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(ket, style: const TextStyle(fontSize: 17, height: 1.5, color: Color(0xE6FFFFFF)))), ?bawah]);
  Widget _bidang(List<Color> w, List<Widget> isi) => DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: w)), child: CustomPaint(painter: const Guilloche(kuat: .16), child: _teks(isi)));
  Widget _foto(Doc f, List<Widget> isi) => Stack(fit: StackFit.expand, children: [_Dekat(fotoKartu(f)), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .35, 1], colors: [Color(0x802A0713), Color(0x1A2A0713), Color(0xF02A0713)]))), _teks(isi, bawah: true)]);
  Widget _teks(List<Widget> isi, {bool bawah = false}) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(28, 88, 28, 40), child: Align(alignment: bawah ? Alignment.bottomLeft : Alignment.centerLeft, child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (n, x) in isi.indexed) Muncul(ke: n * 2, x)])))));
  List<Widget Function()> _susun() {
    final k = widget.k, tahun = RegExp(r'^\d{4}$').hasMatch(k.judul), p = k.paspor, top = k.kota.firstOrNull, ft = top == null ? null : F.where((f) => namaKota(f) == top.nama).firstOrNull, fr = k.ramai == null ? null : F.where((f) => f.s('waktu').startsWith(k.ramai!.tgl) && f['id'] != ft?['id']).firstOrNull; const sub = TextStyle(fontSize: 18, height: 1.5, color: Colors.white);
    final jk = db.kota.where((x) => x.nama == 'Jakarta').firstOrNull, sb = db.kota.where((x) => x.nama == 'Surabaya').firstOrNull, js = jk == null || sb == null ? 0.0 : jarak(jk.lat, jk.lon, sb.lat, sb.lon), kali = js > 0 ? p.km / js : 0.0;
    return [
      () => Stack(fit: StackFit.expand, children: [const Lukisan(turun: true), const ColoredBox(color: Color(0x332A0713)), _teks([Text(k.judul, style: judul(tahun ? 120 : k.judul.length > 16 ? 48 : 60, Colors.white)), const SizedBox(height: 8), Text(k.ket, style: judul(24, Colors.white)), const SizedBox(height: 20), const Text('Ketuk untuk melanjutkan', style: sub)])]),
      if (k.hari > 0) () => _angka(k.hari, 'hari liburan', ket: tahun ? 'dalam ${k.trip.length} perjalanan: ${gabung([for (final t in k.trip.take(4)) t.s('nama')])}${k.trip.length > 4 ? ', dan lainnya' : ''}' : ''),
      if (p.cap.isNotEmpty) () => _angka(p.cap.length, p.cap.length == 1 ? 'kota mendapat cap' : 'kota mendapat cap', warna: kulitPaspor, ket: p.provinsi.isEmpty ? '' : '${p.provinsi.length} dari $jumlahProvinsi provinsi', bawah: Padding(padding: const EdgeInsets.only(top: 24), child: Wrap(spacing: 4, runSpacing: 4, children: [for (final (n, c) in p.cap.take(6).indexed) Hentak(ke: n + 5, CapKota(c.kota, (c.negara.isEmpty ? 'Harikita' : c.negara).toUpperCase(), bulanCap(c.pertama), sisi: 98, gelapnya: true))]))),
      if (top != null && k.kota.length > 1 && ft != null) () => _foto(ft, [const Text('Paling sering difoto', style: sub), Text(top.nama, style: judul(56, Colors.white)), Text('${ribuan(top.n)} foto', style: sub)]),
      if (p.km >= 20) () => _angka(p.km.round(), 'km dari foto ke foto', warna: const [Color(0xFF0D3A5A), laut], ket: kali >= 1 ? 'Setara Jakarta ke Surabaya ${kali.toStringAsFixed(1).replaceAll('.', ',')} kali' : ''),
      if (k.ramai != null && k.ramai!.n >= 3) () { final isi = [const Text('Hari paling ramai', style: sub), Text(tglHari(k.ramai!.tgl), style: judul(44, Colors.white)), Text('${ribuan(k.ramai!.n)} foto dalam sehari', style: sub)]; return fr == null ? _bidang(const [Color(0xFF6B4300), Color(0xFF966207)], isi) : _foto(fr, isi); },
      if (rasa[k.rasa] case final r?) () => _bidang(const [Color(0xFF6B4300), Color(0xFF966207)], [Icon(r.$1, size: 96, color: const Color(0xFFFFE9B8)), const SizedBox(height: 16), const Text('Perasaan yang paling sering', style: sub), Text(r.$2, style: judul(56, Colors.white))]),
      _akhir,
    ];
  }
  Widget _akhir() => ColoredBox(color: const Color(0xFF1B0510), child: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 80, 20, 20), child: Column(children: [
    Expanded(child: Center(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: RepaintBoundary(key: kunci, child: KartuPenutup(widget.k, F))))), const SizedBox(height: 16),
    Row(children: [Expanded(child: Tombol('Simpan', sibuk ? null : () => _hasil(simpanGambar), gaya: Gaya.putih, penuh: true, ikon: Icons.download_rounded)), const SizedBox(width: 12), Expanded(child: Tombol(sibuk ? 'Menyiapkan' : 'Bagikan', sibuk ? null : () => _hasil(bagikanGambar), gaya: Gaya.emas, penuh: true, ikon: Icons.ios_share))]),
  ]))));
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Scaffold(backgroundColor: const Color(0xFF1B0510), body: Stack(fit: StackFit.expand, children: [
    AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 420), switchInCurve: kurva, layoutBuilder: (c, p) => Stack(fit: StackFit.expand, children: [...p, ?c]), child: KeyedSubtree(key: ValueKey(i), child: H[i]())),
    if (i < H.length - 1) Row(children: [Expanded(flex: 3, child: Semantics(button: true, label: 'Sebelumnya', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _ke(i - 1), onLongPressStart: (_) => a.stop(), onLongPressEnd: (_) { if (!context.tenang) a.forward(); }))), Expanded(flex: 7, child: Semantics(button: true, label: 'Berikutnya', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _ke(i + 1), onLongPressStart: (_) => a.stop(), onLongPressEnd: (_) { if (!context.tenang) a.forward(); })))]),
    SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 8, 0), child: Column(children: [
      AnimatedBuilder(animation: a, builder: (_, _) => Row(children: [for (var n = 0; n < H.length; n++) Expanded(child: Padding(padding: const EdgeInsets.only(right: 4), child: ClipRRect(borderRadius: BorderRadius.circular(2), child: ExcludeSemantics(child: LinearProgressIndicator(value: n < i || n == H.length - 1 && n == i ? 1 : n == i ? a.value : 0, minHeight: 3, color: Colors.white, backgroundColor: const Color(0x4DFFFFFF))))))])),
      Row(children: [if (i == H.length - 1) TextButton.icon(onPressed: () => _ke(0), icon: const Icon(Icons.replay_rounded, color: Colors.white, size: 20), label: Text('Putar lagi', style: tebal.copyWith(color: Colors.white))) else Padding(padding: const EdgeInsets.only(left: 4), child: Text('Kilas ${widget.k.judul}', style: tebal.copyWith(color: Colors.white))), const Spacer(), IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white))]),
    ]))),
  ])));
}
/// Foto yang mendekat pelan.
class _Dekat extends StatelessWidget { const _Dekat(this.child); final Widget child; @override Widget build(BuildContext context) => context.tenang ? child : TweenAnimationBuilder<double>(tween: Tween(begin: 1, end: 1.12), duration: const Duration(seconds: 7), child: child, builder: (_, s, c) => Transform.scale(scale: s, child: c)); }

/// Gambar penutup 9:16 yang dibagikan.
class KartuPenutup extends StatelessWidget {
  const KartuPenutup(this.k, this.foto, {super.key}); final Kilas k; final List<Doc> foto;
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(child: AspectRatio(aspectRatio: 9 / 16, child: LayoutBuilder(builder: (_, b) {
    final u = b.maxWidth / 100, n = foto.length, tahun = RegExp(r'^\d{4}$').hasMatch(k.judul); Widget f(int i) => Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(u * 1.6), child: fotoKartu(foto[i]))); final s = SizedBox(width: u * 1.6, height: u * 1.6);
    Widget angka(String a, String b) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, child: Text(a, style: judul(u * 12, Colors.white))), Text(b, style: TextStyle(fontSize: u * 3.8, color: const Color(0xE6FFFFFF)))]));
    return DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [tua, merah])), child: CustomPaint(painter: const Guilloche(kuat: .2), child: Padding(padding: EdgeInsets.all(u * 7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k.judul, maxLines: 2, style: judul(tahun ? u * 24 : u * (k.judul.length > 18 ? 9 : 12), Colors.white)), SizedBox(height: u), Text(k.ket, style: TextStyle(fontSize: u * 4.6, color: const Color(0xE6FFFFFF))), SizedBox(height: u * 5),
      Expanded(child: n == 0 ? ClipRRect(borderRadius: BorderRadius.circular(u * 1.6), child: const SizedBox.expand(child: Lukisan(gerak: false))) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 3, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [f(0)])), if (n > 1) ...[s, Expanded(flex: 2, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [f(1), if (n > 2) ...[s, f(2)], if (n > 3) ...[s, f(3)]]))]])),
      SizedBox(height: u * 6), Row(crossAxisAlignment: CrossAxisAlignment.start, children: [angka('${k.hari}', 'hari'), angka('${k.kota.length}', 'kota'), angka(ribuan(k.foto), 'foto'), if (tahun && k.trip.length > 1) angka('${k.trip.length}', 'liburan')]), SizedBox(height: u * 5), Text('Harikita', style: judul(u * 5, emas)),
    ]))));
  })));
}
