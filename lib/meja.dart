import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'buku_tempel.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'rancangan.dart';
import 'tema.dart';

const _lebarBebas = {'teks', 'foto', 'kertas', 'bentuk', 'garis', 'selotip', 'tali', 'lidah', 'lipat', 'popup', 'gosok', 'kantong', 'daftar', 'hurufoto'}, _tinggiBebas = {'foto', 'kertas', 'bentuk', 'selotip', 'lidah', 'lipat', 'popup', 'gosok', 'kantong', 'daftar', 'hurufoto'};
/// Membesarkan benda dengan semua ukurannya ikut.
Doc skalakan(Doc a, double k) => {...a, 'w': a.n('w') * k, 'h': a.n('h') * k, if (a['u'] is num) 'u': a.n('u') * k, if (a.n('lh') > 0) 'lh': a.n('lh') * k, if (a['tb'] is num) 'tb': a.n('tb') * k};
double batasSkala(Doc a, double k) { final w = max(.1, a.n('w').toDouble()), lo = a['j'] == 'teks' ? 1.6 / max(.1, a.n('u')) : 4 / w, hi = a['j'] == 'teks' ? 70 / max(.1, a.n('u')) : 190 / w; return k.clamp(min(1, lo), max(1, hi)).toDouble(); }
Offset putarTitik(Offset p, double a) => Offset(p.dx * cos(a) - p.dy * sin(a), p.dx * sin(a) + p.dy * cos(a));

