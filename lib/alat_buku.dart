import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'alat_kamera.dart';
import 'asli.dart';
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'laci_hias.dart' show BendaMini, GambarSeni, stikerBaru;
import 'photobooth.dart';
import 'seni.dart';
import 'studio.dart';
import 'tema.dart';

/// Membuka salah satu alat buku. Jawabannya benda yang siap ditempel, atau null bila batal.
Future<Doc?> bukaAlat(BuildContext c, String id, {required String trip, required Tema tema, Doc? dari}) async {
  await seni.muat(); if (!c.mounted) return null; Future<Doc?> buka(Widget w) => Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => w));
  final d = await switch (id) {
    'photobooth' => bukaPhotobooth(c, trip: trip, tema: tema, tempel: true), 'instan' => bukaInstan(c, trip: trip, tema: tema, tempel: true), 'sekali' => bukaSekaliPakai(c, trip: trip, tempel: true),
    'gunting' || 'otomatis' => bukaGunting(c, trip: trip, dari: dari, otomatis: id == 'otomatis'), 'label' => buka(MesinLabel(tema, trip: trip)), 'tiket' => buka(PencetakTiket(tema, trip: trip)), 'cap' => buka(PembuatCap(tema, trip: trip)),
    'kapsul' => () { if (db.docs[trip] == null) { pesan('Mesin kapsul menyala untuk buku yang punya liburan.'); return Future<Doc?>.value(); } return buka(MesinKapsul(tema, trip: trip)); }(), 'kaset' => buka(KasetSuara(tema, trip: trip, dari: dari)), _ => Future<Doc?>.value(),
  };
  return d == null || d.isEmpty || d.b('ulang') ? null : d;
}

/// Kerangka alat: panggung di atas, pengaturan di bawah, satu tombol utama.
class _Meja extends StatelessWidget {
  const _Meja({required this.judulnya, required this.panggung, required this.isi, required this.tombol, this.latar, this.aksi = const []}); final String judulnya; final Widget panggung, tombol; final List<Widget> isi, aksi; final Color? latar;
  @override
  Widget build(BuildContext context) { final w = context.w, L = latar ?? w.tint, tua = gelapkah(L), t = tua ? Colors.white : const Color(0xFF231519); return Scaffold(backgroundColor: L, appBar: AppBar(backgroundColor: L, foregroundColor: t, title: Text(judulnya, style: judul(20, t)), actions: aksi), body: Column(children: [
    Expanded(child: panggung), Container(width: double.infinity, constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .52), decoration: BoxDecoration(color: w.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))), child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 4), child: SizedBox(width: double.infinity, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi)))), Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), child: tombol)]))),
  ])); }
}
/// Deret warna yang bisa digeser.
class _DeretWarna extends StatelessWidget {
  const _DeretWarna(this.tema, this.warna, this.kini, this.pilih); final Tema tema; final List<String> warna; final String kini; final ValueChanged<String> pilih;
  @override
  Widget build(BuildContext context) => SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, children: [for (final k in warna) Semantics(button: true, selected: k == kini, label: 'Warna $k', child: Tekan(onTap: () { HapticFeedback.selectionClick(); pilih(k); }, child: Container(width: 40, height: 40, margin: const EdgeInsets.only(right: 8, top: 4, bottom: 4), decoration: BoxDecoration(shape: BoxShape.circle, color: tema.warna(k), border: Border.all(color: k == kini ? context.w.aksen : context.w.garis, width: k == kini ? 3 : 1)))))]));
}
String _kotaTrip(String trip) => db.docs[trip] == null ? '' : judulStrip(trip);
/// Hari yang masuk akal untuk cap dan tiket: hari ini bila sedang liburan, kalau tidak hari pertamanya.
String _tglTrip(String trip) { final t = db.docs[trip]; return t == null || hariIni.compareTo(t.s('mulai')) >= 0 && hariIni.compareTo(t.s('akhir')) <= 0 ? hariIni : t.s('mulai'); }

// ---------- Gunting foto ----------
/// Garis jari menjadi jalur tertutup yang halus.
Path jalurGunting(List<Offset> t) {
  final p = Path(); if (t.length < 3) return p; Offset m(Offset a, Offset b) => (a + b) / 2; p.moveTo(m(t.last, t.first).dx, m(t.last, t.first).dy); for (var i = 0; i < t.length; i++) { final a = t[i], b = m(a, t[(i + 1) % t.length]); p.quadraticBezierTo(a.dx, a.dy, b.dx, b.dy); } return p..close();
}
/// Potongan bertepi putih seperti stiker. [p] dalam piksel gambar.
Future<ui.Image> potongJari(ui.Image g, Path p, double tepi) {
  final b = p.getBounds().intersect(Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble())).inflate(tepi + 2), k = min(1.0, 1400 / b.longestSide);
  return lukisJadi(max(1, (b.width * k).ceil()), max(1, (b.height * k).ceil()), (c) { c.scale(k); c.translate(-b.left, -b.top); final dalam = Path.combine(PathOperation.intersect, p, Path()..addRect(Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble()))); if (tepi > 0) { c.drawPath(dalam, Paint()..color = putih..style = PaintingStyle.stroke..strokeWidth = tepi * 2..strokeJoin = StrokeJoin.round); c.drawPath(dalam, Paint()..color = putih); } c.clipPath(dalam); c.drawImage(g, Offset.zero, Paint()..filterQuality = FilterQuality.medium); });
}
/// Memberi tepi putih pada gambar yang latarnya sudah bening.
Future<ui.Image> beriTepi(ui.Image g, double tepi) {
  final d = tepi + 2, W = g.width + 2 * d, H = g.height + 2 * d, k = min(1.0, 1400 / max(W, H)); return lukisJadi((W * k).ceil(), (H * k).ceil(), (c) { c.scale(k); if (tepi > 0) { final q = Paint()..colorFilter = const ColorFilter.mode(putih, BlendMode.srcIn)..filterQuality = FilterQuality.low; for (final r in [tepi, tepi * .55]) { for (var i = 0; i < 28; i++) { final a = i * pi / 14; c.drawImage(g, Offset(d + cos(a) * r, d + sin(a) * r), q); } } c.drawImage(g, Offset(d, d), q); } c.drawImage(g, Offset(d, d), Paint()..filterQuality = FilterQuality.medium); });
}
Future<Doc?> bukaGunting(BuildContext c, {String trip = '', Doc? dari, bool otomatis = false}) async {
  var f = dari?.s('f') ?? ''; if (f.isEmpty || f.startsWith('ad:')) f = (await pilihFotoBanyak(c, trip, 1, jdl: 'Foto yang mau digunting'))?.firstOrNull ?? ''; if (f.isEmpty || !c.mounted) return null; return Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => HalamanGunting(f, trip: trip, otomatis: otomatis)));
}

