import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'seni.dart';
import 'studio.dart';

typedef BentukStrip = ({String id, String nama, String ket, double w, double h, double kaki, List<Rect> foto});
/// Lima bentuk cetakan photobooth. Satuannya sama dengan halaman buku.
final bentukStrip = <BentukStrip>[
  (id: 'strip4', nama: 'Strip 4', ket: 'Empat foto memanjang', w: 50, h: 150, kaki: 24, foto: [for (var i = 0; i < 4; i++) Rect.fromLTWH(5, 5 + i * 30.4, 40, 28.4)]),
  (id: 'strip3', nama: 'Strip 3', ket: 'Tiga foto lebih besar', w: 50, h: 150, kaki: 24, foto: [for (var i = 0; i < 3; i++) Rect.fromLTWH(5, 5 + i * 40.6, 40, 38.4)]),
  (id: 'kotak', nama: 'Kotak 2 × 2', ket: 'Empat foto tegak', w: 100, h: 148, kaki: 24, foto: [for (var i = 0; i < 4; i++) Rect.fromLTWH(6 + i % 2 * 45, 6 + (i >> 1) * 58.6, 43, 56)]),
  (id: 'enam', nama: 'Kartu 6', ket: 'Enam foto sekaligus', w: 100, h: 148, kaki: 24, foto: [for (var i = 0; i < 6; i++) Rect.fromLTWH(6 + i % 2 * 45, 6 + (i >> 1) * 39, 43, 37)]),
  (id: 'polaroid', nama: 'Polaroid', ket: 'Satu foto besar', w: 100, h: 122, kaki: 22, foto: const [Rect.fromLTWH(6, 6, 88, 90)]),
];
BentukStrip bentukNya(Doc s) => bentukStrip.firstWhere((b) => b.id == s['bentuk'], orElse: () => bentukStrip.first);
/// Foto ke-[i] beserta letaknya di dalam bingkai.
Doc fotoStrip(Doc s, int i) { final f = s.l<Object>('foto'), x = i < f.length ? f[i] : ''; return {...(x is Map ? Doc.from(x) : {'f': '$x'}), 'fl': s.s('filter')}; }
List<Doc> propStrip(Doc s, int i) => [for (final p in s.ld('prop')) if (p.i('i') == i) p];
/// Properti di letak wajarnya, dihitung terhadap kotak foto.
Doc propBaru(String n, int i) { final d = seni.laci('prop')[n] as List; return {'n': n, 'i': i, 'x': d[1], 'y': d[2], 'w': d[3], 'r': 0}; }
Rect kotakProp(Doc p, Rect r) { final u = p.n('w') * r.shortestSide * 1.15; return Rect.fromCenter(center: Offset(r.left + p.n('x') * r.width, r.top + p.n('y') * r.height), width: u.toDouble(), height: u.toDouble()); }
void lukisProp(Canvas c, Doc p, Rect r) { final k = kotakProp(p, r); c.save(); c.translate(k.center.dx, k.center.dy); c.rotate(p.n('r') * pi / 180); if (p.b('bl')) c.scale(-1, 1); lukisGambar(c, 'prop', p.s('n'), Rect.fromCenter(center: Offset.zero, width: k.width, height: k.height)); c.restore(); }