/// Meja kerja: satu halaman yang bendanya bisa dipilih, digeser, diputar, dan dibesarkan.
class Meja extends StatefulWidget {
  const Meja(this.r, {super.key, required this.utama, required this.halaman, this.aturFoto = false, this.coret, this.hapus});
  final Rancangan r;
  /// Ketukan kedua pada benda yang sama: membuka pengaturan utamanya.
  final void Function(Doc it) utama; final void Function(int arah) halaman; final VoidCallback? hapus; final bool aturFoto; final Coretan? coret;
  @override State<Meja> createState() => MejaState();
}
class MejaState extends State<Meja> {
  Rancangan get r => widget.r; final lihat = ValueNotifier<(double, Offset)>((1, Offset.zero)), bantu = ValueNotifier<({double? x, double? y, bool putar})>((x: null, y: null, putar: false)); Size luas = Size.zero; double dpr = 2; Warna warna = const Warna(false); final _lapis = _Lapisan();
  double get S => min((luas.width - 28) / 100, (luas.height - 24) / r.h) * lihat.value.$1;
  Offset get T => Offset(luas.width / 2, luas.height / 2) + lihat.value.$2 - Offset(50, r.h / 2) * S;
  Offset keHal(Offset l) => (l - T) / S;
  Offset keLayar(Offset p) => T + p * S;
  /// Ketajaman lapisan yang diam: tetap selama digeser, naik satu tingkat saat diperbesar.
  double get px => min(24, max(3, (luas.width - 28) * dpr / 100) * (lihat.value.$1 > 1.7 ? 1.8 : 1));
  @override
  void didUpdateWidget(Meja oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.r != r) lihat.value = (1, Offset.zero); }
  @override
  void dispose() { lihat.dispose(); bantu.dispose(); _lapis.buang(); super.dispose(); }

  // ---------- Pegangan ----------
  Map<String, Offset> gagang(Doc it) {
    final b0 = batasItem(it, r.tema), pad = max(5.0, (58 - min(b0.width, b0.height) * S) / 2) / S, b = b0.inflate(pad), a = it.n('r') * pi / 180, o = Offset(it.n('x').toDouble(), it.n('y').toDouble()); Offset q(Offset p) => keLayar(o + putarTitik(p, a)); final j = it.s('j'), besar = b0.width * S > 44 && b0.height * S > 44;
    return {'putar': q(b.bottomRight), 'hapus': q(b.topLeft), if (_lebarBebas.contains(j) && (besar || b0.width * S > 70)) 'kanan': q(b.centerRight), if (_tinggiBebas.contains(j) && besar) 'bawah': q(b.bottomCenter)};
  }
  List<Offset> bingkai(Doc it) { final b0 = batasItem(it, r.tema), pad = max(5.0, (58 - min(b0.width, b0.height) * S) / 2) / S, b = b0.inflate(pad), a = it.n('r') * pi / 180, o = Offset(it.n('x').toDouble(), it.n('y').toDouble()); return [for (final p in [b.topLeft, b.topRight, b.bottomRight, b.bottomLeft]) keLayar(o + putarTitik(p, a))]; }
  String? _gagangDi(Offset p) { final it = r.terpilih; if (it == null || it.b('k')) return null; String? h; var d = 26.0; gagang(it).forEach((k, o) { final x = (o - p).distance; if (x < d) { d = x; h = k; } }); return h; }
  /// Benda paling atas di titik ini. Goresan hanya kena bila jarinya dekat garisnya.
  Doc? cari(Offset p, {bool kunci = false}) {
    for (final it in r.item.reversed) {
      if (it.i('al') == 2 && r.tema.alas != 2 || it.b('k') != kunci || !kena(it, r.tema, p, min(3, 8 / S))) continue;
      if (it['j'] == 'coret') { final a = -it.n('r') * pi / 180, d = putarTitik(p - Offset(it.n('x').toDouble(), it.n('y').toDouble()), a), sx = it.n('w') / max(.1, it.n('w0')), sy = it.n('h') / max(.1, it.n('h0')); if (!it.l<Object>('is').any((g) { final t = (g as Map)['t'] as List; for (var i = 0; i + 1 < t.length; i += 2) { if ((Offset((t[i] as num) * sx, (t[i + 1] as num) * sy) - d).distance < 4) return true; } return false; })) continue; }
      return it;
    }
    return null;
  }

  // ---------- Gerak ----------
  String? _mode; Doc? _awal; Offset _p0 = Offset.zero, _g0 = Offset.zero; double _z0 = 1; bool _ubah = false, _lengket = false; DateTime _usai = DateTime(2000); String? _idUsai;
  void _mulai(ScaleStartDetails d) {
    // satu jari: dihitung dari titik pertama disentuh, supaya bendanya tetap persis di bawah jari
    final p = d.pointerCount == 1 && _tekan != null ? _tekan! : d.localFocalPoint, f = keHal(p), it = r.terpilih; _tekan = null; _p0 = p; _z0 = lihat.value.$1; _g0 = lihat.value.$2; _ubah = false; _awal = it; _mode = null; if (widget.coret != null) { _mode = d.pointerCount >= 2 ? 'zum' : null; return; }
    if (d.pointerCount >= 2) { _mode = it != null && !it.b('k') ? (widget.aturFoto ? 'foto' : 'benda') : 'zum'; return; }
    final g = _gagangDi(p); if (g != null && g != 'hapus' && !widget.aturFoto) { _mode = g; return; } if (widget.aturFoto && it != null) { _mode = 'foto'; return; }
    if (it != null && !it.b('k') && kena(it, r.tema, f, 6 / S)) { _mode = 'benda'; return; } final x = cari(f); if (x != null) { HapticFeedback.selectionClick(); r.pilihkan(x.s('id')); _awal = x; _mode = 'benda'; return; } _mode = _z0 > 1.02 ? 'zum' : 'halaman';
  }
  void _gerak(ScaleUpdateDetails d) {
    final p = d.localFocalPoint, a = _awal; if (_mode == 'zum') { final z = (_z0 * d.scale).clamp(1.0, 5.0), s0 = S / lihat.value.$1, titik = (_p0 - (Offset(luas.width / 2, luas.height / 2) + _g0 - Offset(50, r.h / 2) * (s0 * _z0))) / (s0 * _z0); _lihat(z, p - Offset(luas.width / 2, luas.height / 2) + Offset(50, r.h / 2) * (s0 * z) - titik * (s0 * z)); return; }
    if (a == null || _mode == null || _mode == 'halaman') return; final o = Offset(a.n('x').toDouble(), a.n('y').toDouble()), rad = a.n('r') * pi / 180; Doc b; double? gx, gy; var putar = false;
    switch (_mode) {
      case 'benda': final k = batasSkala(a, d.scale), dua = d.pointerCount >= 2; b = dua ? skalakan(a, k) : {...a}; var sudut = a.n('r') + d.rotation * 180 / pi; if (dua) { (sudut, putar) = _tegak(sudut); b['r'] = sudut; } var c = o + (p - _p0) / S; if (!dua) { final q = _rapat(b, c); c = q.$1; gx = q.$2; gy = q.$3; } b['x'] = c.dx.clamp(-14.0, 114.0); b['y'] = c.dy.clamp(-14.0, r.h + 14);
      case 'putar': final t = keLayar(o), v0 = _p0 - t, v = p - t, k = batasSkala(a, v.distance / max(8, v0.distance)); double sudut; (sudut, putar) = _tegak(a.n('r') + (v.direction - v0.direction) * 180 / pi); b = {...skalakan(a, k), 'r': sudut};
      case 'kanan': final dx = putarTitik((p - _p0) / S, -rad).dx, w = max(5.0, a.n('w') + dx), g = putarTitik(Offset((w - a.n('w')) / 2, 0), rad); b = {...a, 'w': w, 'x': o.dx + g.dx, 'y': o.dy + g.dy};
      case 'bawah': final dy = putarTitik((p - _p0) / S, -rad).dy, h = max(3.0, a.n('h') + dy), g = putarTitik(Offset(0, (h - a.n('h')) / 2), rad); b = {...a, 'h': h, 'x': o.dx + g.dx, 'y': o.dy + g.dy};
      default: final z = (max(1.0, a.n('z').toDouble()) * d.scale).clamp(1.0, 5.0), l = putarTitik((p - _p0) / S, -rad), g = laciFoto.intip(a.s('f')); var lx = 0.0, ly = 0.0; if (g != null) { final w = a.n('w').toDouble(), h = a.n('h').toDouble(), s = max(w / g.width, h / g.height) * z; lx = (g.width * s - w) / 2; ly = (g.height * s - h) / 2; } b = {...a, 'z': z, 'px': lx < .2 ? 0 : (a.n('px') - l.dx / lx).clamp(-1.0, 1.0), 'py': ly < .2 ? 0 : (a.n('py') - l.dy / ly).clamp(-1.0, 1.0)};
    }
    final baru = gx != null || gy != null || putar; if (baru && !_lengket) HapticFeedback.selectionClick(); _lengket = baru; bantu.value = (x: gx, y: gy, putar: putar); _ubah = true; r.hidup.value = b;
  }
  void _selesai(ScaleEndDetails d) {
    final b = r.hidup.value, a = _awal; bantu.value = (x: null, y: null, putar: false); _lengket = false;
    if (_mode == 'halaman' && d.velocity.pixelsPerSecond.dx.abs() > 260 && d.velocity.pixelsPerSecond.dx.abs() > d.velocity.pixelsPerSecond.dy.abs()) widget.halaman(d.velocity.pixelsPerSecond.dx < 0 ? 1 : -1);
    if (_mode == 'zum' && lihat.value.$1 < 1.04) _lihat(1, Offset.zero); _mode = null; if (b == null || a == null || !_ubah) return; final kini = DateTime.now(), gabung = _idUsai == a['id'] && kini.difference(_usai).inMilliseconds < 420; _usai = kini; _idUsai = a.s('id');
    r.hidup.value = null; r.ubah(a.s('id'), {for (final e in b.entries) if (a[e.key] != e.value) e.key: e.value}, gabung: gabung);
  }
  void _lihat(double z, Offset g) { final s = min((luas.width - 28) / 100, (luas.height - 24) / r.h) * z, mx = max(0.0, 100 * s / 2 + 40 - luas.width / 2 + 60), my = max(0.0, r.h * s / 2 + 40 - luas.height / 2 + 60); lihat.value = z <= 1 ? (1, Offset.zero) : (z, Offset(g.dx.clamp(-mx, mx), g.dy.clamp(-my, my))); }
  void pasLayar() => _lihat(1, Offset.zero);
  static (double, bool) _tegak(double r) { var x = r % 360; if (x > 180) x -= 360; for (var m = -180.0; m <= 180; m += 45) { if ((x - m).abs() < 3) return (m == -180 ? 180 : m, true); } return (x, false); }
  /// Menempel ke tengah halaman, tepi, dan tengah benda lain bila sudah dekat.
  (Offset, double?, double?) _rapat(Doc a, Offset o) {
    final t = 6 / S, B = batasItem(a, r.tema), lurus = a.n('r') % 90 == 0; double? gx, gy; var bx = t, by = t, x = o.dx, y = o.dy; void cx(double g, double p) { final d = (g - p).abs(); if (d < bx) { bx = d; gx = g; x = o.dx + g - p; } } void cy(double g, double p) { final d = (g - p).abs(); if (d < by) { by = d; gy = g; y = o.dy + g - p; } }
    cx(50, o.dx + B.center.dx); cy(r.h / 2, o.dy + B.center.dy); if (lurus && a.n('r') % 180 == 0) { cx(8, o.dx + B.left); cx(92, o.dx + B.right); cy(8, o.dy + B.top); cy(r.h - 8, o.dy + B.bottom); } for (final it in r.item) { if (it['id'] == a['id'] || it['j'] == 'coret') continue; cx(it.n('x').toDouble(), o.dx + B.center.dx); cy(it.n('y').toDouble(), o.dy + B.center.dy); }
    return (Offset(x, y), gx, gy);
  }
  void _ketuk(TapUpDetails d) {
    if (widget.coret != null) return; final p = d.localPosition, it = r.terpilih, g = _gagangDi(p); if (g == 'hapus' && it != null && !widget.aturFoto) { HapticFeedback.mediumImpact(); r.hapus(it.s('id')); widget.hapus?.call(); return; } if (g != null && !widget.aturFoto && it != null && !kena(it, r.tema, keHal(p))) return;
    final f = keHal(p), x = cari(f) ?? cari(f, kunci: true); if (x == null) return r.pilihkan(null); HapticFeedback.selectionClick(); final kosong = x['j'] == 'foto' && x.s('f').isEmpty; if (x['id'] == it?['id'] || kosong) { r.pilihkan(x.s('id')); widget.utama(x); } else { r.pilihkan(x.s('id')); }
  }
  // Pena dibaca langsung dari sentuhan supaya garisnya tidak terlambat
  int _jari = 0; int? _pena; Offset? _tekan;
  void _turun(PointerDownEvent e) { final c = widget.coret; _jari++; _tekan = _jari == 1 ? e.localPosition : null; if (c == null) return; if (_jari == 1) { _pena = e.pointer; c.mulai(keHal(e.localPosition)); } else { _pena = null; c.batal(); } }
  void _jalan(PointerMoveEvent e) { if (e.pointer == _pena) widget.coret?.tarik(keHal(e.localPosition)); }
  void _angkat(PointerEvent e) { _jari = max(0, _jari - 1); if (e.pointer != _pena) return; _pena = null; e is PointerCancelEvent ? widget.coret?.batal() : widget.coret?.lepas(); }

  @override
  Widget build(BuildContext context) { dpr = MediaQuery.devicePixelRatioOf(context); warna = context.w; return LayoutBuilder(builder: (c, b) { luas = b.biggest; return Listener(onPointerDown: _turun, onPointerMove: _jalan, onPointerUp: _angkat, onPointerCancel: _angkat, child: GestureDetector(behavior: HitTestBehavior.opaque, dragStartBehavior: DragStartBehavior.down, onTapUp: _ketuk, onScaleStart: _mulai, onScaleUpdate: _gerak, onScaleEnd: _selesai, child: Semantics(label: 'Halaman ${r.i + 1}, ${r.item.length} benda', child: ClipRect(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, isComplex: true, willChange: true, painter: _PelukisMeja(this))))))); }); }
}

