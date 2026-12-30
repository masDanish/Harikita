import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hasil.dart';
import 'hitung.dart';
import 'laci_hias.dart' show BendaMini;
import 'perancang.dart';
import 'seni.dart';
import 'studio.dart' show berkasBukuNya;
import 'tema.dart';

/// Membuka buku untuk dibaca. Halamannya dibalik dengan jari dan isinya bisa disentuh. [kembali] true bila dibuka dari perancang.
Future<void> bacaBuku(BuildContext c, String id, {int mulai = 0, bool kembali = false}) async { await seni.muat(); if (c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => BacaBuku(id, mulai: mulai, kembali: kembali))); }

/// Benda yang bereaksi saat disentuh pembaca.
bool bisaDisentuh(Doc it) => jenisSentuh.containsKey(it['j']) || it['j'] == 'kaset' && it.s('a').isNotEmpty || it.b('lp');

/// Gambar diam sebuah halaman, dipisah berlapis di antara benda-benda yang bisa disentuh supaya urutan depan dan belakangnya tetap.
class Lembaran {
  Lembaran(this.hal); final Doc hal; List<(ui.Image?, Doc?)> lapis = const []; List<Object?> _k = const []; ui.Image? potret; int versi = -1;
  void siapkan(Juru j) {
    final k = <Object?>[j.tema, j.h, j.px, for (final (f, _) in fotoHalaman(hal, j.px)) laciFoto.intip(f)]; if (lapis.isNotEmpty && k.length == _k.length) { var sama = true; for (var i = 0; i < k.length && sama; i++) { sama = k[i] is num ? k[i] == _k[i] : identical(k[i], _k[i]); } if (sama) return; }
    buang(); _k = k; versi = -1; final w = max(1, (100 * j.px).round()), h = max(1, (j.h * j.px).round()), L = <(ui.Image?, Doc?)>[]; late ui.PictureRecorder p; late Canvas c; var ada = true;
    void baru() { p = ui.PictureRecorder(); c = Canvas(p)..scale(j.px)..clipRect(Rect.fromLTWH(0, 0, 100, j.h)); } void tutup() { final x = p.endRecording(); if (ada) L.add((x.toImageSync(w, h), null)); x.dispose(); ada = false; }
    final isinya = isiHal(hal); baru(); lukisLatar(c, hal, j); for (final it in isinya) { if (!tampak(it, j)) continue; if (bisaDisentuh(it)) { tutup(); L.add((null, it)); baru(); continue; } ada = true; c..save()..translate(it.n('x').toDouble(), it.n('y').toDouble())..rotate(it.n('r') * pi / 180); lukisItem(c, it, j, alas: alasTulisan(it, hal, j, isinya)); c.restore(); } tutup(); lapis = L;
  }
  void buang() { for (final (g, _) in lapis) { g?.dispose(); } potret?.dispose(); potret = null; lapis = const []; }
}

/// Selembar kertas yang sedang dibalik, melengkung seperti kertas sungguhan. [t] 0 rebah, 1 sudah terbalik ke kiri.
void lukisBalik(Canvas c, ui.Image g, double w, double h, double t, Color belakang) {
  const n = 26; final a = pi * t, lengkung = sin(a) * .95, jauh = w * 4.2, sw = w / n, gw = g.width / n, x0 = w / 2; var x = 0.0, z = 0.0; final cat = Paint()..filterQuality = FilterQuality.medium;
  for (var i = 0; i < n; i++) {
    final q = (a + lengkung * ((i + .5) / n - .4)).clamp(0.0, pi), ct = cos(q), st = sin(q), lebih = i == n - 1 ? 0.0 : .7, tampakDepan = -st * (x0 - x - ct * sw / 2) + ct * (jauh - z - st * sw / 2) > 0;
    c.save(); c.transform((Matrix4(ct - x0 * st / jauh, -(h / 2) * st / jauh, 0, -st / jauh, 0, 1, 0, 0, 0, 0, 1, 0, x - x0 * z / jauh, -(h / 2) * z / jauh, 0, (jauh - z) / jauh)).storage); final r = Rect.fromLTWH(0, 0, sw + lebih, h);
    if (tampakDepan) { c.drawImageRect(g, Rect.fromLTWH(i * gw, 0, gw * (1 + lebih / sw), g.height.toDouble()), r, cat); c.drawRect(r, Paint()..color = Colors.black.withValues(alpha: (.34 * (1 - ct)).clamp(0, .5))); } else { c.drawRect(r, Paint()..color = belakang); c.drawRect(r, Paint()..color = Colors.black.withValues(alpha: (.05 + .22 * st).clamp(0, .5))); } c.restore(); x += sw * ct; z += sw * st;
  }
}
/// Letak tepi bebas kertas yang sedang dibalik, untuk bayangannya.
double tepiBalik(double w, double t) { const n = 26; final a = pi * t; var x = 0.0, z = 0.0; for (var i = 0; i < n; i++) { final q = (a + sin(a) * .95 * ((i + .5) / n - .4)).clamp(0.0, pi); x += w / n * cos(q); z += w / n * sin(q); } return w / 2 + (x - w / 2) * w * 4.2 / (w * 4.2 - z); }

