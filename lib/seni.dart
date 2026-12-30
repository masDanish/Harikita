import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';
import 'package:xml/xml.dart';

import 'hitung.dart';

/// Laci gambar untuk buku tempel: kertas, stiker, cap, kartu. Semuanya bentuk garis, jadi tetap tajam saat dicetak besar.
final seni = Seni();
class Seni {
  Doc _d = {};
  bool get siap => _d.isNotEmpty;
  Future<void> muat() async { if (siap) return; _d = jsonDecode(await rootBundle.loadString('assets/seni/seni.json')) as Doc; }
  Map<String, dynamic> laci(String k) => _d[k] as Map<String, dynamic>? ?? const {};
  /// Nama stiker yang enak dibaca, misalnya "Bintang laut" untuk `bintanglaut`.
  String namaStiker(String s) => '${(laci('stiker')[s] as List?)?.first ?? s}';
  late final List<Tema> tema = [for (final t in _d['tema'] as List) Tema(t as Doc)];
  late final List<(String, String, List<double>?)> filter = [for (final f in _d['filter'] as List) ('${f[0]}', '${f[1]}', f[2] == null ? null : [for (final (i, x) in (f[2] as List).indexed) (x as num).toDouble() * (i % 5 == 4 && i < 15 ? 255 : 1)])];
  late final List<(String, String, Color)> kata = [for (final k in _d['kata'] as List) ('${k[0]}', '${k[1]}', warnaHex('${k[2]}'))];
  /// Isi gambar dan ukuran bidangnya.
  ({String svg, double w, double h})? gambar(String jenis, String nama) {
    final x = laci(jenis)[nama]; if (x == null) return null;
    return switch (jenis) { 'stiker' => (svg: '${x[2]}', w: 64, h: 64), 'kertas' => (svg: '$x', w: 100, h: 141.4), 'adegan' => (svg: '$x', w: 120, h: 120), 'kartu' || 'hias' => (svg: '${x[2]}', w: (x[0] as num).toDouble(), h: (x[1] as num).toDouble()), 'prop' => (svg: '${x[4]}', w: 64, h: 64), 'cap' => (svg: '$x', w: 80, h: 80), 'tali' => (svg: '$x', w: 160, h: 26), _ => (svg: '$x', w: 64, h: 64) };
  }
  double ukur(String f) => (laci('ukur')[f] as num? ?? 1).toDouble();
  FontWeight tebalHuruf(String f) => FontWeight(((laci('tebal')[f] as num?) ?? 400).toInt());
  Tema cari(String id) => tema.firstWhere((t) => t.id == id, orElse: () => tema.first);
}

