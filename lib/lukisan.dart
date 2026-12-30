import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

import 'tema.dart';

class _Proxy extends PathProxy {
  final Path p = Path();
  @override
  void close() => p.close();
  @override
  void cubicTo(double a, double b, double c, double d, double e, double f) => p.cubicTo(a, b, c, d, e, f);
  @override
  void lineTo(double x, double y) => p.lineTo(x, y);
  @override
  void moveTo(double x, double y) => p.moveTo(x, y);
}
Path svg(String d) { final p = _Proxy(); writeSvgPathDataToPath(d, p); return p.p; }

final _jauh = svg('M430 312c10-40 34-60 60-56 22-34 58-30 76 4 26-12 44 10 52 52zM690 312c8-52 30-78 56-74 24-44 62-34 74 10 28-10 50 14 58 64zM985 312c4-60 28-96 58-88 22-34 66-24 78 24 32-4 60 20 79 64z');
final _tengah = svg('M560 316c4-46 22-78 50-76 18-40 58-34 68 8 30-8 50 18 56 68zM845 316c2-64 24-112 54-106 16-44 62-42 76 10 30-10 56 26 62 96z');
final _besar = svg('M985 372c-10-20-4-40 4-60-6-60 22-110 58-104 14-62 74-70 92-14 26-14 50-4 61 14v178c-70 8-160 4-215-14z');
final _terang = svg('M1066 214c14-42 48-48 62-10-10-8-22-6-28 8-10-10-24-8-34 2zM1000 268c6-28 22-40 38-34-16 6-22 18-24 38z');
final _kecil = svg('M640 366c-6-34 10-66 34-62 12-34 48-30 56 4 22-4 36 20 36 60-36 8-92 8-126-2z');
final _pantul = svg('M868 316h74l-14 7h-46zM850 334h110l-20 6h-70zM872 354h66l-12 5h-42z');
final _bayang = svg('M632 368c40 9 100 9 142 1l-24 11H660zM976 374c70 18 150 22 224 14v14c-80 4-170-4-224-28z');
final _layar = svg('M34-52v44H4zM40-60c22 16 30 34 30 52H40z'), _layar2 = svg('M40-60c10 16 12 34 10 52H40z'), _lambung = svg('M-8-3h92c-4 14-12 20-22 20H10C0 17-6 9-8-3zM36-66h3V0h-3z');