/// Satu strip utuh dengan bingkai dari temanya, selebar [BentukStrip.w] satuan.
void lukisStrip(Canvas c, Doc s, {double px = 0, bool cetak = false}) {
  final b = bentukNya(s), t = temaBuku(s.s('tema')), z = t.selotip.first, a = warnaHex(z[0]), j = Juru(t, b.h, px: px, cetak: cetak, cariTema: temaBuku), q = t.k['q']!, lebar = b.w > 60; c.save(); c.clipRect(Rect.fromLTWH(0, 0, b.w, b.h));
  kotak(c, 0, 0, b.w, b.h, a); final m = catMotif(a, warnaHex(z[1]), z.length > 2 ? z[2] : 'polos', redup: .6, skala: 1.9); if (m != null) c.drawRect(Rect.fromLTWH(0, 0, b.w, b.h), m);
  for (final (i, r) in b.foto.indexed) { kotak(c, r.left - 1.1, r.top - 1.1, r.width + 2.2, r.height + 2.2, putih, .8); isiFoto(c, fotoStrip(s, i), r, j); final P = propStrip(s, i); if (P.isEmpty) continue; c.save(); c.clipRect(r.inflate(1.1)); for (final p in P) { lukisProp(c, p, r); } c.restore(); }
  final y = b.h - b.kaki, f = t.hurufJudul, J = s.s('judul'), ink = t.k['i']!, gelap = gelapkah(q); kotak(c, b.w * .08, y + 3.2, b.w * .84, b.kaki - 6.4, q, 3); final u0 = (lebar ? 9.4 : 8.6) * seni.ukur(f), u = pasHuruf(J, f, b.w * .7, u0), tg = s.s('tgl'); tulis(c, b.w / 2, y + (tg.isEmpty ? 12.4 : 10.6) + u * .16, J, f, u, !gelap && ink.computeLuminance() > .5 ? const Color(0xFF4A2430) : gelap && gelapkah(ink) ? putih : ink);
  if (tg.isNotEmpty) tulis(c, b.w / 2, b.h - 5.4, tglP(tg), 'Figtree', lebar ? 3.6 : 3, gelap ? putih : const Color(0xFF6B5A5F));
  if (s['hias'] != false && t.stiker.length > 1) for (final (n, x, k, l, r) in [(t.stiker[0], b.w * .9, y + 1, lebar ? 17.0 : 13.0, 10), (t.stiker[1], b.w * .1, 6.4, lebar ? 15.0 : 11.0, -10)]) { c.save(); c.translate(x, k); c.rotate(r * pi / 180); lukisStiker(c, n, Rect.fromCenter(center: Offset.zero, width: l, height: l), px: px); c.restore(); }
  c.restore();
}
class PelukisStrip extends CustomPainter {
  PelukisStrip(this.s, this.dpr) : super(repaint: laciFoto); final Doc s; final double dpr;
  @override void paint(Canvas canvas, Size size) { final b = bentukNya(s), k = size.width / b.w; canvas..save()..scale(k); lukisStrip(canvas, s, px: k * dpr); canvas.restore(); }
  @override bool shouldRepaint(PelukisStrip o) => !identical(o.s, s) || o.dpr != dpr;
}
class StripMini extends StatelessWidget { const StripMini(this.s, {super.key}); final Doc s; @override Widget build(BuildContext context) { final b = bentukNya(s); return AspectRatio(aspectRatio: b.w / b.h, child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: PelukisStrip(s, MediaQuery.devicePixelRatioOf(context))))); } }

/// Mencetak strip menjadi satu gambar JPEG di folder buku. 300 titik per inci untuk strip 5 x 15 cm.
Future<Doc> cetakStrip(Doc s) async {
  final b = bentukNya(s), px = b.w > 60 ? 14.0 : 16.0; await laciFoto.siapkan([for (final (i, r) in b.foto.indexed) (fotoStrip(s, i).s('f'), r.width * px * max(1, fotoStrip(s, i).n('z')))]);
  final n = s.s('file').isEmpty ? 'strip_${db.baru()}.jpg' : s.s('file'), g = await lukisJadi((b.w * px).round(), (b.h * px).round(), (c) { c.scale(px); lukisStrip(c, s, px: px, cetak: true); }); try { await simpanJpeg(g, berkasBukuNya(n), mutu: 92); } finally { g.dispose(); }
  laciFoto.lupakan('b:$n'); return {...s, 'file': n, 'w': b.w * px, 'h': b.h * px};
}
/// Strip sebagai benda di halaman buku.
Doc bendaStrip(Doc s) { final w = s.n('w') / max(1, s.n('h')) < .5 ? 32.0 : 50.0; return {'j': 'strip', 'f': 'b:${s['file']}', 'w': w, 'h': w * s.n('h') / max(1, s.n('w'))}; }
/// Berkas foto milik sebuah strip. Foto dari album liburan tidak termasuk.
Set<String> berkasStrip(Doc s) => {if (s.s('file').isNotEmpty) s.s('file'), for (var i = 0; i < s.l<Object>('foto').length; i++) if (fotoStrip(s, i).s('f').startsWith('b:')) fotoStrip(s, i).s('f').substring(2)};

