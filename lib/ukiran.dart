import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'tema.dart';

/// Bunga garis halus seperti di uang kertas dan paspor: dua gelang yang garisnya saling menyilang. [n] jumlah kelopak, [k] jumlah garisnya, [dalam] jari-jari lubang tengahnya.
void roset(Canvas c, Offset o, double r, Paint p, {int n = 12, int k = 10, double dalam = .45, double putar = 0}) {
  p..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round;
  void gelang(double a, double z, int k, double f0) {
    final m = (a + z) / 2, l = (z - a) / 2, langkah = n * 16;
    for (var i = 0; i < k; i++) {
      final j = Path(), f = i * 2 * pi / k + f0;
      for (var s = 0; s <= langkah; s++) { final t = s / langkah * 2 * pi, x = r * (m + l * cos(n * t + f)), q = o + Offset(cos(t + putar), sin(t + putar)) * x; s == 0 ? j.moveTo(q.dx, q.dy) : j.lineTo(q.dx, q.dy); }
      c.drawPath(j, p);
    }
  }
  final t = dalam + (1 - dalam) * .4; gelang(t, 1, max(3, (k * .6).round()), 0); gelang(dalam, t + (1 - dalam) * .12, max(2, (k * .4).round()), pi);
}
/// Pita garis bergelombang yang saling menyilang.
void pita(Canvas c, Rect z, Paint p, {int k = 12, double gelombang = 1.4, double fase = 0}) {
  for (var i = 0; i < k; i++) {
    final j = Path(), f = i / k; for (var x = 0.0; x <= z.width + 4; x += 5) { final t = x / z.width, y = z.center.dy + z.height * .5 * sin(t * 2 * pi * gelombang + fase + f * pi * .9) * (.35 + .65 * cos(t * pi * .8 + f * pi * .5).abs()); x == 0 ? j.moveTo(z.left, y) : j.lineTo(z.left + x, y); }
    c.drawPath(j, p);
  }
}

/// Motif khas Harikita untuk kartu dan bidang berwarna: roset di kanan dan pita garis melintang.
class Guilloche extends CustomPainter {
  const Guilloche({this.warna = Colors.white, this.kuat = .2, this.pitanya = true}); final Color warna; final double kuat; final bool pitanya;
  @override
  void paint(Canvas c, Size z) {
    c.clipRect(Offset.zero & z); final r = max(z.height * .72, 70.0), o = Offset(z.width - r * .42, z.height * .34);
    if (pitanya) pita(c, Rect.fromLTWH(0, z.height * .3, z.width, z.height * .85), Paint()..color = warna.withValues(alpha: kuat * .5)..style = PaintingStyle.stroke..strokeWidth = .7, k: 9);
    roset(c, o, r, Paint()..color = warna.withValues(alpha: kuat)..style = PaintingStyle.stroke..strokeWidth = .8);
  }
  @override
  bool shouldRepaint(Guilloche o) => o.warna != warna || o.kuat != kuat;
}
/// Bidang merah tua bermotif, untuk angka dan kalimat penting.
class LatarUkir extends StatelessWidget {
  const LatarUkir({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.warna = const [tua, merah], this.r = 20, this.garis = Colors.white, this.kuat = .2}); final Widget child; final EdgeInsets padding; final List<Color> warna; final double r, kuat; final Color garis;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(r), child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: warna)), child: CustomPaint(painter: Guilloche(warna: garis, kuat: kuat), child: Container(width: double.infinity, padding: padding, child: child))));
}

