import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'kamera.dart';
import 'laci_hias.dart' show GambarSeni, alasTinta;
import 'seni.dart';
import 'strip.dart';
import 'studio.dart';
import 'tema.dart';

/// Membuka photobooth. Jawabannya benda strip bila dibuka dari perancang buku dan strip itu dipilih untuk ditempel.
Future<Doc?> bukaPhotobooth(BuildContext c, {String trip = '', Tema? tema, bool tempel = false}) async { await seni.muat(); if (!c.mounted) return null; return Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => Photobooth(trip: trip, tema: tema?.id, tempel: tempel))); }

/// Tulisan bawaan di kaki strip: kota hari ini, tujuan, atau nama liburannya.
String judulStrip(String trip) { final t = db.docs[trip]; if (t == null) return 'Photobooth'; final k = [for (final f in db.foto(trip)) if (f.s('waktu').startsWith(hariIni) && namaKota(f).isNotEmpty) namaKota(f)]; return k.isNotEmpty ? k.last : t.s('tujuan').isNotEmpty ? t.s('tujuan').split(',').first : t.s('nama'); }

class Photobooth extends StatefulWidget {
  /// [ulang] mengambil ulang satu foto saja dan mengembalikan kuncinya di 'f'.
  const Photobooth({super.key, this.trip = '', this.tema, this.tempel = false, this.ulang, this.ke = 0}); final String trip; final String? tema; final bool tempel; final Doc? ulang; final int ke;
  @override State<Photobooth> createState() => PhotoboothState();
}
class PhotoboothState extends State<Photobooth> with PakaiLensa, SingleTickerProviderStateMixin {
  static const detikNya = [3, 5, 10];
  late String bentuk, tema; late int detik; bool lampu = false, jalan = false, kilat = false, olah = false; int hitung = 0, ke = 0, _putaran = 0; List<Doc> prop = []; final jepretan = <String>[]; Doc? jadi;
  late final _cetak = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  BentukStrip get b => bentukStrip.firstWhere((x) => x.id == bentuk, orElse: () => bentukStrip.first);
  bool get satu => widget.ulang != null;
  @override
  void initState() {
    super.initState(); final l = db.lokal.m('booth'); bentuk = widget.ulang?.s('bentuk') ?? (l.s('bentuk').isEmpty ? 'strip4' : l.s('bentuk')); tema = widget.ulang?.s('tema') ?? widget.tema ?? (l.s('tema').isEmpty ? 't1' : l.s('tema')); detik = detikNya.contains(l.i('detik')) ? l.i('detik') : 3; bukaLensa();
  }
  @override
  void dispose() { _putaran++; if (lampu) unawaited(Asli.terang(false)); layarMenyala(false); _cetak.dispose(); tutupLensa(); super.dispose(); }
  void _ingat() => unawaited(db.setelLokal({'booth': {'bentuk': bentuk, 'tema': tema, 'detik': detik}}));
  @override
  void keLatar() => berhenti();
  void berhenti() { _putaran++; layarMenyala(false); if (mounted) setState(() { jalan = false; hitung = 0; kilat = false; }); }

  /// Hitung mundur, layar berkedip, lalu jepret, sampai semua bingkai terisi.
  Future<void> mulai() async {
    if (jalan || !lensa.siap) return; final n = ++_putaran, jml = satu ? 1 : b.foto.length; HapticFeedback.mediumImpact(); layarMenyala(true); setState(() { jalan = true; ke = 0; jepretan.clear(); }); final tunggu = <Future<String>>[];
    try {
      for (var i = 0; i < jml; i++) {
        setState(() => ke = i); for (var d = detik; d > 0; d--) { setState(() => hitung = d); Asli.bunyi('hitung'); HapticFeedback.selectionClick(); await Future<void>.delayed(const Duration(seconds: 1)); if (!mounted || n != _putaran) return; }
        setState(() { hitung = 0; kilat = true; }); Asli.bunyi('jepret'); HapticFeedback.heavyImpact(); final cermin = lensa.depan, f = await lensa.jepret(); if (!mounted || n != _putaran) return; final x = rapikanJepretan(f, cermin: cermin, awalan: 'booth').whenComplete(() => lensa.bereskan(f)); tunggu.add(x);
        setState(() => kilat = false); unawaited(x.then((s) { if (mounted && n == _putaran) setState(() => jepretan.add('b:$s')); }, onError: (_) {})); await Future<void>.delayed(Duration(milliseconds: i == jml - 1 ? 250 : 700)); if (!mounted || n != _putaran) return;
      }
      final F = [for (final s in await Future.wait(tunggu)) 'b:$s']; if (!mounted || n != _putaran) return; layarMenyala(false); if (satu) { Navigator.pop(context, <String, dynamic>{'f': F.first}); return; } await _jadikan(F, [for (var i = 0; i < jml; i++) for (final p in prop) {...p, 'i': i}]);
    } catch (e) { debugPrint('booth: $e'); berhenti(); pesan('Kameranya berhenti. Coba lagi.'); }
  }
  Future<void> _galeri() async { berhenti(); final f = await pilihFotoBanyak(context, widget.trip, satu ? 1 : b.foto.length, jdl: satu ? 'Ganti foto' : 'Pilih ${b.foto.length} foto'); if (f == null || !mounted) return; if (satu) return Navigator.pop(context, <String, dynamic>{'f': f.first}); await _jadikan([for (var i = 0; i < b.foto.length; i++) f[i % f.length]], const []); }