/// Semua jepretan bergantian cepat, lalu stripnya utuh, menjadi video pendek.
Future<File> stripBergerak(Doc s, Directory d) async {
  const w = 1080, h = 1350; final b = bentukNya(s), t = temaBuku(s.s('tema')), klip = <Map<String, Object?>>[], F = <String>[]; await laciFoto.siapkan([for (var i = 0; i < b.foto.length; i++) (fotoStrip(s, i).s('f'), 900.0 * max(1, fotoStrip(s, i).n('z')))]);
  void latar(Canvas c) { final z = t.selotip.first, a = warnaHex(z[0]); kotak(c, 0, 0, 100, 125, a); final m = catMotif(a, warnaHex(z[1]), z.length > 2 ? z[2] : 'polos', redup: .6, skala: 2.4); if (m != null) c.drawRect(const Rect.fromLTWH(0, 0, 100, 125), m); }
  Future<String> simpan(String n, void Function(Canvas c) f) async { final ui.Image g = await lukisJadi(w, h, (c) { c.scale(w / 100); latar(c); f(c); }); try { return (await simpanJpeg(g, File('${d.path}/$n.jpg'), mutu: 90)).path; } finally { g.dispose(); } }
  for (var i = 0; i < b.foto.length; i++) {
    final q = b.foto[i], k = min(84 / q.width, 96 / q.height), r = Rect.fromCenter(center: const Offset(50, 54), width: q.width * k, height: q.height * k);
    F.add(await simpan('k$i', (c) { kotak(c, r.left - 2, r.top - 2, r.width + 4, r.height + 4, putih, 1); isiFoto(c, fotoStrip(s, i), r, Juru(t, 125, px: w / 100, cetak: true)); c.save(); c.clipRect(r.inflate(2)); for (final p in propStrip(s, i)) { lukisProp(c, p, r); } c.restore(); final f = t.hurufJudul, J = s.s('judul'), u = pasHuruf(J, f, 74, 10 * seni.ukur(f)); if (J.isNotEmpty) { kotak(c, 50 - lebarTeks(J, f, u) / 2 - 5, 108, lebarTeks(J, f, u) + 10, 13, t.k['q']!, 3); tulis(c, 50, 116.6, J, f, u, t.k['i']!); } }));
  }
  final utuh = await simpan('utuh', (c) { final k = min(80 / b.w, 116 / b.h); c.translate(50 - b.w * k / 2, 62.5 - b.h * k / 2); c.drawRect(Rect.fromLTWH(1, 1.4, b.w * k, b.h * k), isi(const Color(0x40000000))); c.scale(k); lukisStrip(c, s, px: w / 100 * k, cetak: true); });
  for (var n = 0; n < (F.length > 4 ? 2 : 3); n++) { for (final f in F) { klip.add({'jalur': f, 'video': false, 'diam': true, 'ms': 420, 'judul': '', 'ket': ''}); } } klip.add({'jalur': utuh, 'video': false, 'diam': true, 'ms': 1800, 'judul': '', 'ket': ''});
  final o = File('${d.path}/${namaBerkas('Strip ${s.s('judul')}')}.mp4'); await Asli.buatVideo({'klip': klip, 'lebar': w, 'tinggi': h, 'musik': null, 'ke': o.path}); return o;
}