Color warnaHex(String s) {
  var x = s.replaceFirst('#', ''); if (x.length == 3) x = [for (final c in x.split('')) '$c$c'].join();
  final v = int.tryParse(x.length == 8 ? x.substring(6) + x.substring(0, 6) : 'ff$x', radix: 16) ?? 0xFF000000; return Color(v);
}
String hexWarna(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Satu tema buku. Isinya hanya data, jadi tema buatan sendiri disimpan dengan bentuk yang sama.
class Tema {
  Tema(this.d);
  final Doc d;
  String get id => d.s('id');
  String get nama => d.s('nama');
  String get latar => d.s('latar');
  String get gayaJudul => d.s('jj');
  int get alas => d.i('al');
  bool get bw => d.b('bw');
  late final Map<String, Color> k = {for (final e in (d['k'] as Map).entries) '${e.key}': warnaHex('${e.value}')};
  Color warna(String s) => k[s] ?? (s.startsWith('#') ? warnaHex(s) : const Color(0xFF231519));
  List<String> get huruf => d.l<String>('h');
  String get hurufJudul => huruf.first;
  String get hurufTulis => huruf.last;
  List<String> get bingkai => d.l<String>('b');
  List<String> get stiker => d.l<String>('s');
  List<List<String>> get selotip => [for (final x in d['sl'] as List) [for (final y in x as List) '$y']];
  List<String> get contoh => d.l<String>('ad');
  /// Bidang yang aman untuk isi: jarak kiri, jarak atas, lalu besar mendatar dan tegak.
  List<double> get aman => alas == 1 ? const [8.4, 7.6, .832, .9] : [for (final x in d['ge'] as List) (x as num).toDouble()];
}

// ---------- Huruf ----------
TextStyle gayaHuruf(String f, double u, Color c, {Paint? cat}) => TextStyle(fontFamily: f, fontFamilyFallback: const ['Figtree'], fontWeight: seni.tebalHuruf(f), fontSize: u, height: 1.2, color: cat == null ? c : null, foreground: cat, leadingDistribution: TextLeadingDistribution.even);
final _lebar = <(String, String), double>{};
/// Lebar satu baris tulisan. Diukur pada ukuran besar supaya angkanya tepat.
double lebarTeks(String s, String f, double u) {
  if (_lebar.length > 6000) _lebar.clear();
  return (_lebar[(s, f)] ??= () { final p = TextPainter(text: TextSpan(text: s, style: gayaHuruf(f, 100, Colors.black)), textDirection: TextDirection.ltr, maxLines: 1)..layout(); final l = p.width; p.dispose(); return l; }()) * u / 100;
}
/// Ukuran huruf terbesar yang masih muat di lebar [l].
double pasHuruf(String s, String f, double l, double u) => s.isEmpty ? u : min(u, u * l / max(.1, lebarTeks(s, f, u)));
/// Memotong kalimat menjadi baris-baris. Ganti baris yang diketik sendiri tetap dihormati.
List<String> potongBaris(String s, String f, double u, double l) {
  final o = <String>[];
  for (final p in s.split('\n')) { var b = ''; for (final k in p.split(' ')) { final c = b.isEmpty ? k : '$b $k'; if (b.isNotEmpty && lebarTeks(c, f, u) > l) { o.add(b); b = k; } else { b = c; } } o.add(b); }
  return o;
}
/// Menulis satu baris dengan garis dasar di [y]. a: 'm' tengah, 'a' dari kiri, 'k' rata kanan.
void tulis(Canvas c, double x, double y, String s, String f, double u, Color w, {String a = 'm', double? garis, double redup = 1}) {
  if (s.isEmpty) return;
  final cat = garis == null ? null : (Paint()..style = PaintingStyle.stroke..strokeWidth = garis * 100 / u..strokeJoin = StrokeJoin.round..color = w.withValues(alpha: w.a * redup));
  final p = TextPainter(text: TextSpan(text: s, style: gayaHuruf(f, 100, w.withValues(alpha: w.a * redup), cat: cat)), textDirection: TextDirection.ltr, maxLines: 1)..layout();
  final k = u / 100, l = p.width * k;
  c.save(); c.translate(a == 'm' ? x - l / 2 : a == 'k' ? x - l : x, y - p.computeDistanceToActualBaseline(TextBaseline.alphabetic) * k); c.scale(k); p.paint(c, Offset.zero); c.restore(); p.dispose();
}

// ---------- Bentuk ----------
class _Penulis extends PathProxy {
  final Path p = Path();
  @override void close() => p.close();
  @override void cubicTo(double a, double b, double c, double d, double e, double f) => p.cubicTo(a, b, c, d, e, f);
  @override void lineTo(double x, double y) => p.lineTo(x, y);
  @override void moveTo(double x, double y) => p.moveTo(x, y);
}
final _jalur = <String, Path>{};
Path jalur(String d) { if (_jalur.length > 1500) _jalur.clear(); return _jalur[d] ??= () { final p = _Penulis(); writeSvgPathDataToPath(d, p); return p.p; }(); }
Path garisPutus(Path p, List<double> d) {
  final o = Path(); final pola = d.length.isOdd ? [...d, ...d] : d; if (pola.fold(0.0, (a, b) => a + b) <= 0) return p;
  for (final m in p.computeMetrics()) { var x = 0.0, i = 0; while (x < m.length) { final n = min(m.length, x + pola[i % pola.length]); if (i.isEven) o.addPath(m.extractPath(x, max(n, x + .01)), Offset.zero); x = n <= x ? x + .01 : n; i++; } }
  return o;
}
Paint isi(Color c) => Paint()..color = c;
Paint garis(Color c, double t, {StrokeCap u = StrokeCap.round}) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = t..strokeCap = u..strokeJoin = StrokeJoin.round;
void kotak(Canvas c, double x, double y, double w, double h, Color f, [double r = 0]) => r <= 0 ? c.drawRect(Rect.fromLTWH(x, y, w, h), isi(f)) : c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(min(r, min(w, h) / 2))), isi(f));
Path hatiP(double x, double y, double s) => Path()..moveTo(x, y + s * .9)..cubicTo(x - s * 1.5, y - s * .1, x - s * .8, y - s * 1.1, x, y - s * .35)..cubicTo(x + s * .8, y - s * 1.1, x + s * 1.5, y - s * .1, x, y + s * .9)..close();
Path banyakP(double x, double y, double r, int n, [double q = 1, double awal = -90]) { final p = Path(), m = q == 1 ? n : n * 2; for (var i = 0; i < m; i++) { final a = (awal + i * 360 / m) * pi / 180, k = i.isOdd && q != 1 ? r * q : r; i == 0 ? p.moveTo(x + cos(a) * k, y + sin(a) * k) : p.lineTo(x + cos(a) * k, y + sin(a) * k); } return p..close(); }
Path gelombangP(double x, double y, double r, int n) { final p = Path(), g = 2 * r * sin(pi / n) * .56; for (var i = 0; i <= n; i++) { final a = i * 2 * pi / n - pi / 2, o = Offset(x + cos(a) * r, y + sin(a) * r); i == 0 ? p.moveTo(o.dx, o.dy) : p.arcToPoint(o, radius: Radius.circular(g)); } return p..close(); }
/// Tepi bergerigi prangko.
Path gerigiP(double x, double y, double w, double h, double j, double r) {
  final a = max(2, (w / j).round()), b = max(2, (h / j).round()), p = Path()..moveTo(x, y); var px = x, py = y;
  void s(int n, double ux, double uy, double l) { for (var i = 0; i < n; i++) { final g = l / 2 - r; px += ux * g; py += uy * g; p.lineTo(px, py); px += ux * 2 * r; py += uy * 2 * r; p.arcToPoint(Offset(px, py), radius: Radius.circular(r), clockwise: false); px += ux * g; py += uy * g; p.lineTo(px, py); } }
  s(a, 1, 0, w / a); s(b, 0, 1, h / b); s(a, -1, 0, w / a); s(b, 0, -1, h / b); return p..close();
}
/// Angka acak yang selalu sama untuk benih yang sama, supaya sobekan kertas tidak berubah bentuk setiap digambar.
double Function() acakTetap(int s) { var x = s & 0xFFFFFFFF; int kali(int a, int b) => ((a & 0xFFFF) * b + ((((a >> 16) & 0xFFFF) * b & 0xFFFF) << 16)) & 0xFFFFFFFF; return () { x = (x + 0x6D2B79F5) & 0xFFFFFFFF; var t = kali(x ^ x >> 15, 1 | x); t = ((t + kali(t ^ t >> 7, 61 | t)) & 0xFFFFFFFF) ^ t; return ((t ^ t >> 14) & 0xFFFFFFFF) / 4294967296; }; }
Path sobekP(double x, double y, double w, double h, int benih, [double k = 1.1]) {
  final r = acakTetap(benih), n = max(6, w ~/ 4), m = max(6, h ~/ 4), p = Path(); double g() => (r() - .5) * k * 2;
  for (var i = 0; i <= n; i++) { i == 0 ? p.moveTo(x, y + g()) : p.lineTo(x + w * i / n, y + g()); }
  for (var i = 1; i <= m; i++) { p.lineTo(x + w + g(), y + h * i / m); }
  for (var i = 1; i <= n; i++) { p.lineTo(x + w - w * i / n, y + h + g()); }
  for (var i = 1; i < m; i++) { p.lineTo(x + g(), y + h - h * i / m); }
  return p..close();
}