class HalamanGunting extends StatefulWidget { const HalamanGunting(this.foto, {super.key, this.trip = '', this.otomatis = false}); final String foto, trip; final bool otomatis; @override State<HalamanGunting> createState() => HalamanGuntingState(); }
class HalamanGuntingState extends State<HalamanGunting> {
  static const tebalTepi = {0: 'Tanpa tepi', 1: 'Tepi tipis', 2: 'Tepi tebal'}; ui.Image? asal, bening, hasil; final titik = <Offset>[]; Path? jalurnya; late bool oto = widget.otomatis; int tepi = 1, _coba = 0; bool sibuk = false, menyiapkan = false, bisaUlang = false; Timer? _nanti; Directory? _map; String? galat; Matrix4 _m = Matrix4.identity(); Matrix4? _m0; Offset _f0 = Offset.zero;
  @override void initState() { super.initState(); unawaited(_muat()); }
  @override void dispose() { _nanti?.cancel(); asal?.dispose(); bening?.dispose(); hasil?.dispose(); super.dispose(); }
  Future<void> _muat() async { try { final f = LaciFoto.berkas(widget.foto, 2560); if (f == null || !f.existsSync()) throw const FileSystemException('hilang'); final g = await bacaGambar(f, maks: 1800); if (!mounted) return g.dispose(); setState(() => asal = g); if (oto) await _otomatis(); } catch (e) { debugPrint('gunting: $e'); if (mounted) setState(() => galat = 'Foto ini belum bisa dibuka.'); } }
  Future<void> _otomatis() async {
    final g = asal; if (g == null || sibuk) return; if (bening != null) return _jadikan(); setState(() { sibuk = true; galat = null; bisaUlang = false; });
    try {
      final d = _map ??= await folderSementara('gunting'), a = File('${d.path}/asal.jpg'), o = File('${d.path}/hasil.png'); if (!await a.exists()) await simpanJpeg(g, a, mutu: 94); final x = await Asli.gunting(a.path, o.path); if (!mounted) return;
      if (x == 'ya') { bening = await bacaGambar(o); if (!mounted) return; setState(() => sibuk = menyiapkan = false); if (oto) await _jadikan(); return; }
      // Komponennya diambil Google Play sekali saja. Selama itu halamannya menunggu dan mencoba sendiri.
      if (x == 'unduh' && _coba++ < 20) { setState(() { sibuk = false; menyiapkan = true; }); _nanti = Timer(const Duration(seconds: 5), () { if (mounted && oto) unawaited(_otomatis()); }); return; }
      setState(() { sibuk = menyiapkan = false; bisaUlang = x == 'unduh'; galat = x == 'unduh' ? 'Alat gunting otomatis belum selesai disiapkan HP. Pastikan ada internet, lalu coba lagi, atau lingkari sendiri.' : 'Tidak ada orang atau benda yang terlihat jelas di foto ini. Coba lingkari sendiri.'; });
    } catch (e) { debugPrint('gunting: $e'); if (mounted) setState(() { sibuk = menyiapkan = false; bisaUlang = true; galat = 'Gunting otomatis butuh internet dan layanan Google Play saat pertama dipakai. Anda tetap bisa melingkari sendiri.'; }); }
  }
  double get _t { final g = asal!; return const [0.0, .012, .026][tepi] * min(1400, max(g.width, g.height)); }
  Future<void> _jadikan() async { final x = oto ? (bening == null ? null : await beriTepi(bening!, _t)) : jalurnya == null ? null : await potongJari(asal!, jalurnya!, _t); if (!mounted) return x?.dispose(); setState(() { hasil?.dispose(); hasil = x; }); }
  void ulangi() => setState(() { titik.clear(); jalurnya = null; hasil?.dispose(); hasil = null; galat = null; });
  void _mode(bool x) { _nanti?.cancel(); ulangi(); setState(() { oto = x; menyiapkan = false; _coba = 0; }); if (x) unawaited(_otomatis()); }
  Future<void> _pakai() async { final h = hasil; if (h == null || sibuk) return; setState(() => sibuk = true); try { final n = 'potong_${db.baru()}.png'; await simpanPng(h, berkasBukuNya(n)); await db.put({'k': 'potong', 'a': n, 'nama': '', 'trip': widget.trip, 'dari': widget.foto, 'w': h.width, 'h': h.height}); Asli.bunyi('sobek'); if (mounted) Navigator.pop(context, <String, dynamic>{'j': 'gambar', 'f': 'b:$n', 'w': h.width >= h.height ? 52.0 : 52.0 * h.width / h.height, 'h': h.width >= h.height ? 52.0 * h.height / h.width : 52.0}); } catch (e) { debugPrint('gunting: $e'); if (mounted) setState(() => sibuk = false); pesan('Belum bisa disimpan. Periksa sisa memori HP.'); } }
  /// Titik layar ke piksel gambar, memperhitungkan perbesaran dua jari.
  Offset _ke(Offset p, Size s) { final g = asal!, q = MatrixUtils.transformPoint(Matrix4.inverted(_m), p), k = min(s.width / g.width, s.height / g.height), a = Offset((s.width - g.width * k) / 2, (s.height - g.height * k) / 2); return (q - a) / k; }
  @override
  Widget build(BuildContext context) {
    final w = context.w, g = asal, h = hasil; return Scaffold(backgroundColor: w.tint, appBar: AppBar(backgroundColor: w.tint, title: const Text('Gunting foto'), actions: [if (titik.isNotEmpty || h != null && !oto) TextButton(onPressed: ulangi, child: Text('Ulangi', style: tebal.copyWith(color: w.aksen))), const SizedBox(width: 8)]), body: Column(children: [
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: galat != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(galat!, textAlign: TextAlign.center, style: TextStyle(color: w.redup, fontSize: 16, height: 1.45)), if (oto && bisaUlang) Padding(padding: const EdgeInsets.only(top: 16), child: Tombol('Coba lagi', () => _mode(true), gaya: Gaya.putih))])) : g == null || (sibuk || menyiapkan) && h == null ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [const CircularProgressIndicator(), if (sibuk || menyiapkan) Padding(padding: const EdgeInsets.only(top: 16), child: Text(menyiapkan ? 'HP sedang menyiapkan alat gunting otomatis. Hanya sekali ini, biasanya selesai dalam semenit.' : 'Mencari orang di foto', textAlign: TextAlign.center, style: const TextStyle(height: 1.45)))]) : h != null ? Center(child: Semantics(label: 'Hasil guntingan', child: AspectRatio(aspectRatio: h.width / h.height, child: RawImage(image: h, fit: BoxFit.contain))))
        : LayoutBuilder(builder: (c, k) => Semantics(label: 'Foto. Lingkari bagian yang mau diambil', child: GestureDetector(behavior: HitTestBehavior.opaque,
          onScaleStart: (d) { _f0 = d.localFocalPoint; _m0 = d.pointerCount > 1 ? _m.clone() : null; if (d.pointerCount == 1) setState(() { titik..clear()..add(_ke(d.localFocalPoint, k.biggest)); }); },
          onScaleUpdate: (d) { if (d.pointerCount > 1) { final a = _m0 ??= _m.clone(); setState(() { titik.clear(); _m = Matrix4.translationValues(d.localFocalPoint.dx, d.localFocalPoint.dy, 0)..scaleByDouble(d.scale, d.scale, 1, 1)..translateByDouble(-_f0.dx, -_f0.dy, 0, 1)..multiply(a); if (_m.getMaxScaleOnAxis() < 1) _m = Matrix4.identity(); if (_m.getMaxScaleOnAxis() > 6) _m = a; }); return; } if (_m0 != null) return; final p = _ke(d.localFocalPoint, k.biggest); if (titik.isEmpty || (p - titik.last).distance > max(g.width, g.height) * .006) setState(() => titik.add(p)); },
          onScaleEnd: (d) { if (_m0 != null) { _m0 = null; return; } if (titik.length < 8) return setState(titik.clear); final p = jalurGunting(titik), b = p.getBounds(); if (b.shortestSide < max(g.width, g.height) * .04) return setState(titik.clear); HapticFeedback.mediumImpact(); jalurnya = p; unawaited(_jadikan()); },
          child: ClipRect(child: CustomPaint(size: Size.infinite, painter: _PelukisGunting(g, titik.toList(), _m, w.utama)))))))),
      ColoredBox(color: w.bg, child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Segmen(const {false: 'Lingkari sendiri', true: 'Otomatis'}, oto, _mode), const SizedBox(height: 12), if (h != null) Wrap(spacing: 8, runSpacing: 8, children: [for (final e in tebalTepi.entries) Cip(e.value, () { setState(() => tepi = e.key); unawaited(_jadikan()); }, aktif: tepi == e.key)]) else Text(oto ? 'Orang atau benda utamanya dipisahkan dari latarnya, di HP ini saja.' : 'Lingkari dengan satu jari. Dua jari untuk memperbesar.', style: TextStyle(color: w.redup, height: 1.4)), const SizedBox(height: 16), Tombol('Pakai guntingan', h == null || sibuk ? null : _pakai, penuh: true),
      ])))),
    ]));
  }
}
class _PelukisGunting extends CustomPainter {
  _PelukisGunting(this.g, this.t, this.m, this.warna); final ui.Image g; final List<Offset> t; final Matrix4 m; final Color warna;
  @override
  void paint(Canvas canvas, Size size) {
    final k = min(size.width / g.width, size.height / g.height); canvas..save()..transform(m.storage)..translate((size.width - g.width * k) / 2, (size.height - g.height * k) / 2)..scale(k)..drawImage(g, Offset.zero, Paint()..filterQuality = FilterQuality.medium); if (t.length > 1) { final z = 1 / k / m.getMaxScaleOnAxis(), p = Path()..addPolygon(t, false); canvas..drawPath(p, garis(const Color(0xCCFFFFFF), 5 * z))..drawPath(garisPutus(p, [9 * z, 6 * z]), garis(warna, 2.6 * z)); } canvas.restore();
  }
  @override bool shouldRepaint(_PelukisGunting o) => true;
}