/// Benda yang sedang dipegang jari, beserta letak dan keadaannya sebelum disentuh.
typedef Pegang = ({Doc it, Offset awal, Offset asal, double nilai});
class BacaBuku extends StatefulWidget { const BacaBuku(this.id, {super.key, this.mulai = 0, this.kembali = false}); final String id; final int mulai; final bool kembali; @override State<BacaBuku> createState() => BacaBukuState(); }
class BacaBukuState extends State<BacaBuku> with TickerProviderStateMixin {
  Doc? buku; List<Lembaran> hal = const []; late int i = widget.mulai; int? lembar; bool bilah = true, _dariKiri = false; Matrix4 _z = Matrix4.identity(); Matrix4? _z0; Offset _f0 = Offset.zero; int _jari = 0, _versi = 0; Size _besar = Size.zero; double _dpr = 3; late final _tahu = ValueNotifier(db.lokal['baca'] == true);
  late final _t = AnimationController(vsync: this), _roda = AnimationController(vsync: this, duration: const Duration(seconds: 3)); final _b = <String, AnimationController>{}, _gosok = <String, List<List<Offset>>>{}, _kotak = <String, Set<int>>{}; late final _habis = {...((db.lokal['gosok'] as List?) ?? const []).cast<String>()}; final _kabar = ValueNotifier(0); String? putar; Pegang? _pegang; bool _seret = false, _kunci = false;
  int get n => hal.length; Tema get tema => temaBuku(buku!.s('tema')); double get tinggi => ukuranBuku[buku!.i('ukuran').clamp(0, 4)].t; double get _zum => _z.getMaxScaleOnAxis(); void _ulang() { _versi++; _kabar.value++; }