// ---------- Selotip washi ----------
const motifSelotip = {'garis': 'Garis', 'titik': 'Titik', 'ombak': 'Ombak', 'zigzag': 'Zigzag', 'kotak': 'Kotak', 'bunga': 'Bunga', 'batik': 'Batik', 'wajik': 'Wajik', 'bintang': 'Bintang', 'hati': 'Hati', 'pos': 'Pos udara', 'jalan': 'Garis jalan', 'kertas': 'Serat kertas', 'polos': 'Polos'};
final _ubin = <Object, ui.Image>{};
ui.Image _simpanUbin(Object kunci, double w, double h, void Function(Canvas) lukis, [double px = 20]) {
  final ada = _ubin.remove(kunci); if (ada != null) return _ubin[kunci] = ada;
  final r = ui.PictureRecorder(), c = Canvas(r)..scale(px); c.clipRect(Rect.fromLTWH(0, 0, w, h)); lukis(c);
  final g = r.endRecording(), i = g.toImageSync((w * px).round(), (h * px).round()); g.dispose();
  if (_ubin.length > 160) _ubin.remove(_ubin.keys.first);
  return _ubin[kunci] = i;
}
void _kembang(Canvas c, double x, double y, double r, Color f, Color t, [int n = 5]) { for (var i = 0; i < n; i++) { final a = i * 2 * pi / n - pi / 2; c.save(); c.translate(x + cos(a) * r * .56, y + sin(a) * r * .56); c.rotate(a); c.drawOval(Rect.fromCenter(center: Offset.zero, width: r, height: r * .72), isi(f)); c.restore(); } c.drawCircle(Offset(x, y), r * .27, isi(t)); }
/// Cat bermotif untuk selotip dan kertas kedua. Null untuk motif polos.
Paint? catMotif(Color a, Color b, String j, {double redup = .95, double skala = 1}) {
  const emasMuda = Color(0xFFF7C948);
  final (double w, double h, double putar, void Function(Canvas)? f) = switch (j) {
    'garis' => (3, 3, 35, (c) => kotak(c, 0, 0, 1.4, 3, b)),
    'titik' => (3.2, 3.2, 0, (c) { c.drawCircle(const Offset(.8, .8), .62, isi(b)); c.drawCircle(const Offset(2.4, 2.4), .62, isi(b)); }),
    'ombak' => (5, 3.2, 0, (c) => c.drawPath(jalur('M-5 1.6Q-3.75 0-2.5 1.6T0 1.6T2.5 1.6T5 1.6T7.5 1.6'), garis(b, .7))),
    'zigzag' => (4, 3.2, 0, (c) => c.drawPath(jalur('M-1 .8L0 2.4L1 .8L2 2.4L3 .8L4 2.4L5 .8'), garis(b, .7))),
    'kotak' => (3, 3, 0, (c) { kotak(c, 0, 0, 1.5, 3, b.withValues(alpha: b.a * .5)); kotak(c, 0, 0, 3, 1.5, b.withValues(alpha: b.a * .5)); }),
    'bunga' => (6, 6.4, 0, (c) { _kembang(c, 1.8, 1.8, 1.7, b, emasMuda); _kembang(c, 4.7, 4.9, 1.4, b, emasMuda); }),
    'batik' => (4.4, 6.4, 0, (c) => c.drawPath(jalur('M0 0C3 .4 4 2.4 2.2 3.4C.4 4.4 1.4 6 4.4 6.4V4.8C3 4.6 2.8 4 3.7 3.2C5 1.8 3.4 0 0-.4Z'), isi(b))),
    'wajik' => (4.4, 4.4, 0, (c) { c.drawPath(jalur('M2.2 .4L4 2.2L2.2 4L.4 2.2Z'), isi(b)); c.drawPath(jalur('M2.2 1.5L2.9 2.2L2.2 2.9L1.5 2.2Z'), isi(a)); }),
    'bintang' => (6, 6.4, 0, (c) { c.drawPath(banyakP(1.7, 1.8, 1.3, 5, .45), isi(b)); c.drawPath(banyakP(4.6, 4.8, 1, 5, .45), isi(b)); }),
    'hati' => (5, 6.4, 0, (c) { c.drawPath(hatiP(1.4, 1.8, 1), isi(b)); c.drawPath(hatiP(3.9, 4.8, 1), isi(b)); }),
    'pos' => (6, 6, 30, (c) { kotak(c, 0, 0, 1.6, 6, Colors.white); kotak(c, 3, 0, 1.6, 6, b); kotak(c, 4.6, 0, 1.4, 6, Colors.white); }),
    'jalan' => (6, 7, 0, (c) => kotak(c, 0, 2.9, 3.6, .8, b)),
    'kertas' => (5, 5, 0, (c) => c.drawPath(jalur('M.6 1L2 1.4M3 3.4L4.4 3'), garis(b, .24))),
    _ => (1, 1, 0, null),
  };
  if (f == null) return null;
  final g = _simpanUbin((a, b, j), w, h, f), m = Matrix4.rotationZ(putar * pi / 180)..scaleByDouble(skala / 20, skala / 20, 1, 1);
  return Paint()..shader = ui.ImageShader(g, TileMode.repeated, TileMode.repeated, m.storage, filterQuality: FilterQuality.medium)..color = Colors.black.withValues(alpha: redup);
}
/// Selotip dengan tengah di (0,0).
void lukisSelotip(Canvas c, List<String> s, double l, double h) {
  final a = warnaHex(s[0]), b = warnaHex(s[1]), p = Path()..moveTo(-l / 2, -h / 2)..lineTo(l / 2, -h / 2);
  for (var q = 1; q <= 5; q++) { p.lineTo(l / 2 + (q.isOdd ? -.7 : 0), -h / 2 + h * q / 5); } p.lineTo(-l / 2, h / 2); for (var q = 1; q <= 5; q++) { p.lineTo(-l / 2 + (q.isOdd ? -.6 : 0), h / 2 - h * q / 5); } p.close();
  c.drawPath(p.shift(const Offset(.3, .5)), isi(const Color(0x1A2A1A18))); c.drawPath(p, isi(a.withValues(alpha: a.a * .93)));
  final m = catMotif(a, b, s.length > 2 ? s[2] : 'polos'); if (m != null) { c.save(); c.clipPath(p); c.translate(-l / 2, -h / 2); c.drawRect(Rect.fromLTWH(-2, -2, l + 4, h + 4), m); c.restore(); }
  kotak(c, -l / 2, -h / 2, l, .7, const Color(0x38FFFFFF));
}