// ---------- Mesin label timbul ----------
class MesinLabel extends StatefulWidget { const MesinLabel(this.tema, {super.key, this.trip = ''}); final Tema tema; final String trip; @override State<MesinLabel> createState() => _MesinLabelState(); }
class _MesinLabelState extends State<MesinLabel> with SingleTickerProviderStateMixin {
  static const warna = ['#1f1d24', '#b01c42', '#1b6ea3', '#2f7a57', '#f5b93a', '#e2703a', '#8a4f9e', '#ffffff', 'a', 'b', 'd']; late final _t = TextEditingController(text: _kotaTrip(widget.trip)); String c = warna.first; bool cetak = false; late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  @override void dispose() { _t.dispose(); _a.dispose(); super.dispose(); }
  String get s => _t.text.trim().toUpperCase();
  Doc get _benda { final l = lebarLabel(s.isEmpty ? 'LABEL' : s); return {'j': 'label', 't': s, 'c': c, 'w': l * .9, 'h': 11 * .9}; }
  Future<void> _cetak() async { if (cetak || s.isEmpty) return; setState(() => cetak = true); Asli.bunyi('cetak'); HapticFeedback.mediumImpact(); if (!context.tenang) await _a.forward(from: 0); if (mounted) { final b = _benda, k = min(1.0, 78 / b.n('w')); Navigator.pop(context, <String, dynamic>{...b, 'w': b.n('w') * k, 'h': b.n('h') * k}); } }
  @override
  Widget build(BuildContext context) => _Meja(judulnya: 'Mesin label', latar: const Color(0xFFD7E6EE), panggung: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Flexible(child: SizedBox(width: 168, height: 168, child: GambarSeni('mesin', 'label'))), const SizedBox(height: 12), Flexible(child: SizedBox(height: 72, width: double.infinity, child: AnimatedBuilder(animation: _a, builder: (_, x) => ClipRect(clipper: _Singkap(Curves.easeInOut.transform(_a.value)), child: x), child: BendaMini(_benda, widget.tema, isian: .96)))),
  ]))), isi: [TextField(controller: _t, maxLength: 18, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(counterText: '', hintText: 'Tulisan label'), onChanged: (_) => setState(() {})), const SizedBox(height: 12), _DeretWarna(widget.tema, warna, c, (x) => setState(() => c = x))], tombol: Tombol('Cetak label', s.isEmpty || cetak ? null : _cetak, penuh: true));
}
/// Menyingkap dari kiri ke kanan.
class _Singkap extends CustomClipper<Rect> { _Singkap(this.v); final double v; @override Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * v, size.height); @override bool shouldReclip(_Singkap o) => o.v != v; }