  /// Strip langsung tersimpan di laci, lalu dicetak di layar dan dibuka untuk dihias.
  Future<void> _jadikan(List<String> F, List<Doc> P) async {
    setState(() { jalan = false; olah = true; }); unawaited(lensa.tidur()); if (lampu) { lampu = false; unawaited(Asli.terang(false)); }
    try {
      var s = await cetakStrip({'k': 'strip', 'trip': widget.trip, 'tgl': hariIni, 'waktu': iso(DateTime.now()), 'bentuk': bentuk, 'tema': tema, 'filter': 'asli', 'foto': [for (final f in F) {'f': f}], 'prop': P, 'judul': judulStrip(widget.trip)}); final id = await db.put(s); s = db.get(id)!; _ingat(); if (!mounted) return;
      setState(() { jadi = s; olah = false; }); Asli.bunyi('cetak'); if (context.tenang) { _cetak.value = 1; } else { await _cetak.forward(from: 0); } await Future<void>.delayed(const Duration(milliseconds: 500)); if (!mounted) return;
      final h = await Navigator.push<Doc>(context, MaterialPageRoute(builder: (_) => EditStrip(id, tempel: widget.tempel))); if (!mounted) return; if (h != null && h.b('ulang')) { setState(() { jadi = null; jepretan.clear(); ke = 0; }); await lensa.buka(); return; } Navigator.pop(context, h);
    } catch (e) { debugPrint('strip: $e'); if (!mounted) return; setState(() { olah = false; jadi = null; }); pesan('Stripnya belum bisa dibuat. Coba lagi.'); unawaited(lensa.buka()); }
  }