// ---------- Gambar bentuk garis (SVG sederhana) ----------
class _Gaya {
  const _Gaya({this.isi = '#000', this.garis = 'none', this.tebal = 1, this.ujung = StrokeCap.butt, this.sudut = StrokeJoin.miter, this.putus, this.redup = 1});
  final String isi, garis; final double tebal, redup; final StrokeCap ujung; final StrokeJoin sudut; final List<double>? putus;
  _Gaya dari(XmlElement e) {
    String? a(String n) => e.getAttribute(n); if (e.attributes.isEmpty) return this;
    return _Gaya(isi: a('fill') ?? isi, garis: a('stroke') ?? garis, tebal: _n(a('stroke-width')) ?? tebal, redup: redup,
      ujung: switch (a('stroke-linecap')) { 'round' => StrokeCap.round, 'square' => StrokeCap.square, 'butt' => StrokeCap.butt, _ => ujung }, sudut: switch (a('stroke-linejoin')) { 'round' => StrokeJoin.round, 'bevel' => StrokeJoin.bevel, 'miter' => StrokeJoin.miter, _ => sudut },
      putus: a('stroke-dasharray') == null ? putus : [for (final x in a('stroke-dasharray')!.split(RegExp('[ ,]+'))) double.parse(x)]);
  }
  _Gaya kali(double x) => _Gaya(isi: isi, garis: garis, tebal: tebal, ujung: ujung, sudut: sudut, putus: putus, redup: redup * x);
}
double? _n(String? s) => s == null ? null : double.tryParse(s);
/// Yang bisa diganti dalam sebuah gambar: warna, tulisan, dan isi otomatis seperti kota dan tanggal.
/// Penanda baris yang tetap terisi sendiri dari nama tempat dan tanggalnya.
const barisOtomatis = '\u0002';
class IsiGambar { const IsiGambar({this.warna = const Color(0xFFB01C42), this.teks, this.otomatis = const {}}); final Color warna; final List<String>? teks; final Map<String, String> otomatis; }
class _Lukis {
  _Lukis(this.c, this.i, this.tepi); final Canvas c; final IsiGambar i; final double? tepi; int ke = 0;
  Paint? cat(String s, Rect r, double redup) {
    if (s == 'none') return null; if (tepi != null) return isi(Colors.white);
    if (s == 'currentColor') return isi(i.warna.withValues(alpha: i.warna.a * redup));
    if (!s.startsWith('url')) { final w = warnaHex(s); return isi(w.withValues(alpha: w.a * redup)); }
    final id = s.substring(5, s.length - 1), d = _bacaDef(id); if (d == null) return isi(const Color(0xFF888888));
    if (d.name.local == 'pattern') {
      final w = _n(d.getAttribute('width'))!, h = _n(d.getAttribute('height'))!, g = _simpanUbin(id, w, h, (x) { final l = _Lukis(x, i, null); for (final e in d.childElements) { l.el(e, const _Gaya()); } }, max(w, h) > 30 ? 10 : 20);
      final m = Matrix4.identity(); final t = d.getAttribute('patternTransform'); if (t != null) m.multiply(_matriks(t)); final px = max(w, h) > 30 ? 10.0 : 20.0; m.scaleByDouble(1 / px, 1 / px, 1, 1);
      return Paint()..shader = ui.ImageShader(g, TileMode.repeated, TileMode.repeated, m.storage, filterQuality: FilterQuality.medium)..color = Colors.black.withValues(alpha: redup);
    }
    final h = d.childElements.toList(), w = [for (final x in h) () { final a = warnaHex(x.getAttribute('stop-color')!), o = _n(x.getAttribute('stop-opacity')) ?? 1; return a.withValues(alpha: a.a * o * redup); }()], st = [for (final x in h) _n(x.getAttribute('offset'))!];
    final m = Float64List.fromList((Matrix4.identity()..translateByDouble(r.left, r.top, 0, 1)..scaleByDouble(max(r.width, .001), max(r.height, .001), 1, 1)).storage);
    if (d.name.local == 'radialGradient') return Paint()..shader = ui.Gradient.radial(const Offset(.5, .5), .5, w, st, TileMode.clamp, m);
    return Paint()..shader = ui.Gradient.linear(Offset(_n(d.getAttribute('x1')) ?? 0, _n(d.getAttribute('y1')) ?? 0), Offset(_n(d.getAttribute('x2')) ?? 1, _n(d.getAttribute('y2')) ?? 0), w, st, TileMode.clamp, m);
  }
  void bentuk(Path p, _Gaya g, {bool genap = false}) {
    if (genap) p = Path.from(p)..fillType = PathFillType.evenOdd;
    final r = p.getBounds(), a = cat(g.isi, r, g.redup);
    if (tepi != null) { final t = (g.garis == 'none' ? 0 : g.tebal) + tepi!; if (g.isi != 'none') c.drawPath(p, isi(Colors.white)); if (g.isi != 'none' || g.garis != 'none') c.drawPath(g.putus != null && g.isi == 'none' ? garisPutus(p, g.putus!) : p, garis(Colors.white, t)); return; }
    if (a != null) c.drawPath(p, a);
    final b = cat(g.garis, r, g.redup); if (b != null) { b..style = PaintingStyle.stroke..strokeWidth = g.tebal..strokeCap = g.ujung..strokeJoin = g.sudut; c.drawPath(g.putus == null ? p : garisPutus(p, g.putus!), b); }
  }
  void el(XmlElement e, _Gaya g) {
    double a(String n, [double d = 0]) => _n(e.getAttribute(n)) ?? d;
    var gy = g.dari(e); final o = _n(e.getAttribute('opacity')), t = e.getAttribute('transform'), grup = e.name.local == 'g'; var simpan = false;
    if (o != null && o < 1) { if (grup || gy.isi != 'none' && gy.garis != 'none') { if (tepi == null) { c.saveLayer(null, Paint()..color = Colors.black.withValues(alpha: o)); simpan = true; } } else { gy = gy.kali(o); } }
    if (t != null) { if (!simpan) c.save(); simpan = true; c.transform(_matriks(t).storage); }
    switch (e.name.local) {
      case 'g': for (final x in e.childElements) { el(x, gy); }
      case 'path': bentuk(jalur(e.getAttribute('d')!), gy, genap: e.getAttribute('fill-rule') == 'evenodd');
      case 'circle': bentuk(Path()..addOval(Rect.fromCircle(center: Offset(a('cx'), a('cy')), radius: a('r'))), gy);
      case 'ellipse': bentuk(Path()..addOval(Rect.fromCenter(center: Offset(a('cx'), a('cy')), width: a('rx') * 2, height: a('ry') * 2)), gy);
      case 'rect': final r = Rect.fromLTWH(a('x'), a('y'), a('width'), a('height')), k = min(a('rx'), min(r.width, r.height) / 2); bentuk(Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(k))), gy);
      case 'use': final n = e.getAttribute('href')!; final s = n.startsWith('#ad-') ? 'adegan' : 'stiker', r = Rect.fromLTWH(a('x'), a('y'), a('width'), a('height')); lukisGambar(c, s, n.substring(4), r, isi: i, penuh: s == 'adegan');
      case 'text':
        final n = ke++, p = e.getAttribute('data-p'), l = _n(e.getAttribute('data-w')), f = e.getAttribute('font-family')!.split(',').first.replaceAll("'", '').trim();
        var s = i.teks != null && n < i.teks!.length && i.teks![n] != barisOtomatis ? i.teks![n] : i.otomatis[p] ?? e.innerText; if (p == 'bln' || p == 'dikota') s = p == 'bln' ? s.toUpperCase() : s;
        final u0 = a('font-size'), u = l == null ? u0 : pasHuruf(s, f, l, u0), an = switch (e.getAttribute('text-anchor')) { 'middle' => 'm', 'end' => 'k', _ => 'a' }, y = a('y') - (u0 - u) * .3;
        if (tepi != null) { tulis(c, a('x'), y, s, f, u, Colors.white, a: an, garis: tepi); break; }
        if (gy.garis != 'none') tulis(c, a('x'), y, s, f, u, gy.garis == 'currentColor' ? i.warna : warnaHex(gy.garis), a: an, garis: gy.tebal, redup: gy.redup);
        if (gy.isi != 'none') tulis(c, a('x'), y, s, f, u, gy.isi == 'currentColor' ? i.warna : warnaHex(gy.isi), a: an, redup: gy.redup);
    }
    if (simpan) c.restore();
  }
}
Matrix4 _matriks(String t) {
  final m = Matrix4.identity();
  for (final x in RegExp(r'(\w+)\(([^)]*)\)').allMatches(t)) {
    final a = [for (final n in RegExp(r'-?\d*\.?\d+(?:e-?\d+)?').allMatches(x[2]!)) double.parse(n[0]!)];
    switch (x[1]) {
      case 'translate': m.translateByDouble(a[0], a.length > 1 ? a[1] : 0, 0, 1);
      case 'scale': m.scaleByDouble(a[0], a.length > 1 ? a[1] : a[0], 1, 1);
      case 'rotate': if (a.length > 2) m.translateByDouble(a[1], a[2], 0, 1); m.rotateZ(a[0] * pi / 180); if (a.length > 2) m.translateByDouble(-a[1], -a[2], 0, 1);
    }
  }
  return m;
}
final _xml = <String, XmlElement>{};
XmlElement _bacaXml(String s) => _xml[s] ??= XmlDocument.parse('<g>$s</g>').rootElement;
XmlElement? _bacaDef(String id) { final s = seni.laci('def')[id]; return s == null ? null : _bacaXml('$s').childElements.first; }