// ---------- Pencetak tiket ----------
class PencetakTiket extends StatefulWidget { const PencetakTiket(this.tema, {super.key, this.trip = ''}); final Tema tema; final String trip; @override State<PencetakTiket> createState() => _PencetakTiketState(); }
class _PencetakTiketState extends State<PencetakTiket> with SingleTickerProviderStateMixin {
  String jn = 'pesawat', c = 'a'; late String tgl = _tglTrip(widget.trip); bool cetak = false; late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400), value: 1); final _k = <String, TextEditingController>{for (final k in const ['dr', 'ke', 'kr', 'nm']) k: TextEditingController()};
  bool get satu => jn == 'bioskop' || jn == 'masuk'; String _s(String k) => _k[k]!.text.trim();
  @override void initState() { super.initState(); _k['ke']!.text = _kotaTrip(widget.trip); }
  @override void dispose() { for (final x in _k.values) { x.dispose(); } _a.dispose(); super.dispose(); }
  Doc get _benda => {'j': 'tiket', 'jn': jn, 'dr': _s('dr').isEmpty ? (jn == 'bioskop' ? 'Judul film' : jn == 'masuk' ? 'Nama tempat' : 'Dari mana') : _s('dr'), if (!satu) 'ke': _s('ke'), 'tg': tgl, 'kr': _s('kr'), 'nm': _s('nm'), 'c': c, 'w': 70.0, 'h': 70.0 * 28 / 82};
  Future<void> _cetak() async { if (cetak || _s('dr').isEmpty) return; setState(() => cetak = true); FocusScope.of(context).unfocus(); Asli.bunyi('cetak'); if (!context.tenang) await _a.forward(from: 0); Asli.bunyi('sobek'); HapticFeedback.mediumImpact(); if (!mounted) return; Navigator.pop(context, _benda); }
  @override
  Widget build(BuildContext context) {
    final w = context.w, T = db.docs[widget.trip] == null ? const <Doc>[] : tiketTrip({...db.docs[widget.trip]!, 'id': widget.trip}); Widget isian(String k, String h) => TextField(controller: _k[k], maxLength: 26, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(counterText: '', labelText: h), onChanged: (_) => setState(() {}));
    return _Meja(judulnya: 'Pencetak tiket', latar: const Color(0xFF3F3568), panggung: Padding(padding: const EdgeInsets.fromLTRB(28, 8, 28, 16), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(height: 20, decoration: BoxDecoration(color: const Color(0xFF2A2348), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: Container(height: 5, margin: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(3)))),
      Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: ClipRect(child: AspectRatio(aspectRatio: 82 / 30, child: AnimatedBuilder(animation: _a, builder: (_, x) { final n = _a.value * 12, f = n.floor(), v = _a.value >= 1 ? 1.0 : (f + Curves.easeOut.transform((n - f).clamp(0, 1))) / 12; return FractionalTranslation(translation: Offset(0, v - 1), child: x); }, child: BendaMini(_benda, widget.tema, isian: 1)))))) ])),
      isi: [SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: [for (final e in jenisTiket.entries) Padding(padding: const EdgeInsets.only(right: 8), child: Cip(e.value.$1, () => setState(() => jn = e.key), aktif: jn == e.key))])), if (T.isNotEmpty) ...[const SizedBox(height: 12), Text('Dari dokumen liburan', style: TextStyle(color: w.redup, fontSize: 14)), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final x in T.take(4)) Cip([x.s('dr'), x.s('ke')].where((s) => s.isNotEmpty).join(' ke '), () => setState(() { jn = x.s('jn').isEmpty ? jn : x.s('jn'); _k['dr']!.text = x.s('dr'); _k['ke']!.text = x.s('ke'); if (x.s('tg').isNotEmpty) tgl = x.s('tg'); }))])], const SizedBox(height: 16),
        if (satu) isian('dr', jn == 'bioskop' ? 'Judul film' : 'Nama tempat') else Row(children: [Expanded(child: isian('dr', 'Dari')), const SizedBox(width: 12), Expanded(child: isian('ke', 'Ke'))]), const SizedBox(height: 12), Row(children: [Expanded(child: isian('nm', 'Nama')), const SizedBox(width: 12), Expanded(child: isian('kr', 'Kursi'))]), const SizedBox(height: 12),
        Baris(ikon: Icons.today_outlined, judulnya: 'Tanggal', ket: tglP(tgl), onTap: () async { final d = await showDatePicker(context: context, initialDate: tg(tgl), firstDate: DateTime(1990), lastDate: DateTime(2100)); if (d != null && mounted) setState(() => tgl = ymd(d)); }), const SizedBox(height: 4), _DeretWarna(widget.tema, const ['a', 'b', 'd', '#b01c42', '#1b6ea3', '#2f7a57', '#f5b93a', '#8a4f9e', '#1f1d24'], c, (x) => setState(() => c = x))],
      tombol: Tombol('Cetak tiket', _s('dr').isEmpty || cetak ? null : _cetak, penuh: true));
  }
}

