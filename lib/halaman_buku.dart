import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'gudang.dart';
import 'hitung.dart';
import 'peta.dart';
import 'seni.dart';

/// Isi satu halaman buku tempel. Lebar halaman selalu 100 satuan; tinggi mengikuti ukuran buku.
/// Tiap benda adalah data biasa {j: jenis, x, y, w, h, r}, jadi mudah disimpan, diurungkan, dan dicadangkan.
typedef UkuranBuku = ({String nama, String ket, double w, double h, double t});
const ukuranBuku = <UkuranBuku>[(nama: 'A4 tegak', ket: '21 × 29,7 cm', w: 21, h: 29.7, t: 141.4), (nama: 'A4 mendatar', ket: '29,7 × 21 cm', w: 29.7, h: 21, t: 70.7), (nama: 'Persegi', ket: '21 × 21 cm', w: 21, h: 21, t: 100), (nama: 'Saku A5', ket: '14,8 × 21 cm', w: 14.8, h: 21, t: 141.4), (nama: 'Layar HP', ket: 'Pas satu layar', w: 14, h: 24.9, t: 177.9)];
const jilidBuku = ['Ring spiral', 'Tiga ring', 'Jahit benang', 'Ikat pita', 'Paku kuningan', 'Punggung kain'];
Doc tambalan(Doc d, Doc ubah) => {...d, ...ubah};
/// Benda di sebuah halaman, tanpa menyalinnya bila tidak perlu.
List<Doc> isiHal(Doc hal) => hal['item'] is List<Doc> ? hal['item'] as List<Doc> : hal.ld('item');

// ---------- Foto untuk kanvas ----------
/// Foto yang sudah dibuka untuk digambar di kanvas. Yang lama tidak dipakai dibuang supaya memori tetap ringan.
final laciFoto = LaciFoto();
class LaciFoto extends ChangeNotifier {
  final _g = <(String, int), ui.Image>{}, _antre = <(String, int), Future<ui.Image?>>{}, _gagal = <(String, int)>{}; int _besar = 0;
  static const ember = [220, 520, 1100, 2560]; int batas = 170 << 20;
  /// Letak berkas sebuah foto: id foto di Harikita, atau 'b:nama' untuk berkas di folder buku.
  static File? berkas(String k, int e) {
    if (k.startsWith('b:')) return File(p.join(db.dasar.path, 'buku', p.basename(k.substring(2)))); if (k.startsWith('/') || k.contains(':\\')) return File(k);
    final f = db.docs[k]; if (f == null) return null; final kecil = File(p.join(db.dasar.path, 'kecil', '$k.jpg')); return f.b('video') || e <= 220 ? kecil : File(p.join(db.dasar.path, 'foto', f.s('a')));
  }
  ui.Image? ambil(String k, double lebar) {
    final e = ember.firstWhere((x) => x >= lebar * .8, orElse: () => ember.last), ada = _g.remove((k, e)); if (ada != null) return _g[(k, e)] = ada;
    if (!_gagal.contains((k, e))) unawaited(muat(k, e)); for (final x in ember.reversed) { final g = _g[(k, x)]; if (g != null) return g; } return null;
  }
  Future<ui.Image?> muat(String k, int e) => _antre[(k, e)] ??= () async {
    try {
      final f = berkas(k, e); if (f == null || !f.existsSync()) { _gagal.add((k, e)); return null; }
      final b = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes()), d = await ui.ImageDescriptor.encoded(b), kk = min(1.0, e / min(d.width, d.height)), c = await d.instantiateCodec(targetWidth: max(1, (d.width * kk).round()), targetHeight: max(1, (d.height * kk).round())), g = (await c.getNextFrame()).image; c.dispose(); d.dispose(); b.dispose();
      _g[(k, e)] = g; _besar += g.width * g.height * 4; while (_besar > batas && _g.length > 1) { final a = _g.keys.first, x = _g.remove(a)!; _besar -= x.width * x.height * 4; x.dispose(); } notifyListeners(); return g;
    } catch (_) { _gagal.add((k, e)); return null; } finally { unawaited(Future(() => _antre.remove((k, e)))); }
  }();
  /// Gambar terbaik yang sudah terbuka, tanpa memuat yang baru.
  ui.Image? intip(String k) { for (final e in ember.reversed) { final g = _g[(k, e)]; if (g != null) return g; } return null; }
  /// Menunggu sampai semua foto siap, dipakai sebelum menyimpan halaman menjadi gambar.
  Future<void> siapkan(Iterable<(String, double)> k) async { for (final (x, l) in k) { if (x.isEmpty || x.startsWith('ad:')) continue; final e = ember.firstWhere((q) => q >= l * .8, orElse: () => ember.last); if (!_g.containsKey((x, e))) await muat(x, e); } }
  void lupakan(String k) { for (final e in ember) { _gagal.remove((k, e)); final g = _g.remove((k, e)); if (g != null) { _besar -= g.width * g.height * 4; g.dispose(); } } notifyListeners(); }
  void kosongkan() { for (final g in _g.values) { g.dispose(); } _g.clear(); _besar = 0; _gagal.clear(); }
}

/// Yang perlu diketahui saat menggambar: tema, tinggi halaman, dan ketajaman layar.
class Juru {
  Juru(this.tema, this.h, {this.px = 0, this.cetak = false, this.susun = false, this.cariTema});
  final Tema tema; final double h, px; final bool cetak, susun; final Tema Function(String)? cariTema;
  /// px = 0 berarti menggambar sebagai garis, tajam di ukuran berapa pun.
  Color warna(String s, [String bawaan = 'i']) => tema.warna(s.isEmpty ? bawaan : s);
}

// ---------- Bingkai foto ----------
typedef _Isi = void Function(Rect);
const _kelabu = <double>[.34, .62, .12, 0, 0, .34, .62, .12, 0, 0, .34, .62, .12, 0, 0, 0, 0, 0, 1, 0];
const putih = Color(0xFFFFFFFF), kertasPutih = Color(0xFFFFFDF8), _teduh = Color(0xFF23110F);
Path ubahJalur(Path p, double s, double x, double y) => p.transform((Matrix4.translationValues(x, y, 0)..scaleByDouble(s, s, 1, 1)).storage);
Path _awan(Rect r) => ubahJalur(jalur('M-.62 .56a.36 .36 0 0 1-.02-.72a.44 .44 0 0 1 .72-.4a.4 .4 0 0 1 .64 .36a.38 .38 0 0 1-.08 .76Z'), r.shortestSide / 2, r.center.dx, r.center.dy);
Path _lengkung(Rect r) => Path()..moveTo(r.left, r.bottom)..lineTo(r.left, r.top + r.width / 2)..arcToPoint(Offset(r.right, r.top + r.width / 2), radius: Radius.circular(r.width / 2))..lineTo(r.right, r.bottom)..close();
Path _hatiR(Rect r, [double k = 1]) => hatiP(r.center.dx, r.top + r.height * .47, min(r.width / 2.12, r.height / 1.7) * k);
Path _oval(Rect r, [double d = 0]) => Path()..addOval(Rect.fromCenter(center: r.center, width: r.width * .84 - d * 2, height: r.height - d * 2));
Path _bulat(Rect r, [double d = 0]) => Path()..addOval(Rect.fromCircle(center: r.center, radius: r.shortestSide / 2 - d));
void _bentukB(Canvas c, Rect r, double q, Path p, _Isi g) { c.drawPath(p, isi(putih)); c.drawPath(p, garis(putih, 2.2 * q)); c.save(); c.clipPath(p); g(Rect.fromCircle(center: r.center, radius: r.shortestSide * .53)); c.restore(); }
void _potong(Canvas c, Path p, VoidCallback f) { c.save(); c.clipPath(p); f(); c.restore(); }
/// Dua puluh bingkai, ditambah piring dan panorama untuk tata letak khusus.
final bingkaiFoto = <String, (String, void Function(Canvas, Rect, Tema, double, _Isi))>{
  'putih': ('Tepi putih', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, putih, .4); g(r.deflate(1.8 * q)); }),
  'polaroid': ('Polaroid', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, kertasPutih, .6); final i = Rect.fromLTRB(r.left + 2.2 * q, r.top + 2.2 * q, r.right - 2.2 * q, r.bottom - 7.4 * q); g(i); kotak(c, i.left, i.top, i.width, .3, const Color(0x1F000000)); }),
  'polos': ('Tanpa bingkai', (c, r, t, q, g) => g(r)),
  'sudut': ('Sudut foto', (c, r, t, q, g) {
    final w = t.bw ? const Color(0xFF111111) : hexWarna(t.k['a']!) == '#e9c46a' ? const Color(0xFFD8B25A) : t.k['b']!, s = 7 * q; kotak(c, r.left, r.top, r.width, r.height, const Color(0xFFFBF6EA), .3); g(r.deflate(1.5 * q));
    for (final (a, b, x, y) in [(r.left, r.top, 1.0, 1.0), (r.right, r.top, -1.0, 1.0), (r.left, r.bottom, 1.0, -1.0), (r.right, r.bottom, -1.0, -1.0)]) { final e = .9 * q; c.drawPath(Path()..moveTo(a - e * x, b - e * y)..relativeLineTo(s * x, 0)..relativeLineTo(-s * x, s * y)..close(), isi(w)); c.drawLine(Offset(a + (s - 1.6 * q) * x, b + .3 * y), Offset(a + .3 * x, b + (s - 1.6 * q) * y), garis(const Color(0x80FFFFFF), .25)); }
  }),
  'perangko': ('Perangko', (c, r, t, q, g) { c.drawPath(gerigiP(r.left, r.top, r.width, r.height, 3.1 * q, 1.02 * q), isi(const Color(0xFFFFFDF6))); g(r.deflate(3 * q)); }),
  'sobek': ('Kertas sobek', (c, r, t, q, g) { c.drawPath(sobekP(r.left, r.top, r.width, r.height, (r.width * 7 + r.height).floor(), 1.2 * q), isi(const Color(0xFFFBF1DA))); final i = r.deflate(2 * q); _potong(c, sobekP(i.left, i.top, i.width, i.height, (r.width * 3 + r.height).floor(), .7 * q), () => g(r.deflate(q))); }),
  'jahit': ('Jahitan', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, t.k['d']!, .8); c.drawPath(garisPutus(Path()..addRRect(RRect.fromRectAndRadius(r.deflate(q), Radius.circular(.4 * q))), [1.5 * q, q]), garis(t.k['b']!, .45 * q)); g(r.deflate(2.6 * q)); }),
  'emas': ('Garis emas', (c, r, t, q, g) { const e = Color(0xFFC9973A); kotak(c, r.left, r.top, r.width, r.height, const Color(0xFFFFFAF0)); c.drawRect(r.deflate(.7 * q), garis(e, .8 * q)); c.drawRect(r.deflate(1.9 * q), garis(e, .25 * q)); g(r.deflate(2.8 * q)); }),
  'hitam': ('Tepi hitam', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, const Color(0xFF16141A), .4); g(r.deflate(1.7 * q)); }),
  'tumpul': ('Sudut tumpul', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, putih, 4 * q); final i = r.deflate(1.6 * q); _potong(c, Path()..addRRect(RRect.fromRectAndRadius(i, Radius.circular(2.8 * q))), () => g(i)); }),
  'film': ('Film', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, const Color(0xFF1A1614)); for (var i = 0; i < 7; i++) { for (final y in [r.top + 1.1 * q, r.bottom - 3.3 * q]) { kotak(c, r.left + r.width * (i + .22) / 7, y, r.width / 13, 2.2 * q, const Color(0xFFEFE6D8), .5 * q); } } g(Rect.fromLTRB(r.left + 1.6 * q, r.top + 4.6 * q, r.right - 1.6 * q, r.bottom - 4.6 * q)); }),
  'bulat': ('Bulat', (c, r, t, q, g) { c.drawPath(_bulat(r), isi(putih)); _potong(c, _bulat(r, 1.7 * q), () => g(Rect.fromCircle(center: r.center, radius: r.shortestSide / 2))); }),
  'oval': ('Oval', (c, r, t, q, g) { c.drawPath(_oval(r), isi(const Color(0xFFC9973A))); c.drawPath(_oval(r, q), isi(const Color(0xFFFFF8EA))); _potong(c, _oval(r, 2 * q), () => g(r)); }),
  'hati': ('Hati', (c, r, t, q, g) { c.drawPath(_hatiR(r), isi(putih)); _potong(c, _hatiR(r, .93), () => g(r.inflate(2 * q))); }),
  'lengkung': ('Lengkung', (c, r, t, q, g) { c.drawPath(_lengkung(r), isi(putih)); _potong(c, _lengkung(r.deflate(1.8 * q)), () => g(r)); }),
  'bunga': ('Kelopak', (c, r, t, q, g) => _bentukB(c, r, q, gelombangP(r.center.dx, r.center.dy, r.shortestSide * .43, 9), g)),
  'bintang': ('Bintang', (c, r, t, q, g) => _bentukB(c, r, q, banyakP(r.center.dx, r.center.dy + r.shortestSide * .03, r.shortestSide / 2, 5, .6), g)),
  'segienam': ('Segi enam', (c, r, t, q, g) => _bentukB(c, r, q, banyakP(r.center.dx, r.center.dy, r.shortestSide * .49, 6), g)),
  'awan': ('Awan', (c, r, t, q, g) => _bentukB(c, r, q, _awan(r), g)),
  'lakban': ('Selotip sudut', (c, r, t, q, g) { g(r); final e = q; for (final (i, (x, y, p)) in [(r.left + e, r.top + e, -45), (r.right - e, r.top + e, 45), (r.left + e, r.bottom - e, 45), (r.right - e, r.bottom - e, -45)].indexed) { c.save(); c.translate(x, y); c.rotate(p * pi / 180); lukisSelotip(c, t.selotip[i % t.selotip.length], min(r.width * .3, 14), 4.4 * q); c.restore(); } }),
  'klip': ('Klip kertas', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, putih, .4); g(r.deflate(1.8 * q)); c.save(); c.translate(r.left + r.width * .7, r.top + 2.6 * q); c.rotate(.14); c.scale(.16 * q); c.drawPath(jalur('M-8 14V-22A8 8 0 0 1 8-22V20A13 13 0 0 1-18 20V-14'), garis(const Color(0xFF8F959D), 4.4)); c.restore(); }),
  'piring': ('Piring', (c, r, t, q, g) { c.drawPath(_bulat(r), isi(putih)); c.drawPath(_bulat(r, r.shortestSide * .025), garis(t.k['b']!, .8 * q)); _potong(c, _bulat(r, r.shortestSide * .09), () => g(Rect.fromCircle(center: r.center, radius: r.shortestSide * .43))); }),
  'panorama': ('Panorama', (c, r, t, q, g) { kotak(c, r.left, r.top, r.width, r.height, putih); g(Rect.fromLTRB(r.left, r.top + 1.6 * q, r.right, r.bottom - 1.6 * q)); }),
};
const _tanpaBayang = {'lakban'};
Path _siluet(String b, Rect r) => switch (b) { 'bulat' || 'piring' => _bulat(r), 'oval' => _oval(r), 'hati' => _hatiR(r), 'lengkung' => _lengkung(r), 'bunga' => gelombangP(r.center.dx, r.center.dy, r.shortestSide * .46, 9), 'bintang' => banyakP(r.center.dx, r.center.dy + r.shortestSide * .03, r.shortestSide * .53, 5, .6), 'segienam' => banyakP(r.center.dx, r.center.dy, r.shortestSide * .52, 6), 'awan' => _awan(r.inflate(1)), 'tumpul' => Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(4))), _ => Path()..addRect(r) };
String bingkaiNya(Doc it, Tema t) { final b = it.s('b'); return b.startsWith('tema:') ? t.bingkai[int.parse(b.substring(5)) % t.bingkai.length] : bingkaiFoto.containsKey(b) ? b : 'putih'; }
/// Foto dengan bingkai, di dalam kotak [r].
void lukisFoto(Canvas c, Doc it, Rect r, Juru j, {String kunci = 'f', bool bayang = true}) {
  final b = bingkaiNya(it, j.tema), q = min(1.0, r.shortestSide / 22);
  if (bayang && !_tanpaBayang.contains(b)) c.drawPath(_siluet(b, r).shift(const Offset(.7, 1.1)), Paint()..color = _teduh.withValues(alpha: .2)..maskFilter = j.px == 0 && j.cetak ? null : const MaskFilter.blur(BlurStyle.normal, .7));
  bingkaiFoto[b]!.$2(c, r, j.tema, q, (z) => isiFoto(c, it, z, j, kunci: kunci));
  final t = it.s('kt'); if (t.isNotEmpty && b == 'polaroid') { final f = j.tema.hurufTulis, u = pasHuruf(t, f, r.width - 5 * q, 4.6 * q * seni.ukur(f)); tulis(c, r.center.dx, r.bottom - 3.7 * q + u * .32, t, f, u, const Color(0xFF3A2C30)); }
}
/// Mengisi kotak dengan foto: bisa dibesarkan dan digeser di dalam bingkainya.
void isiFoto(Canvas c, Doc it, Rect r, Juru j, {String kunci = 'f'}) {
  final f = it.s(kunci), saring = it.s('fl'), m = seni.filter.where((x) => x.$1 == saring).firstOrNull?.$3 ?? (j.tema.bw && saring.isEmpty ? _kelabu : null), warna = m == null ? null : ColorFilter.matrix(m);
  if (f.startsWith('ad:')) { if (warna != null) { c.saveLayer(r, Paint()..colorFilter = warna); } else { c.save(); } lukisGambar(c, 'adegan', f.substring(3), r, penuh: true); c.restore(); return; }
  final z = max(1.0, it.n('z').toDouble()), g = f.isEmpty ? null : laciFoto.ambil(f, r.width * z * (j.px <= 0 ? 12 : j.px));
  if (g == null) {
    kotak(c, r.left, r.top, r.width, r.height, f.isEmpty ? const Color(0xFFF1E9E4) : const Color(0xFFE6DDD8)); if (j.cetak) return; final u = min(9.0, r.shortestSide * .34), o = r.center, w = garis(const Color(0xFFA08F92), u * .09);
    if (f.isEmpty) { c.drawPath(garisPutus(Path()..addRect(r.deflate(1)), const [1.6, 1.2]), garis(const Color(0xFFC9BABB), .4)); c.drawLine(o - Offset(u / 2, 0), o + Offset(u / 2, 0), w); c.drawLine(o - Offset(0, u / 2), o + Offset(0, u / 2), w); }
    return;
  }
  final iw = g.width.toDouble(), ih = g.height.toDouble(), s = max(r.width / iw, r.height / ih) * z, sw = r.width / s, sh = r.height / s, sx = (iw - sw) * (.5 + it.n('px').clamp(-1, 1) / 2), sy = (ih - sh) * (.5 + it.n('py').clamp(-1, 1) / 2);
  c.drawImageRect(g, Rect.fromLTWH(sx, sy, sw, sh), r, Paint()..filterQuality = FilterQuality.medium..colorFilter = warna);
}