/// Rekaman gambar disimpan, jadi satu stiker hanya dibaca sekali.
final _rekam = <Object, ui.Picture>{};
ui.Picture? rekaman(String jenis, String nama, {IsiGambar isi = const IsiGambar(), double? tepi}) {
  final kunci = (jenis, nama, isi.warna.toARGB32(), isi.teks?.join('\u0001') ?? '', isi.otomatis.isEmpty ? '' : isi.otomatis.values.join('\u0001'), tepi), ada = _rekam.remove(kunci); if (ada != null) return _rekam[kunci] = ada;
  final g = seni.gambar(jenis, nama); if (g == null) return null;
  final r = ui.PictureRecorder(), c = Canvas(r); final x = _bacaXml(g.svg);
  final g0 = jenis == 'cap' ? const _Gaya(isi: 'none', garis: 'currentColor', tebal: 2, ujung: StrokeCap.round, sudut: StrokeJoin.round) : const _Gaya();
  if (tepi != null) _Lukis(c, isi, tepi).el(x, g0);
  _Lukis(c, isi, null).el(x, g0);
  if (_rekam.length > 420) _rekam.remove(_rekam.keys.first);
  return _rekam[kunci] = r.endRecording();
}
/// Menggambar sebuah gambar dari laci ke dalam kotak [r]. [penuh]: memenuhi kotak dan memotong sisanya.
void lukisGambar(Canvas c, String jenis, String nama, Rect r, {IsiGambar isi = const IsiGambar(), double? tepi, bool penuh = false}) {
  final g = seni.gambar(jenis, nama), p = rekaman(jenis, nama, isi: isi, tepi: tepi); if (g == null || p == null) return;
  final e = tepi == null ? 0.0 : tepi / 2 + 2.5, w = g.w + e * 2, h = g.h + e * 2, s = penuh ? max(r.width / w, r.height / h) : min(r.width / w, r.height / h);
  c.save(); if (penuh) c.clipRect(r); c.translate(r.center.dx - g.w * s / 2, r.center.dy - g.h * s / 2); c.scale(s); c.drawPicture(p); c.restore();
}
/// Lebar tepi putih stiker, dalam satuan bidang stiker.
const tepiStiker = 7.0;
final _jadi = <Object, ui.Image>{};
/// Gambar yang sudah jadi piksel, supaya halaman dengan banyak stiker tetap ringan digeser. Bayangan tipisnya ikut di sini.
void lukisStiker(Canvas c, String nama, Rect r, {double px = 0, bool tepi = true}) {
  final g = seni.gambar('stiker', nama); if (g == null) return;
  void asli(Canvas c, Rect r) {
    if (!tepi) return lukisGambar(c, 'stiker', nama, r); final s = r.width / 76, b = rekaman('stiker', nama, tepi: tepiStiker + .02);
    if (b != null) { c.save(); c.translate(r.center.dx - 32 * s + r.width * .008, r.center.dy - 32 * s + r.width * .016); c.scale(s); c.saveLayer(const Rect.fromLTWH(-8, -8, 80, 80), Paint()..colorFilter = const ColorFilter.matrix([0, 0, 0, 0, 36, 0, 0, 0, 0, 20, 0, 0, 0, 0, 18, 0, 0, 0, .2, 0])); c.drawPicture(b); c.restore(); c.restore(); }
    lukisGambar(c, 'stiker', nama, r, tepi: tepiStiker);
  }
  if (px <= 0) return asli(c, r);
  final u = [64, 128, 256, 512].firstWhere((x) => x >= r.width * px, orElse: () => 512), kunci = (nama, u, tepi);
  final i = _jadi.remove(kunci) ?? () { final p = ui.PictureRecorder(), k = Canvas(p); asli(k, Rect.fromLTWH(0, 0, u.toDouble(), u.toDouble())); final x = p.endRecording(), y = x.toImageSync(u, u); x.dispose(); return y; }();
  _jadi[kunci] = i; if (_jadi.length > 260) _jadi.remove(_jadi.keys.first);
  c.drawImageRect(i, Rect.fromLTWH(0, 0, u.toDouble(), u.toDouble()), r, Paint()..filterQuality = FilterQuality.medium);
}

