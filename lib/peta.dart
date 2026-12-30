import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'tema.dart';

double _my(double lat) { final l = lat.clamp(-80.0, 80.0) * pi / 180; return -log(tan(pi / 4 + l / 2)) * 180 / pi; }
class _Dunia { const _Dunia(this.p, this.b); final Path p; final Rect b; }
Future<List<_Dunia>>? _muat;
Future<List<_Dunia>> _dunia() => _muat ??= () async {
  final j = jsonDecode(await rootBundle.loadString('assets/data/peta.json')) as List;
  return [for (final r in j) () { final l = r as List, f = Float32List(l.length); for (var i = 0; i + 1 < l.length; i += 2) { f[i] = (l[i] as num) / 100; f[i + 1] = _my((l[i + 1] as num) / 100); } final p = Path()..addPolygon([for (var i = 0; i + 1 < f.length; i += 2) Offset(f[i], f[i + 1])], true); return _Dunia(p, p.getBounds()); }()];
}();

List<_Dunia>? _siap;
/// Peta kecil untuk halaman buku tempel. Panggil [siapkanPeta] sekali sebelum menggambar.
Future<void> siapkanPeta() async => _siap ??= await _dunia();
Offset titikPeta(num lon, num lat) => Offset(lon.toDouble(), _my(lat.toDouble()));
void lukisDaratan(Canvas k, Rect kotak, Offset pusat, double s, Color air, Color darat, Color tepi) {
  k.save(); k.clipRect(kotak); k.drawRect(kotak, Paint()..color = air); final l = Rect.fromCenter(center: pusat, width: kotak.width / s, height: kotak.height / s), i = Paint()..color = darat, g = Paint()..color = tepi..style = PaintingStyle.stroke..strokeWidth = .3 / s;
  k.translate(kotak.center.dx, kotak.center.dy); k.scale(s); k.translate(-pusat.dx, -pusat.dy); for (final x in _siap ?? const <_Dunia>[]) { if (x.b.overlaps(l) && x.b.longestSide * s > .3) { k.drawPath(x.p, i); k.drawPath(x.p, g); } } k.restore();
}

class _Pin { _Pin(this.o, this.f); Offset o; final List<Doc> f; }