// ---------- Tulisan ----------
const gayaTulisan = {'judul': 'Ikut tema', 'polos': 'Polos', 'pita': 'Pita', 'sobek': 'Kertas sobek', 'label': 'Label', 'huruf': 'Huruf tempel', 'neon': 'Neon', 'catatan': 'Kertas catatan', 'garis': 'Tepi putih'};
String _gaya(Doc it, Tema t) => switch (it.s('g')) { 'judul' => t.gayaJudul, 'tulis' => t.alas == 2 ? (t.gayaJudul == 'label' ? 'tempel' : 'catatan') : 'polos', '' => 'polos', final g => g };
String hurufNya(Doc it, Tema t) => switch (it.s('f')) { 'judul' || '' => t.hurufJudul, 'tulis' => t.hurufTulis, final f => f };
typedef Teks = ({List<String> b, double u, double l, double w, double h});
final _teks = <Object, Teks>{};
/// Menata tulisan di dalam lebar bendanya: dipotong per baris, lalu dikecilkan sampai muat. m = 0 berarti bebas memanjang ke bawah.
Teks tataTeks(Doc it, Tema t) {
  final f = hurufNya(it, t), s = it.s('t'), w = it.n('w').toDouble(), m = it.i('m'), g = _gaya(it, t), kunci = (s, f, it.n('u'), w, m, g, it.s('f') == 'judul'); if (_teks.length > 1500) _teks.clear();
  return _teks[kunci] ??= () {
    var u = it.n('u') * (it.s('f') == 'judul' ? 1.0 : seni.ukur(f) * 1.06); final p = switch (g) { 'pita' => 12.0, 'sobek' || 'label' || 'tempel' => 6.0, 'catatan' => 5.0, _ => 0.0 }, l = max(4.0, (w - p) / (g == 'huruf' && m != 1 ? 1.55 : 1)); List<String> b;
    if (m == 1) { b = [s.replaceAll('\n', ' ')]; u = pasHuruf(b.first, f, l, u); if (g == 'huruf') { final x = lebarTeks(b.first, f, u) + b.first.length * u * .3; if (x > w) u *= w / x; } }
    else { b = potongBaris(s, f, u, l); final n = m == 0 ? 9999 : max(m, '\n'.allMatches(s).length + 1); while ((b.length > n || b.any((x) => lebarTeks(x, f, u) > l * 1.02)) && u > 1.4) { u *= .94; b = potongBaris(s, f, u, l); } }
    final jarak = it.n('lh') > 0 ? it.n('lh').toDouble() : u * (g == 'huruf' ? 1.42 : it.s('f') == 'judul' ? 1.1 : 1.16), lb = b.fold(0.0, (a, x) => max(a, g == 'huruf' ? lebarTeks(x, f, u) + x.length * u * .28 : lebarTeks(x, f, u))); return (b: b, u: u, l: jarak, w: lb, h: (b.length - 1) * jarak + u);
  }();
}
/// Judul satu baris yang terpaksa mengecil dipecah jadi beberapa baris, selama hurufnya jadi jelas lebih besar dan tingginya tetap seperti semula.
Doc pecahJudul(Doc d, Tema t) {
  if (d.i('m') != 1 || !d.s('t').trim().contains(' ')) return d; final j = _gaya(d, t) == 'huruf' ? 1.42 : 1.1; var a = d, z = tataTeks(d, t).u;
  for (var m = 2; m <= 4; m++) { final x = {...d, 'm': m, 'u': d.n('u') * 1.1 / (1 + j * (m - 1))}, v = tataTeks(x, t); if (v.b.length <= m && v.u > z * 1.3) { a = x; z = v.u; } }
  return a;
}
bool gelapkah(Color c) => c.computeLuminance() < .36;
double bedaTerang(Color a, Color b) { final x = a.computeLuminance(), y = b.computeLuminance(); return (max(x, y) + .05) / (min(x, y) + .05); }
/// Tinta yang terbaca di atas [alas]: [mau] kalau sudah cukup jelas, kalau tidak warna lain dari temanya.
Color tintaDi(Color alas, Color mau, Tema t) { if (bedaTerang(mau, alas) >= 2.6) return mau; for (final k in const ['i', 'b', 'a', 'q']) { if (bedaTerang(t.k[k]!, alas) >= 4.5) return t.k[k]!; } return alas.computeLuminance() > .3 ? const Color(0xFF3A2C30) : const Color(0xFFFFFDF6); }
/// Penyesuaian tulisan terhadap benda di bawahnya: tinta pengganti, dan bayangan bila alasnya foto.
typedef Alas = ({Color? tinta, Color? bayang});
const _takTentu = Color(0x00000000);
/// Warna sebuah benda di titik [o]. Null bila tidak kena atau tembus pandang, [_takTentu] bila isinya gambar.
Color? _warnaDi(Doc e, Offset o, Juru j) {
  if (e['op'] is num && e.n('op') < .6) return null; final w = e.n('w').toDouble(), h = e.n('h').toDouble(), a = -e.n('r') * pi / 180, d = o - Offset(e.n('x').toDouble(), e.n('y').toDouble()), z = Offset(d.dx * cos(a) - d.dy * sin(a), d.dx * sin(a) + d.dy * cos(a)); if (!batasItem(e, j.tema).contains(z)) return null;
  return switch (e.s('j')) {
    'kertas' => switch (e.s('g')) { 'baris' => null, 'papan' => const Color(0xFF17122B), 'pita' => warnaHex(j.tema.selotip.last.first), _ => j.warna(e.s('c'), 'q') },
    'bentuk' => e.b('kg') ? null : j.warna(e.s('c'), 'a'), 'foto' => bingkaiNya(e, j.tema) == 'polaroid' && z.dy > h / 2 - 7.4 * min(1.0, min(w, h) / 22) ? kertasPutih : _takTentu,
    'tiket' || 'nota' || 'kalender' || 'cuaca' || 'suasana' || 'label' || 'strip' => kertasPutih, 'gambar' || 'peta' || 'film' || 'kartu' || 'amplop' || 'lipat' || 'kantong' || 'popup' || 'lidah' || 'gosok' => _takTentu, _ => null };
}
/// Menyesuaikan tulisan polos dengan alasnya. Warna yang dipilih sendiri tidak pernah diubah.
Alas? alasTulisan(Doc it, Doc hal, Juru j, [List<Doc>? isi]) {
  final t = j.tema, teks = it['j'] == 'teks'; if (!teks && !const {'angka', 'daftar'}.contains(it['j']) || teks && _gaya(it, t) != 'polos') return null; final o = Offset(it.n('x').toDouble(), it.n('y').toDouble()), l = hal.s('latar'); Color? a;
  if ((hal['plat'] ?? false) == true) { a = t.k['q']; } else if (l.startsWith('f:')) { a = hal.n('gelap') >= .4 ? const Color(0xFF1A1216) : _takTentu; } else if (l.startsWith('#')) { a = warnaHex(l); } else if (l.startsWith('2:')) { a = warnaHex((j.cariTema ?? seni.cari)(l.substring(2)).selotip.last.first); }
  else if (l.isNotEmpty && l != t.latar) { final p = seni.tema.where((x) => x.latar == l).firstOrNull; a = t.k[l] ?? (p == null ? null : gelapkah(p.k['i']!) ? kertasPutih : const Color(0xFF1F1720)); }
  for (final e in isi ?? isiHal(hal)) { if (identical(e, it) || e['id'] != null && e['id'] == it['id']) break; if (tampak(e, j)) a = _warnaDi(e, o, j) ?? a; } if (a == null) return null;
  final v = j.warna(it.s('c')); if (a.a == 0) return (tinta: null, bayang: gelapkah(v) ? putih : const Color(0xFF1A1216)); if (it.s('c').startsWith('#')) return null; final w = tintaDi(a, v, t); return w == v ? null : (tinta: w, bayang: null);
}
/// Latar yang terang dan gelapnya bercampur: tulisan terang di atasnya diberi bayangan supaya tetap terbaca.
const _bayangTeks = {'senja': Color(0xFF43202F), 'wayang': Color(0xFF2B120B), 'pasarmalam': Color(0xFF241040), 'laut': Color(0xFF06324F)};
void _berbayang(Juru j, double u, Color v, void Function(Color w, double? tepi) f, [Color? b0]) { final b = b0 ?? (v.computeLuminance() < .5 ? null : _bayangTeks[j.tema.latar]); if (b != null) { for (final (l, o) in const [(.44, .1), (.28, .16), (.14, .3)]) { f(b.withValues(alpha: o), l * max(u, 4)); } } f(v, null); }
void _judulPita(Canvas c, double w, double h, Color a) {
  final k = -w / 2, b = h / 2; for (final s in [1.0, -1.0]) { c.save(); c.scale(s, 1); c.drawPath(Path()..moveTo(k - 5, b - h + 2)..relativeLineTo(9, 0)..relativeLineTo(0, h)..relativeLineTo(-9, 0)..relativeLineTo(3.4, -h / 2)..close(), isi(a)); c.drawPath(Path()..moveTo(k, b)..relativeLineTo(4, 0)..relativeLineTo(0, 2)..close(), isi(const Color(0x47000000))); c.restore(); }
  kotak(c, k, b - h, w, h, a, .4); for (final y in [b - h + 1.1, b - 1.1]) { c.drawPath(garisPutus(Path()..moveTo(k + 1, y)..lineTo(-k - 1, y), const [1.4, 1.1]), garis(const Color(0xBFFFFFFF), .3)); }
}
void lukisCatatan(Canvas c, Rect r, Color f, {int benih = 3, double kasar = .5}) { c.drawPath(sobekP(r.left + .5, r.top + .9, r.width, r.height, benih, kasar), isi(_teduh.withValues(alpha: .16))); c.drawPath(sobekP(r.left, r.top, r.width, r.height, benih, kasar), isi(f)); }
void _lukisTeks(Canvas c, Doc it, Juru j, [Alas? alas]) {
  final t = j.tema, g = _gaya(it, t), f = hurufNya(it, t), x = tataTeks(it, t), a = it.s('a').isEmpty ? 'm' : it.s('a'), w = it.n('w').toDouble(), pc = it.s('c'), u = x.u, tengah = a == 'm' ? 0.0 : a == 'k' ? w / 2 - x.w / 2 : x.w / 2 - w / 2, ax = a == 'm' ? 0.0 : a == 'k' ? w / 2 : -w / 2;
  if (it.s('t').isEmpty) { if (j.susun) tulis(c, 0, u * .3, 'Ketik di sini', f, min(u, w / 7), j.warna(pc).withValues(alpha: .35)); return; }
  Color diKertas(Color w) => pc.startsWith('#') ? w : tintaDi(t.k['q']!, w, t);
  void isiTeks(Color w0, {double? tepi, double dx = 0}) { for (final (i, b) in x.b.indexed) { tulis(c, ax + dx, -x.h / 2 + i * x.l + u * .84, b, f, u, w0, a: a, garis: tepi); } }
  switch (g) {
    case 'pita': c.save(); c.translate(tengah, 0); _judulPita(c, x.w + 9, x.h * 1.0 + u * .22, j.warna(pc, 'a')); c.restore(); isiTeks(gelapkah(j.warna(pc, 'a')) || pc.isEmpty ? const Color(0xFFFFFDF6) : const Color(0xFF2A1A20));
    case 'sobek': lukisCatatan(c, Rect.fromCenter(center: Offset(tengah, 0), width: x.w + 8, height: x.h + u * .34), t.k['q']!, benih: 11); final m = pc.isNotEmpty ? j.warna(pc) : hexWarna(t.k['a']!) == '#ffffff' ? t.k['i']! : t.latar == 'pinus' ? const Color(0xFF2C4A3D) : t.k['a']!; isiTeks(diKertas(m));
    case 'label': final r = Rect.fromCenter(center: Offset(tengah, 0), width: x.w + 9, height: x.h + u * .42), k = u * 1.42 * .32; kotak(c, r.left + .6, r.top + 1, r.width, r.height, _teduh.withValues(alpha: .18), k); kotak(c, r.left, r.top, r.width, r.height, t.k['q']!, k); c.drawRRect(RRect.fromRectAndRadius(r.deflate(1), Radius.circular(max(.4, k - 1))), garis(t.k['b']!, .7)); isiTeks(diKertas(j.warna(pc)));
    case 'tempel': final r = Rect.fromCenter(center: Offset(tengah, u * .06), width: x.w + 6, height: x.h + u * .55); kotak(c, r.left + .5, r.top + .9, r.width, r.height, _teduh.withValues(alpha: .16), u * .7); kotak(c, r.left, r.top, r.width, r.height, t.k['q']!, u * .7); isiTeks(diKertas(j.warna(pc)));
    case 'catatan': c.save(); c.rotate(pi / 180); lukisCatatan(c, Rect.fromCenter(center: Offset(tengah, u * .06), width: x.w + 6, height: x.h + u * .55), t.k['q']!, benih: 23); isiTeks(diKertas(pc.isNotEmpty ? j.warna(pc) : t.latar == 'hitamputih' ? const Color(0xFF141414) : t.k['i']!)); c.restore();
    case 'huruf':
      final warna = pc.isEmpty ? [t.k['a']!, t.k['b']!, t.k['d']!, const Color(0xFF6CBC66)] : [j.warna(pc)]; var n = 0; final acak = acakTetap(it.s('t').length * 7);
      for (final (bi, b) in x.b.indexed) {
        final l = [for (final k in b.split('')) k == ' ' ? u * .3 : lebarTeks(k, f, u) + u * .28], lb = l.fold(0.0, (p, q) => p + q); var px = a == 'm' ? -lb / 2 : a == 'k' ? w / 2 - lb : -w / 2; final y = -x.h / 2 + bi * x.l + u / 2;
        for (final (i, k) in b.split('').indexed) { if (k != ' ') { final e = (acak() - .5) * 11, d = (acak() - .5) * u * .16, v = warna[n % warna.length]; c.save(); c.translate(px + l[i] / 2, y + d); c.rotate(e * pi / 180); kotak(c, -l[i] / 2 + .5, -u * .56 + .7, l[i] - .5, u * 1.18, _teduh.withValues(alpha: .18), .8); kotak(c, -l[i] / 2 + .1, -u * .56, l[i] - .5, u * 1.18, v, .8); tulis(c, 0, u * .35, k, f, u, gelapkah(v) ? putih : v.computeLuminance() > .62 ? const Color(0xFF33302E) : putih); c.restore(); n++; } px += l[i]; }
      }
    case 'neon': final v = j.warna(pc, 'a'); for (final (tb, o) in const [(3.4, .16), (1.8, .3), (.7, .9)]) { isiTeks(v.withValues(alpha: o), tepi: tb * u / 15); } isiTeks(gelapkah(t.k['i']!) && !it.b('gl') ? Color.lerp(v, const Color(0xFF000000), .3)! : const Color(0xFFFFF3FA));
    case 'garis': c.save(); c.translate(u * .03, u * .06); isiTeks(_teduh.withValues(alpha: .18), tepi: u * .3); c.restore(); isiTeks(putih, tepi: u * .3); isiTeks(j.warna(pc, 'a'));
    default: _berbayang(j, u, alas?.tinta ?? j.warna(pc), (w, g) => isiTeks(w, tepi: g), alas?.bayang);
  }
}
/// Batas tulisan yang benar-benar terlihat, untuk garis pilihan dan sentuhan.
Rect _batasTeks(Doc it, Tema t) {
  final x = tataTeks(it, t), g = _gaya(it, t), a = it.s('a').isEmpty ? 'm' : it.s('a'), w = it.n('w').toDouble(), lw = it.s('t').isEmpty ? w * .7 : x.w, u = x.u; final (px, py) = switch (g) { 'pita' => (19.0, u * .22), 'sobek' => (8.0, u * .34), 'label' => (9.0, u * .42), 'tempel' || 'catatan' => (6.0, u * .6), 'huruf' => (.5, u * .3), 'garis' => (u * .3, u * .3), _ => (1.0, u * .1) };
  return Rect.fromCenter(center: Offset(a == 'm' ? 0 : a == 'k' ? w / 2 - lw / 2 : lw / 2 - w / 2, 0), width: lw + px, height: x.h + py);
}
double tinggiTeks(Doc it, Tema t) => tataTeks(it, t).h;