  @override void initState() { super.initState(); _t.addListener(() => _kabar.value++); _roda.addListener(_ulang); Asli.kabar['suaraSelesai']!.addListener(_kasetHabis); _muat(); }
  @override void dispose() { Asli.kabar['suaraSelesai']!.removeListener(_kasetHabis); if (putar != null) unawaited(Asli.hentiSuara()); for (final x in _b.values) { x.dispose(); } for (final x in hal) { x.buang(); } _t.dispose(); _roda.dispose(); _kabar.dispose(); _tahu.dispose(); super.dispose(); }
  void _muat() { for (final x in hal) { x.buang(); } final b = bukuUtuh(widget.id); buku = b; hal = [for (final h in b?.ld('hal') ?? const <Doc>[]) Lembaran(h)]; i = i.clamp(0, max(0, n - 1)); lembar = null; if (n > 0) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _masuk(); }); }

  AnimationController _gerak(String id) => _b[id] ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 520))..addListener(_ulang)..addStatusListener((s) { if (!s.isAnimating && mounted) setState(() {}); });
  double nilai(Doc it) { final id = it.s('id'), v = _b[id]?.value ?? (it['j'] == 'gosok' && _habis.contains(id) ? 1.0 : 0.0); return switch (it.s('j')) { 'popup' => Curves.easeOutBack.transform(v), 'lipat' || 'lidah' || 'kantong' => Curves.easeInOut.transform(v), _ => v }; }
  Iterable<Doc> _sentuhan(int k) => k < 0 || k >= n ? const [] : isiHal(hal[k].hal).where((it) => bisaDisentuh(it) && tampak(it, Juru(tema, tinggi)));
  void _ubah(Doc it, double x, {Duration? lama}) { final g = _gerak(it.s('id')); if (it['j'] == 'gosok' && _habis.contains(it['id']) && !g.isAnimating) g.value = 1; if (context.tenang) { g.value = x; } else { unawaited(g.animateTo(x, duration: lama ?? const Duration(milliseconds: 520))); } setState(() {}); }

  /// Halaman baru terbuka: pop-up berdiri, yang lain ditutup lagi, dan halaman sebelahnya disiapkan.
  void _masuk() {
    final kini = {for (final it in _sentuhan(i)) it.s('id')}; for (final e in _b.entries) { if (!kini.contains(e.key)) { e.value.stop(); if (e.value.value != 0) e.value.value = 0; } } if (putar != null && !kini.contains(putar)) { unawaited(Asli.hentiSuara()); _kasetHabis(); }
    final P = [for (final it in _sentuhan(i)) if (it['j'] == 'popup') it]; if (P.isNotEmpty) { Asli.bunyi('kertas'); for (final it in P) { _ubah(it, 1, lama: const Duration(milliseconds: 760)); } }
    if (!_besar.isEmpty) { final px = _letak(_besar).$2 * _dpr; unawaited(laciFoto.siapkan([for (final k in [i, i + 1, i - 1]) if (k >= 0 && k < n) ...fotoHalaman(hal[k].hal, px)])); } for (final (k, x) in hal.indexed) { if ((k - i).abs() > 1) x.buang(); }
  }

  // ---------- Membalik halaman ----------
  void _angkat(int k, double t) { lembar = k; _t.value = t; for (final it in _sentuhan(k)) { if (it['j'] == 'popup' && (_b[it['id']]?.value ?? 0) > 0) unawaited(_gerak(it.s('id')).animateTo(0, duration: const Duration(milliseconds: 160))); } }
  Future<void> _sampai(double x) async {
    final l = lembar!, jadi = (x == 1 ? l + 1 : l) != i; if (jadi) { Asli.bunyi('kertas'); HapticFeedback.lightImpact(); if (!_tahu.value) { _tahu.value = true; unawaited(db.setelLokal({'baca': true})); } }
    if (context.tenang) { _t.value = x; } else { await _t.animateTo(x, duration: Duration(milliseconds: 160 + (560 * (x - _t.value).abs()).round()), curve: Curves.easeOutCubic); } if (!mounted || lembar != l) return; setState(() { i = min(n - 1, x == 1 ? l + 1 : l); lembar = null; }); _masuk();
  }
  Future<void> ke(int k) async { if (k < 0 || k >= n || lembar != null || k == i) return; _z = Matrix4.identity(); if (k == i + 1) { _angkat(i, 0); return _sampai(1); } if (k == i - 1) { _angkat(k, 1); return _sampai(0); } setState(() => i = k); _masuk(); }

  // ---------- Menyentuh isi ----------
  (Rect, double) _letak(Size z) { final s = min((z.width - 36) / 100, (z.height - 28) / tinggi), w = 100 * s, h = tinggi * s; return (Rect.fromLTWH((z.width - w) / 2 + 2, (z.height - h) / 2, w, h), s); }
  Offset _keHalaman(Offset p) { final (r, s) = _letak(_besar); return (MatrixUtils.transformPoint(Matrix4.inverted(_z), p) - r.topLeft) / s; }
  Offset _lokal(Doc it, Offset p) { final a = -it.n('r') * pi / 180, d = p - Offset(it.n('x').toDouble(), it.n('y').toDouble()); return Offset(d.dx * cos(a) - d.dy * sin(a), d.dx * sin(a) + d.dy * cos(a)); }
  Doc? _diBawah(Offset p) {
    bool kena(Doc it) { final b = nilai(it), r = batasItem(it, tema), s = r.width / 76; return switch (it.s('j')) { 'amplop' when b > .5 => Rect.fromLTRB(r.left, r.top - 36 * s, r.right, r.bottom), 'lidah' => Rect.fromLTRB(r.left, r.top, r.right + 4 + (r.width - 8) * b, r.bottom), 'kantong' when b > .5 => Rect.fromLTRB(r.left, r.top - r.height * .4, r.right, r.bottom), _ => r }.inflate(1.4).contains(_lokal(it, p)); }
    final L = _sentuhan(i).toList().reversed; return L.where((it) => nilai(it) > .02 && it['j'] != 'popup').where(kena).firstOrNull ?? L.where(kena).firstOrNull;
  }
  void _turun(PointerDownEvent e) {
    _jari++; if (_jari > 1 || lembar != null) { _kunci = false; _lepas(batal: true); return; } final p = _keHalaman(e.localPosition), it = _diBawah(p); if (it == null) return; final gores = it['j'] == 'gosok' && nilai(it) == 0; if (!gores && it['j'] != 'lidah' && !it.b('lp')) return;
    _kunci = true; _pegang = (it: it, awal: p, asal: Offset(it.n('x').toDouble(), it.n('y').toDouble()), nilai: _b[it['id']]?.value ?? 0); _seret = gores; if (gores) { (_gosok[it.s('id')] ??= []).add([]); _gores(it, p); }
  }
  void _pindah(PointerMoveEvent e) {
    final g = _pegang; if (g == null) return; final p = _keHalaman(e.localPosition), d = p - g.awal, it = g.it; if (!_seret) { if (d.distance < 1.8) return; _seret = true; if (it.b('lp')) { HapticFeedback.mediumImpact(); Asli.bunyi('sobek'); } }
    if (it['j'] == 'gosok') return _gores(it, p); if (it.b('lp')) { it['x'] = (g.asal.dx + d.dx).clamp(2, 98).toDouble(); it['y'] = (g.asal.dy + d.dy).clamp(2, tinggi - 2).toDouble(); return _ulang(); } final a = it.n('r') * pi / 180; _gerak(it.s('id')).value = (g.nilai + (d.dx * cos(a) + d.dy * sin(a)) / max(1, it.n('w') - 8)).clamp(0, 1).toDouble();
  }
  void _naik() { _jari = max(0, _jari - 1); if (_jari == 0) _kunci = false; _lepas(); }
  void _lepas({bool batal = false}) {
    final g = _pegang; _pegang = null; if (g == null || !_seret) return; _seret = false; final it = g.it; if (it['j'] == 'gosok') return; if (it.b('lp')) { if (batal) { it['x'] = g.asal.dx; it['y'] = g.asal.dy; } else { HapticFeedback.lightImpact(); unawaited(_simpanLetak(it)); } return _ulang(); }
    final v = _gerak(it.s('id')).value, x = (g.nilai < .5 ? v > .3 : v > .7) ? 1.0 : 0.0; if ((x == 1) != (g.nilai > .5)) Asli.bunyi('kertas'); _ubah(it, x, lama: const Duration(milliseconds: 260));
  }
  /// Letak baru stiker lepas pasang tersimpan di buku.
  Future<void> _simpanLetak(Doc it) async { final h = db.get(hal[i].hal.s('id')); if (h != null) await db.put({...h, 'item': [for (final x in h.ld('item')) x['id'] == it['id'] ? {...x, 'x': it['x'], 'y': it['y']} : x]}, h.s('id')); }
  static const _kx = 14, _ky = 9;
  void _gores(Doc it, Offset p) {
    final id = it.s('id'), d = ruangGosok(it), q = _lokal(it, p); _gosok[id]!.last.add(q); final S = _kotak[id] ??= {}, l = d.width / _kx, t = d.height / _ky; for (var x = 0; x < _kx; x++) { for (var y = 0; y < _ky; y++) { if ((Offset(d.left + (x + .5) * l, d.top + (y + .5) * t) - q).distance < 5.2) S.add(y * _kx + x); } }
    if (_gosok[id]!.last.length % 7 == 1) HapticFeedback.selectionClick(); if (S.length > _kx * _ky * .55) { _pegang = null; _seret = false; _habis.add(id); _gerak(id).value = .01; _ubah(it, 1, lama: const Duration(milliseconds: 420)); HapticFeedback.mediumImpact(); unawaited(db.setelLokal({'gosok': [..._habis]})); } else { _ulang(); }
  }
  void _sentuh(Doc it) {
    final id = it.s('id'), b = nilai(it); switch (it.s('j')) {
      case 'kaset': unawaited(_kaset(it));
      case 'gosok': if (_habis.remove(id)) { _gosok.remove(id); _kotak.remove(id); _ubah(it, 0); unawaited(db.setelLokal({'gosok': [..._habis]})); pesan('Kartunya dilapisi lagi, siap digosok orang lain'); }
      case 'kantong' when b > .5 && it.l<Object>('is').isNotEmpty: unawaited(_lihatKantong(it));
      case final j when jenisSentuh.containsKey(j): Asli.bunyi('kertas'); HapticFeedback.lightImpact(); _ubah(it, b < .5 ? 1 : 0);
    }
  }
  Future<void> _kaset(Doc it) async { final sama = putar == it['id']; if (putar != null) { await Asli.hentiSuara(); _kasetHabis(); } if (sama || !mounted) return; final f = berkasBukuNya(it.s('a').substring(2)); if (!f.existsSync() || !await Asli.putarSuara(f.path)) return pesan('Rekaman kaset ini tidak ada di HP.'); if (!mounted) return; HapticFeedback.lightImpact(); setState(() => putar = it.s('id')); if (!context.tenang) unawaited(_roda.repeat()); }
  void _kasetHabis() { _roda.stop(); if (mounted) setState(() => putar = null); _ulang(); }
  /// Isi kantong dikeluarkan satu per satu, besar.
  Future<void> _lihatKantong(Doc it) async {
    final L = it.ld('is'); await showDialog<void>(context: context, barrierColor: const Color(0xD9120A0C), builder: (c) => GestureDetector(onTap: () => Navigator.pop(c), child: Material(type: MaterialType.transparency, child: SafeArea(child: Column(children: [Expanded(child: PageView(children: [for (final x in L) Padding(padding: const EdgeInsets.all(24), child: Semantics(label: 'Isi kantong', child: BendaMini(x, tema, isian: 1)))])), Padding(padding: const EdgeInsets.all(20), child: Text(L.length > 1 ? 'Geser untuk melihat ${L.length} isi kantong' : 'Ketuk untuk menutup', style: const TextStyle(color: Colors.white70)))]))))); if (mounted) _ubah(it, 0);
  }
  void _ketuk(TapUpDetails d) { if (lembar != null || n == 0) return; final it = _diBawah(_keHalaman(d.localPosition)); if (it != null) return _sentuh(it); final x = d.localPosition.dx / max(1, _besar.width); if (_zum < 1.05 && x > .74) { unawaited(ke(i + 1)); } else if (_zum < 1.05 && x < .26) { unawaited(ke(i - 1)); } else { setState(() => bilah = !bilah); } }

  void _mulai(ScaleStartDetails d) { _f0 = d.localFocalPoint; _z0 = d.pointerCount > 1 || _zum > 1.02 ? _z.clone() : null; }
  void _geser(ScaleUpdateDetails d) {
    if (_kunci || n == 0) return; if (d.pointerCount > 1 && lembar == null || _z0 != null) { final a = _z0 ??= _z.clone(), m = Matrix4.translationValues(d.localFocalPoint.dx, d.localFocalPoint.dy, 0)..scaleByDouble(d.scale, d.scale, 1, 1)..translateByDouble(-_f0.dx, -_f0.dy, 0, 1)..multiply(a); if (m.getMaxScaleOnAxis() <= 5) { _z = m; _ulang(); } return; }
    final dx = d.localFocalPoint.dx - _f0.dx; if (lembar == null) { if (dx.abs() < 4 || _t.isAnimating) return; if (dx < 0) { _dariKiri = false; _angkat(i, 0); } else { if (i == 0) return; _dariKiri = true; _angkat(i - 1, 1); } } if (_t.isAnimating) return; final v = (_dariKiri ? 1 : 0) - dx / (_letak(_besar).$1.width * 1.1); _t.value = v.clamp(0, lembar == n - 1 ? .14 : 1).toDouble();
  }
  void _selesai(ScaleEndDetails d) { if (_z0 != null) { _z0 = null; if (_zum < 1.05) { _z = Matrix4.identity(); _ulang(); } return; } if (lembar == null || _t.isAnimating) return; final v = d.velocity.pixelsPerSecond.dx, x = lembar == n - 1 ? 0.0 : v.abs() > 320 ? (v < 0 ? 1.0 : 0.0) : (_dariKiri ? _t.value > .66 : _t.value > .34) ? 1.0 : 0.0; unawaited(_sampai(x)); }

  // ---------- Menggambar ----------
  void _isi(Canvas c, int k, double s, Juru j) {
    final L = hal[k]..siapkan(j); c.save(); c.scale(s); final r = Rect.fromLTWH(0, 0, 100, j.h), depan = <Doc>[]; for (final (g, it) in L.lapis) { if (g != null) { c.drawImageRect(g, Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble()), r, Paint()..filterQuality = FilterQuality.medium); } else if (nilai(it!) > .02 && it['j'] != 'popup' && it['j'] != 'gosok' || _seret && _pegang?.it == it) { depan.add(it); } else { c.save(); if (it['j'] != 'popup') c.clipRect(r); _benda(c, it, j); c.restore(); } } for (final it in depan) { _benda(c, it, j); } c.restore();
  }
  void _benda(Canvas c, Doc it, Juru j) {
    final id = it.s('id'), b = nilai(it), diangkat = _seret && _pegang?.it == it && it.b('lp'); c..save()..translate(it.n('x').toDouble(), it.n('y').toDouble())..rotate(it.n('r') * pi / 180);
    if (diangkat) { final r = batasItem(it, j.tema); c.drawOval(r.shift(Offset(1.6, r.height * .12)), Paint()..color = const Color(0x55000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)); c.scale(1.12); }
    if (it['j'] == 'gosok' && b < 1) { lukisItem(c, it, j, buka: 1); final d = ruangGosok(it); c.saveLayer(d, Paint()..color = Colors.black.withValues(alpha: 1 - b)); lapisanPerak(c, d, 1); for (final g in _gosok[id] ?? const <List<Offset>>[]) { final q = Paint()..blendMode = BlendMode.clear..style = PaintingStyle.stroke..strokeWidth = 9..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round; if (g.length == 1) { c.drawCircle(g.first, 4.5, Paint()..blendMode = BlendMode.clear); } else { c.drawPath(Path()..addPolygon(g, false), q); } } c.restore(); } else { lukisItem(c, it, j, buka: b); }
    if (putar == id) { c.scale(it.n('w') / 64); rodaKaset(c, _roda.value); } c.restore();
  }
  void lukis(Canvas c, Size z, double dpr) {
    if (n == 0) return; final (r, s) = _letak(z); final j = juruBuku(buku!, px: s * dpr), q = tema.k['q']!, l = lembar, bawah = l == null ? i : l + 1; c.save(); c.clipRect(Offset.zero & z); c.transform(_z.storage); c.drawRect(r.shift(const Offset(0, 10)).deflate(4), Paint()..color = const Color(0x99000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    for (var k = min(3, n - 1 - bawah); k > 0; k--) { c.drawRect(r.shift(Offset(k * 1.7, k * 1.5)), Paint()..color = Color.lerp(q, Colors.black, .12 + .07 * k)!); } c.translate(r.left, r.top); if (bawah < n) { _isi(c, bawah, s, j); } else { c.drawRect(Offset.zero & r.size, Paint()..color = Color.lerp(tema.k['a'], Colors.black, .3)!); }
    if (l != null && _t.value < 1) { final t = _t.value, x = max(8.0, tepiBalik(r.width, t)); c.drawRect(Rect.fromLTWH(0, 0, min(r.width, x + r.width * .22), r.height), Paint()..shader = ui.Gradient.linear(Offset(max(0, x - r.width * .1), 0), Offset(x + r.width * .22, 0), [Colors.black.withValues(alpha: .34 * sin(pi * t)), Colors.transparent])); final h = hal[l]..siapkan(j); if (h.potret == null || h.versi != _versi) { final p = ui.PictureRecorder(), k = Canvas(p)..scale(dpr)..clipRect(Offset.zero & r.size); _isi(k, l, s, j); final y = p.endRecording(); h.potret?.dispose(); h.potret = y.toImageSync(max(1, (r.width * dpr).round()), max(1, (r.height * dpr).round())); y.dispose(); h.versi = _versi; } lukisBalik(c, h.potret!, r.width, r.height, t, Color.lerp(q, const Color(0xFFEFE6D8), .4)!); }
    c.save(); c.scale(s); lukisJilid(c, buku!.i('jilid'), j.h, tema); c.restore(); c.restore();
  }

  Future<void> _ubahBuku() async { if (widget.kembali) return Navigator.pop(context); await rancangBuku(context, widget.id, hal: i); if (!mounted) return; if (db.docs[widget.id] == null) return Navigator.pop(context); setState(_muat); }
  @override
  Widget build(BuildContext context) {
    const latar = Color(0xFF1B1517); final b = buku; if (b == null || n == 0) return Scaffold(appBar: AppBar(), body: const Kosong('Buku ini sudah tidak ada', 'Mungkin sudah dihapus.', ikon: Icons.menu_book_outlined));
    Widget ikon(IconData x, String t, VoidCallback f) => IconButton(onPressed: f, tooltip: t, color: Colors.white, icon: Icon(x, size: 22)); Widget bila(Widget x) => IgnorePointer(ignoring: !bilah, child: AnimatedOpacity(opacity: bilah ? 1 : 0, duration: const Duration(milliseconds: 180), child: x));
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Scaffold(backgroundColor: latar, body: SafeArea(child: Column(children: [
      bila(SizedBox(height: 56, child: Row(children: [const SizedBox(width: 4), ikon(Icons.close_rounded, 'Tutup buku', () => Navigator.pop(context)), Expanded(child: Text(b.s('nama'), maxLines: 1, overflow: TextOverflow.ellipsis, style: judul(18, Colors.white))), ikon(Icons.edit_outlined, 'Rancang halaman ini', _ubahBuku), ikon(Icons.ios_share_rounded, 'Simpan atau bagikan', () => hasilBuku(context, widget.id, hal: i)), const SizedBox(width: 4)]))),
      Expanded(child: LayoutBuilder(builder: (c, k) {
        _besar = k.biggest; _dpr = MediaQuery.devicePixelRatioOf(c); final (r, s) = _letak(_besar); return Listener(onPointerDown: _turun, onPointerMove: _pindah, onPointerUp: (_) => _naik(), onPointerCancel: (_) => _naik(), child: GestureDetector(behavior: HitTestBehavior.opaque, onTapUp: _ketuk, onScaleStart: _mulai, onScaleUpdate: _geser, onScaleEnd: _selesai, child: Stack(children: [
          Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _PelukisBaca(this, _dpr)))), if (lembar == null) for (final it in _sentuhan(i)) if (batasItem(it, tema) case final q) Positioned(left: r.left + (it.n('x') - q.width / 2) * s, top: r.top + (it.n('y') - q.height / 2) * s, width: q.width * s, height: q.height * s, child: Semantics(button: true, label: '${jenisSentuh[it['j']] ?? (it['j'] == 'kaset' ? 'Kaset ${it.s('t')}' : 'Stiker lepas pasang')}${putar == it['id'] ? ', sedang diputar' : jenisSentuh.containsKey(it['j']) ? (_b[it['id']]?.value ?? 0) > .5 || _habis.contains(it['id']) ? ', terbuka' : ', tertutup' : ''}', onTap: () => _sentuh(it), child: const SizedBox.expand())),
          Positioned(left: 24, right: 24, bottom: 8, child: IgnorePointer(child: ValueListenableBuilder(valueListenable: _tahu, builder: (_, x, _) => AnimatedOpacity(opacity: x || n < 2 ? 0 : 1, duration: const Duration(milliseconds: 240), child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(color: const Color(0xE62E2529), borderRadius: BorderRadius.circular(16)), child: const Text('Geser untuk membalik halaman', style: TextStyle(color: Colors.white)))))))),
        ])));
      })),
      bila(SizedBox(height: 64, child: Row(children: [const SizedBox(width: 8), Expanded(child: n < 2 ? const SizedBox() : Slider(value: i.toDouble(), max: n - 1.0, divisions: n - 1, activeColor: emas, inactiveColor: Colors.white24, semanticFormatterCallback: (x) => 'Halaman ${x.round() + 1}', onChanged: (x) { if (x.round() != i && lembar == null) { HapticFeedback.selectionClick(); setState(() { i = x.round(); _z = Matrix4.identity(); }); } }, onChangeEnd: (_) => _masuk())), SizedBox(width: 92, child: Text(i == 0 && hal.first.hal.b('sampul') ? 'Sampul' : '${i + 1} dari $n', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontFeatures: [FontFeature.tabularFigures()])))]))),
    ]))));
  }
}
class _PelukisBaca extends CustomPainter { _PelukisBaca(this.s, this.dpr) : super(repaint: Listenable.merge([laciFoto, s._kabar])); final BacaBukuState s; final double dpr; @override void paint(Canvas canvas, Size size) => s.lukis(canvas, size, dpr); @override bool shouldRepaint(_PelukisBaca o) => true; }