/// Peta tanpa internet. gerak=false untuk pratinjau.
class Peta extends StatefulWidget {
  const Peta(this.foto, {super.key, this.gerak = true, this.rute = false, this.buka, this.pusat});
  final List<Doc> foto; final bool gerak, rute; final void Function(List<Doc>)? buka; final Doc? pusat;
  @override
  State<Peta> createState() => _PetaState();
}
class _PetaState extends State<Peta> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(seconds: 2)); Offset? c; double s = 1; Size u = Size.zero; double _s0 = 1; Offset _f0 = Offset.zero; List<_Dunia>? d;
  @override
  void initState() { super.initState(); _dunia().then((x) { if (mounted) setState(() => d = x); }); }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if (widget.rute && !context.tenang) { a.repeat(); } else { a.stop(); } }
  @override
  void didUpdateWidget(Peta o) { super.didUpdateWidget(o); if (o.foto.length != widget.foto.length && !widget.gerak) c = null; }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  Offset _w(Doc p) => Offset(p.n('lon').toDouble(), _my(p.n('lat').toDouble()));
  void _pas() {
    final t = [for (final p in widget.foto) _w(p), if (widget.pusat != null) _w(widget.pusat!)]; Rect r;
    if (t.isEmpty) { r = const Rect.fromLTRB(95, -6.5, 141, 11.5); } else { r = t.fold(Rect.fromCircle(center: t.first, radius: .01), (r, o) => r.expandToInclude(Rect.fromCircle(center: o, radius: .01))); final m = max(0.0, (widget.rute ? .7 : 9) - r.longestSide) / 2; r = r.inflate(m + r.longestSide * .12); }
    c = r.center; s = min(u.width / r.width, (u.height - 30) / r.height);
  }
  Offset _l(Offset w) => (w - c!) * s + u.center(Offset.zero);
  void _zoom(double k, [Offset? di]) => setState(() { final o = di ?? u.center(Offset.zero), w = (o - u.center(Offset.zero)) / s + c!, n = (s * k).clamp(1.0, 4000.0); s = n; c = w - (o - u.center(Offset.zero)) / s; });
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, b) {
    if (u != b.biggest || c == null) { final baru = c == null; u = b.biggest; if (baru || !widget.gerak) _pas(); }
    final w = context.w, pin = <_Pin>[], batas = (Offset.zero & u).inflate(30);
    for (final p in widget.foto) { final o = _l(_w(p)); if (!batas.contains(o)) continue; final x = pin.where((q) => (q.o - o).distance < 46).firstOrNull; x == null ? pin.add(_Pin(o, [p])) : x.f.add(p); }
    final jalur = <Offset>[]; if (widget.rute) { for (final p in widget.foto) { final o = _l(_w(p)); if (jalur.isEmpty || (jalur.last - o).distance > 8) jalur.add(o); } }
    final kotak = <Rect>[for (final p in pin) Rect.fromCenter(center: p.o, width: 46, height: 46)], label = <Widget>[];
    for (final p in pin) { final n = namaKota(p.f.last), r = Rect.fromCenter(center: p.o + const Offset(0, 35), width: n.length * 7.5 + 8, height: 18); if (n.isEmpty || kotak.any((k) => k.overlaps(r))) continue; kotak.add(r); label.add(Positioned(left: r.left, top: r.top, width: r.width, child: IgnorePointer(child: Text(n, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.visible, softWrap: false, style: tebal.copyWith(fontSize: 12.5, color: w.ink, shadows: [for (final o in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1)]) Shadow(color: w.tintBiru, offset: o, blurRadius: 2)]))))); }
    final isi = Stack(clipBehavior: Clip.hardEdge, children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _Darat(d ?? const [], c!, s, w)))),
      if (jalur.length > 1) Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _Rute(jalur, a, w.aksen)))),
      ...label,
      if (widget.pusat != null) () { final o = _l(_w(widget.pusat!)); return Positioned(left: o.dx - 9, top: o.dy - 9, child: IgnorePointer(child: Container(width: 18, height: 18, decoration: BoxDecoration(color: laut, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5)])))); }(),
      for (final p in pin) Positioned(key: ValueKey(p.f.first['id']), left: p.o.dx - 23, top: p.o.dy - 23, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: context.tenang ? 0 : 650), curve: Curves.bounceOut, builder: (_, t, ch) => Transform.translate(offset: Offset(0, -40 * (1 - t)), child: Opacity(opacity: t.clamp(0, 1), child: ch)), child: IgnorePointer(ignoring: widget.buka == null, child: Semantics(button: true, label: '${p.f.length} foto di ${namaKota(p.f.last)}', child: GestureDetector(onTap: () => widget.buka?.call(p.f), child: SizedBox(width: 46, height: 46, child: Stack(clipBehavior: Clip.none, children: [Container(width: 46, height: 46, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(shape: BoxShape.circle, color: merah, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))]), child: Image.file(db.kecil(p.f.last), fit: BoxFit.cover, cacheWidth: 130, errorBuilder: (_, _, _) => const Icon(Icons.place, color: Colors.white, size: 20))), if (p.f.length > 1) Positioned(right: -7, top: -5, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: emas, borderRadius: BorderRadius.circular(10)), child: Text(ribuan(p.f.length), style: tebal.copyWith(fontSize: 11.5, color: gelap))))]))))))),
      if (widget.gerak) Positioned(right: 12, bottom: 16, child: Column(children: [for (final (i, t, k) in const [(Icons.add, 'Perbesar', 1.7), (Icons.remove, 'Perkecil', 1 / 1.7)]) Padding(padding: const EdgeInsets.only(top: 8), child: IconButton.filled(tooltip: t, style: IconButton.styleFrom(backgroundColor: w.bg, foregroundColor: w.ink, elevation: 3), onPressed: () => _zoom(k), icon: Icon(i)))])),
    ]);
    if (!widget.gerak) return isi;
    return GestureDetector(onDoubleTapDown: (e) => _zoom(2, e.localPosition), onDoubleTap: () {}, onScaleStart: (e) { _s0 = s; _f0 = (e.localFocalPoint - u.center(Offset.zero)) / s + c!; }, onScaleUpdate: (e) => setState(() { s = (_s0 * e.scale).clamp(1.0, 4000.0); final n = _f0 - (e.localFocalPoint - u.center(Offset.zero)) / s; c = Offset(n.dx.clamp(-180.0, 180.0), n.dy.clamp(-140.0, 140.0)); }), child: isi);
  });
}
class _Darat extends CustomPainter {
  _Darat(this.d, this.c, this.s, this.w); final List<_Dunia> d; final Offset c; final double s; final Warna w;
  @override
  void paint(Canvas k, Size u) {
    k.clipRect(Offset.zero & u); k.drawColor(w.tintBiru, BlendMode.src);
    final l = Rect.fromCenter(center: c, width: u.width / s, height: u.height / s), isi = Paint()..color = w.g ? const Color(0xFF4A2C35) : const Color(0xFFF7E3D2), garis = Paint()..color = w.g ? const Color(0xFF7D4F5C) : const Color(0xFFDDB8A4)..style = PaintingStyle.stroke..strokeWidth = 1 / s;
    k.translate(u.width / 2, u.height / 2); k.scale(s); k.translate(-c.dx, -c.dy);
    for (final x in d) { if (x.b.overlaps(l) && x.b.longestSide * s > 1.2) { k.drawPath(x.p, isi); k.drawPath(x.p, garis); } }
  }
  @override
  bool shouldRepaint(_Darat o) => o.d != d || o.c != c || o.s != s || o.w.g != w.g;
}
class _Rute extends CustomPainter {
  _Rute(this.j, this.a, this.w) : super(repaint: a); final List<Offset> j; final Animation<double> a; final Color w;
  @override
  void paint(Canvas k, Size u) {
    k.clipRect(Offset.zero & u); final p = Paint()..color = w..strokeWidth = 2.6..strokeCap = StrokeCap.round, l = (Offset.zero & u).inflate(20); var mulai = a.value * 14;
    for (var i = 0; i + 1 < j.length; i++) { final d = j[i + 1] - j[i], n = d.distance; if (n > 5000 || !Rect.fromPoints(j[i], j[i + 1]).inflate(1).overlaps(l)) continue; for (var x = mulai - 14; x < n; x += 14) { final p1 = max(0.0, x), p2 = min(n, x + 7); if (p2 > p1) k.drawLine(j[i] + d * (p1 / n), j[i] + d * (p2 / n), p); } }
  }
  @override
  bool shouldRepaint(_Rute o) => o.j != j || o.w != w;
}