// ---------- Isi otomatis untuk cap dan kartu ----------
Map<String, String> isiTanggal(String kota, String tgl) {
  if (tgl.length < 10) return {if (kota.isNotEmpty) ...{'kota': kota, 'dikota': kota}}; final y = tgl.substring(2, 4), m = tgl.substring(5, 7), h = tgl.substring(8, 10);
  return {if (kota.isNotEmpty) ...{'kota': kota, 'dikota': kota}, 'tgl': '$h.$m.$y', 'tglp': '${tglPendek(tgl)} ${tgl.substring(0, 4)}', 'blnth': namaBulan(tgl), 'dd': h, 'bln': blnPendek(tgl), 'yy': y, 'hari': tglHari(tgl).split(',').first};
}
IsiGambar isiGambarnya(Doc it, Juru j) => IsiGambar(warna: j.warna(it.s('c'), 'a'), teks: it['tx'] is List ? it.l<String>('tx') : null, otomatis: isiTanggal(it.s('kt'), it.s('tg')));
/// Tulisan bawaan di sebuah cap atau kartu, untuk diisikan ke formulir saat pertama kali diubah.
List<String> teksBawaan(String jenis, String nama, [Map<String, String> oto = const {}]) => [for (final m in RegExp(r'<text([^>]*)>([^<]*)</text>').allMatches(seni.gambar(jenis, nama)?.svg ?? '')) () { final k = RegExp(r'data-p="(\w+)"').firstMatch(m[1]!)?[1]; return oto[k] ?? m[2]!.replaceAll('&amp;', '&').replaceAll('&lt;', '<'); }()];

/// Jenis tiap baris tulisan di sebuah cap atau kartu: 'kota', bagian tanggal, atau '' untuk tulisan biasa.
List<String> barisBawaan(String jenis, String nama) => [for (final m in RegExp(r'<text([^>]*)>').allMatches(seni.gambar(jenis, nama)?.svg ?? '')) RegExp(r'data-p="(\w+)"').firstMatch(m[1]!)?[1] ?? ''];