/// Warna lukisan menurut jam. Urutannya: langit, pulau jauh dan tengah, laut, tebing besar, tebing terang, matahari atau bulan.
enum Suasana {
  pagi([Color(0xFF7A2F52), Color(0xFFE79A80)], Color(0xFFC97A83), Color(0xFF9A4A68), [Color(0xFFB9627A), Color(0xFF45152F)], [Color(0xFF572040), Color(0xFF8A3A5C)], Color(0xFFD98A84), Color(0xFFFFE3A8)),
  siang([Color(0xFF0E4468), Color(0xFF6DAFCB)], Color(0xFF5E9DBB), Color(0xFF2F7898), [Color(0xFF2D7FA0), Color(0xFF062B42)], [Color(0xFF0D3E58), Color(0xFF2B7480)], Color(0xFF63A79A), Color(0xFFFFF1C9)),
  sore([Color(0xFF8D1738), Color(0xFFEF7F77)], Color(0xFFD9647A), Color(0xFFB33A5B), [Color(0xFFC4496A), Color(0xFF4D0A22)], [Color(0xFF5B1230), Color(0xFF93284C)], Color(0xFFC2486B), Color(0xFFFFD27A)),
  malam([Color(0xFF140B1E), Color(0xFF55284F)], Color(0xFF4A2748), Color(0xFF351A38), [Color(0xFF3E2145), Color(0xFF0D0614)], [Color(0xFF1B0C1F), Color(0xFF3A1A38)], Color(0xFF5C3358), Color(0xFFF6E7C8));
  const Suasana(this.langit, this.jauh, this.tengah, this.laut, this.besar, this.terang, this.cahaya); final List<Color> langit, laut, besar; final Color jauh, tengah, terang, cahaya;
  static Suasana jam(int j) => j >= 5 && j < 10 ? pagi : j >= 10 && j < 15 ? siang : j >= 15 && j < 19 ? sore : malam;
  static Suasana get kini => jam(DateTime.now().hour);
}
/// Pulau karst seperti sisi belakang uang seratus ribu: laut, kapal, dan burung bergerak. Suasananya mengikuti jam, kecuali [suasana] ditentukan.
class Lukisan extends StatefulWidget {
  const Lukisan({super.key, this.gerak = true, this.turun = false, this.suasana});
  /// [turun] matahari dan bulannya lebih rendah, untuk layar yang punya tombol di kanan atas.
  final bool gerak, turun; final Suasana? suasana;
  @override
  State<Lukisan> createState() => _LukisanState();
}
class _LukisanState extends State<Lukisan> with TickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 36)), _m = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if (context.tenang || !widget.gerak) { _m.value = 1; _t.stop(); } else { _m.forward(); if (!_t.isAnimating) _t.repeat(); } }
  @override
  void dispose() { _t.dispose(); _m.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _P(_t, _m, widget.suasana ?? Suasana.kini, widget.turun, MediaQuery.paddingOf(context).top)));
}
class _P extends CustomPainter {
  _P(this.t, this.m, this.w, this.turun, this.atas) : super(repaint: Listenable.merge([t, m]));
  final Animation<double> t, m; final Suasana w; final bool turun; final double atas;
  Paint _g(List<Color> c, Rect r, {bool datar = false}) => Paint()..shader = LinearGradient(begin: datar ? Alignment.centerLeft : Alignment.topCenter, end: datar ? Alignment.centerRight : Alignment.bottomCenter, colors: c).createShader(r);
  @override
  void paint(Canvas c, Size s) {
    c.clipRect(Offset.zero & s);
    final k = max(s.width / 1200, s.height / 440), lebar = s.width / k, d = t.value * 36, x0 = 1200 - lebar;
    final masuk = Curves.easeOutCubic.transform(m.value);
    c.save(); c.translate(s.width - 1200 * k, s.height - 440 * k); c.scale(k);
    c.drawRect(const Rect.fromLTWH(0, -400, 1200, 720), _g(w.langit, const Rect.fromLTWH(0, 0, 1200, 320)));
    // Tombol kanan atas berakhir 60 di bawah bilah status, jadi matahari yang diturunkan mulai 14 di bawahnya
    final sempit = lebar < 760, matahari = sempit ? Offset(x0 + lebar * (turun ? .87 : .735), (turun ? 440 - (s.height - atas - 74) / k + 26 : 45) + 160 * (1 - masuk)) : Offset(905, 196 + 140 * (1 - masuk));
    final malam = w == Suasana.malam, rm = malam ? (sempit ? 24.0 : 46.0) : sempit ? 29.0 : 62.0, bulan = matahari + (sempit ? turun ? Offset.zero : const Offset(26, -8) : const Offset(70, -96));
    if (malam) { final z = Random(11); for (var i = 0; i < 70; i++) { final o = Offset(x0 + z.nextDouble() * lebar, z.nextDouble() * 250 - 10), f = z.nextDouble() * 2 * pi; c.drawCircle(o, .7 + z.nextDouble() * 1.1, Paint()..color = Colors.white.withValues(alpha: .35 + .3 * sin(d * 2 * pi / 3 + f))); } }
    if (malam) { c.drawPath(Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: bulan, radius: rm)), Path()..addOval(Rect.fromCircle(center: bulan + Offset(-rm * .5, -rm * .24), radius: rm * .9))), Paint()..color = w.cahaya); } else { c.drawCircle(matahari, rm, Paint()..color = w.cahaya); }
    // burung, malam hari sudah tidur
    final b = Paint()..color = const Color(0xFFFFF4E8).withValues(alpha: .9)..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round;
    if (!malam) { for (final (i, o) in const [Offset(0, 0), Offset(34, -16), Offset(62, 10)].indexed) {
      final x = sempit ? x0 + lebar * (.4 + .75 * t.value) + o.dx * .8 : x0 + (lebar + 200) * t.value - 100 + o.dx, y = (sempit ? 52 : 232) + o.dy * (sempit ? .7 : 1) - (sempit ? 34 : 90) * t.value + 5 * sin(d + i), f = 4 + 4 * sin(d * 2 * pi + i);
      c.drawPath(Path()..moveTo(x - 12, y - f)..quadraticBezierTo(x - 5, y - f - 2, x, y + 3)..quadraticBezierTo(x + 5, y - f - 2, x + 12, y - f), b);
    } }
    void naik(Path p, Paint q, double j) { c.save(); c.translate(0, j * (1 - masuk)); c.drawPath(p, q); c.restore(); }
    naik(_jauh, Paint()..color = w.jauh, 50); naik(_tengah, Paint()..color = w.tengah, 90);
    c.drawRect(const Rect.fromLTWH(0, 310, 1200, 130), _g(w.laut, const Rect.fromLTWH(0, 310, 1200, 130)));
    if (!sempit) c.drawPath(_pantul, Paint()..color = w.cahaya.withValues(alpha: .35 + .2 * sin(d * 2 * pi / 3)));
    for (var i = 0; i < 9; i++) {
      final p = Path(), y = 318.0 + i * 15; var naikTurun = i.isEven ? -5.0 : 5.0; p.moveTo(-200, y);
      for (var x = -200.0; x < 1500; x += 100) { p.quadraticBezierTo(x + 50, y + naikTurun, x + 100, y); naikTurun = -naikTurun; }
      c.save(); c.translate(-200 * ((d / (6 + (i % 3) * 3)) % 1) , 0);
      c.drawPath(p, Paint()..color = Colors.white.withValues(alpha: .06 + i * .014)..style = PaintingStyle.stroke..strokeWidth = 1.6); c.restore();
    }
    // Tebing kanan ikut turun kalau tidak, bulannya tertutup
    final geser = turun && sempit ? max(0.0, matahari.dy - 160 * (1 - masuk) + rm - 168) : 0.0;
    c.save(); c.translate(0, 150 * (1 - masuk) + geser); c.drawPath(_besar, _g(w.besar, const Rect.fromLTWH(985, 130, 215, 250), datar: true)); c.drawPath(_terang, Paint()..color = w.terang); c.drawPath(_kecil, Paint()..color = w.besar.first); c.restore();
    c.save(); c.translate(0, geser); c.drawPath(_bayang, Paint()..color = gelap.withValues(alpha: .35)); c.restore();
    final g = sin(d * 2 * pi / 4); c.save(); c.translate((sempit ? x0 + lebar * .8 : 850) + 90 * (1 - masuk), (sempit ? 408 : 338) - 3 * g); c.rotate(.03 * g); if (sempit) c.scale(.7);
    if (malam) c.drawCircle(const Offset(78, -10), 26, Paint()..color = const Color(0x33F5B93A)); c.drawPath(_layar, Paint()..color = malam ? const Color(0xFFCDBFC9) : const Color(0xFFFFF4E8)); c.drawPath(_layar2, Paint()..color = malam ? const Color(0xFFB98A4A) : const Color(0xFFFFD27A)); c.drawPath(_lambung, Paint()..color = gelap); if (malam) c.drawCircle(const Offset(78, -10), 4, Paint()..color = emas); c.restore();
    c.restore();
  }
  @override
  bool shouldRepaint(_P o) => o.w != w || o.turun != turun || o.atas != atas;
}