/// Kertas yang bagian bawahnya bergambar pemandangan; di halaman pendek bagian atas dan bawahnya disambung.
const _berpemandangan = {'pantai', 'laut', 'gunung', 'pinus', 'teh', 'senja', 'api', 'bunga', 'pasarmalam', 'warung', 'alpen', 'newyork', 'cappadocia', 'jalan', 'kapal', 'lebaran', 'suci', 'tahunbaru', 'santorini', 'paris', 'krayon', 'sakura', 'maroko', 'wayang', 'bintang', 'kereta', 'seoul', 'toraja', 'songket', 'poleng', 'harta', 'gabus', 'hitam', 'jurnal', 'koran', 'koper', 'hitamputih', 'neon', 'pastel', 'retro'};
/// Pita gambar di tepi kertas terlalu tebal untuk halaman pendek, jadi sebagian digeser ke luar halaman, sejauh ini di atas dan di bawah.
double geserKertas(String id, double h) => h > 141 ? 0 : switch (id) { 'poleng' || 'pasarmalam' => h < 90 ? 12 : 6, 'kereta' => h < 90 ? 8 : 4, _ => 0 };
/// Latar halaman selebar 100 dan setinggi [h]. [id]: nama kertas, '2:tema' untuk kertas kedua, atau '#warna'.
void lukisKertas(Canvas c, String id, double h, {Tema Function(String)? cariTema}) {
  if (id.startsWith('#')) return kotak(c, 0, 0, 100, h, warnaHex(id));
  if (id.startsWith('2:') || id.startsWith('m:')) {
    final s = id.startsWith('m:') ? id.substring(2).split('|') : (cariTema ?? seni.cari)(id.substring(2)).selotip.last, a = warnaHex(s[0]); kotak(c, 0, 0, 100, h, a);
    final m = catMotif(a, warnaHex(s[1]), s[2], redup: .75, skala: 2.4); if (m != null) c.drawRect(Rect.fromLTWH(0, 0, 100, h), m); return;
  }
  final p = rekaman('kertas', id) ?? rekaman('kertas', 'kraft')!; c.save(); c.clipRect(Rect.fromLTWH(0, 0, 100, h));
  if (h >= 141.3) { final s = h / 141.4; c.translate(50 - 50 * s, 0); c.scale(s); c.drawPicture(p); }
  else if (!_berpemandangan.contains(id)) { c.drawPicture(p); }
  else {
    final g = geserKertas(id, h); c.save(); c.translate(0, h - 141.4 + g); c.drawPicture(p); c.restore();
    final r = Rect.fromLTWH(0, 0, 100, h); c.saveLayer(r, Paint()); c.save(); c.translate(0, -g); c.drawPicture(p); c.restore(); c.drawRect(r, Paint()..blendMode = BlendMode.dstIn..shader = ui.Gradient.linear(Offset(0, h * .4), Offset(0, h * .66), const [Colors.black, Color(0x00000000)])); c.restore();
  }
  c.restore();
}