// ---------- Kartu yang terisi sendiri ----------
String stikerCuaca(int k) => k == 0 ? 'matahari' : k <= 2 ? 'berawan' : k == 3 || k == 45 || k == 48 ? 'awan' : k >= 95 ? 'petir' : k >= 71 && k <= 77 || k == 85 || k == 86 ? 'salju' : 'hujan';
void _stk(Canvas c, Juru j, String s, double x, double y, double u, [double r = 0]) { c.save(); c.translate(x, y); c.rotate(r * pi / 180); lukisStiker(c, s, Rect.fromCenter(center: Offset.zero, width: u, height: u), px: j.px); c.restore(); }
const _tinta = Color(0xFF2A2226), _tintaRedup = Color(0xFF6B6064), _mesin = 'Courier Prime';
void _bayangKotak(Canvas c, double w, double h, [double r = 1]) => kotak(c, .7, 1.1, w, h, _teduh.withValues(alpha: .2), r);
Path _tiketP(double w, double h, double sx, [double r = 1.6]) => Path()..moveTo(r, 0)..lineTo(sx - 2, 0)..arcToPoint(Offset(sx + 2, 0), radius: const Radius.circular(2), clockwise: false)..lineTo(w - r, 0)..arcToPoint(Offset(w, r), radius: Radius.circular(r))..lineTo(w, h - r)..arcToPoint(Offset(w - r, h), radius: Radius.circular(r))..lineTo(sx + 2, h)..arcToPoint(Offset(sx - 2, h), radius: const Radius.circular(2), clockwise: false)..lineTo(r, h)..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))..lineTo(0, r)..arcToPoint(Offset(r, 0), radius: Radius.circular(r))..close();
const jenisTiket = {'pesawat': ('Pesawat', 'Tiket pesawat', 'pesawat'), 'kereta': ('Kereta', 'Tiket kereta', 'kereta'), 'bus': ('Bus', 'Tiket bus', 'bus'), 'kapal': ('Kapal', 'Tiket kapal', 'perahu'), 'bioskop': ('Bioskop', 'Tiket bioskop', 'rol'), 'masuk': ('Tempat wisata', 'Tanda masuk', 'bianglala')};
/// Bidang 82 × 28. dr, ke, tg, kr (kursi), nm (nama), jn.
void _tiket(Canvas c, Doc it, Juru j) {
  final a = j.warna(it.s('c'), 'a'), jn = jenisTiket[it.s('jn')] ?? jenisTiket['pesawat']!, dua = it.s('ke').isNotEmpty, kepala = gelapkah(a) || a.computeLuminance() < .5 ? putih : _tinta, p = _tiketP(82, 28, 58); c.drawPath(p.shift(const Offset(.7, 1.1)), isi(_teduh.withValues(alpha: .2))); c.drawPath(p, isi(const Color(0xFFFFFDF6))); _potong(c, p, () => kotak(c, 0, 0, 82, 7, a)); c.drawPath(garisPutus(Path()..moveTo(58, 3)..lineTo(58, 26), const [1, 1]), garis(const Color(0xFFB8AEA2), .35));
  final kp = it.s('jd').isEmpty ? jn.$2 : it.s('jd'); tulis(c, 4, 4.9, kp, 'Gabarito', pasHuruf(kp, 'Gabarito', 50, 3.4), kepala, a: 'a'); final nm = it.s('nm'); if (nm.isNotEmpty) tulis(c, 70, 4.9, nm, 'Gabarito', pasHuruf(nm, 'Gabarito', 20, 3.2), kepala);
  final dr = it.s('dr').isEmpty ? 'Dari mana' : it.s('dr');
  if (dua) { final ke = it.s('ke'), u = min(pasHuruf(dr, _mesin, 19, 8.4), pasHuruf(ke, _mesin, 19, 8.4)); tulis(c, 4, 17, dr, _mesin, u, _tinta, a: 'a'); tulis(c, 54, 17, ke, _mesin, u, _tinta, a: 'k'); final x1 = 4 + lebarTeks(dr, _mesin, u) + 2, x2 = 54 - lebarTeks(ke, _mesin, u) - 2; if (x2 - x1 > 6) { c.drawPath(garisPutus(Path()..moveTo(x1, 14.6)..lineTo(x2, 14.6), const [1.2, 1]), garis(j.tema.k['b']!, .5)); _stk(c, j, jn.$3, (x1 + x2) / 2, 14.2, min(10, x2 - x1)); } }
  else { tulis(c, 4, 17, dr, _mesin, pasHuruf(dr, _mesin, 38, 7.4), _tinta, a: 'a'); _stk(c, j, jn.$3, 50, 14.4, 11); }
  final tg = it.s('tg').length >= 10 ? '${tglPendek(it.s('tg'))} ${it.s('tg').substring(0, 4)}' : it.s('tg'); tulis(c, 4, 23.6, tg, _mesin, 3, _tintaRedup, a: 'a'); tulis(c, 54, 23.6, it.s('kr'), _mesin, 3, _tintaRedup, a: 'k');
  for (var i = 0; i < 17; i++) { kotak(c, 61.6 + i * 1.08, 10, const [.5, .8, .3][i * 7 % 3], 14, _tinta); }
}
double tinggiNota(Doc it) => 27 + it.l<Object>('br').length.clamp(1, 12) * 5.6;
/// Bidang 50 × [tinggiNota]. jd, tg, br: [[nama, jumlah]].
void _nota(Canvas c, Doc it, Juru j) {
  final h = tinggiNota(it), p = Path()..moveTo(0, 0)..lineTo(50, 0)..lineTo(50, h - 2.4), br = it.l<Object>('br').take(12).toList(); for (var i = 0; i < 10; i++) { p.lineTo(50 - (i + .5) * 5, h); p.lineTo(50 - (i + 1) * 5, h - 2.4); } p.close(); c.drawPath(p.shift(const Offset(.7, 1.1)), isi(_teduh.withValues(alpha: .18))); c.drawPath(p, isi(putih));
  final jd = it.s('jd').isEmpty ? 'Belanja liburan' : it.s('jd'); tulis(c, 25, 7.4, jd, _mesin, pasHuruf(jd, _mesin, 42, 4.6), _tinta); tulis(c, 25, 11.8, it.s('tg').length >= 10 ? tglP(it.s('tg')) : it.s('tg'), _mesin, 2.8, _tintaRedup); void batas(double y) => c.drawPath(garisPutus(Path()..moveTo(4, y)..lineTo(46, y), const [1.1, .9]), garis(_tinta, .3)); batas(14.4); num total = 0;
  final u = br.fold(3.3, (u, b) => min(u, 3.3 * 41 / max(1, lebarTeks('${(b as List)[0]} ${ribuan(b[1] as num)}', _mesin, 3.3)))).clamp(2.5, 3.3);
  for (final (i, b) in br.indexed) { final l = b as List, n = '${l[0]}', v = l[1] as num, y = 19.6 + i * 5.6; total += v; final a = ribuan(v), wa = lebarTeks(a, _mesin, u); var s = n; while (s.length > 3 && lebarTeks(s, _mesin, u) > 40.5 - wa) { s = s.substring(0, s.length - 1); } tulis(c, 4, y, s == n ? s : '${s.substring(0, s.length - 1).trimRight()}…', _mesin, u, _tinta, a: 'a'); tulis(c, 46, y, a, _mesin, u, _tinta, a: 'k'); }
  if (br.isEmpty) tulis(c, 25, 19.6, 'Belum ada pengeluaran', _mesin, 3, _tintaRedup); final y = 16.4 + max(1, br.length) * 5.6; batas(y); tulis(c, 4, y + 5.4, 'Total', _mesin, 3.9, _tinta, a: 'a'); tulis(c, 46, y + 5.4, rp(it['tt'] is num ? it.n('tt') : total), _mesin, 3.9, _tinta, a: 'k');
}
/// Tiap hari 18 × 26. is: [[tgl, kode, maks]].
void _cuaca(Canvas c, Doc it, Juru j) {
  final L = it.l<Object>('is'), n = max(1, L.length); _bayangKotak(c, n * 18, 27, 2.4); kotak(c, 0, 0, n * 18, 27, const Color(0xFFFFFDF8), 2.4); if (L.isEmpty) { _stk(c, j, 'berawan', 9, 11, 13); return tulis(c, 9, 23, 'Cuaca', 'Gabarito', 4, _tinta); }
  for (final (i, x) in L.indexed) { final l = x as List, tg = '${l[0]}', X = i * 18.0 + 9; if (i > 0) c.drawPath(garisPutus(Path()..moveTo(i * 18, 4)..lineTo(i * 18, 23), const [.8, .9]), garis(const Color(0xFFD9CFC6), .3)); tulis(c, X, 5.4, tg.length >= 10 ? '${tg.substring(8, 10)}/${tg.substring(5, 7)}' : tg, 'Figtree', 3, _tintaRedup); _stk(c, j, stikerCuaca((l[1] as num).toInt()), X, 13, 12.4); tulis(c, X, 24, '${(l[2] as num).round()}°', 'Gabarito', 4.8, _tinta); }
}
/// Tiap angka 21 × 22. is: [[angka, satuan]].
void _angka(Canvas c, Doc it, Juru j, [Alas? alas]) {
  final L = it.l<Object>('is'), t = j.tema, kertas = it.b('ks') || t.alas == 2, w = kertas && !it.s('c').startsWith('#') ? tintaDi(t.k['q']!, j.warna(it.s('c')), t) : alas?.tinta ?? j.warna(it.s('c')); if (kertas) { final W = max(1, L.length) * 21.0; lukisCatatan(c, Rect.fromLTWH(-2, 0, W + 4, 23), t.k['q']!, benih: 17); }
  for (final (i, x) in L.indexed) { final l = x as List, a = '${l[0]}', b = '${l[1]}', X = i * 21.0 + 10.5; _berbayang(j, 6, w, (w, g) { tulis(c, X, 12.6, a, t.hurufJudul, pasHuruf(a, t.hurufJudul, 19, 11), w, garis: g); tulis(c, X, 19, b, t.hurufTulis, pasHuruf(b, t.hurufTulis, 19, 4.8 * seni.ukur(t.hurufTulis)), w, garis: g); }, kertas ? null : alas?.bayang); }
}
const warnaRasa = [Color(0xFF6A8FC8), Color(0xFF7FB3C9), Color(0xFFF2CF6A), Color(0xFFF5A94A), Color(0xFFEF6F7E)];
void lukisRasa(Canvas c, Offset o, double r, int n) {
  final f = warnaRasa[(n - 1).clamp(0, 4)]; c.drawCircle(o + Offset(r * .05, r * .09), r, isi(_teduh.withValues(alpha: .16))); c.drawCircle(o, r, isi(putih)); c.drawCircle(o, r * .88, isi(f)); final g = garis(const Color(0xFF3A2430), r * .12), m = isi(const Color(0xFF3A2430));
  if (n >= 5) { for (final s in [-1, 1]) { c.drawPath(Path()..moveTo(o.dx + s * r * .36 - r * .16, o.dy - r * .06)..quadraticBezierTo(o.dx + s * r * .36, o.dy - r * .36, o.dx + s * r * .36 + r * .16, o.dy - r * .06), g); } } else { for (final s in [-1, 1]) { c.drawCircle(o + Offset(s * r * .34, -r * .14), r * .09, m); } }
  final y = o.dy + r * .3, l = const [-.26, -.12, 0.0, .24, .42][(n - 1).clamp(0, 4)]; if (n >= 5) { c.drawPath(Path()..moveTo(o.dx - r * .42, y - r * .08)..quadraticBezierTo(o.dx, y + r * .78, o.dx + r * .42, y - r * .08)..close(), m); } else { c.drawPath(Path()..moveTo(o.dx - r * .36, y - r * l * .3)..quadraticBezierTo(o.dx, y + r * l * 1.5, o.dx + r * .36, y - r * l * .3), g); }
}
/// Tiap hari 16 × 22. is: [[tgl, rasa]].
void _suasana(Canvas c, Doc it, Juru j) {
  final L = it.l<Object>('is'), t = j.tema, n = max(1, L.length); if (t.alas == 2 || it.b('ks')) lukisCatatan(c, Rect.fromLTWH(-1, 0, n * 16 + 2, 22), t.k['q']!, benih: 19);
  for (final (i, x) in (L.isEmpty ? const [['', 4]] : L).indexed) { final l = x as List, tg = '${l[0]}', X = i * 16.0 + 8; lukisRasa(c, Offset(X, 9), 6.4, (l[1] as num).toInt()); tulis(c, X, 20, tg.length >= 10 ? '${int.parse(tg.substring(8, 10))} ${blnPendek(tg)}' : tg, t.hurufTulis, 3.6 * seni.ukur(t.hurufTulis), j.warna(it.s('c'))); }
}
/// Bidang 86 × 83. bl: 'yyyy-MM', ft: {hari: id foto}.
void _kalender(Canvas c, Doc it, Juru j) {
  final a = j.warna(it.s('c'), 'a'), bl = it.s('bl').length >= 7 ? it.s('bl') : hariIni.substring(0, 7), d1 = tg('$bl-01'), n = DateTime(d1.year, d1.month + 1, 0).day, geser = d1.weekday - 1, baris = ((n + geser) / 7).ceil(), ft = it.m('ft'), h = 75 / baris; const k = 86 / 7;
  kotak(c, .7, 1.1, 86, 83, _teduh.withValues(alpha: .18), .8); kotak(c, 0, 0, 86, 83, const Color(0xFFFFFDF6), .8); kotak(c, 0, 0, 86, 8, a, .8); for (var i = 0; i < 7; i++) { tulis(c, k * (i + .5), 5.6, 'SSRKJSM'[i], 'Gabarito', 4, a.computeLuminance() > .5 ? _tinta : putih); }
  for (var d = 1; d <= n; d++) { final q = d - 1 + geser, x = q % 7 * k, y = 8 + q ~/ 7 * h, f = ft['$d']; if (f != null) isiFoto(c, {'f': f}, Rect.fromLTWH(x + .5, y + .5, k - 1, h - 1), j); if (f != null) tulis(c, x + 1.4, y + 4.2, '$d', 'Gabarito', 3.3, const Color(0x99000000), a: 'a', garis: .9); tulis(c, x + 1.4, y + 4.2, '$d', 'Gabarito', 3.3, f != null ? putih : it.l<int>('tr').contains(d) ? a : const Color(0xFF5B5257), a: 'a'); }
  final g = garis(const Color(0xFFD9D0C6), .2); for (var i = 1; i < 7; i++) { c.drawLine(Offset(k * i, 8), Offset(k * i, 83), g); } for (var i = 1; i < baris; i++) { c.drawLine(Offset(0, 8 + h * i), Offset(86, 8 + h * i), g); }
}
/// Bidang 84 × 62. tt: [[lon, lat, nama]].
void _peta(Canvas c, Doc it, Juru j) {
  final T = [for (final x in it.l<Object>('tt')) x as List], t = j.tema, a = j.warna(it.s('c'), 'a'); kotak(c, .7, 1.1, 84, 62, _teduh.withValues(alpha: .2), .5); const bidangPeta = Rect.fromLTWH(0, 0, 84, 62), air = Color(0xFFA9D3E6), darat = Color(0xFFDCEBC9), tepi = Color(0xFF9FBF86);
  final o = [for (final x in T) titikPeta(x[0] as num, x[1] as num)]; c.save(); c.clipRect(bidangPeta); Offset l(Offset w, Offset p, double s) => (w - p) * s + bidangPeta.center;
  if (o.isEmpty) { kotak(c, 0, 0, 84, 62, darat); c.drawPath(jalur('M50-2Q40 22 62 34T86 64V-2Z'), isi(air)); c.drawPath(jalur('M-2 20L30 28L22 64M30 28L44-2'), garis(putih, 1.6)); }
  else {
    var r = o.fold(Rect.fromCircle(center: o.first, radius: .004), (r, x) => r.expandToInclude(Rect.fromCircle(center: x, radius: .004))); final luas = r.longestSide; r = r.inflate(max(.02, luas * .16)); final p = r.center, s = min(74 / r.width, 46 / r.height), titik = [for (final x in o) l(x, p, s) + const Offset(0, 2)]; lukisDaratan(c, bidangPeta, p, s, air, darat, tepi);
    if (luas < .6) { final q = acakTetap((o.first.dx * 1000).round()); for (var i = 0; i < 6; i++) { final x = q() * 84, y = q() * 62; c.drawPath(Path()..moveTo(i.isEven ? -2 : x, i.isEven ? y : -2)..quadraticBezierTo(q() * 84, q() * 62, i.isEven ? 86 : q() * 84, i.isEven ? q() * 62 : 64), garis(putih.withValues(alpha: .75), i < 2 ? 1.5 : .8)); } }
    if (titik.length > 1) { final jl = Path()..moveTo(titik.first.dx, titik.first.dy); for (var i = 1; i < titik.length; i++) { final x = titik[i - 1], y = titik[i], m = Offset.lerp(x, y, .5)!, d = y - x; jl.quadraticBezierTo(m.dx - d.dy * .14, m.dy + d.dx * .14, y.dx, y.dy); } c.drawPath(jl, garis(putih.withValues(alpha: .8), 2.4)); c.drawPath(garisPutus(jl, const [2.6, 2.2]), garis(a, 1.3)); }
    final pakai = <Rect>[]; for (final (i, x) in titik.indexed) { c.drawCircle(x, i == 0 || i == titik.length - 1 ? 2.2 : 1.6, isi(putih)); c.drawCircle(x, i == 0 || i == titik.length - 1 ? 1.5 : 1, isi(a)); }
    for (final (i, x) in titik.indexed) { final n = T[i].length > 2 ? '${T[i][2]}' : ''; if (n.isEmpty) continue; final w = lebarTeks(n, 'Gabarito', 3.6), kiri = x.dx + w + 4 > 83, k = Rect.fromLTWH(kiri ? x.dx - w - 3 : x.dx + 2.6, x.dy - 3.4, w + .8, 4.4); if (pakai.any((q) => q.overlaps(k)) || k.top < 0 || k.bottom > 62) continue; pakai.add(k); tulis(c, k.left, x.dy + .6, n, 'Gabarito', 3.6, putih, a: 'a', garis: 1); tulis(c, k.left, x.dy + .6, n, 'Gabarito', 3.6, const Color(0xFF3A2C30), a: 'a'); }
  }
  c.restore(); c.drawRRect(RRect.fromRectAndRadius(bidangPeta, const Radius.circular(.5)), garis(putih, 1.6)); if (t.alas == 0 && t.bw) c.drawRect(bidangPeta, garis(_tinta, .3));
}
/// Bidang 64 × 42. t: tulisan di label, dt: lama rekaman.
/// Roda kaset yang sedang berputar, dihitung dari tengah kaset 64 × 42. [v] satu putaran penuh dari 0 sampai 1.
void rodaKaset(Canvas c, double v) { for (final x in const [-12.0, 12.0]) { c.save(); c.translate(x, 0); c.rotate(v * 2 * pi); c.drawCircle(Offset.zero, 4.4, isi(const Color(0xFFF7EFE2))); for (var i = 0; i < 6; i++) { c.rotate(pi / 3); kotak(c, -.5, 1.4, 1, 1.8, const Color(0xFF3A2A22)); } c.restore(); } }
void _kaset(Canvas c, Doc it, Juru j) {
  final a = j.warna(it.s('c'), 'a'), b = j.tema.k['b']!; kotak(c, .7, 1.2, 64, 42, _teduh.withValues(alpha: .2), 4); kotak(c, 0, 0, 64, 42, a, 4); kotak(c, 5, 4, 54, 25, const Color(0xFFFFF6E2), 2); kotak(c, 5, 11, 54, 2.4, b); final s = it.s('t').isEmpty ? 'Suara liburan' : it.s('t'); tulis(c, 32, 9.6, s, 'Gochi Hand', pasHuruf(s, 'Gochi Hand', 48, 6), const Color(0xFF5A3A24));
  kotak(c, 14, 15, 36, 12, const Color(0xFF3A2A22), 6); for (final x in [20.0, 44.0]) { c.drawCircle(Offset(x, 21), 4.4, isi(const Color(0xFFF7EFE2))); for (var i = 0; i < 6; i++) { c.save(); c.translate(x, 21); c.rotate(i * pi / 3); kotak(c, -.5, 1.4, 1, 1.8, const Color(0xFF3A2A22)); c.restore(); } }
  kotak(c, 27, 17.6, 10, 6.8, const Color(0xFF8A6A54), 1); c.drawPath(jalur('M14 42L17 32H47L50 42Z'), isi(Color.lerp(a, Colors.black, .22)!)); final d = it.i('dt'); if (d > 0) tulis(c, 32, 39.6, '${d ~/ 60}.${p2(d % 60)}', _mesin, 4, putih); for (final x in [4.0, 60.0]) { c.drawCircle(Offset(x, 38), 1.1, isi(const Color(0x55000000))); }
}
/// Label plastik timbul. Tinggi 11, lebar mengikuti tulisannya.
double lebarLabel(String s) => max(14, 8 + s.length * 6.4);
void _label(Canvas c, Doc it, Juru j) {
  final s = it.s('t').isEmpty ? 'LABEL' : it.s('t').toUpperCase(), w = lebarLabel(s), a = j.warna(it.s('c'), '#1f1d24'); kotak(c, .5, .9, w, 11, _teduh.withValues(alpha: .24), .8); kotak(c, 0, 0, w, 11, a, .8); kotak(c, 0, .6, w, .5, const Color(0x40FFFFFF)); kotak(c, 0, 9.9, w, .5, const Color(0x33000000));
  for (final (i, k) in s.split('').indexed) { final x = 4 + i * 6.4 + 3.2; tulis(c, x + .25, 8.5, k, 'Archivo Black', 7.4, const Color(0x59000000)); tulis(c, x, 8.2, k, 'Archivo Black', 7.4, const Color(0xF2FFFFFF)); }
}
/// Bidang 33 × 118, tempat empat foto berjajar.
void _film(Canvas c) { kotak(c, .8, 1.2, 33, 118, _teduh.withValues(alpha: .22)); kotak(c, 0, 0, 33, 118, const Color(0xFF1A1614)); for (var i = 0; i < 20; i++) { for (final x in [1.2, 29.4]) { kotak(c, x, 2 + i * 5.85, 2.4, 3, const Color(0xFFEFE6D8), .6); } } }
const jenisKertas = {'sobek': 'Sobek', 'rata': 'Rata', 'garis': 'Bergaris', 'kotak': 'Berkotak', 'titik': 'Bertitik', 'tempel': 'Tempel', 'bulat': 'Bulat', 'pos': 'Kartu pos', 'pita': 'Berpola', 'papan': 'Papan lampu'};
void _kertas(Canvas c, Doc it, Juru j) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), r = Rect.fromCenter(center: Offset.zero, width: w, height: h), f = j.warna(it.s('c'), 'q'), g = it.s('g').isEmpty ? 'sobek' : it.s('g'), gr = f.computeLuminance() < .3 ? const Color(0x55FFFFFF) : const Color(0x3D6B7F96), b = isi(_teduh.withValues(alpha: .18));
  if (g == 'sobek') return lukisCatatan(c, r, f, benih: 17, kasar: .7);
  if (g == 'baris') { final n = max(1, it.i('n')), a = garis(j.warna(it.s('c')).withValues(alpha: .4), .2); for (var i = 0; i < n; i++) { final y = r.top + h * (i + 1) / n; c.drawLine(Offset(r.left, y), Offset(r.right, y), a); } return; }
  if (g == 'papan') { final k = RRect.fromRectAndRadius(r, Radius.circular(min(2.6, h * .2))), v = f.computeLuminance() < .16 ? Color.lerp(f, const Color(0xFFFFFFFF), .5)! : f; c.drawRRect(k.shift(const Offset(.7, 1.1)), b); c.drawRRect(k, isi(const Color(0xFF17122B))); for (final (l, o) in const [(2.2, .14), (1.2, .32), (.45, 1.0)]) { c.drawRRect(k.deflate(min(1.5, h * .1)), garis(v.withValues(alpha: o), l)); } return; }
  if (g == 'bulat') { c.drawOval(r.shift(const Offset(.6, 1)), b); c.drawOval(r, isi(f)); c.drawOval(r.deflate(1.4), garis(j.tema.k['a']!, .5)); return; }
  final k = RRect.fromRectAndRadius(r, Radius.circular(g == 'tempel' ? .2 : 1)); c.drawRRect(k.shift(const Offset(.7, 1.1)), b); c.drawRRect(k, isi(f)); c.save(); c.clipRRect(k);
  switch (g) {
    case 'garis': for (var y = r.top + 8.0; y < r.bottom - 1; y += 6) { c.drawLine(Offset(r.left, y), Offset(r.right, y), garis(gr, .25)); } c.drawLine(Offset(r.left + 7, r.top), Offset(r.left + 7, r.bottom), garis(const Color(0x66E0707C), .3));
    case 'kotak': for (var y = r.top + 4.0; y < r.bottom; y += 4) { c.drawLine(Offset(r.left, y), Offset(r.right, y), garis(gr, .18)); } for (var x = r.left + 4.0; x < r.right; x += 4) { c.drawLine(Offset(x, r.top), Offset(x, r.bottom), garis(gr, .18)); }
    case 'titik': for (var y = r.top + 3.0; y < r.bottom; y += 4) { for (var x = r.left + 3.0; x < r.right; x += 4) { c.drawCircle(Offset(x, y), .3, isi(gr)); } }
    case 'tempel': c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + min(7, h * .16)), isi(const Color(0x14000000))); c.drawPath(Path()..moveTo(r.right - 6, r.bottom)..lineTo(r.right, r.bottom - 6)..lineTo(r.right, r.bottom)..close(), isi(const Color(0x1F000000)));
    case 'pos': final x = r.left + w * .535; c.drawLine(Offset(x, r.top + h * .13), Offset(x, r.bottom - h * .11), garis(const Color(0xFFB9AB9C), .35)); for (var i = 0; i < 4; i++) { final y = r.top + h * (.52 + i * .118); c.drawLine(Offset(r.left + w * .595, y), Offset(r.left + w * .94, y), garis(const Color(0xFFB9AB9C), .3)); }
    case 'pita': final s = j.tema.selotip.last, m = catMotif(warnaHex(s[0]), warnaHex(s[1]), s[2], redup: .8, skala: 2); c.drawRect(r, isi(warnaHex(s[0]))); if (m != null) { c.translate(r.left, r.top); c.drawRect(Rect.fromLTWH(0, 0, w, h), m); }
  }
  c.restore();
}
const jenisGaris = {'putus': 'Putus-putus', 'titik': 'Titik', 'lurus': 'Lurus', 'ganda': 'Ganda', 'ombak': 'Ombak', 'panah': 'Panah', 'lengkung': 'Panah lengkung'};
void _garis(Canvas c, Doc it, Juru j) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), a = j.warna(it.s('c'), 'a'), t = it.n('tb') > 0 ? it.n('tb').toDouble() : .7, l = Path()..moveTo(-w / 2, 0)..lineTo(w / 2, 0);
  switch (it.s('g')) {
    case 'titik': c.drawPath(garisPutus(l, [.01, t * 2.6]), garis(a, t * 1.3)); case 'lurus': c.drawPath(l, garis(a, t)); case 'ganda': c.drawPath(l.shift(Offset(0, -t)), garis(a, t * .6)); c.drawPath(l.shift(Offset(0, t)), garis(a, t * .6));
    case 'ombak': final p = Path()..moveTo(-w / 2, 0); for (var x = 0.0; x < w - 1; x += 6) { p..relativeQuadraticBezierTo(1.5, -2.2, 3, 0)..relativeQuadraticBezierTo(1.5, 2.2, 3, 0); } c.drawPath(p, garis(a, t));
    case 'panah': c.drawPath(l, garis(a, t)); c.drawPath(Path()..moveTo(w / 2 - 3.4, -2.4)..lineTo(w / 2, 0)..lineTo(w / 2 - 3.4, 2.4), garis(a, t));
    case 'lengkung': c.drawPath(Path()..moveTo(-w / 2, -h / 2)..quadraticBezierTo(0, h * .9, w / 2, -h / 2), garis(a, t)); c.drawPath(Path()..moveTo(w / 2 - 5, -h / 2 - .6)..lineTo(w / 2, -h / 2)..lineTo(w / 2 - 1.6, -h / 2 + 4.6), garis(a, t));
    default: c.drawPath(garisPutus(l, [t * 2.8, t * 2.4]), garis(a, t));
  }
}
const jenisBentuk = {'bulat': 'Bulat', 'kotak': 'Kotak', 'tumpul': 'Tumpul', 'hati': 'Hati', 'bintang': 'Bintang', 'segitiga': 'Segitiga', 'bunga': 'Kelopak', 'awan': 'Awan', 'segienam': 'Segi enam'};
Path _bentukP(String g, Rect r) => switch (g) { 'kotak' => Path()..addRect(r), 'tumpul' => Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide * .18))), 'hati' => _hatiR(r), 'bintang' => banyakP(r.center.dx, r.center.dy + r.shortestSide * .04, r.shortestSide * .52, 5, .48), 'segitiga' => Path()..moveTo(r.center.dx, r.top)..lineTo(r.right, r.bottom)..lineTo(r.left, r.bottom)..close(), 'bunga' => gelombangP(r.center.dx, r.center.dy, r.shortestSide * .44, 9), 'awan' => _awan(r), 'segienam' => banyakP(r.center.dx, r.center.dy, r.shortestSide / 2, 6), _ => Path()..addOval(r) };
void _bentuk(Canvas c, Doc it, Rect r, Juru j) { final p = _bentukP(it.s('g'), r), a = j.warna(it.s('c'), 'a'); it.b('kg') ? c.drawPath(p, garis(a, max(.4, it.n('tb').toDouble()))) : c.drawPath(p, isi(a)); }
void _daftar(Canvas c, Doc it, Juru j, [Alas? alas]) {
  final t = j.tema, w = it.n('w').toDouble(), L = [for (final x in it.l<Object>('is')) x as List], f = t.hurufTulis, h = it.n('h').toDouble(), baris = h / max(1, L.length), kc = min(1.0, baris / 11), k = seni.ukur(f) * kc, i0 = alas?.tinta ?? j.warna(it.s('c')); c.translate(-w / 2, -h / 2);
  for (final (i, x) in L.indexed) { final y = i * baris + baris * .42, a = '${x[0]}', b = x.length > 1 ? '${x[1]}' : '', ok = x.length > 2 && x[2] == true; c.save(); c.translate(0, y); c.scale(kc); c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -4, 4.4, 4.4), const Radius.circular(.6)), garis(i0, .5)); if (ok) c.drawPath(jalur('M1 -2l1.6 1.8l3.6-5'), garis(t.k['a']!, .9)); c.restore(); _berbayang(j, 5 * kc, i0, (w0, g) { tulis(c, 7, y - .2 * kc, a, f, pasHuruf(a, f, w - 7, 5.6 * k), w0, a: 'a', garis: g); if (b.isNotEmpty) tulis(c, 7, y + 4.8 * kc, b, f, pasHuruf(b, f, w - 7, 4.2 * k), g == null ? w0.withValues(alpha: .86) : w0, a: 'a', garis: g); }, alas?.bayang); }
}
void _hurufFoto(Canvas c, Doc it, Juru j) {
  final t = j.tema, f = hurufNya({'f': it['hf']}, t), s = it.s('t').isEmpty ? 'Libur' : it.s('t'), w = it.n('w').toDouble(), h = it.n('h').toDouble(), u = pasHuruf(s, f, w, h * 1.25), y = u * .34, r = Rect.fromCenter(center: Offset.zero, width: w + 6, height: u * 1.4); tulis(c, .7, y + 1.1, s, f, u, _teduh.withValues(alpha: .25), garis: 2.6); tulis(c, 0, y, s, f, u, putih, garis: 2.8);
  c.saveLayer(r, Paint()); tulis(c, 0, y, s, f, u, putih); c.saveLayer(r, Paint()..blendMode = BlendMode.srcIn); isiFoto(c, it, Rect.fromCenter(center: Offset.zero, width: w, height: max(u * 1.1, w * .5)), j); c.restore(); c.restore();
}