/// Hujan koin untuk momen senang.
void hujan(BuildContext context) {
  if (context.tenang) return;
  final o = Overlay.of(context, rootOverlay: true); late OverlayEntry e;
  e = OverlayEntry(builder: (_) => IgnorePointer(child: _Hujan(() => e.remove()))); o.insert(e);
}
class _Hujan extends StatefulWidget { const _Hujan(this.selesai); final VoidCallback selesai; @override State<_Hujan> createState() => _HujanState(); }
class _HujanState extends State<_Hujan> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..forward().whenComplete(widget.selesai);
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.infinite, painter: _Koin(a));
}
class _Koin extends CustomPainter {
  _Koin(this.a) : super(repaint: a);
  final Animation<double> a; final r = List.generate(34, (i) { final x = Random(i * 7 + 3); return (x.nextDouble(), x.nextDouble() * .3, x.nextDouble() - .5, i); });
  @override
  void paint(Canvas c, Size s) {
    for (final (x, j, g, i) in r) {
      final t = ((a.value - j) / .7).clamp(0.0, 1.0); if (t == 0 || t == 1) continue;
      final o = Offset(x * s.width + g * 140 * t, -20 + (s.height + 60) * t * t), w = (cos(t * 16 + i)).abs() * 18 + 2;
      c.drawOval(Rect.fromCenter(center: o, width: w, height: 20), Paint()..color = const [emas, merah, laut, Color(0xFFFF8BA5)][i % 4]);
    }
  }
  @override
  bool shouldRepaint(_Koin o) => false;
}