// ---------- Pembuat cap ----------
class PembuatCap extends StatefulWidget { const PembuatCap(this.tema, {super.key, this.trip = ''}); final Tema tema; final String trip; @override State<PembuatCap> createState() => PembuatCapState(); }
class PembuatCapState extends State<PembuatCap> with SingleTickerProviderStateMixin {
  late final kota = TextEditingController(text: _kotaTrip(widget.trip)); late String tgl = _tglTrip(widget.trip), s = seni.laci('cap').keys.first; String c = '#b01c42'; final cap = <(Offset, double, double, Doc)>[]; Offset? tekan; final _acak = Random(); late final _turun = AnimationController(vsync: this, duration: const Duration(milliseconds: 110), reverseDuration: const Duration(milliseconds: 220));
  @override void dispose() { kota.dispose(); _turun.dispose(); super.dispose(); }
  Doc get _benda => {'j': 'cap', 's': s, 'kt': kota.text.trim(), 'tg': tgl, 'c': c, 'w': 34.0, 'h': 34.0};
  /// Sekali tekan, sekali cap. Miring dan pekatnya sedikit berbeda, seperti cap sungguhan.
  void mengecap(Offset p) { HapticFeedback.heavyImpact(); Asli.bunyi('cap'); setState(() { tekan = p; cap.add((p, _acak.nextDouble() * 22 - 11, .72 + _acak.nextDouble() * .26, _benda)); if (cap.length > 8) cap.removeAt(0); }); if (!context.tenang) unawaited(_turun.forward().then((_) => _turun.reverse()).then((_) { if (mounted) setState(() => tekan = null); })); }
  @override
  Widget build(BuildContext context) => _Meja(judulnya: 'Pembuat cap', latar: const Color(0xFFE9DCC6), aksi: [if (cap.isNotEmpty) TextButton(onPressed: () => setState(cap.clear), child: Text('Bersihkan', style: tebal.copyWith(color: const Color(0xFF7D1230)))), const SizedBox(width: 8)],
    panggung: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), child: Semantics(button: true, label: 'Kertas. Tekan untuk mengecap', child: GestureDetector(onTapDown: (d) => mengecap(d.localPosition), child: Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: const Color(0xFFFFFDF6), borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Color(0x29231519), blurRadius: 16, offset: Offset(0, 4))]), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _PelukisCap(cap.toList(), widget.tema))), if (cap.isEmpty) const Center(child: IgnorePointer(child: Padding(padding: EdgeInsets.all(24), child: Text('Tekan kertasnya untuk mengecap', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B5A5F), fontSize: 16))))),
      if (tekan case final p?) AnimatedBuilder(animation: _turun, builder: (_, _) => Positioned(left: p.dx - 48, top: p.dy - 78 - 60 * (1 - _turun.value), child: IgnorePointer(child: Opacity(opacity: (.35 + _turun.value).clamp(0, 1), child: const SizedBox(width: 96, height: 96, child: GambarSeni('mesin', 'cap')))))),
    ]))))),
    isi: [Row(children: [Expanded(child: TextField(controller: kota, maxLength: 18, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(counterText: '', labelText: 'Kota atau nama'), onChanged: (_) => setState(() {}))), const SizedBox(width: 12), Tombol(tglPendek(tgl), () async { final d = await showDatePicker(context: context, initialDate: tg(tgl), firstDate: DateTime(1990), lastDate: DateTime(2100)); if (d != null && mounted) setState(() => tgl = ymd(d)); }, gaya: Gaya.lembut)]), const SizedBox(height: 12),
      SizedBox(height: 76, child: ListView(scrollDirection: Axis.horizontal, children: [for (final k in seni.laci('cap').keys) Padding(padding: const EdgeInsets.only(right: 8), child: Semantics(selected: s == k, child: Tekan(label: 'Cap $k', onTap: () { HapticFeedback.selectionClick(); setState(() => s = k); }, child: Container(width: 72, height: 72, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: const Color(0xFFFFFDF6), borderRadius: BorderRadius.circular(12), border: Border.all(color: s == k ? context.w.aksen : context.w.garis, width: s == k ? 2 : 1)), child: BendaMini({..._benda, 's': k}, widget.tema)))))])), const SizedBox(height: 8), _DeretWarna(widget.tema, const ['#b01c42', '#1b3a6e', '#2f7a57', '#1f1d24', '#8a4f9e', '#c2571a', 'a', 'b'], c, (x) => setState(() => c = x))],
    tombol: Tombol(cap.isEmpty ? 'Tekan kertasnya dulu' : 'Tempel cap terakhir', cap.isEmpty ? null : () { final x = cap.last; Navigator.pop(context, <String, dynamic>{...x.$4, 'r': x.$2, 'op': x.$3}); }, penuh: true));
}
class _PelukisCap extends CustomPainter {
  _PelukisCap(this.L, this.t); final List<(Offset, double, double, Doc)> L; final Tema t;
  @override
  void paint(Canvas canvas, Size size) { for (final (i, (p, r, op, d)) in L.indexed) { canvas..save()..translate(p.dx, p.dy)..scale(3.6); lukisItem(canvas, {...d, 'x': 0, 'y': 0, 'r': r, 'op': op * (i == L.length - 1 ? 1 : .55)}, Juru(t, 141.4, px: 0, susun: true)); canvas.restore(); } }
  @override bool shouldRepaint(_PelukisCap o) => true;
}