// ---------- Coretan ----------
const alatCoret = {'pena': 'Pena', 'spidol': 'Spidol', 'stabilo': 'Stabilo', 'krayon': 'Krayon', 'air': 'Cat air', 'putih': 'Pena putih', 'glitter': 'Glitter', 'panah': 'Panah'};
const tebalCoret = {'pena': .7, 'spidol': 2.2, 'stabilo': 5.4, 'krayon': 2.6, 'air': 9.0, 'putih': .9, 'glitter': 4.0, 'panah': 1.1};
Path jalurCoret(List<double> t) {
  final p = Path(); if (t.length < 2) return p; p.moveTo(t[0], t[1]); if (t.length < 5) { p.lineTo(t[t.length - 2] + .01, t[t.length - 1]); return p; }
  for (var i = 2; i + 3 < t.length; i += 2) { p.quadraticBezierTo(t[i], t[i + 1], (t[i] + t[i + 2]) / 2, (t[i + 1] + t[i + 3]) / 2); } p.lineTo(t[t.length - 2], t[t.length - 1]); return p;
}
/// Satu goresan: a alat, c warna, w tebal, t titik-titiknya.
void lukisGoresan(Canvas c, Doc g, Juru j) {
  final t = [for (final x in g.l<num>('t')) x.toDouble()], a = g.s('a'), w = g.n('w') > 0 ? g.n('w').toDouble() : tebalCoret[a] ?? 1, f = j.warna(g.s('c'), a == 'putih' ? '#ffffff' : 'a'), q = jalurCoret(t); if (t.length < 2) return;
  switch (a) {
    case 'stabilo': c.drawPath(q, garis(f.withValues(alpha: .5), w, u: StrokeCap.butt)..strokeJoin = StrokeJoin.round);
    case 'krayon': final r = acakTetap(t.length * 31 + 7); for (var i = 0; i < 5; i++) { c.drawPath(garisPutus(q.shift(Offset((r() - .5) * w * .7, (r() - .5) * w * .7)), [2 + r() * 5, .12 + r() * .3]), garis(f.withValues(alpha: .34 + r() * .3), w * (.24 + r() * .22), u: StrokeCap.round)); }
    case 'air': final b = q.getBounds().inflate(w); for (final (k, o) in const [(1.0, .2), (.74, .16), (.4, .12)]) { c.saveLayer(b, Paint()..color = Colors.black.withValues(alpha: o)); c.drawPath(q, garis(f, w * k)); c.restore(); }
    case 'glitter': final r = acakTetap(t.length * 13 + 5), pal = [f, Color.lerp(f, putih, .45)!, const Color(0xFFFFE08A), const Color(0xFFFFF7DC)]; for (final m in q.computeMetrics()) { final n = min(900, (m.length * w * .55).round()); for (var i = 0; i < n; i++) { final o = m.getTangentForOffset(m.length * r())?.position ?? Offset.zero, s = .14 + r() * .4; c.drawCircle(o + Offset((r() - .5) * w, (r() - .5) * w), s, isi(pal[(r() * 4).floor()])); } }
    case 'panah': c.drawPath(q, garis(f, w)); if (t.length >= 4) { final z = Offset(t[t.length - 2], t[t.length - 1]); var i = t.length - 4; while (i > 1 && (Offset(t[i], t[i + 1]) - z).distance < 4) { i -= 2; } final s = atan2(z.dy - t[i + 1], z.dx - t[i]), u = 2.4 + w * 1.6; c.drawPath(Path()..moveTo(z.dx + cos(s + 2.6) * u, z.dy + sin(s + 2.6) * u)..lineTo(z.dx, z.dy)..lineTo(z.dx + cos(s - 2.6) * u, z.dy + sin(s - 2.6) * u), garis(f, w)); }
    default: c.drawPath(q, garis(f, w));
  }
}
void _coret(Canvas c, Doc it, Juru j) { final w0 = max(.1, it.n('w0').toDouble()), h0 = max(.1, it.n('h0').toDouble()); c.scale(it.n('w') / w0, it.n('h') / h0); for (final g in it.l<Object>('is')) { lukisGoresan(c, Doc.from(g as Map), j); } }