  Future<void> _bentuk() async { final x = await lembar<String>(context, 'Bentuk cetakan', (c) => [SizedBox(height: 190, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (final x in bentukStrip) Expanded(flex: x.w > 60 ? 5 : 3, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Tekan(label: x.nama, onTap: () => Navigator.pop(c, x.id), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [Flexible(child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border.all(color: x.id == bentuk ? c.w.aksen : c.w.garis, width: x.id == bentuk ? 2 : 1)), child: StripMini({'bentuk': x.id, 'tema': tema, 'judul': judulStrip(widget.trip), 'tgl': hariIni, 'foto': [for (var i = 0; i < 6; i++) {'f': 'ad:pose${const [1, 2, 3, 4, 2, 1][i]}'}]}))), const SizedBox(height: 8), FittedBox(child: Text(x.nama, style: TextStyle(fontSize: 13, color: x.id == bentuk ? c.w.aksen : c.w.redup)))]))))]))]); if (x != null) { setState(() => bentuk = x); _ingat(); } }
  Future<void> _bingkai() async { final x = await showModalBottomSheet<String>(context: context, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SizedBox(height: MediaQuery.sizeOf(c).height * .72, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('Bingkai strip', style: judul(24, c.w.ink))), Expanded(child: KisiBingkai({'bentuk': bentuk, 'tema': tema, 'tgl': hariIni, 'judul': judulStrip(widget.trip)}, pilih: (id) => Navigator.pop(c, id)))]))); if (x != null) { setState(() => tema = x); _ingat(); } }
  Future<void> _prop() => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, barrierColor: Colors.transparent, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 4), child: Text('Properti', style: judul(24, c.w.ink))), Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('Geser di layar kamera sampai pas di wajah. Bisa diatur lagi setelah fotonya jadi.', style: TextStyle(color: c.w.redup, height: 1.4))), DeretProp(aktif: {for (final p in prop) p.s('n')}, pilih: (n) { setState(() => prop = prop.any((p) => p['n'] == n) ? [for (final p in prop) if (p['n'] != n) p] : [...prop, propBaru(n, 0)]); set(() {}); }), const SizedBox(height: 16)]))));

  @override
  Widget build(BuildContext context) {
    final terang = lampu && jadi == null && !olah, latar = terang ? const Color(0xFFFFFBF4) : gelap, tinta = terang ? const Color(0xFF231519) : Colors.white, redup = tinta.withValues(alpha: .7), n = satu ? 1 : b.foto.length, r = b.foto[satu ? widget.ke.clamp(0, b.foto.length - 1) : 0], rasio = r.width / r.height;
    Widget ikon(IconData i, String t, VoidCallback? f, {bool aktif = false}) => IconButton(onPressed: f, tooltip: t, icon: Icon(i, size: 22), color: aktif ? (terang ? merah : emas) : tinta, disabledColor: tinta.withValues(alpha: .35));
    Widget pilihan(IconData i, String t, VoidCallback f) => Expanded(child: Tekan(label: t, onTap: jalan ? null : f, child: Opacity(opacity: jalan ? .35 : 1, child: SizedBox(height: 56, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, color: tinta, size: 22), const SizedBox(height: 4), FittedBox(child: Text(t, style: TextStyle(color: redup, fontSize: 13)))])))));
    return PopScope(canPop: !jalan && !olah, onPopInvokedWithResult: (d, _) { if (!d && jalan) berhenti(); }, child: AnnotatedRegion<SystemUiOverlayStyle>(value: terang ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light, child: Scaffold(backgroundColor: latar, body: Stack(children: [
      SafeArea(child: jadi != null || olah ? _Pencetak(jadi, _cetak) : Column(children: [
        SizedBox(height: 56, child: Row(children: [const SizedBox(width: 4), ikon(Icons.close_rounded, jalan ? 'Berhenti' : 'Tutup', () => jalan ? berhenti() : Navigator.pop(context)), Expanded(child: Text(satu ? 'Ulang satu foto' : 'Photobooth', style: judul(20, tinta))), ikon(lampu ? Icons.wb_sunny_rounded : Icons.wb_sunny_outlined, 'Layar jadi lampu', () { setState(() => lampu = !lampu); unawaited(Asli.terang(lampu)); }, aktif: lampu), ListenableBuilder(listenable: lensa, builder: (_, _) => ikon(Icons.cameraswitch_outlined, 'Tukar kamera', jalan || !lensa.bisaTukar ? null : () => lensa.buka(depan: !lensa.depan))), if (!satu) ikon(Icons.inventory_2_outlined, 'Laci strip', jalan ? null : () async { unawaited(lensa.tidur()); final x = await Navigator.push<Doc>(context, MaterialPageRoute(builder: (_) => LaciStrip(trip: widget.trip, tempel: widget.tempel))); if (!context.mounted) return; if (x != null) { Navigator.pop(context, x); } else { unawaited(lensa.buka()); } }), const SizedBox(width: 4)])),
        Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 8), child: LayoutBuilder(builder: (context, k) {
          // Jendela kamera duduk di dalam bingkai strip yang sedang dipilih
          const p = 14.0, kaki = 60.0; final l = min(k.maxWidth - 2 * p, max(80.0, k.maxHeight - p - kaki) * rasio), t = l / rasio; return Center(child: SizedBox(width: l + 2 * p, height: t + p + kaki, child: CustomPaint(painter: _BingkaiBooth(temaBuku(tema), satu ? '' : judulStrip(widget.trip), kaki), child: Padding(padding: const EdgeInsets.fromLTRB(p, p, p, kaki), child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5)), child: Padding(padding: const EdgeInsets.all(5), child: ClipRRect(borderRadius: BorderRadius.circular(2), child: Stack(fit: StackFit.expand, children: [
            PropDiFoto(prop: prop, ubah: jalan ? null : (x) => setState(() => prop = x), child: JendelaLensa(lensa, ganti: _galeri)),
            if (hitung > 0) IgnorePointer(child: Center(child: TweenAnimationBuilder<double>(key: ValueKey((ke, hitung)), tween: Tween(begin: context.tenang ? 1 : 1.35, end: 1), duration: const Duration(milliseconds: 320), curve: kurva, builder: (_, v, a) => Transform.scale(scale: v, child: a), child: Semantics(liveRegion: true, child: Text('$hitung', style: judul(132, Colors.white).copyWith(height: 1, shadows: const [Shadow(color: Color(0x99000000), blurRadius: 24)])))))),
          ])))))))); }))),
        SizedBox(height: 44, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < n; i++) AnimatedContainer(duration: Duration(milliseconds: context.tenang ? 0 : 200), curve: kurva, width: 30, height: 30, margin: const EdgeInsets.symmetric(horizontal: 4), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: tinta.withValues(alpha: .1), borderRadius: BorderRadius.circular(6), border: Border.all(color: jalan && i == ke ? (terang ? merah : emas) : tinta.withValues(alpha: .3), width: jalan && i == ke ? 2 : 1)), child: i < jepretan.length ? Image.file(berkasBukuNya(jepretan[i].substring(2)), fit: BoxFit.cover, cacheWidth: 120, errorBuilder: (_, _, _) => Icon(Icons.check_rounded, size: 16, color: tinta)) : null)])),
        const SizedBox(height: 4), if (!satu) Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [pilihan(Icons.view_agenda_outlined, b.nama, _bentuk), pilihan(Icons.palette_outlined, 'Bingkai', _bingkai), pilihan(Icons.theater_comedy_outlined, 'Properti', _prop), pilihan(Icons.photo_library_outlined, 'Galeri', _galeri)])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: Row(children: [
          Expanded(child: Semantics(label: 'Hitungan mundur', child: Row(children: [for (final d in detikNya) Expanded(child: Semantics(button: true, selected: d == detik, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: jalan ? null : () { HapticFeedback.selectionClick(); setState(() => detik = d); _ingat(); }, child: SizedBox(height: 56, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('$d', style: tebal.copyWith(fontSize: 18, color: d == detik ? (terang ? merah : emas) : redup)), Text('detik', style: TextStyle(fontSize: 12, color: redup))]))))))))]))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: ListenableBuilder(listenable: lensa, builder: (_, _) => Semantics(button: true, label: jalan ? 'Berhenti' : 'Mulai berfoto', child: GestureDetector(onTap: jalan ? berhenti : lensa.siap ? mulai : null, child: AnimatedOpacity(opacity: lensa.siap ? 1 : .4, duration: const Duration(milliseconds: 160), child: Container(width: 76, height: 76, padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: terang ? merah : emas, width: 3)), child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: terang ? merah : emas), child: Icon(jalan ? Icons.stop_rounded : Icons.photo_camera_rounded, color: terang ? Colors.white : const Color(0xFF3A2206), size: 30)))))))),
          Expanded(child: Text(satu ? 'Satu jepretan' : jalan ? 'Foto ${ke + 1} dari $n' : '$n jepretan', textAlign: TextAlign.center, style: TextStyle(color: redup, height: 1.3))),
        ])),
      ])),
      if (kilat) const Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white))),
    ]))));
  }
}