// ---------- Cap paspor ----------
const tintaCap = [Color(0xFFB01C42), Color(0xFF1B6EA3), Color(0xFF2F7D5B), Color(0xFF6A4C93)];
Color _tinta(int i, bool gelapnya) => gelapnya ? Color.lerp(tintaCap[i % 4], Colors.white, .42)! : tintaCap[i % 4];
/// Menulis mengikuti lengkung. [tengah] sudut tengah tulisan, 0 di atas, searah jarum jam; [bawah] untuk tulisan yang terbaca dari bawah.
void tulisLingkar(Canvas c, String s, Offset o, double r, TextStyle g, {double tengah = 0, bool bawah = false, double maks = 2.6}) {
  final h = [for (final x in s.characters) TextPainter(text: TextSpan(text: x, style: g), textDirection: TextDirection.ltr)..layout()], total = h.fold<double>(0, (a, x) => a + x.width), k = min(1.0, maks * r / max(1, total)); var a = -total * k / r / 2;
  for (final x in h) { final l = x.width * k / r, t = a + l / 2; c.save(); c.translate(o.dx, o.dy); c.rotate(bawah ? tengah - t : tengah + t); c.translate(0, bawah ? r : -r); c.scale(k); x.paint(c, Offset(-x.width / 2, bawah ? -x.height * .28 : -x.height * .72)); c.restore(); a += l; }
}
int acakTetap(String s) => s.codeUnits.fold(7, (a, x) => (a * 31 + x) & 0x3fffffff);
/// Cap untuk satu kota. Bentuk, warna tinta, dan miringnya selalu sama untuk kota yang sama.
class CapKota extends StatelessWidget {
  const CapKota(this.kota, this.atas, this.bawah, {super.key, this.sisi = 132, this.gelapnya}); final String kota, atas, bawah; final double sisi; final bool? gelapnya;
  @override
  Widget build(BuildContext context) => Semantics(label: 'Cap $kota, $bawah', child: SizedBox(width: sisi, height: sisi, child: CustomPaint(painter: _Cap(kota, atas, bawah, gelapnya ?? context.w.g))));
}
class _Cap extends CustomPainter {
  _Cap(this.kota, this.atas, this.bawah, this.g); final String kota, atas, bawah; final bool g;
  @override
  void paint(Canvas c, Size z) {
    final a = acakTetap(kota), w = _tinta(a, g).withValues(alpha: .92), o = z.center(Offset.zero), r = z.shortestSide / 2 - 5, bentuk = a ~/ 7 % 4; c.save(); c.translate(o.dx, o.dy); c.rotate(((a ~/ 29) % 25 - 12) * pi / 180);
    final garis = Paint()..color = w..style = PaintingStyle.stroke..strokeWidth = r * .035, tipis = Paint()..color = w.withValues(alpha: .5)..style = PaintingStyle.stroke..strokeWidth = .7;
    TextStyle t(double u, [Color? x]) => TextStyle(fontFamily: 'Gabarito', fontWeight: FontWeight.w700, fontSize: u, color: x ?? w, height: 1);
    void tengah(String s, double y, double u, double lebar, [Color? x]) { final p = TextPainter(text: TextSpan(text: s, style: t(u, x)), textDirection: TextDirection.ltr, maxLines: 1)..layout(); final k = min(1.0, lebar / p.width); c.save(); c.translate(0, y); c.scale(k); p.paint(c, Offset(-p.width / 2, -p.height / 2)); c.restore(); }
    if (bentuk == 0) { // bundar
      c.drawCircle(Offset.zero, r, garis); c.drawCircle(Offset.zero, r * .93, tipis); c.drawCircle(Offset.zero, r * .66, tipis); roset(c, Offset.zero, r * .64, tipis..color = w.withValues(alpha: .22), n: 14, k: 6, dalam: .5); tulisLingkar(c, atas, Offset.zero, r * .74, t(r * .19)); tulisLingkar(c, bawah, Offset.zero, r * .87, t(r * .17), bawah: true); c.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 2.04, height: r * .5), Paint()..color = w); tengah(kota, 0, r * .34, r * 1.8, g ? const Color(0xFF1D181A) : Colors.white);
    } else if (bentuk == 1) { // lonjong
      Rect e(double f) => Rect.fromCenter(center: Offset.zero, width: r * 2.04 * f, height: r * 1.44 * f); c.drawOval(e(1), garis); c.drawOval(e(.92), tipis); for (final s in [-1, 1]) { c.drawLine(Offset(-r * .74, s * r * .25), Offset(r * .74, s * r * .25), tipis); } tengah(atas, -r * .42, r * .17, r * 1.1); tengah(kota, 0, r * .36, r * 1.7); tengah(bawah, r * .42, r * .17, r * 1.1);
    } else if (bentuk == 2) { // persegi
      final k = Rect.fromCenter(center: Offset.zero, width: r * 1.98, height: r * 1.36); c.drawRRect(RRect.fromRectAndRadius(k, Radius.circular(r * .16)), garis); c.drawRRect(RRect.fromRectAndRadius(k.deflate(r * .08), Radius.circular(r * .1)), tipis); c.save(); c.clipRect(k.deflate(r * .1)); pita(c, Rect.fromCenter(center: Offset.zero, width: r * 1.8, height: r * 1.1), Paint()..color = w.withValues(alpha: .2)..style = PaintingStyle.stroke..strokeWidth = .7, k: 7); c.restore(); tengah(atas, -r * .42, r * .17, r * 1.6); tengah(kota, 0, r * .4, r * 1.66); tengah(bawah, r * .42, r * .17, r * 1.6);
    } else { // segi delapan
      Path s(double f) => Path()..addPolygon([for (var i = 0; i < 8; i++) Offset(cos((i + .5) * pi / 4), sin((i + .5) * pi / 4)) * r * f * 1.02], true); c.drawPath(s(1), garis); c.drawPath(s(.92), tipis); roset(c, Offset(0, -r * .42), r * .3, tipis..color = w.withValues(alpha: .55), n: 8, k: 5, dalam: .25); tengah(kota, r * .06, r * .36, r * 1.62); c.drawLine(Offset(-r * .5, r * .3), Offset(r * .5, r * .3), garis..strokeWidth = r * .018); tengah(atas, r * .44, r * .15, r * 1.2); tengah(bawah, r * .64, r * .15, r * 1.05);
    }
    c.restore();
  }
  @override
  bool shouldRepaint(_Cap o) => o.kota != kota || o.bawah != bawah || o.g != g;
}
/// Cap yang turun menghentak saat halaman dibuka.
class Hentak extends StatelessWidget {
  const Hentak(this.child, {super.key, this.ke = 0}); final Widget child; final int ke;
  @override
  Widget build(BuildContext context) { if (context.tenang) return child; final tunda = ke.clamp(0, 12) * 90, total = 260 + tunda; return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: total), child: child, builder: (_, t, c) { final x = ((t * total - tunda) / 260).clamp(0.0, 1.0); return Opacity(opacity: (x * 2).clamp(0, 1), child: Transform.scale(scale: 1 + .7 * (1 - Curves.easeInCubic.transform(x)), child: c)); }); }
}