/// Bagian halaman yang tidak ikut bergerak, disimpan sebagai gambar supaya geserannya tetap ringan.
class _Lapisan {
  ui.Image? bawah, atas, coret; List<Object?> _k = const []; Object? _kc;
  void siapkan(Doc hal, Juru j, String? id) {
    final L = isiHal(hal), n = id == null ? L.length : L.indexWhere((x) => x['id'] == id), i = n < 0 ? L.length : n, foto = {for (final (f, _) in fotoHalaman(hal, j.px)) f}, k = <Object?>[for (final x in const ['latar', 'plat', 'pg', 'gelap', 'z', 'px', 'py', 'fl', 'sampul']) hal[x], j.tema, j.h, j.px, i, for (final f in foto) laciFoto.intip(f), for (final x in L) if (x['id'] != id) x, for (final x in L.skip(i + 1)) alasTulisan(x, hal, j, L)];
    if (k.length == _k.length && bawah != null) { var sama = true; for (var x = 0; x < k.length && sama; x++) { sama = identical(k[x], _k[x]) || k[x] is! Map && k[x] == _k[x]; } if (sama) return; } _k = k; final w = (100 * j.px).round(), h = (j.h * j.px).round();
    ui.Image rekam(void Function(Canvas) f) { final p = ui.PictureRecorder(), c = Canvas(p)..scale(j.px); f(c); final x = p.endRecording(), g = x.toImageSync(w, h); x.dispose(); return g; }
    void benda(Canvas c, Iterable<Doc> l) { for (final it in l) { if (!tampak(it, j)) continue; c.save(); c.translate(it.n('x').toDouble(), it.n('y').toDouble()); c.rotate(it.n('r') * pi / 180); lukisItem(c, it, j, alas: alasTulisan(it, hal, j, L)); c.restore(); } }
    bawah?.dispose(); atas?.dispose(); atas = null; bawah = rekam((c) { lukisLatar(c, hal, j); benda(c, L.take(i)); }); if (i < L.length - 1) atas = rekam((c) => benda(c, L.skip(i + 1)));
  }
  void goresan(Coretan? x, Juru j) { final k = x == null || x.goresan.isEmpty ? null : (x.versi, x.goresan.length, j.px, j.tema.id); if (k == _kc) return; _kc = k; coret?.dispose(); coret = null; if (k == null) return; final p = ui.PictureRecorder(), c = Canvas(p)..scale(j.px); for (final g in x!.goresan) { lukisGoresan(c, g, j); } final y = p.endRecording(); coret = y.toImageSync((100 * j.px).round(), (j.h * j.px).round()); y.dispose(); }
  void buang() { bawah?.dispose(); atas?.dispose(); coret?.dispose(); }
}
class _PelukisMeja extends CustomPainter {
  _PelukisMeja(this.m) : super(repaint: Listenable.merge([laciFoto, m.r, m.r.hidup, m.lihat, m.bantu, m.widget.coret])); final MejaState m;
  @override
  void paint(Canvas canvas, Size size) {
    final c = canvas, r = m.r, h = r.h, S = m.S, T = m.T, it = r.hidup.value ?? r.terpilih, coret = m.widget.coret, j = Juru(r.tema, h, px: m.px, susun: true, cariTema: temaBuku), bidang = Rect.fromLTWH(0, 0, 100, h), mutu = Paint()..filterQuality = FilterQuality.medium; if (S <= 0) return;
    m._lapis..siapkan(r.ini, j, it?.s('id'))..goresan(coret, j); void gambar(ui.Image? g, [double o = 1]) { if (g != null) c.drawImageRect(g, Rect.fromLTWH(0, 0, g.width.toDouble(), g.height.toDouble()), bidang, o == 1 ? mutu : (Paint()..filterQuality = FilterQuality.medium..color = Colors.black.withValues(alpha: o))); }
    c.save(); c.translate(T.dx, T.dy); c.scale(S); c.drawRect(bidang.shift(Offset(0, 3 / S)), Paint()..color = const Color(0x33231519)..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 / S)); c.save(); c.clipRect(bidang); gambar(m._lapis.bawah);
    if (it != null && tampak(it, j)) { c.save(); c.translate(it.n('x').toDouble(), it.n('y').toDouble()); c.rotate(it.n('r') * pi / 180); lukisItem(c, it, j, alas: alasTulisan(it, r.ini, j)); c.restore(); }
    gambar(m._lapis.atas, m.widget.aturFoto ? .35 : 1); lukisJilid(c, r.buku.i('jilid'), h, r.tema); gambar(m._lapis.coret); if (coret?.jalan case final g?) lukisGoresan(c, g, j); c.restore();
    final b = m.bantu.value, gt = Paint()..color = const Color(0xFFE0457B)..strokeWidth = 1.2 / S; if (b.x != null) c.drawLine(Offset(b.x!, 0), Offset(b.x!, h), gt); if (b.y != null) c.drawLine(Offset(0, b.y!), Offset(100, b.y!), gt); c.restore();
    if (it == null || coret != null) return; final q = m.bingkai(it), jalur = Path()..addPolygon(q, true), w = m.warna, a = it.b('k') ? w.redup : w.utama; c.drawPath(jalur, Paint()..style = PaintingStyle.stroke..strokeWidth = 3.4..color = Colors.white.withValues(alpha: .85)); c.drawPath(jalur, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = b.putar ? const Color(0xFFE0457B) : a); if (it.b('k')) return _tombol(c, q[0], Icons.lock_rounded, w.redup);
    if (m.widget.aturFoto || r.hidup.value != null) return; m.gagang(it).forEach((k, o) => _tombol(c, o, switch (k) { 'hapus' => Icons.close_rounded, 'putar' => Icons.open_in_full_rounded, 'kanan' => Icons.swap_horiz_rounded, _ => Icons.swap_vert_rounded }, a, putar: k == 'hapus' || k == 'kanan' || k == 'bawah' ? (k == 'hapus' ? 0 : it.n('r') * pi / 180) : it.n('r') * pi / 180 + pi / 2));
  }
  void _tombol(Canvas c, Offset o, IconData i, Color a, {double putar = 0}) { c.drawCircle(o + const Offset(0, 1.5), 13, Paint()..color = const Color(0x40000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5)); c.drawCircle(o, 12.5, Paint()..color = Colors.white); final t = TextPainter(text: TextSpan(text: String.fromCharCode(i.codePoint), style: TextStyle(fontFamily: i.fontFamily, package: i.fontPackage, fontSize: 15, height: 1, color: a)), textDirection: TextDirection.ltr)..layout(); c.save(); c.translate(o.dx, o.dy); c.rotate(putar); t.paint(c, Offset(-t.width / 2, -t.height / 2)); c.restore(); t.dispose(); }
  @override bool shouldRepaint(_PelukisMeja o) => true;
}