/// Bingkai strip di sekeliling jendela kamera, dengan motif dan huruf dari temanya.
class _BingkaiBooth extends CustomPainter {
  _BingkaiBooth(this.t, this.judul, this.kaki); final Tema t; final String judul; final double kaki;
  @override
  void paint(Canvas canvas, Size size) {
    final z = t.selotip.first, a = warnaHex(z[0]), r = Offset.zero & size, q = t.k['q']!, ink = t.k['i']!, m = catMotif(a, warnaHex(z[1]), z.length > 2 ? z[2] : 'polos', redup: .6, skala: 1.9); canvas.save(); canvas.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(6))); canvas.drawRect(r, Paint()..color = a);
    if (m != null) { canvas.save(); final k = size.width / 60; canvas.scale(k); canvas.drawRect(Offset.zero & size / k, m); canvas.restore(); } canvas.restore(); final p = Rect.fromLTRB(size.width * .14, size.height - kaki + 10, size.width * .86, size.height - 10); if (judul.isEmpty) return; canvas.drawRRect(RRect.fromRectAndRadius(p, const Radius.circular(6)), Paint()..color = q);
    final f = t.hurufJudul, u = pasHuruf(judul, f, p.width - 24, 24 * seni.ukur(f)), gelapQ = gelapkah(q); tulis(canvas, p.center.dx, p.center.dy + u * .34, judul, f, u, !gelapQ && ink.computeLuminance() > .5 ? const Color(0xFF4A2430) : gelapQ && gelapkah(ink) ? Colors.white : ink);
  }
  @override bool shouldRepaint(_BingkaiBooth o) => o.t.id != t.id || o.judul != judul;
}

/// Strip keluar pelan dari celah mesin.
class _Pencetak extends StatelessWidget {
  const _Pencetak(this.s, this.a); final Doc? s; final Animation<double> a;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
    final d = s, b = d == null ? bentukStrip.first : bentukNya(d), l = min(k.maxWidth * (b.w > 60 ? .66 : .42), (k.maxHeight - 190) * b.w / b.h), t = l * b.h / b.w; return Column(children: [
      const SizedBox(height: 60), Text(d == null ? 'Menyiapkan stripnya' : 'Mencetak', style: judul(24, Colors.white)), const SizedBox(height: 28), Container(width: l + 56, height: 14, decoration: BoxDecoration(color: const Color(0xFF120208), borderRadius: BorderRadius.circular(7), border: Border.all(color: const Color(0x33FFFFFF)))),
      Expanded(child: ClipRect(child: AnimatedBuilder(animation: a, builder: (_, anak) { final n = a.value * 14, f = n.floor(), v = a.value >= 1 ? 1.0 : (f + Curves.easeOut.transform((n - f).clamp(0, 1))) / 14; return Align(alignment: Alignment.topCenter, child: Transform.translate(offset: Offset(0, -t * (1 - v)), child: anak)); }, child: d == null ? const Padding(padding: EdgeInsets.only(top: 40), child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5, color: emas))) : SizedBox(width: l, height: t, child: StripMini(d))))),
    ]); });
}

/// Properti di atas sebuah foto: satu jari menggeser, dua jari memutar dan membesarkan.
class PropDiFoto extends StatefulWidget { const PropDiFoto({super.key, required this.prop, required this.child, this.ubah, this.geser}); final List<Doc> prop; final Widget child; final void Function(List<Doc> prop)? ubah; /// Menggeser fotonya sendiri bila jarinya tidak mengenai properti.
  final void Function(Offset d, double skala, bool mulai)? geser; @override State<PropDiFoto> createState() => PropDiFotoState(); }