// ---------- Halaman yang bisa disentuh ----------
const jenisSentuh = {'amplop': 'Amplop', 'lidah': 'Lidah tarik', 'lipat': 'Foto lipat', 'popup': 'Pop-up', 'gosok': 'Kartu gosok', 'kantong': 'Kantong kartu'};
void suratKecil(Canvas c, Doc it, Rect r, Juru j) { if (it.s('f').isNotEmpty) return lukisFoto(c, {...it, 'b': 'putih', 'kt': ''}, r, j); kotak(c, r.left + .5, r.top + .8, r.width, r.height, _teduh.withValues(alpha: .18), .6); kotak(c, r.left, r.top, r.width, r.height, const Color(0xFFFFFDF6), .6); for (var y = r.top + 9; y < r.bottom - 2; y += 5.4) { c.drawLine(Offset(r.left + 3, y), Offset(r.right - 3, y), garis(const Color(0x3D6B7F96), .2)); } final d = <String, dynamic>{'t': it.s('t').isEmpty ? 'Tulis suratnya di sini' : it.s('t'), 'f': 'tulis', 'g': 'polos', 'u': 4.6, 'w': r.width - 7, 'm': max(1, (r.height - 5) ~/ 5.4), 'lh': 5.4, 'a': 'a', 'c': '#3a2c30'}, x = tataTeks(d, j.tema); c.save(); c.translate(r.center.dx, r.top + 4.2 + x.h / 2); _lukisTeks(c, d, j); c.restore(); }
/// Bidang 76 × 52. [b] 0 tertutup, 1 terbuka dengan isinya keluar.
void lukisAmplop(Canvas c, Doc it, Juru j, double b) {
  final a = j.warna(it.s('c'), 'd'), gelapA = Color.lerp(a, Colors.black, .14)!, muda = Color.lerp(a, putih, .16)!, seg = j.tema.k['a']!, buka = Curves.easeOut.transform((b * 2).clamp(0, 1)), keluar = Curves.easeOutBack.transform((b * 2 - 1).clamp(0, 1)); kotak(c, .7, 1.2, 76, 52, _teduh.withValues(alpha: .2), 1.6); kotak(c, 0, 0, 76, 52, gelapA, 1.6);
  if (buka > .5) c.drawPath(Path()..moveTo(0, 1)..lineTo(38, -30 * (buka * 2 - 1))..lineTo(76, 1)..close(), isi(muda));
  if (b > .02) { c.save(); c.clipRect(const Rect.fromLTWH(-20, -90, 116, 142)); suratKecil(c, it, Rect.fromLTWH(7, 5 - 40 * keluar, 62, 44), j); c.restore(); }
  c.drawPath(Path()..moveTo(0, 1.6)..lineTo(38, 30)..lineTo(76, 1.6)..lineTo(76, 50.4)..quadraticBezierTo(76, 52, 74.4, 52)..lineTo(1.6, 52)..quadraticBezierTo(0, 52, 0, 50.4)..close(), isi(a)); c.drawPath(jalur('M0 51L33 26M76 51L43 26'), garis(Colors.black.withValues(alpha: .12), .4));
  if (buka <= .5) { c.drawPath(Path()..moveTo(0, .8)..quadraticBezierTo(0, 0, 1, 0)..lineTo(75, 0)..quadraticBezierTo(76, 0, 76, .8)..lineTo(38, 31 * (1 - buka * 2))..close(), isi(muda)); c.drawPath(Path()..moveTo(.5, 1.2)..lineTo(38, 31 * (1 - buka * 2))..lineTo(75.5, 1.2), garis(Colors.black.withValues(alpha: .16), .4)); }
  if (buka < .2) { c.drawPath(gelombangP(38, 29, 6.4, 9), isi(seg)); c.drawPath(gelombangP(38, 29, 6.4, 9), garis(seg, 1.4)); c.drawPath(hatiP(38, 29, 3), isi(Color.lerp(seg, putih, .66)!)); }
}
/// Kotak bebas w × h. Foto kedua (f2) keluar ke kanan saat ditarik.
void lukisLidah(Canvas c, Doc it, Juru j, double b) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), r = Rect.fromLTWH(-w / 2, -h / 2, w - 6, h), a = j.warna(it.s('c'), 'a'), g = (w - 8) * b; c.save(); c.translate(g, 0); final d = r.deflate(2); lukisFoto(c, {'f': it.s('f2'), 'b': 'polos', 'z': it['z2'], 'fl': it['fl']}, d, j, bayang: b > 0); final t = RRect.fromRectAndCorners(Rect.fromLTWH(r.right - 2.4, -7, 9, 14), topRight: const Radius.circular(3), bottomRight: const Radius.circular(3)); c.drawRRect(t.shift(const Offset(.4, .8)), isi(_teduh.withValues(alpha: .2))); c.drawRRect(t, isi(a)); c.save(); c.translate(r.right + 3.6, 0); c.rotate(pi / 2); tulis(c, 0, 1.2, 'Tarik', 'Gabarito', 3.6, gelapkah(a) ? putih : a.computeLuminance() > .5 ? _tinta : putih); c.restore(); c.restore(); lukisFoto(c, {...it, 'b': it.s('b').isEmpty ? 'putih' : it['b']}, r, j);
}
/// Foto yang dibalik untuk membaca ceritanya. [b] 0 foto, 1 cerita.
void lukisLipat(Canvas c, Doc it, Juru j, double b) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), r = Rect.fromCenter(center: Offset.zero, width: w, height: h), s = cos(b * pi).abs(); c.save(); c.scale(max(.02, s), 1);
  if (b < .5) { lukisFoto(c, {...it, 'b': it.s('b').isEmpty ? 'putih' : it['b'], 'kt': ''}, r, j); c.drawPath(Path()..moveTo(r.right - 9, r.bottom)..lineTo(r.right, r.bottom - 9)..lineTo(r.right, r.bottom)..close(), isi(j.tema.k['q']!)); c.drawPath(Path()..moveTo(r.right - 9, r.bottom)..lineTo(r.right, r.bottom - 9)..lineTo(r.right - 8, r.bottom - 8)..close(), isi(kertasPutih)); c.drawPath(Path()..moveTo(r.right - 9, r.bottom)..lineTo(r.right - 8, r.bottom - 8)..lineTo(r.right, r.bottom - 9), garis(const Color(0x40000000), .3)); } else { suratKecil(c, {...it, 'f': '', 't': it.s('t').isEmpty ? 'Tulis cerita di balik foto ini' : it.s('t')}, r, j); }
  c.restore();
}
/// Foto yang berdiri dari halaman. [b] 0 rebah, 1 berdiri.
void lukisPopup(Canvas c, Doc it, Juru j, double b) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), bawah = h / 2, k = max(.03, b), tegak = h * k; c.drawPath(Path()..moveTo(-w / 2, bawah)..lineTo(w / 2, bawah)..lineTo(w / 2 + 7 * b, bawah + 6 * b)..lineTo(-w / 2 + 9 * b, bawah + 6 * b)..close(), Paint()..color = _teduh.withValues(alpha: .26)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1));
  for (final x in [-w * .3, w * .3]) { c.drawPath(Path()..moveTo(x - 4, bawah)..lineTo(x + 4, bawah)..lineTo(x + 5, bawah + 4)..lineTo(x - 5, bawah + 4)..close(), isi(j.tema.k['q']!)); c.drawPath(Path()..moveTo(x - 4, bawah)..lineTo(x + 4, bawah)..lineTo(x + 5, bawah + 4)..lineTo(x - 5, bawah + 4)..close(), garis(const Color(0x33000000), .25)); }
  c.save(); c.translate(0, bawah); c.scale(1, k); c.translate(0, -h / 2); final r = Rect.fromCenter(center: Offset.zero, width: w, height: h); if (it.s('f').startsWith('b:')) { gambarPotong(c, it, r, j); } else { lukisFoto(c, {...it, 'b': it.s('b').isEmpty ? 'putih' : it['b']}, r, j, bayang: false); } c.restore(); if (k < .98) kotak(c, -w / 2, bawah - tegak, w, tegak, Colors.black.withValues(alpha: .16 * (1 - k)));
}
/// Kartu gosok. [b] 1 berarti sudah terbuka semua; lapisan yang sudah digosok digambar pembaca buku.
void lukisGosok(Canvas c, Doc it, Juru j, double b) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), r = Rect.fromCenter(center: Offset.zero, width: w, height: h), a = j.warna(it.s('c'), 'a'); kotak(c, r.left + .7, r.top + 1.1, w, h, _teduh.withValues(alpha: .2), 2.4); kotak(c, r.left, r.top, w, h, a, 2.4); final d = r.deflate(2.6); isiGosok(c, it, d, j); if (b < 1) lapisanPerak(c, d, 1 - b);
}
Rect ruangGosok(Doc it) => Rect.fromCenter(center: Offset.zero, width: it.n('w').toDouble(), height: it.n('h').toDouble()).deflate(2.6);
void isiGosok(Canvas c, Doc it, Rect d, Juru j) { if (it.s('f').isNotEmpty) return isiFoto(c, it, d, j); kotak(c, d.left, d.top, d.width, d.height, const Color(0xFFFFFDF6)); final x = <String, dynamic>{'t': it.s('t').isEmpty ? 'Tulis kejutannya' : it.s('t'), 'f': 'judul', 'g': 'polos', 'u': min(9.0, d.height * .3), 'w': d.width - 4, 'm': 3, 'c': 'i'}; c.save(); c.translate(d.center.dx, d.center.dy); _lukisTeks(c, {...x, if (gelapkah(j.tema.k['i']!) == false) 'c': '#3a2430'}, j); c.restore(); }
void lapisanPerak(Canvas c, Rect d, double o) {
  c.drawRect(d, Paint()..shader = ui.Gradient.linear(d.topLeft, d.bottomRight, [for (final x in const [0xFFC9CCD2, 0xFFE9EBEF, 0xFFB9BDC5, 0xFFDDE0E5]) Color(x).withValues(alpha: o)], const [0, .35, .65, 1])); final q = acakTetap(9); c.save(); c.clipRect(d); for (var i = 0; i < 60; i++) { c.drawCircle(Offset(d.left + q() * d.width, d.top + q() * d.height), .2 + q() * .4, isi(putih.withValues(alpha: .5 * o))); } c.restore();
  final u = pasHuruf('Gosok di sini', 'Gabarito', d.width - 6, 5); tulis(c, d.center.dx, d.center.dy + u * .34, 'Gosok di sini', 'Gabarito', u, const Color(0xFF6E737C).withValues(alpha: o));
}
/// Kantong bening berisi tiket, nota, atau foto. is: daftar benda kecil. [b] 1 saat isinya dikeluarkan.
void lukisKantong(Canvas c, Doc it, Juru j, double b) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), a = j.warna(it.s('c'), 'b'), L = [for (final x in it.l<Object>('is')) Doc.from(x as Map)], r = Rect.fromLTWH(-w / 2, -h / 2 + h * .3, w, h * .7); kotak(c, r.left + .7, r.top + 1.2, r.width, r.height, _teduh.withValues(alpha: .16), 1.6); kotak(c, r.left, r.top, r.width, r.height, Color.lerp(a, putih, .5)!, 1.6);
  for (final (i, x) in L.take(4).toList().reversed.indexed) { final n = min(4, L.length), k = n - 1 - i, lw = w * .8, s = lw / max(1, x.n('w')); c.save(); c.translate((k - (n - 1) / 2) * w * .07, -h * .06 - k * h * .055 - b * h * .3); c.rotate((k - (n - 1) / 2) * .07); c.scale(s); lukisItem(c, {...x, 'x': 0, 'y': 0, 'r': 0}, j); c.restore(); }
  if (L.isEmpty && !j.cetak) tulis(c, 0, r.top - h * .06, 'Kantong kosong', 'Gabarito', min(5, w * .11), _tintaRedup); final d = Rect.fromLTRB(r.left, r.top + r.height * .2, r.right, r.bottom); kotak(c, d.left, d.top, d.width, d.height, Color.lerp(a, putih, .35)!.withValues(alpha: .62), 1.6); c.drawLine(d.topLeft, d.topRight, garis(a, .8)); c.drawPath(garisPutus(Path()..moveTo(d.left + 1.4, d.top + 1)..lineTo(d.left + 1.4, d.bottom - 1.4)..lineTo(d.right - 1.4, d.bottom - 1.4)..lineTo(d.right - 1.4, d.top + 1), const [1.3, 1]), garis(a, .4)); c.drawPath(Path()..moveTo(d.left + 5, d.bottom - 4)..lineTo(d.left + 5 + d.height * .4, d.top + 3), garis(putih.withValues(alpha: .55), 1.6));
}
void gambarPotong(Canvas c, Doc it, Rect r, Juru j) { final g = laciFoto.ambil(it.s('f'), r.width * (j.px <= 0 ? 12 : j.px)); if (g == null) { if (!j.cetak) c.drawRect(r, garis(const Color(0x40A08F92), .3)); return; } final s = min(r.width / g.width, r.height / g.height), d = Rect.fromCenter(center: r.center, width: g.width * s, height: g.height * s), m = seni.filter.where((x) => x.$1 == it.s('fl')).firstOrNull?.$3; c.drawImageRect(g, Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble()), d, Paint()..filterQuality = FilterQuality.medium..colorFilter = m == null ? null : ColorFilter.matrix(m)); }