// ---------- Mesin kapsul ----------
String _idKapsul(String trip) => 'kapsul_$trip';
/// Satu kapsul untuk tiap hari liburan yang sudah berjalan.
int jatahKapsul(Doc t, [String? kini]) { final h = kini ?? hariIni, m = t.s('mulai'), a = t.s('akhir').compareTo(h) < 0 ? t.s('akhir') : h; return m.isEmpty || h.compareTo(m) < 0 ? 0 : selisih(m, a) + 1; }
List<String> isiKapsul(String trip) => [for (final x in db.docs[_idKapsul(trip)]?.ld('isi') ?? const <Doc>[]) x.s('s')];
int sisaKapsul(String trip, [String? kini]) { final t = db.docs[trip]; return t == null ? 0 : max(0, jatahKapsul(t, kini) - isiKapsul(trip).length); }
Future<String> ambilKapsul(String trip, {Random? acak}) async {
  final ada = isiKapsul(trip).toSet(), K = [for (final k in seni.laci('stiker').keys) if (!ada.contains(k)) k], s = (K.isEmpty ? seni.laci('stiker').keys.toList() : K)[(acak ?? Random()).nextInt(max(1, K.length))], d = db.get(_idKapsul(trip)) ?? {'k': 'kapsul', 'trip': trip, 'isi': <Doc>[]}; await db.put({...d, 'isi': [...d.ld('isi'), {'tgl': hariIni, 's': s}]}, _idKapsul(trip)); return s;
}
class MesinKapsul extends StatefulWidget { const MesinKapsul(this.tema, {super.key, required this.trip}); final Tema tema; final String trip; @override State<MesinKapsul> createState() => MesinKapsulState(); }
class MesinKapsulState extends State<MesinKapsul> with TickerProviderStateMixin {
  String? dapat; bool jalan = false; late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500)), _b = AnimationController(vsync: this, duration: const Duration(milliseconds: 620)); Color _warna = merah;
  @override void dispose() { _a.dispose(); _b.dispose(); super.dispose(); }
  Future<void> putar() async {
    if (jalan || sisaKapsul(widget.trip) == 0) return; setState(() { jalan = true; dapat = null; _warna = const [Color(0xFFE84A6A), Color(0xFFF5B93A), Color(0xFF5CC0B8), Color(0xFF8C6FD0), Color(0xFFF59A2F)][Random().nextInt(5)]; }); _b.value = 0; Asli.bunyi('kapsul'); HapticFeedback.mediumImpact(); final s = await ambilKapsul(widget.trip); if (!mounted) return;
    if (context.tenang) { _a.value = 1; } else { await _a.forward(from: 0); } if (!mounted) return; HapticFeedback.heavyImpact(); setState(() => dapat = s); if (context.tenang) { _b.value = 1; } else { await _b.forward(from: 0); } if (mounted) setState(() => jalan = false);
  }
  void _tempel(String s) => Navigator.pop(context, stikerBaru(s, 24));
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, t = db.docs[widget.trip] ?? const <String, dynamic>{}, sisa = sisaKapsul(widget.trip), isi = isiKapsul(widget.trip), belum = hariIni.compareTo(t.s('mulai')) < 0, d = dapat;
    return _Meja(judulnya: 'Mesin kapsul', latar: const Color(0xFFD5EAF0), panggung: LayoutBuilder(builder: (c, k) { final h = min(k.maxHeight * .74, 250.0); return AnimatedBuilder(animation: Listenable.merge([_a, _b]), builder: (_, _) {
      final g = _a.isAnimating ? sin(_a.value * pi * 10) * (1 - _a.value) * 5 : 0.0, v = Curves.bounceOut.transform(((_a.value - .35) / .65).clamp(0, 1)), y0 = h * .86, y1 = k.maxHeight - 58, y = y0 + (y1 - y0) * v, b = Curves.easeOutBack.transform(_b.value);
      return Stack(clipBehavior: Clip.none, children: [Positioned(top: 4, left: 0, right: 0, height: h, child: Transform.translate(offset: Offset(g, 0), child: const GambarSeni('mesin', 'kapsul'))),
        if (_a.value > .35 && (jalan || d != null)) Positioned(left: k.maxWidth / 2 - 36, top: y - 36, child: Opacity(opacity: d == null ? 1 : (1 - _b.value * 1.4).clamp(0, 1), child: Transform.rotate(angle: v * pi * 2, child: CustomPaint(size: const Size(72, 72), painter: _Kapsul(_warna, _b.value))))),
        if (d != null) Positioned(left: 0, right: 0, top: k.maxHeight / 2 - 90 * b, child: Center(child: Semantics(label: 'Dapat stiker ${seni.namaStiker(d)}', liveRegion: true, child: Transform.scale(scale: b.clamp(0, 1.2), child: Container(width: 180, height: 180, padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 24, offset: Offset(0, 8))]), child: BendaMini(stikerBaru(d), widget.tema, isian: 1)))))),
      ]); }); }),
      isi: [Text(belum ? 'Menyala mulai ${tglP(t.s('mulai'))}' : sisa > 0 ? '$sisa kapsul menunggu dibuka' : 'Kapsul hari ini sudah dibuka', style: judul(20, w.ink)), const SizedBox(height: 4), Text('Satu stiker kejutan untuk tiap hari liburan.${isi.isEmpty ? '' : ' Ketuk koleksi untuk menempelnya lagi.'}', style: TextStyle(color: w.redup, height: 1.4)), if (isi.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [for (final s in isi.reversed) if (s != d || !jalan) Tekan(label: 'Stiker ${seni.namaStiker(s)}', onTap: () => _tempel(s), child: Container(width: 64, height: 64, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: w.kartu, borderRadius: BorderRadius.circular(12), border: Border.all(color: w.garis)), child: BendaMini(stikerBaru(s), widget.tema, isian: 1)))])]],
      tombol: Row(children: [if (d != null && !jalan) ...[Expanded(child: Tombol('Tempel', () => _tempel(d), penuh: true)), if (sisa > 0) const SizedBox(width: 12)], if (d == null || jalan || sisa > 0) Expanded(child: Tombol(jalan ? 'Berputar' : 'Putar', jalan || sisa == 0 ? null : putar, gaya: d != null && !jalan ? Gaya.lembut : Gaya.utama, penuh: true))]));
  });
}
class _Kapsul extends CustomPainter {
  _Kapsul(this.c, this.buka); final Color c; final double buka;
  @override void paint(Canvas canvas, Size size) { final r = size.width / 2 - 2, o = size.center(Offset.zero), d = Offset(0, buka * 26); canvas..drawArc(Rect.fromCircle(center: o - d, radius: r), pi, pi, true, Paint()..color = c)..drawArc(Rect.fromCircle(center: o + d, radius: r), 0, pi, true, Paint()..color = const Color(0xFFFDFBF6))..drawArc(Rect.fromCircle(center: o + d, radius: r), 0, pi, false, Paint()..color = const Color(0x22231519)..style = PaintingStyle.stroke..strokeWidth = 1.5)..drawCircle(o - d + Offset(-r * .4, -r * .45), r * .16, Paint()..color = const Color(0x88FFFFFF)); }
  @override bool shouldRepaint(_Kapsul o) => o.c != c || o.buka != buka;
}