/// Kepala halaman bergambar. Isinya duduk di atas lembar halaman yang sudutnya membulat.
class Hero2 extends StatelessWidget {
  const Hero2({super.key, required this.anak, this.latar, this.tinggi = 330, this.lembar = true});
  final List<Widget> anak; final Widget? latar; final double tinggi; final bool lembar;
  @override
  Widget build(BuildContext context) => ConstrainedBox(constraints: BoxConstraints(minHeight: tinggi), child: Stack(children: [
    Positioned.fill(child: latar ?? const Lukisan(turun: true)),
    Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: latar != null ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x992A0713), Color(0x442A0713), Color(0xCC2A0713)]) : const LinearGradient(colors: [Color(0x402A0713), Color(0x002A0713)], stops: [.3, .85])))),
    if (lembar) Positioned(left: 0, right: 0, bottom: -1, child: Container(height: 25, decoration: BoxDecoration(color: context.w.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))))),
    SafeArea(bottom: false, child: Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, lembar ? 56 : 24), child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white, fontSize: 15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (i, a) in anak.indexed) Muncul(a, ke: i)])))),
  ]));
}
/// Halaman yang kepalanya bergambar sampai ke balik bilah status. Begitu gambarnya tergulir lewat, bilah status diberi alas dan ikonnya berganti warna supaya jam dan baterai tetap terbaca.
class GulirKepala extends StatefulWidget {
  const GulirKepala({super.key, required this.kepala, required this.isi}); final Widget kepala, isi;
  @override
  State<GulirKepala> createState() => _GulirKepalaState();
}
class _GulirKepalaState extends State<GulirKepala> {
  final _k = GlobalKey(); bool lewat = false;
  bool _gulir(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false; final o = _k.currentContext?.findRenderObject(), x = o is! RenderBox || !o.hasSize || n.metrics.pixels > o.size.height - MediaQuery.paddingOf(context).top - 24;
    if (x != lewat) setState(() => lewat = x); return false;
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, terang = !lewat || w.g;
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: terang ? Brightness.light : Brightness.dark, statusBarBrightness: terang ? Brightness.dark : Brightness.light), child: Stack(children: [
      NotificationListener<ScrollNotification>(onNotification: _gulir, child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [KeyedSubtree(key: _k, child: widget.kepala), widget.isi])),
      Positioned(top: 0, left: 0, right: 0, height: MediaQuery.paddingOf(context).top, child: IgnorePointer(child: AnimatedOpacity(opacity: lewat ? 1 : 0, duration: Duration(milliseconds: context.tenang ? 0 : 180), curve: kurva, child: ColoredBox(color: w.bg)))),
    ]));
  }
}