// ---------- Menggambar benda dan halaman ----------
/// Ukuran bidang asli kartu yang digambar pada ukuran tetap lalu dibesarkan.
({double w, double h}) bidang(Doc it) => switch (it.s('j')) { 'tiket' => (w: 82, h: 28), 'nota' => (w: 50, h: tinggiNota(it)), 'cuaca' => (w: max(1, it.l<Object>('is').length) * 18.0, h: 27), 'angka' => (w: max(1, it.l<Object>('is').length) * 21.0, h: 23), 'suasana' => (w: max(1, it.l<Object>('is').length) * 16.0, h: 22), 'kalender' => (w: 86, h: 83), 'peta' => (w: 84, h: 62), 'kaset' => (w: 64, h: 42), 'label' => (w: lebarLabel(it.s('t').isEmpty ? 'LABEL' : it.s('t')), h: 11), 'film' => (w: 33, h: 118), 'amplop' => (w: 76, h: 52), _ => (w: it.n('w').toDouble(), h: it.n('h').toDouble()) };
const _bidangTetap = {'tiket', 'nota', 'cuaca', 'angka', 'suasana', 'kalender', 'peta', 'kaset', 'label', 'film', 'amplop'};
String stikerNya(Doc it, Tema t) { final s = it.s('s'); return s.startsWith('tema:') ? t.stiker[int.parse(s.substring(5)) % t.stiker.length] : s; }
List<String> selotipNya(Doc it, Tema t) { final s = it['s']; return s is List ? [for (final x in s) '$x'] : t.selotip[(int.tryParse('$s'.replaceFirst('tema:', '')) ?? 0) % t.selotip.length]; }
bool tampak(Doc it, Juru j) => !(it.i('al') == 2 && j.tema.alas != 2) && !(j.cetak && it.s('j') == 'foto' && it.s('f').isEmpty);
/// Menggambar satu benda dengan tengahnya di (0,0). [buka] untuk benda yang bisa dibuka.
void lukisItem(Canvas c, Doc it, Juru j, {double? buka, Alas? alas}) {
  final w = it.n('w').toDouble(), h = it.n('h').toDouble(), r = Rect.fromCenter(center: Offset.zero, width: w, height: h), o = it['op'] is num ? it.n('op').toDouble() : 1.0, b = buka ?? (j.cetak ? 1.0 : 0.0), t = it.s('j'); c.save(); if (o < 1) c.saveLayer(r.inflate(12), Paint()..color = Colors.black.withValues(alpha: o)); if (it.b('bl')) c.scale(-1, 1);
  if (_bidangTetap.contains(t)) { final z = bidang(it), s = w / z.w; c.scale(s); c.translate(-z.w / 2, -z.h / 2); }
  switch (t) {
    case 'foto': lukisFoto(c, it, r, j);
    case 'stiker': lukisStiker(c, stikerNya(it, j.tema), r, px: j.px, tepi: it['tp'] != false);
    case 'selotip': lukisSelotip(c, selotipNya(it, j.tema), w, h);
    case 'teks': _lukisTeks(c, it, j, alas);
    case 'kata': final f = it.s('f'), s = it.s('t'), a = j.warna(it.s('c'), 'a'), l = min(w * .92, 90.0), x = <String, dynamic>{'t': s, 'f': f, 'u': h * .72, 'w': l, 'm': 2, 'c': hexWarna(a), 'g': 'garis'}, z = tataTeks(x, j.tema); c.save(); final k = min(w * .92 / z.w, h * .86 / z.h); c.scale(k); _lukisTeks(c, x, j); c.restore();
    case 'cap': final i = isiGambarnya(it, j); c.saveLayer(r.inflate(4), Paint()..color = Colors.black.withValues(alpha: .86)); lukisGambar(c, 'cap', it.s('s'), r, isi: i); c.restore();
    case 'kartu' || 'tempel' || 'hias': lukisGambar(c, t, it.s('s'), r, isi: isiGambarnya(it, j));
    case 'tali': final n = max(1, (w / (h * 160 / 26)).ceil()), l = h * 160 / 26; c.save(); c.clipRect(Rect.fromLTWH(-w / 2, -h, w, h * 2)); for (var i = 0; i < n; i++) { lukisGambar(c, 'tali', it.s('s'), Rect.fromLTWH(-w / 2 + i * l, -h / 2, l, h)); } c.restore();
    case 'coret': _coret(c, it, j); case 'kertas': _kertas(c, it, j); case 'garis': _garis(c, it, j); case 'bentuk': _bentuk(c, it, r, j);
    case 'gambar' || 'strip': if (t == 'strip') c.drawRect(r.shift(const Offset(.7, 1.1)), Paint()..color = _teduh.withValues(alpha: .2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .7)); gambarPotong(c, it, r, j);
    case 'tiket': _tiket(c, it, j); case 'nota': _nota(c, it, j); case 'cuaca': _cuaca(c, it, j); case 'angka': _angka(c, it, j, alas); case 'suasana': _suasana(c, it, j); case 'kalender': _kalender(c, it, j); case 'peta': _peta(c, it, j); case 'kaset': _kaset(c, it, j); case 'label': _label(c, it, j); case 'film': _film(c); case 'daftar': _daftar(c, it, j, alas); case 'hurufoto': _hurufFoto(c, it, j);
    case 'potonggaris': c.drawPath(garisPutus(Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(2))), const [1.6, 1.2]), garis(const Color(0xFFB9B2B4), .22));
    case 'nilai': for (var i = 0; i < 5; i++) { final p = banyakP(-w / 2 + w * (i + .5) / 5, 0, min(w / 11, h / 2), 5, .48); i < it.i('n') ? c.drawPath(p, isi(const Color(0xFFF5B93A))) : c.drawPath(p, garis(const Color(0xFFF5B93A), .6)); }
    case 'amplop': lukisAmplop(c, it, j, j.cetak && buka == null ? 0 : b); case 'lidah': lukisLidah(c, it, j, j.cetak && buka == null ? 0 : b); case 'lipat': lukisLipat(c, it, j, j.cetak && buka == null ? 0 : b); case 'popup': lukisPopup(c, it, j, j.susun || buka == null ? 1 : b); case 'gosok': lukisGosok(c, it, j, b); case 'kantong': lukisKantong(c, it, j, j.cetak && buka == null ? 0 : b);
  }
  if (o < 1) c.restore(); c.restore();
}
/// Bidang benda yang bisa dipegang, dihitung dari tengahnya.
Rect batasItem(Doc it, Tema t) => switch (it.s('j')) { 'teks' => _batasTeks(it, t), 'garis' => Rect.fromCenter(center: Offset.zero, width: it.n('w').toDouble(), height: max(4, it.n('h').toDouble())), _ => Rect.fromCenter(center: Offset.zero, width: it.n('w').toDouble(), height: _bidangTetap.contains(it.s('j')) ? it.n('w') * bidang(it).h / bidang(it).w : it.n('h').toDouble()) };
bool kena(Doc it, Tema t, Offset o, [double longgar = 0]) { final a = -it.n('r') * pi / 180, d = o - Offset(it.n('x').toDouble(), it.n('y').toDouble()); return batasItem(it, t).inflate(longgar).contains(Offset(d.dx * cos(a) - d.dy * sin(a), d.dx * sin(a) + d.dy * cos(a))); }