// ---------- Kaset suara ----------
String lamaSuara(int d) => '${d ~/ 60}.${p2(d % 60)}';
class KasetSuara extends StatefulWidget { const KasetSuara(this.tema, {super.key, this.trip = '', this.dari}); final Tema tema; final String trip; final Doc? dari; @override State<KasetSuara> createState() => KasetSuaraState(); }
class KasetSuaraState extends State<KasetSuara> with SingleTickerProviderStateMixin {
  late final nama = TextEditingController(text: widget.dari?.s('t').isNotEmpty ?? false ? widget.dari!.s('t') : 'Suara ${_kotaTrip(widget.trip).isEmpty ? 'liburan' : _kotaTrip(widget.trip)}'); late String? file = widget.dari?.s('a').startsWith('b:') ?? false ? widget.dari!.s('a').substring(2) : null; late int detik = widget.dari?.i('dt') ?? 0; late String c = widget.dari?.s('c').isNotEmpty ?? false ? widget.dari!.s('c') : 'a';
  bool rekam = false, putar = false; DateTime? _mulai; Timer? _t; final gelombang = <int>[]; String? _baru; late final _roda = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  @override void initState() { super.initState(); Asli.kabar['rekamPenuh']!.addListener(selesai); Asli.kabar['suaraSelesai']!.addListener(_habis); }
  @override void dispose() { Asli.kabar['rekamPenuh']!.removeListener(selesai); Asli.kabar['suaraSelesai']!.removeListener(_habis); _t?.cancel(); if (rekam) unawaited(Asli.rekamSelesai()); unawaited(Asli.hentiSuara()); _roda.dispose(); nama.dispose(); super.dispose(); }
  void _jalankan(bool x) { if (x && !context.tenang) { unawaited(_roda.repeat()); } else { _roda.stop(); } }
  void _habis() { if (mounted) { setState(() => putar = false); _jalankan(false); } }
  Future<void> mulai() async {
    if (rekam) return; if (putar) { await Asli.hentiSuara(); _habis(); } if (!await Asli.izinSuara()) { pesan('Izinkan mikrofon di pengaturan HP supaya bisa merekam.'); return; } final n = 'kaset_${db.baru()}.m4a'; if (!await Asli.rekam(berkasBukuNya(n).path)) { pesan('Mikrofon sedang dipakai aplikasi lain. Coba lagi.'); return; } if (!mounted) return; HapticFeedback.mediumImpact(); layarMenyala(true);
    setState(() { rekam = true; _baru = n; _mulai = DateTime.now(); detik = 0; gelombang.clear(); }); _jalankan(true); _t = Timer.periodic(const Duration(milliseconds: 120), (_) async { final k = await Asli.keras(); if (!mounted || !rekam) return; setState(() { gelombang.add(k); detik = DateTime.now().difference(_mulai!).inSeconds; }); if (detik >= 60) await selesai(); });
  }
  Future<void> selesai() async { if (!rekam) return; rekam = false; _t?.cancel(); layarMenyala(false); final ok = await Asli.rekamSelesai(); if (!mounted) return; _jalankan(false); HapticFeedback.mediumImpact(); final n = _baru!; if (!ok || detik < 1) { try { await berkasBukuNya(n).delete(); } on FileSystemException { /* tidak jadi terekam */ } if (mounted) setState(() => detik = file == null ? 0 : detik); pesan('Rekamannya terlalu pendek. Tahan sebentar lagi.'); return; } await db.put({'k': 'kaset', 'a': n, 'dur': min(60, detik), 'nama': nama.text.trim(), 'trip': widget.trip, 'waktu': iso(DateTime.now())}, 'k_$n'); if (mounted) setState(() { file = n; detik = min(60, detik); }); }
  Future<void> dengar() async { final f = file; if (f == null || rekam) return; if (putar) { await Asli.hentiSuara(); return _habis(); } if (!await Asli.putarSuara(berkasBukuNya(f).path)) return pesan('Rekaman ini tidak bisa diputar.'); if (mounted) { setState(() => putar = true); _jalankan(true); } }
  Future<void> _pakai() async { final f = file; if (f == null) return; final d = db.get('k_$f'); if (d != null) await db.put({...d, 'nama': nama.text.trim()}, 'k_$f'); if (mounted) Navigator.pop(context, <String, dynamic>{if (widget.dari == null) ...{'j': 'kaset', 'w': 44.0, 'h': 44.0 * 42 / 64}, 't': nama.text.trim(), 'dt': detik, 'a': 'b:$f', 'c': c}); }
  @override
  Widget build(BuildContext context) {
    final w = context.w, L = [for (final d in db.all('kaset')) if (d['trip'] == widget.trip && d['a'] != file) d].reversed.take(6).toList();
    return PopScope(canPop: !rekam, onPopInvokedWithResult: (d, _) { if (!d) unawaited(selesai()); }, child: _Meja(judulnya: 'Kaset suara', latar: const Color(0xFFF1D9C2), panggung: Center(child: Padding(padding: const EdgeInsets.fromLTRB(32, 0, 32, 8), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Flexible(child: AspectRatio(aspectRatio: 64 / 42, child: AnimatedBuilder(animation: _roda, builder: (_, _) => CustomPaint(size: Size.infinite, painter: _PelukisKaset({'j': 'kaset', 't': nama.text.trim(), 'dt': detik, 'c': c, 'w': 64.0, 'h': 42.0}, widget.tema, _roda.value, MediaQuery.devicePixelRatioOf(context)))))),
      const SizedBox(height: 16), SizedBox(height: 40, width: double.infinity, child: CustomPaint(painter: _Gelombang(gelombang.toList(), rekam ? merah : const Color(0xFF8A5A3B)))), const SizedBox(height: 8), Text(rekam ? 'Merekam, ${lamaSuara(detik)} dari 1.00' : file == null ? 'Belum ada rekaman' : lamaSuara(detik), style: tebal.copyWith(color: const Color(0xFF3A2A22), fontFeatures: const [FontFeature.tabularFigures()])),
    ]))), isi: [Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (file != null && !rekam) ...[IconButton.filledTonal(onPressed: dengar, tooltip: putar ? 'Berhenti' : 'Dengarkan', iconSize: 28, padding: const EdgeInsets.all(14), icon: Icon(putar ? Icons.stop_rounded : Icons.play_arrow_rounded)), const SizedBox(width: 20)],
        Semantics(button: true, label: rekam ? 'Selesai merekam' : file == null ? 'Mulai merekam' : 'Rekam ulang', child: GestureDetector(onTap: rekam ? selesai : mulai, child: Container(width: 72, height: 72, padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: w.garis, width: 3)), child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: w.utama), child: Icon(rekam ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 30))))),
      ]), const SizedBox(height: 16), TextField(controller: nama, maxLength: 26, decoration: const InputDecoration(counterText: '', labelText: 'Tulisan di kaset'), onChanged: (_) => setState(() {})), const SizedBox(height: 12), _DeretWarna(widget.tema, const ['a', 'b', 'd', '#e8743a', '#1b6ea3', '#2f7a57', '#8a4f9e', '#1f1d24'], c, (x) => setState(() => c = x)),
      if (L.isNotEmpty && !rekam) ...[const SizedBox(height: 16), const Text('Rekaman sebelumnya', style: tebal), for (final d in L) Baris(ikon: Icons.graphic_eq_rounded, judulnya: d.s('nama').isEmpty ? 'Rekaman' : d.s('nama'), ket: '${lamaSuara(d.i('dur'))}, ${tglPendek(d.s('waktu').substring(0, 10))}', onTap: () => setState(() { file = d.s('a'); detik = d.i('dur'); nama.text = d.s('nama'); gelombang.clear(); }))]],
      tombol: Tombol(widget.dari == null ? 'Tempel kaset' : 'Pakai rekaman', file == null || rekam ? null : _pakai, penuh: true)));
  }
}
class _PelukisKaset extends CustomPainter {
  _PelukisKaset(this.it, this.t, this.v, this.dpr); final Doc it; final Tema t; final double v, dpr;
  @override
  void paint(Canvas canvas, Size size) { final s = size.width / 66; canvas..translate(size.width / 2, size.height / 2)..scale(s); lukisItem(canvas, {...it, 'x': 0, 'y': 0, 'r': 0}, Juru(t, 141.4, px: s * dpr, susun: true)); if (v > 0) rodaKaset(canvas, v); }
  @override bool shouldRepaint(_PelukisKaset o) => true;
}
class _Gelombang extends CustomPainter {
  _Gelombang(this.g, this.c); final List<int> g; final Color c;
  @override void paint(Canvas canvas, Size size) { final n = (size.width / 6).floor(), p = Paint()..color = c..strokeWidth = 3..strokeCap = StrokeCap.round, L = g.length > n ? g.sublist(g.length - n) : g; for (var i = 0; i < n; i++) { final k = i < L.length ? L[i] / 100 : 0.0, h = 2 + (size.height - 6) * sqrt(k), x = i * 6 + 3.0; canvas.drawLine(Offset(x, (size.height - h) / 2), Offset(x, (size.height + h) / 2), i < L.length ? p : (Paint()..color = c.withValues(alpha: .25)..strokeWidth = 3..strokeCap = StrokeCap.round)); } }
  @override bool shouldRepaint(_Gelombang o) => true;
}