class PropDiFotoState extends State<PropDiFoto> {
  int? pilih; Doc? _awal; Offset _p0 = Offset.zero; Size _z = Size.zero; Rect get _r => Offset.zero & _z;
  Offset get _hapus => kotakProp(widget.prop[pilih!], _r).topLeft;
  int? _di(Offset p) { for (var i = widget.prop.length - 1; i >= 0; i--) { if (kotakProp(widget.prop[i], _r).inflate(6).contains(p)) return i; } return null; }
  void _ganti(int i, Doc d) => widget.ubah?.call([for (final (n, x) in widget.prop.indexed) n == i ? d : x]);
  @override
  void didUpdateWidget(PropDiFoto oldWidget) { super.didUpdateWidget(oldWidget); if (widget.prop.length > oldWidget.prop.length) pilih = widget.prop.length - 1; if (pilih != null && pilih! >= widget.prop.length) pilih = null; if (widget.ubah == null) pilih = null; }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, k) { _z = k.biggest; return GestureDetector(behavior: HitTestBehavior.opaque, onTapUp: widget.ubah == null ? null : (d) { final p = d.localPosition; if (pilih != null && (_hapus - p).distance < 24) { HapticFeedback.mediumImpact(); final n = pilih!; setState(() => pilih = null); widget.ubah!([for (final (i, x) in widget.prop.indexed) if (i != n) x]); return; } HapticFeedback.selectionClick(); setState(() => pilih = _di(p)); },
    onScaleStart: widget.ubah == null ? null : (d) { final i = _di(d.localFocalPoint) ?? (d.pointerCount > 1 ? pilih : null); _p0 = d.localFocalPoint; _awal = i == null ? null : widget.prop[i]; if (i != pilih) setState(() => pilih = i); if (i == null) widget.geser?.call(Offset.zero, 1, true); },
    onScaleUpdate: widget.ubah == null ? null : (d) { final a = _awal, i = pilih, g = d.localFocalPoint - _p0; if (a == null || i == null) { widget.geser?.call(Offset(g.dx / _z.width, g.dy / _z.height), d.scale, false); return; } _ganti(i, {...a, 'x': (a.n('x') + g.dx / _z.width).clamp(-.1, 1.1), 'y': (a.n('y') + g.dy / _z.height).clamp(-.1, 1.1), if (d.pointerCount > 1) ...{'w': (a.n('w') * d.scale).clamp(.08, 1.6), 'r': a.n('r') + d.rotation * 180 / pi}}); },
    child: Stack(fit: StackFit.expand, children: [widget.child, IgnorePointer(child: CustomPaint(painter: _PelukisProp(widget.prop, pilih, context.w.utama)))])); });
}
class _PelukisProp extends CustomPainter {
  _PelukisProp(this.p, this.pilih, this.warna); final List<Doc> p; final int? pilih; final Color warna;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size; canvas.save(); canvas.clipRect(r); for (final x in p) { lukisProp(canvas, x, r); } canvas.restore(); if (pilih == null || pilih! >= p.length) return; final k = kotakProp(p[pilih!], r); canvas..drawRect(k, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xCCFFFFFF))..drawRect(k, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = warna)..drawCircle(k.topLeft, 13, Paint()..color = Colors.white);
    final s = Paint()..color = warna..strokeWidth = 2..strokeCap = StrokeCap.round, o = k.topLeft; canvas..drawLine(o - const Offset(4, 4), o + const Offset(4, 4), s)..drawLine(o + const Offset(-4, 4), o + const Offset(4, -4), s);
  }
  @override bool shouldRepaint(_PelukisProp o) => !identical(o.p, p) || o.pilih != pilih;
}
class DeretProp extends StatelessWidget {
  /// Jenisnya sudah terlihat dari gambarnya: 'Kacamata hati' cukup ditulis 'Hati'.
  static String _singkat(String n) { final x = n.replaceFirst(RegExp(r'^(Kacamata|Mahkota|Balon kata) '), ''); return x[0].toUpperCase() + x.substring(1); }
  const DeretProp({super.key, required this.pilih, this.aktif = const {}}); final void Function(String n) pilih; final Set<String> aktif;
  @override
  Widget build(BuildContext context) { final w = context.w, K = seni.laci('prop'); return SizedBox(height: 104, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [for (final e in K.entries) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Semantics(selected: aktif.contains(e.key), child: Tekan(label: '${(e.value as List)[0]}', onTap: () { HapticFeedback.selectionClick(); pilih(e.key); }, child: SizedBox(width: 80, child: Column(children: [Container(width: 72, height: 72, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: alasTinta(context, true) ?? w.kartu, borderRadius: BorderRadius.circular(12), border: Border.all(color: aktif.contains(e.key) ? w.aksen : w.garis, width: aktif.contains(e.key) ? 2 : 1)), child: GambarSeni('prop', e.key)), const SizedBox(height: 4), MediaQuery.withClampedTextScaling(maxScaleFactor: 1.1, child: Text(_singkat('${(e.value as List)[0]}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: w.redup)))])))))])); }
}
/// Semua bingkai strip, satu untuk tiap tema.
class KisiBingkai extends StatelessWidget {
  const KisiBingkai(this.s, {super.key, required this.pilih}); final Doc s; final void Function(String id) pilih;
  @override
  Widget build(BuildContext context) { final w = context.w, T = [...seni.tema, for (final d in db.all('tema')) temaBuku('u:${d['id']}')], b = bentukNya(s), ada = s.l<Object>('foto').isNotEmpty; return GridView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: b.w > 60 ? 130 : 96, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: b.w / (b.h + (b.w > 60 ? 22 : 16))), itemCount: T.length, itemBuilder: (_, i) { final ya = T[i].id == s['tema']; return Tekan(label: 'Bingkai ${T[i].nama}', onTap: () { HapticFeedback.selectionClick(); pilih(T[i].id); }, child: Column(children: [Expanded(child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border.all(color: ya ? w.aksen : w.garis, width: ya ? 2 : 1)), child: StripMini({...s, 'tema': T[i].id, if (!ada) 'foto': [for (var k = 0; k < 6; k++) {'f': 'ad:pose${const [1, 2, 3, 4, 2, 1][k]}'}]}))), const SizedBox(height: 4), Text(T[i].nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: ya ? w.aksen : w.redup))])); }); }
}

/// Menghias strip yang sudah jadi. Semuanya masih bisa diganti: bingkai, warna, properti, bentuk, dan fotonya.
class EditStrip extends StatefulWidget { const EditStrip(this.id, {super.key, this.tempel = false}); final String id; final bool tempel; @override State<EditStrip> createState() => EditStripState(); }
class EditStripState extends State<EditStrip> {
  late Doc s = db.get(widget.id)!; late final _judul = TextEditingController(text: s.s('judul')); int? fokus; String tab = 'bingkai'; bool ubah = false, sibuk = false; Doc? _g0;
  BentukStrip get b => bentukNya(s);
  @override void dispose() { _judul.dispose(); super.dispose(); }
  void atur(Doc d) => setState(() { s = {...s, ...d}; ubah = true; });
  void _foto(int i, Doc d) { final F = [for (var k = 0; k < max(s.l<Object>('foto').length, b.foto.length); k++) (fotoStrip(s, k)..remove('fl'))]; F[i] = {...F[i], ...d}; atur({'foto': F}); }
  Future<Doc> _simpan() async { if (ubah) { s = await cetakStrip(s); await db.put(s, widget.id); ubah = false; } if (s['salin'] != s['file'] || s['galeri'] == null) { if (await keGaleri(berkasBukuNya(s.s('file')), nama: 'Strip ${s.s('judul')}')) { s = {...s, 'galeri': true, 'salin': s['file']}; await db.put(s, widget.id); } } return s; }
  Future<void> _selesai([Doc? hasil]) async { if (sibuk) return; setState(() => sibuk = true); final baru = ubah || s['galeri'] == null; try { if (ubah) s = {...s}..remove('salin'); final x = await _simpan(); if (!mounted) return; if (!widget.tempel && baru) pesan(x['galeri'] == true ? 'Strip tersimpan di laci dan di galeri' : 'Strip tersimpan di laci'); Navigator.pop(context, hasil ?? (widget.tempel ? bendaStrip(x) : null)); } catch (e) { debugPrint('strip: $e'); if (mounted) setState(() => sibuk = false); pesan('Belum bisa disimpan. Periksa sisa memori HP.'); } }
  Future<void> _bentuk(String id) async { final n = bentukStrip.firstWhere((x) => x.id == id).foto.length, F = [for (var i = 0; i < s.l<Object>('foto').length; i++) (fotoStrip(s, i)..remove('fl'))]; if (F.isEmpty) return; final m = F.length; while (F.length < n) { F.add({...F[F.length % m]}); } atur({'bentuk': id, 'foto': F}); }
  Future<void> _menu() async {
    final x = await lembar<String>(context, 'Strip ini', (c) => [Grup([Baris(ikon: Icons.ios_share, judulnya: 'Bagikan', onTap: () => Navigator.pop(c, 'bagi')), Baris(ikon: Icons.download_rounded, judulnya: 'Simpan ke galeri', onTap: () => Navigator.pop(c, 'galeri')), Baris(ikon: Icons.movie_creation_outlined, judulnya: 'Jadikan video', ket: 'Semua jepretan bergantian cepat', onTap: () => Navigator.pop(c, 'video')), Baris(ikon: Icons.photo_camera_outlined, judulnya: 'Ulang semua foto', onTap: () => Navigator.pop(c, 'ulang')), Baris(ikon: Icons.delete_outline_rounded, judulnya: 'Hapus strip', onTap: () => Navigator.pop(c, 'hapus'))])]); if (x == null || !mounted) return;
    if (x == 'hapus') { final d = db.get(widget.id)!; await db.buang([widget.id]); if (mounted) Navigator.pop(context); pesan('Strip dihapus', urung: () => db.put(d, widget.id)); return; }
    if (x == 'ulang') return _selesai(<String, dynamic>{'ulang': true}); setState(() => sibuk = true);
    try { if (ubah) { s = await cetakStrip(s); await db.put(s, widget.id); ubah = false; } final f = berkasBukuNya(s.s('file')); if (x == 'bagi') await bagikanBerkas([f]); if (x == 'galeri') { await simpanKeGaleri([f], nama: 'Strip ${s.s('judul')}'); } if (x == 'video') { layarMenyala(true); final v = await stripBergerak(s, await folderSementara('strip')); if (mounted) { setState(() => sibuk = false); await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HasilVideo(v, nama: 'Strip bergerak'))); } } } catch (e) { debugPrint('strip: $e'); pesan('Belum berhasil. Coba sekali lagi.'); } finally { layarMenyala(false); if (mounted) setState(() => sibuk = false); }
  }
  Future<void> _ulang(bool galeri) async { final i = fokus!; String? f; if (galeri) { f = (await pilihFotoBanyak(context, s.s('trip'), 1, jdl: 'Ganti foto'))?.firstOrNull; } else { f = (await Navigator.push<Doc>(context, MaterialPageRoute(builder: (_) => Photobooth(trip: s.s('trip'), ulang: s, ke: i))))?.s('f'); } if (f != null && f.isNotEmpty && mounted) _foto(i, {'f': f, 'z': null, 'px': null, 'py': null}); }

  @override
  Widget build(BuildContext context) {
    final w = context.w, i = fokus, huruf = max(1.0, MediaQuery.textScalerOf(context).scale(12) / 12); return PopScope(canPop: false, onPopInvokedWithResult: (d, _) { if (d || sibuk) return; if (fokus != null) return setState(() => fokus = null); _selesai(widget.tempel ? <String, dynamic>{} : null); }, child: Scaffold(backgroundColor: w.tint, appBar: AppBar(backgroundColor: w.tint, title: Text(i == null ? 'Strip foto' : 'Foto ${i + 1}'), actions: [if (i == null) IconButton(onPressed: sibuk ? null : _menu, icon: const Icon(Icons.more_vert_rounded), tooltip: 'Pilihan strip') else TextButton(onPressed: () => setState(() => fokus = null), child: Text('Selesai', style: tebal.copyWith(color: w.aksen))), const SizedBox(width: 8)]), body: Column(children: [
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 12), child: Center(child: AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 240), switchInCurve: kurva, child: i == null
        ? AspectRatio(key: const ValueKey('utuh'), aspectRatio: b.w / b.h, child: LayoutBuilder(builder: (c, k) => Semantics(label: 'Strip. Ketuk sebuah foto untuk menghiasnya', child: GestureDetector(onTapUp: (d) { final p = d.localPosition * (b.w / k.maxWidth), n = b.foto.indexWhere((r) => r.inflate(1).contains(p)); if (n >= 0) { HapticFeedback.selectionClick(); setState(() => fokus = n); } }, child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 18, offset: Offset(0, 6))]), child: StripMini(s))))))
        : AspectRatio(key: ValueKey(i), aspectRatio: b.foto[i].width / b.foto[i].height, child: Container(color: Colors.white, padding: const EdgeInsets.all(6), child: PropDiFoto(prop: propStrip(s, i), ubah: (x) => atur({'prop': [for (final p in s.ld('prop')) if (p.i('i') != i) p, for (final p in x) {...p, 'i': i}]}), geser: (d, z, mulai) { if (mulai) { _g0 = fotoStrip(s, i); return; } final a = _g0; if (a == null) return; final z1 = (max(1, a.n('z')) * z).clamp(1.0, 4.0), l = _luang(a, i, z1.toDouble()); _foto(i, {'z': z1, 'px': l.dx < .01 ? 0 : (a.n('px') - d.dx / l.dx).clamp(-1, 1), 'py': l.dy < .01 ? 0 : (a.n('py') - d.dy / l.dy).clamp(-1, 1)}); }, child: CustomPaint(painter: _PelukisFoto(fotoStrip(s, i), temaBuku(s.s('tema')), MediaQuery.devicePixelRatioOf(context)))))))))),
      if (i == null) Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('Ketuk foto untuk menghias atau mengulangnya', textAlign: TextAlign.center, style: TextStyle(color: w.redup, fontSize: 14))),
      ColoredBox(color: w.bg, child: Column(children: [
        if (i != null) ...[Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Row(children: [Expanded(child: Tombol('Ulang foto', () => _ulang(false), gaya: Gaya.lembut, ikon: Icons.photo_camera_outlined, penuh: true)), const SizedBox(width: 8), Expanded(child: Tombol('Ganti foto', () => _ulang(true), gaya: Gaya.lembut, ikon: Icons.photo_library_outlined, penuh: true))])), DeretProp(pilih: (n) => atur({'prop': [...s.ld('prop'), propBaru(n, i)]})), Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Text('Geser dengan satu jari. Dua jari memutar dan membesarkan.', style: TextStyle(color: w.redup, fontSize: 13)))]
        else ...[DeretTab(const {'bingkai': 'Bingkai', 'warna': 'Warna', 'bentuk': 'Bentuk', 'tulis': 'Tulisan'}, tab, (x) => setState(() => tab = x)), SizedBox(height: 124 + 32 * huruf, child: switch (tab) {
          'warna' => ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), itemCount: seni.filter.length, itemBuilder: (_, n) { final f = seni.filter[n], ya = f.$1 == (s.s('filter').isEmpty ? 'asli' : s.s('filter')); return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Tekan(label: f.$2, onTap: () { HapticFeedback.selectionClick(); atur({'filter': f.$1}); }, child: Column(children: [Container(width: 80, height: 80, clipBehavior: Clip.antiAlias, foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: ya ? w.aksen : w.garis, width: ya ? 2 : 1)), decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)), child: CustomPaint(size: const Size(80, 80), painter: _PelukisFoto({...fotoStrip(s, 0), 'fl': f.$1}, seni.tema.first, 2))), const SizedBox(height: 4), Text(f.$2, style: TextStyle(fontSize: 12, color: ya ? w.aksen : w.redup))]))); }),
          'bentuk' => ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), children: [for (final x in bentukStrip) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Tekan(label: x.nama, onTap: () { HapticFeedback.selectionClick(); _bentuk(x.id); }, child: Column(children: [Expanded(child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border.all(color: x.id == b.id ? w.aksen : w.garis, width: x.id == b.id ? 2 : 1)), child: StripMini({...s, 'bentuk': x.id, 'foto': [for (var n = 0; n < 6; n++) (fotoStrip(s, n % max(1, s.l<Object>('foto').length))..remove('fl'))]}))), const SizedBox(height: 4), Text(x.nama, style: TextStyle(fontSize: 12, color: x.id == b.id ? w.aksen : w.redup))])))]),
          'tulis' => ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), children: [TextField(controller: _judul, maxLength: 28, decoration: const InputDecoration(counterText: '', hintText: 'Tulisan di kaki strip'), onChanged: (x) => atur({'judul': x.trim()})), const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [Cip('Tanggal', () => atur({'tgl': s.s('tgl').isEmpty ? (s.s('waktu').length >= 10 ? s.s('waktu').substring(0, 10) : hariIni) : ''}), aktif: s.s('tgl').isNotEmpty), Cip('Stiker hiasan', () => atur({'hias': s['hias'] == false}), aktif: s['hias'] != false)])]),
          _ => () { final T = [...seni.tema, for (final d in db.all('tema')) temaBuku('u:${d['id']}')]; return ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), itemCount: T.length, itemBuilder: (_, n) { final t = T[n], ya = t.id == s['tema']; return Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Tekan(label: 'Bingkai ${t.nama}', onTap: () { HapticFeedback.selectionClick(); atur({'tema': t.id}); }, child: Column(children: [Expanded(child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border.all(color: ya ? w.aksen : w.garis, width: ya ? 2 : 1)), child: StripMini({...s, 'tema': t.id}))), const SizedBox(height: 4), SizedBox(width: 68 * huruf, height: 32 * huruf, child: Text(t.nama, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.3, color: ya ? w.aksen : w.redup)))]))); }); }(),
        })],
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), child: Row(children: [if (!widget.tempel) ...[Expanded(child: Tombol('Bagikan', sibuk ? null : () async { setState(() => sibuk = true); try { if (ubah) { s = await cetakStrip(s); await db.put(s, widget.id); ubah = false; } await bagikanBerkas([berkasBukuNya(s.s('file'))]); } finally { if (mounted) setState(() => sibuk = false); } }, gaya: Gaya.lembut, ikon: Icons.ios_share, penuh: true)), const SizedBox(width: 12)], Expanded(child: Tombol(sibuk ? 'Menyimpan' : widget.tempel ? 'Tempel di halaman' : 'Simpan', sibuk ? null : _selesai, penuh: true))]))),
      ])),
    ])));
  }
  /// Seberapa jauh foto bisa digeser, dibanding lebar dan tinggi bingkainya.
  Offset _luang(Doc f, int i, double z) { final g = laciFoto.intip(f.s('f')); if (g == null) return Offset.zero; final r = b.foto[i], s = max(r.width / g.width, r.height / g.height) * z; return Offset((g.width * s - r.width) / 2 / r.width, (g.height * s - r.height) / 2 / r.height); }
}
class _PelukisFoto extends CustomPainter {
  _PelukisFoto(this.f, this.t, this.dpr) : super(repaint: laciFoto); final Doc f; final Tema t; final double dpr;
  @override void paint(Canvas canvas, Size size) => isiFoto(canvas, f, Offset.zero & size, Juru(t, 100, px: dpr));
  @override bool shouldRepaint(_PelukisFoto o) => true;
}