final _latarJadi = <Object, ui.Image>{};
/// Kertas halaman beserta alas putihnya dan punggung sampulnya.
void lukisLatar(Canvas c, Doc hal, Juru j) {
  final t = j.tema, l = hal.s('latar').isEmpty ? t.latar : hal.s('latar'), alas = (hal['plat'] ?? (t.alas == 1 && !hal.b('sampul'))) == true, pg = hal.s('pg'), foto = l.startsWith('f:');
  void asli(Canvas c) {
    if (!foto) lukisKertas(c, l.startsWith('#') ? l : t.k.containsKey(l) ? hexWarna(t.k[l]!) : l, j.h, cariTema: j.cariTema);
    if (alas) { kotak(c, 6.8, 7.4, 88, j.h - 13.4, const Color(0x471A0C0A), 1); kotak(c, 6, 6, 88, j.h - 12, t.k['q']!, 1); c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(7.6, 7.6, 84.8, j.h - 15.2), const Radius.circular(.6)), garis(t.k['a']!.withValues(alpha: .6), .35)); }
    if (pg.isNotEmpty) { kotak(c, 0, 0, 7, j.h, j.warna(pg)); kotak(c, 7, 0, .8, j.h, const Color(0x2E000000)); }
  }
  if (foto) { isiFoto(c, {'f': l.substring(2), 'fl': hal['fl'], 'z': hal['z'], 'px': hal['px'], 'py': hal['py']}, Rect.fromLTWH(0, 0, 100, j.h), j); if (hal.n('gelap') > 0) kotak(c, 0, 0, 100, j.h, Colors.black.withValues(alpha: hal.n('gelap').toDouble())); asli(c); return; }
  if (j.px <= 0) return asli(c);
  final px = min(j.px, 14.0), w = (100 * px).round(), h = (j.h * px).round(), kunci = (l, alas, pg, t.id, hexWarna(t.k['q']!), hexWarna(t.k['a']!), j.h, w), i = _latarJadi.remove(kunci) ?? () { final p = ui.PictureRecorder(), k = Canvas(p)..scale(px); asli(k); final x = p.endRecording(), y = x.toImageSync(w, h); x.dispose(); return y; }();
  _latarJadi[kunci] = i; while (_latarJadi.length > (w > 700 ? 8 : 60)) { _latarJadi.remove(_latarJadi.keys.first); }
  c.drawImageRect(i, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Rect.fromLTWH(0, 0, 100, j.h), Paint()..filterQuality = FilterQuality.medium);
}
/// Satu halaman utuh, selebar 100 satuan. [lewati] benda yang sedang dianimasikan terpisah.
void lukisHalaman(Canvas c, Doc hal, Juru j, {Set<String> lewati = const {}}) {
  c.save(); c.clipRect(Rect.fromLTWH(0, 0, 100, j.h)); lukisLatar(c, hal, j);
  final isinya = isiHal(hal); for (final it in isinya) { if (lewati.contains(it.s('id')) || !tampak(it, j)) continue; c.save(); c.translate(it.n('x').toDouble(), it.n('y').toDouble()); c.rotate(it.n('r') * pi / 180); lukisItem(c, it, j, alas: alasTulisan(it, hal, j, isinya)); c.restore(); }
  c.restore();
}
/// Foto apa saja yang dipakai sebuah halaman, beserta lebar pikselnya.
Iterable<(String, double)> fotoHalaman(Doc hal, double px) sync* {
  final l = hal.s('latar'); if (l.startsWith('f:')) yield (l.substring(2), 100 * px);
  Iterable<(String, double)> dari(Doc it, double s) sync* { final w = it.n('w') * px * s * max(1, it.n('z')); for (final k in ['f', 'f2']) { final f = it.s(k); if (f.isNotEmpty && !(it.s('j') == 'teks' || it.s('j') == 'kata' || k == 'f' && it.s('j') == 'hurufoto' && !db.docs.containsKey(f))) yield (f, w); } if (it['ft'] is Map) { for (final f in it.m('ft').values) { yield ('$f', w / 7); } } if (it.s('j') == 'kantong') { for (final x in it.l<Object>('is')) { yield* dari(Doc.from(x as Map), it.n('w') * .8 / max(1, (x['w'] as num? ?? 1))); } } }
  for (final it in isiHal(hal)) { yield* dari(it, 1); }
}
class PelukisHalaman extends CustomPainter {
  PelukisHalaman(this.hal, this.j, {this.lewati = const {}}) : super(repaint: laciFoto); final Doc hal; final Juru j; final Set<String> lewati;
  @override void paint(Canvas canvas, Size size) { canvas.scale(size.width / 100); lukisHalaman(canvas, hal, j, lewati: lewati); }
  @override bool shouldRepaint(PelukisHalaman o) => !identical(o.hal, hal) || o.j.tema.id != j.tema.id || o.j.px != j.px || o.j.h != j.h || !identical(o.j.tema, j.tema) || o.lewati.length != lewati.length;
}
/// Halaman sebagai widget, dipakai di rak, pratinjau, dan daftar halaman. Digambar sekali menjadi gambar supaya daftarnya ringan digulir.
class HalamanMini extends StatefulWidget {
  const HalamanMini(this.hal, this.tema, this.h, {super.key, this.cariTema}); final Doc hal; final Tema tema; final double h; final Tema Function(String)? cariTema;
  @override State<HalamanMini> createState() => _HalamanMiniState();
}
class _HalamanMiniState extends State<HalamanMini> {
  ui.Image? _g; List<Object?> _k = const [];
  ui.Image gambar(double px) {
    final a = widget, k = <Object?>[a.hal, a.tema, a.h, px, for (final (f, _) in fotoHalaman(a.hal, px)) laciFoto.intip(f)]; if (_g != null && k.length == _k.length) { var sama = true; for (var i = 0; i < k.length && sama; i++) { sama = identical(k[i], _k[i]) || k[i] is num && k[i] == _k[i]; } if (sama) return _g!; }
    _k = k; final p = ui.PictureRecorder(), c = Canvas(p)..scale(px); lukisHalaman(c, a.hal, Juru(a.tema, a.h, px: px, cariTema: a.cariTema)); final x = p.endRecording(); _g?.dispose(); _g = x.toImageSync(max(1, (100 * px).round()), max(1, (a.h * px).round())); x.dispose(); return _g!;
  }
  @override void dispose() { _g?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: 100 / widget.h, child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _PelukisMini(this, MediaQuery.devicePixelRatioOf(context), widget.hal, widget.tema))));
}
class _PelukisMini extends CustomPainter {
  _PelukisMini(this.s, this.dpr, this.hal, this.tema) : super(repaint: laciFoto); final _HalamanMiniState s; final double dpr; final Doc hal; final Tema tema;
  @override void paint(Canvas canvas, Size size) { if (size.isEmpty) return; final g = s.gambar(max(1, size.width * dpr / 100)); canvas.drawImageRect(g, Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble()), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium); }
  @override bool shouldRepaint(_PelukisMini o) => !identical(o.hal, hal) || !identical(o.tema, tema) || o.dpr != dpr;
}

// ---------- Jilid ----------
class PelukisJilid extends CustomPainter { const PelukisJilid(this.n, this.h, this.t); final int n; final double h; final Tema t; @override void paint(Canvas canvas, Size size) { canvas.scale(size.width / 100); lukisJilid(canvas, n, h, t); } @override bool shouldRepaint(PelukisJilid o) => o.n != n || o.h != h || o.t != t; }
/// Jilid di tepi kiri halaman, setinggi [h]. Hanya untuk layar dan video, tidak ikut tercetak.
void lukisJilid(Canvas c, int n, double h, Tema t) {
  final a = t.k['a']!; void teduh(double w) => c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), const [Color(0x47000000), Color(0x00000000)]));
  switch (n) {
    case 1: teduh(6); for (final y in [h * .2, h * .5, h * .8]) { c.drawCircle(Offset(4.4, y), 1.5, isi(const Color(0x80000000))); c.drawArc(Rect.fromCircle(center: Offset(0, y), radius: 4.4), -pi * .55, pi * 1.1, false, garis(const Color(0xFF6B6F78), 1.5)); c.drawArc(Rect.fromCircle(center: Offset(0, y - .25), radius: 4.4), -pi * .5, pi * .7, false, garis(const Color(0xFFD9DDE3), .5)); }
    case 2: teduh(5); c.drawPath(garisPutus(Path()..moveTo(2.6, 4)..lineTo(2.6, h - 4), const [5, 3.4]), garis(const Color(0xFFA8432F), .8)); for (final y in [h * .14, h * .5, h * .86]) { c.drawLine(Offset(0, y), Offset(2.6, y), garis(const Color(0xFFA8432F), .8)); c.drawCircle(Offset(2.6, y), .7, isi(const Color(0xFF7A2E20))); }
    case 3: teduh(5); final y = h / 2; for (final x in [h * .2, h * .8]) { c.drawCircle(Offset(3, x), 1, isi(const Color(0x73000000))); } c.drawLine(Offset(3, h * .2), Offset(3, h * .8), garis(a, 1.4)); c.save(); c.translate(3, y); for (final s in [1.0, -1.0]) { c.save(); c.scale(1, s); c.drawPath(jalur('M0 0C4-7 11-8 10-3S4 1 0 0Z'), isi(a)); c.drawPath(jalur('M0 0C3 4 5 8 4 13L6.6 11.6L7.6 14C8 8 5 3 0 0Z'), isi(Color.lerp(a, Colors.black, .15)!)); c.restore(); } c.drawCircle(Offset.zero, 1.6, isi(Color.lerp(a, putih, .25)!)); c.restore();
    case 4: teduh(5); for (final y in [h * .16, h * .5, h * .84]) { c.drawCircle(Offset(3.6, y + .4), 1.9, isi(const Color(0x4D000000))); c.drawCircle(Offset(3.4, y), 1.8, isi(const Color(0xFFE2B65A))); c.drawCircle(Offset(2.9, y - .5), .6, isi(const Color(0xCCFFFFFF))); c.drawCircle(Offset(3.4, y), 1.8, garis(const Color(0xFFA87B2A), .3)); }
    case 5: kotak(c, 0, 0, 4.6, h, t.k['b']!); final m = catMotif(t.k['b']!, putih, 'kertas', redup: .5); if (m != null) c.drawRect(Rect.fromLTWH(0, 0, 4.6, h), m); kotak(c, 4.6, 0, .6, h, const Color(0x33000000)); c.drawPath(garisPutus(Path()..moveTo(3.6, 2)..lineTo(3.6, h - 2), const [1.4, 1.1]), garis(putih.withValues(alpha: .7), .3));
    default: teduh(5); final k = (h / 6).round(); for (var i = 0; i < k; i++) { final y = h * (i + .5) / k; c.drawCircle(Offset(3.4, y), .95, isi(const Color(0x99000000))); c.drawLine(Offset(-1, y - .5), Offset(3.4, y), garis(const Color(0xFF6B6F78), 1)); c.drawLine(Offset(-1, y - .8), Offset(3.2, y - .3), garis(const Color(0xFFE4E7EC), .35)); }
  }
}