/// Semua strip yang pernah dibuat, siap ditempel kapan saja.
class LaciStrip extends StatefulWidget { const LaciStrip({super.key, this.trip = '', this.tempel = false}); final String trip; final bool tempel; @override State<LaciStrip> createState() => _LaciStripState(); }
class _LaciStripState extends State<LaciStrip> {
  late bool semua = widget.trip.isEmpty || !db.all('strip').any((s) => s['trip'] == widget.trip);
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, S = [for (final s in db.all('strip')) if (semua || s['trip'] == widget.trip) s]..sort((a, b) => b.s('waktu').compareTo(a.s('waktu')));
    return Scaffold(appBar: AppBar(title: const Text('Laci strip')), body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.trip.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 12), child: Segmen(const {false: 'Liburan ini', true: 'Semua strip'}, semua, (x) => setState(() => semua = x))),
      Expanded(child: S.isEmpty ? const Padding(padding: EdgeInsets.all(20), child: Align(alignment: Alignment.topCenter, child: Kosong('Lacinya masih kosong', 'Hasil photobooth tersimpan di sini per liburan, siap ditempel di buku kapan saja.', ikon: Icons.inventory_2_outlined))) : GridView.builder(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 150, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: .56), itemCount: S.length, itemBuilder: (_, i) { final s = S[i], t = db.docs[s['trip']]; return Tekan(label: 'Strip ${s['judul']}', onTap: () async { final x = await Navigator.push<Doc>(context, MaterialPageRoute(builder: (_) => EditStrip(s.s('id'), tempel: widget.tempel))); if (x != null && x.isNotEmpty && !x.b('ulang') && context.mounted) Navigator.pop(context, x); }, child: Column(children: [Expanded(child: Center(child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x29231519), blurRadius: 10, offset: Offset(0, 3))]), child: StripMini(s)))), const SizedBox(height: 8), Text(s.s('judul'), maxLines: 1, overflow: TextOverflow.ellipsis, style: tebal.copyWith(fontSize: 14)), Text([if (semua && t != null) t.s('nama'), if (s.s('waktu').length >= 10) tglPendek(s.s('waktu').substring(0, 10))].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: w.redup))])); })),
    ]));
  });
}
