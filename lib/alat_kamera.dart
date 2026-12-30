import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'impor.dart';
import 'kamera.dart';
import 'laci_hias.dart' show BendaMini;
import 'notif.dart';
import 'photobooth.dart' show judulStrip;
import 'seni.dart';
import 'studio.dart';
import 'tema.dart';

const _tinta = Color(0xFF231519), _krem = Color(0xFFFFF6E8);
Widget _tombolBulat(IconData i, String t, VoidCallback? f, {Color warna = _tinta, bool aktif = false, Color? nyala}) => IconButton(onPressed: f, tooltip: t, icon: Icon(i, size: 22), color: aktif ? nyala ?? merah : warna, disabledColor: warna.withValues(alpha: .35));

// ---------- Kamera instan ----------
Future<Doc?> bukaInstan(BuildContext c, {String trip = '', Tema? tema, bool tempel = false}) async { await seni.muat(); if (!c.mounted) return null; return Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => KameraInstan(trip: trip, tema: tema, tempel: tempel))); }

/// Warna foto instan saat muncul: mula-mula putih susu, lalu bentuknya, terakhir warnanya. [t] dari 0 sampai 1.
List<double> warnaMuncul(double t) {
  double h(double a, double b) { final x = ((t - a) / (b - a)).clamp(0.0, 1.0); return x * x * (3 - 2 * x); } final k = h(.05, .85), s = h(.35, 1), g = (1 - k) * 232, l = 1 - s; const r = .3, v = .59, b = .11;
  return [k * (s + l * r), k * l * v, k * l * b, 0, g - 2 * (1 - s), k * l * r, k * (s + l * v), k * l * b, 0, g + 4 * (1 - s), k * l * r, k * l * v, k * (s + l * b), 0, g + 2 * (1 - s), 0, 0, 0, 1, 0];
}

class KameraInstan extends StatefulWidget { const KameraInstan({super.key, this.trip = '', this.tema, this.tempel = false}); final String trip; final Tema? tema; final bool tempel; @override State<KameraInstan> createState() => KameraInstanState(); }
class KameraInstanState extends State<KameraInstan> with PakaiLensa, TickerProviderStateMixin {
  String? file, foto; bool kilat = false, lampu = false, sibuk = false, bisaGoyang = true; double muncul = 0; StreamSubscription<double>? _g; Timer? _pelan; final _tulis = TextEditingController(); Position? _pos;
  late final _keluar = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500)), _goyang = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  bool get jadi => muncul >= 1; Tema get tema => widget.tema ?? seni.tema.first;
  @override void initState() { super.initState(); bukaLensa(depan: false); unawaited(posisiHp(diam: true).then((x) => _pos = x)); }
  @override void dispose() { _berhenti(); _keluar.dispose(); _goyang.dispose(); _tulis.dispose(); tutupLensa(); super.dispose(); }
  void _berhenti() { unawaited(_g?.cancel()); _g = null; _pelan?.cancel(); _pelan = null; unawaited(Asli.goyang(false)); }
  Future<void> jepret() async {
    if (sibuk || !lensa.siap) return; setState(() { sibuk = true; kilat = true; }); Asli.bunyi('jepret'); HapticFeedback.heavyImpact();
    try {
      final cermin = lensa.depan, f = await lensa.jepret(); if (!mounted) return; setState(() => kilat = false); final n = await rapikanJepretan(f, cermin: cermin, awalan: 'instan', maks: 2560).whenComplete(() => lensa.bereskan(f)), id = await impor.jepretan(berkasBukuNya(n), trip: widget.trip, lat: _pos?.latitude, lon: _pos?.longitude); if (!mounted) return;
      setState(() { file = n; foto = id; muncul = 0; sibuk = false; }); unawaited(lensa.tidur()); await laciFoto.siapkan([(id, 900)]); if (!mounted) return; Asli.bunyi('cetak'); if (context.tenang) { _keluar.value = 1; } else { unawaited(_keluar.forward(from: 0)); } _mulaiMuncul();
    } catch (e) { debugPrint('instan: $e'); if (mounted) setState(() { sibuk = false; kilat = false; }); pesan('Fotonya belum jadi. Coba lagi.'); }
  }
  void _mulaiMuncul() {
    _g = Asli.goyangan.stream.listen((x) => goyang(x)); unawaited(Asli.goyang(true).then((x) { if (mounted) setState(() => bisaGoyang = x || !Asli.ada); }));
    // Tanpa digoyang pun gambarnya tetap muncul, hanya lebih lama
    _pelan = Timer.periodic(const Duration(milliseconds: 250), (_) => _tambah(.008));
  }
  void goyang(double kuat) { if (jadi || foto == null) return; if (!context.tenang && !_goyang.isAnimating) unawaited(_goyang.forward(from: 0)); if (kuat > .3) HapticFeedback.selectionClick(); _tambah(.02 + kuat * .06); }
  void _tambah(double x) { if (!mounted || jadi) return; setState(() => muncul = min(1, muncul + x)); if (jadi) { _berhenti(); HapticFeedback.mediumImpact(); } }
  Future<void> _lagi() async { _berhenti(); await _simpanTulisan(); setState(() { file = foto = null; muncul = 0; _tulis.clear(); }); _keluar.value = 0; await lensa.buka(); }
  Future<void> _simpanTulisan() async { final d = foto == null ? null : db.get(foto!); if (d != null && d.s('ket') != _tulis.text.trim()) await db.put({...d, 'ket': _tulis.text.trim()}, foto); if (file != null) { try { await berkasBukuNya(file!).delete(); } on FileSystemException { /* sudah dipindah */ } } }
  Future<void> _selesai() async { await _simpanTulisan(); if (!mounted) return; if (!widget.tempel) pesan('Foto instan masuk album liburan dan galeri'); Navigator.pop(context, widget.tempel ? <String, dynamic>{'j': 'foto', 'f': foto, 'b': 'polaroid', 'kt': _tulis.text.trim().isEmpty ? null : _tulis.text.trim(), 'w': 40.0, 'h': 45.2} : null); }

  @override
  Widget build(BuildContext context) {
    final f = foto; return Scaffold(backgroundColor: _krem, resizeToAvoidBottomInset: true, appBar: AppBar(backgroundColor: _krem, foregroundColor: _tinta, title: Text('Kamera instan', style: judul(20, _tinta)), actions: [if (f == null) ...[_tombolBulat(lampu ? Icons.flash_on_rounded : Icons.flash_off_rounded, 'Lampu kilat', () { setState(() => lampu = !lampu); unawaited(lensa.lampu(lampu)); }, aktif: lampu), _tombolBulat(Icons.cameraswitch_outlined, 'Tukar kamera', () => lensa.buka(depan: !lensa.depan)), const SizedBox(width: 8)]]), body: SafeArea(child: f == null ? _kamera() : _hasil(f)));
  }
  Widget _kamera() => Stack(children: [Column(children: [
    Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(20), child: AspectRatio(aspectRatio: 1, child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF2A2430), borderRadius: BorderRadius.circular(24)), child: ClipRRect(borderRadius: BorderRadius.circular(14), child: JendelaLensa(lensa))))))),
    // Badan kamera dengan garis warna
    Container(margin: const EdgeInsets.fromLTRB(20, 0, 20, 20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x1F231519), blurRadius: 20, offset: Offset(0, 6))]), clipBehavior: Clip.antiAlias, child: Column(children: [
      const SizedBox(height: 10, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: ColoredBox(color: Color(0xFFE4483F))), Expanded(child: ColoredBox(color: Color(0xFFF59A2F))), Expanded(child: ColoredBox(color: Color(0xFFF5C93A))), Expanded(child: ColoredBox(color: Color(0xFF6FBF8B))), Expanded(child: ColoredBox(color: Color(0xFF4AA8DD)))])),
      Padding(padding: const EdgeInsets.fromLTRB(24, 20, 24, 20), child: Row(children: [const Expanded(child: Text('Fotonya keluar putih. Goyang HP pelan-pelan sampai gambarnya muncul.', style: TextStyle(color: Color(0xFF6B5A5F), height: 1.4))), const SizedBox(width: 20), ListenableBuilder(listenable: lensa, builder: (_, _) => Semantics(button: true, label: 'Jepret', child: GestureDetector(onTap: lensa.siap && !sibuk ? jepret : null, child: AnimatedOpacity(opacity: lensa.siap && !sibuk ? 1 : .4, duration: const Duration(milliseconds: 160), child: Container(width: 72, height: 72, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFE4483F), border: Border.all(color: const Color(0xFFF7DAD2), width: 6)))))))])),
    ])),
  ]), if (kilat) const Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white)))]);
  Widget _hasil(String f) => Column(children: [
    Container(width: double.infinity, height: 26, margin: const EdgeInsets.symmetric(horizontal: 36), decoration: BoxDecoration(color: const Color(0xFF2A2430), borderRadius: BorderRadius.circular(8)), alignment: Alignment.center, child: Container(height: 6, margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(3)))),
    Expanded(child: ClipRect(child: LayoutBuilder(builder: (c, k) { final w = min(k.maxWidth - 72, (k.maxHeight - 28) / 1.13), h = w * 1.13; return AnimatedBuilder(animation: Listenable.merge([_keluar, _goyang]), builder: (_, anak) { final v = Curves.easeOutCubic.transform(_keluar.value), g = sin(_goyang.value * pi * 4) * (1 - _goyang.value); return Align(alignment: Alignment.topCenter, child: Transform.translate(offset: Offset(g * 10, -h * (1 - v) + 14 * v), child: Transform.rotate(angle: g * .035, child: anak))); },
      child: Semantics(label: jadi ? 'Foto instan sudah jadi' : 'Foto sedang muncul. Goyang HP atau ketuk', liveRegion: true, child: GestureDetector(onTap: () => goyang(.8), onPanUpdate: (d) { if (d.delta.distance > 6) goyang(.4); }, child: Container(width: w, height: h, padding: EdgeInsets.fromLTRB(w * .055, w * .055, w * .055, 0), decoration: BoxDecoration(color: const Color(0xFFFFFDF8), borderRadius: BorderRadius.circular(4), boxShadow: const [BoxShadow(color: Color(0x33231519), blurRadius: 22, offset: Offset(0, 8))]), child: Column(children: [
        AspectRatio(aspectRatio: 1, child: ColorFiltered(colorFilter: ColorFilter.matrix(warnaMuncul(muncul)), child: CustomPaint(size: Size.infinite, painter: _SatuFoto({'f': f}, tema)))), Expanded(child: Center(child: jadi ? TextField(controller: _tulis, maxLength: 34, textAlign: TextAlign.center, style: TextStyle(fontFamily: tema.hurufTulis, fontSize: 24, height: 1.1, color: const Color(0xFF3A2C30)), decoration: InputDecoration(counterText: '', isDense: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero, hintText: 'Tulis sesuatu', hintStyle: TextStyle(fontFamily: tema.hurufTulis, fontSize: 24, color: const Color(0x66231519)))) : const SizedBox())),
      ]))))); }))),
    Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 20), child: jadi ? Row(children: [Expanded(child: Tombol('Jepret lagi', _lagi, gaya: Gaya.putih, penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol(widget.tempel ? 'Tempel' : 'Selesai', _selesai, penuh: true))]) : Column(children: [Text(bisaGoyang ? 'Goyang HP pelan-pelan' : 'Ketuk fotonya pelan-pelan', style: judul(20, _tinta)), const SizedBox(height: 12), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: muncul, minHeight: 6, color: merah, backgroundColor: const Color(0x1F231519))), const SizedBox(height: 16)])),
  ]);
}
class _SatuFoto extends CustomPainter { _SatuFoto(this.f, this.t) : super(repaint: laciFoto); final Doc f; final Tema t; @override void paint(Canvas canvas, Size size) => isiFoto(canvas, f, Offset.zero & size, Juru(t, 100, px: 2.5)); @override bool shouldRepaint(_SatuFoto o) => o.f['f'] != f['f'] || o.f['fl'] != f['fl']; }

// ---------- Kamera sekali pakai ----------
const isiRol = 24;
/// Hasilnya baru bisa dilihat pukul 07.00 keesokan harinya, seperti menunggu studio foto.
DateTime jadiPada(String waktu) { final d = tg(waktu.substring(0, 10)); return DateTime(d.year, d.month, d.day + 1, 7); }
Doc? rolAktif(String trip) => db.all('rol').where((r) => r['trip'] == trip && !r.b('tutup')).firstOrNull;
int sisaRol(Doc? r) => r == null ? isiRol : max(0, isiRol - r.ld('foto').length - r.l<Object>('cuci').length);
List<Doc> siapCuci(Doc r, DateTime kini) => [for (final f in r.ld('foto')) if (!jadiPada(f.s('w')).isAfter(kini)) f];
/// Semua rol yang fotonya sudah boleh dilihat, untuk kabar di halaman liburan.
int jumlahSiapCuci(String trip, [DateTime? kini]) => db.all('rol').where((r) => r['trip'] == trip).fold(0, (n, r) => n + siapCuci(r, kini ?? DateTime.now()).length);

/// Mencuci foto yang sudah waktunya: masuk album liburan dengan warna film dan cap tanggal oranye.
Future<List<String>> cuciRol(String id, {DateTime? kini, void Function(int n, int total)? maju}) async {
  final baru = <String>[], S = siapCuci(db.get(id) ?? {}, kini ?? DateTime.now());
  for (final (n, f) in S.indexed) {
    maju?.call(n, S.length); final asal = berkasBukuNya(f.s('f')); String? foto; if (asal.existsSync()) { foto = await impor.jepretan(asal, trip: db.docs[id]!.s('trip'), waktu: DateTime.tryParse(f.s('w')), lat: f['lat'] as double?, lon: f['lon'] as double?); baru.add(foto); }
    final r = db.get(id)!; await db.put({...r, 'foto': [for (final x in r.ld('foto')) if (x['f'] != f['f']) x], 'cuci': [...r.l<Object>('cuci'), foto ?? '']}, id); try { await asal.delete(); } on FileSystemException { /* sudah tidak ada */ }
  }
  return baru;
}
/// Warna film dan tanggal di pojok, dikerjakan segera setelah menjepret supaya paginya tinggal dilihat.
Future<String> _filmkan(File f, bool cermin, DateTime w) async {
  final g = await bacaGambar(f, maks: 2000), m = seni.filter.firstWhere((x) => x.$1 == 'film').$3; try {
    final W = g.width.toDouble(), H = g.height.toDouble(), x = await lukisJadi(g.width, g.height, (c) {
      c.save(); if (cermin) { c..translate(W, 0)..scale(-1, 1); } c.drawImage(g, Offset.zero, Paint()..colorFilter = m == null ? null : ColorFilter.matrix(m)); c.restore(); final r = Offset.zero & Size(W, H); c.drawRect(r, Paint()..shader = RadialGradient(radius: .82, colors: const [Color(0x00000000), Color(0x00000000), Color(0x5C1A0A05)], stops: const [0, .62, 1]).createShader(r));
      final u = min(W, H) * .046, s = "${w.day.toString().padLeft(2)} ${w.month.toString().padLeft(2)} '${p2(w.year % 100)}"; for (final (k, t) in [(const Color(0x66FF5A1F), 6.0), (const Color(0xFFFFA04A), 0.0)]) { tulis(c, W - u * 1.1, H - u * 1.1, s, 'Courier Prime', u, k, a: 'k', garis: t == 0 ? 0 : u * .16); }
    });
    final n = 'rol_${db.baru()}.jpg'; try { await simpanJpeg(x, berkasBukuNya(n), mutu: 86); } finally { x.dispose(); } return n;
  } finally { g.dispose(); }
}
Future<Doc?> bukaSekaliPakai(BuildContext c, {String trip = '', bool tempel = false}) async { await seni.muat(); if (!c.mounted) return null; return Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => KameraSekaliPakai(trip: trip, tempel: tempel))); }

class KameraSekaliPakai extends StatefulWidget { const KameraSekaliPakai({super.key, this.trip = '', this.tempel = false}); final String trip; final bool tempel; @override State<KameraSekaliPakai> createState() => KameraSekaliPakaiState(); }
class KameraSekaliPakaiState extends State<KameraSekaliPakai> with PakaiLensa, SingleTickerProviderStateMixin {
  bool kilat = false, lampu = true, sibuk = false, siapPutar = true; Position? _pos; late final _roda = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  @override void initState() { super.initState(); bukaLensa(depan: false); unawaited(posisiHp(diam: true).then((x) => _pos = x)); }
  @override void dispose() { _roda.dispose(); tutupLensa(); super.dispose(); }
  Doc? get rol => rolAktif(widget.trip);
  Future<void> jepret() async {
    if (sibuk || !lensa.siap || sisaRol(rol) == 0) return; if (!siapPutar) { pesan('Putar rodanya dulu untuk memajukan film.'); return; } setState(() { sibuk = true; kilat = true; siapPutar = false; }); Asli.bunyi('jepret'); HapticFeedback.heavyImpact();
    try {
      final cermin = lensa.depan, w = DateTime.now(), f = await lensa.jepret(); if (mounted) setState(() => kilat = false); final n = await _filmkan(f, cermin, w).whenComplete(() => lensa.bereskan(f)), r = rol ?? {'k': 'rol', 'trip': widget.trip, 'mulai': iso(w), 'foto': <Doc>[], 'cuci': <Object>[]};
      await db.put({...r, 'foto': [...r.ld('foto'), {'f': n, 'w': iso(w), 'lat': ?_pos?.latitude, 'lon': ?_pos?.longitude}]}, r['id'] as String?); unawaited(Notif.minta());
    } catch (e) { debugPrint('sekali: $e'); pesan('Jepretan itu gagal. Coba lagi.'); siapPutar = true; }
    if (mounted) setState(() { sibuk = false; kilat = false; });
  }
  void putar() { if (siapPutar || _roda.isAnimating) return; Asli.bunyi('hitung'); HapticFeedback.selectionClick(); void siap() { HapticFeedback.mediumImpact(); if (mounted) setState(() => siapPutar = true); } if (context.tenang) return siap(); unawaited(_roda.forward(from: 0).then((_) => siap())); }
  Future<void> _hasil() async { unawaited(lensa.tidur()); final x = await Navigator.push<Doc>(context, MaterialPageRoute(builder: (_) => HasilRol(trip: widget.trip, tempel: widget.tempel))); if (!mounted) return; if (x != null) { Navigator.pop(context, x); } else { setState(() {}); unawaited(lensa.buka()); } }
  Future<void> _rolBaru() async { final r = rol; if (r != null) await db.put({...r, 'tutup': true}, r.s('id')); if (mounted) setState(() => siapPutar = true); }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final r = rol, sisa = sisaRol(r), siap = jumlahSiapCuci(widget.trip), habis = sisa == 0, tunggu = db.all('rol').where((x) => x['trip'] == widget.trip).fold(0, (n, x) => n + x.ld('foto').length) - siap;
    return Scaffold(backgroundColor: const Color(0xFFEFE7DB), appBar: AppBar(backgroundColor: const Color(0xFFEFE7DB), foregroundColor: _tinta, title: Text('Kamera sekali pakai', style: judul(20, _tinta)), actions: [_tombolBulat(Icons.photo_album_outlined, 'Hasil cetak', _hasil), const SizedBox(width: 8)]), body: SafeArea(child: Stack(children: [ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
      if (siap > 0) Padding(padding: const EdgeInsets.only(bottom: 16), child: Panel(child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('$siap foto sudah jadi', style: tebal), Text('Dicuci semalaman, tinggal dilihat.', style: TextStyle(color: context.w.redup, fontSize: 14))])), const SizedBox(width: 12), Tombol('Lihat', _hasil)]))),
      Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: emas, borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x33231519), blurRadius: 24, offset: Offset(0, 8))]), child: Column(children: [
        Container(color: const Color(0xFF2F7A57), padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.trip.isEmpty ? 'Harikita' : judulStrip(widget.trip), maxLines: 1, overflow: TextOverflow.ellipsis, style: judul(24, const Color(0xFFFFFBE8))), const Text('Film warna, 24 jepretan', style: TextStyle(color: Color(0xCCFFFBE8), fontSize: 14))])), const SizedBox(width: 12),
          Semantics(label: 'Sisa $sisa jepretan', child: Container(width: 60, height: 60, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFBE8), border: Border.all(color: const Color(0xFF1F5A3E), width: 3)), child: Text('$sisa', style: judul(26, _tinta).copyWith(fontFeatures: const [FontFeature.tabularFigures()])))),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 4), child: Container(height: 188, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _tinta, borderRadius: BorderRadius.circular(20)), child: Center(child: AspectRatio(aspectRatio: 4 / 3, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: habis ? const ColoredBox(color: Color(0xFF120A0C)) : JendelaLensa(lensa)))))),
        Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _Tuas('Lampu', lampu ? Icons.flash_on_rounded : Icons.flash_off_rounded, () { setState(() => lampu = !lampu); unawaited(lensa.lampu(lampu)); }, nyala: lampu),
          ListenableBuilder(listenable: lensa, builder: (_, _) { final ya = lensa.siap && !sibuk && !habis && siapPutar; return Semantics(button: true, label: 'Jepret', child: GestureDetector(onTap: jepret, child: AnimatedOpacity(opacity: ya ? 1 : .45, duration: const Duration(milliseconds: 160), child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFD9423F), border: Border.all(color: const Color(0xFFFFFBE8), width: 6)))))); }),
          Semantics(button: true, label: siapPutar ? 'Film siap' : 'Putar roda film', child: GestureDetector(onTap: putar, onHorizontalDragEnd: (_) => putar(), child: SizedBox(width: 72, child: Column(children: [AnimatedBuilder(animation: _roda, builder: (_, a) => Transform.rotate(angle: Curves.easeInOut.transform(_roda.value) * pi * 1.2, child: a), child: CustomPaint(size: const Size(52, 52), painter: _Roda(siapPutar))), const SizedBox(height: 4), Text(siapPutar ? 'Siap' : 'Putar', style: TextStyle(fontSize: 13, color: _tinta, fontWeight: siapPutar ? FontWeight.w400 : FontWeight.w600))])))),
        ])),
      ])), const SizedBox(height: 20),
      Text(habis ? 'Rolnya habis' : tunggu > 0 ? '$tunggu foto sedang dicuci' : 'Tidak bisa diintip', style: judul(20, _tinta)), const SizedBox(height: 4),
      Text(habis || tunggu > 0 ? 'Hasilnya bisa dilihat besok pagi pukul 07.00, langsung masuk album liburan.' : 'Setiap jepretan baru terlihat keesokan paginya, lengkap dengan warna film dan cap tanggal.', style: const TextStyle(color: Color(0xFF6B5A5F), height: 1.45)), if (habis) Padding(padding: const EdgeInsets.only(top: 16), child: Align(alignment: Alignment.centerLeft, child: Tombol('Pasang rol baru', _rolBaru, gaya: Gaya.putih))),
    ]), if (kilat) const Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.white)))])));
  });
}
class _Tuas extends StatelessWidget { const _Tuas(this.t, this.i, this.f, {required this.nyala}); final String t; final IconData i; final VoidCallback f; final bool nyala; @override Widget build(BuildContext context) => Semantics(button: true, toggled: nyala, label: t, child: GestureDetector(onTap: f, child: SizedBox(width: 72, child: Column(children: [Container(width: 52, height: 52, decoration: BoxDecoration(color: nyala ? const Color(0xFFFFFBE8) : const Color(0x33231519), borderRadius: BorderRadius.circular(14)), child: Icon(i, color: _tinta)), const SizedBox(height: 4), Text(nyala ? 'Lampu nyala' : 'Lampu mati', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.visible, softWrap: false, style: const TextStyle(fontSize: 13, color: _tinta))])))); }
class _Roda extends CustomPainter {
  _Roda(this.siap); final bool siap;
  @override void paint(Canvas canvas, Size size) { final o = size.center(Offset.zero), r = size.width / 2; canvas.drawCircle(o, r, Paint()..color = _tinta); for (var i = 0; i < 18; i++) { final a = i * pi / 9; canvas.drawLine(o + Offset(cos(a), sin(a)) * r * .72, o + Offset(cos(a), sin(a)) * r * .96, Paint()..color = const Color(0xFF8A7A7E)..strokeWidth = 2..strokeCap = StrokeCap.round); } canvas.drawCircle(o, r * .5, Paint()..color = siap ? const Color(0xFF6FBF8B) : const Color(0xFFD9423F)); canvas.drawLine(o, o + Offset(0, -r * .5), Paint()..color = Colors.white..strokeWidth = 3..strokeCap = StrokeCap.round); }
  @override bool shouldRepaint(_Roda o) => o.siap != siap;
}

/// Foto dari kamera sekali pakai yang sudah dicuci, ditata seperti lembar film.
class HasilRol extends StatefulWidget { const HasilRol({super.key, this.trip = '', this.tempel = false}); final String trip; final bool tempel; @override State<HasilRol> createState() => _HasilRolState(); }
class _HasilRolState extends State<HasilRol> {
  int n = 0, total = 0; bool cuci = false;
  @override void initState() { super.initState(); unawaited(_cuci()); }
  Future<void> _cuci() async { final R = [for (final r in db.all('rol')) if (r['trip'] == widget.trip && siapCuci(r, DateTime.now()).isNotEmpty) r.s('id')]; if (R.isEmpty) return; setState(() => cuci = true); try { for (final id in R) { await cuciRol(id, maju: (a, b) { if (mounted) setState(() { n = a; total = b; }); }); } } catch (e) { debugPrint('cuci: $e'); pesan('Sebagian foto belum bisa dicuci. Buka lagi sebentar lagi.'); } if (mounted) setState(() => cuci = false); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final R = [for (final r in db.all('rol')) if (r['trip'] == widget.trip) r]..sort((a, b) => b.s('mulai').compareTo(a.s('mulai'))), F = [for (final r in R) for (final x in r.l<Object>('cuci')) ?db.get('$x')], tunggu = R.fold(0, (n, r) => n + r.ld('foto').length);
    return Scaffold(appBar: AppBar(title: const Text('Hasil cetak')), body: cuci ? Center(child: Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(total == 0 ? 'Membuka amplop foto' : 'Mencetak foto ${n + 1} dari $total', style: judul(22, context.w.ink), textAlign: TextAlign.center), const SizedBox(height: 20), Batang(total == 0 ? 0 : (n + 1) / total)]))) : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      if (tunggu > 0) Padding(padding: const EdgeInsets.only(bottom: 16), child: Text('$tunggu foto masih dicuci dan bisa dilihat besok pagi.', style: TextStyle(color: context.w.redup, height: 1.45))),
      if (F.isEmpty) const Kosong('Belum ada hasil cetak', 'Foto dari kamera sekali pakai muncul di sini keesokan paginya.', ikon: Icons.photo_album_outlined)
      else ...[if (widget.tempel) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Ketuk foto untuk menempelnya di halaman', style: TextStyle(color: context.w.redup))), Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: const Color(0xFF1A1614), borderRadius: BorderRadius.circular(8)), child: Column(children: [const _Lubang(), GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.all(12), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: .75), itemCount: F.length, itemBuilder: (_, i) => Tekan(label: 'Foto film ${i + 1}', onTap: () async { if (widget.tempel) { final s = await ukuranGambar(db.kecil(F[i])); if (context.mounted) Navigator.pop(context, <String, dynamic>{'j': 'foto', 'f': F[i]['id'], 'b': 'putih', 'w': s.width >= s.height ? 52.0 : 40.0, 'h': s.width >= s.height ? 40.0 : 52.0}); } }, child: Image.file(db.kecil(F[i]), fit: BoxFit.cover, cacheWidth: 360, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF3A3230))))), const _Lubang()])), const SizedBox(height: 12), Text('${F.length} foto sudah ada di album liburan dan galeri HP.', style: TextStyle(color: context.w.redup, fontSize: 14))],
    ]));
  });
}
class _Lubang extends StatelessWidget { const _Lubang(); @override Widget build(BuildContext context) => SizedBox(height: 10, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [for (var i = 0; i < 16; i++) Container(width: 10, height: 8, decoration: BoxDecoration(color: const Color(0xFFEFE6D8), borderRadius: BorderRadius.circular(2)))])); }
/// Benda polaroid untuk pratinjau di tempat lain.
class PolaroidMini extends StatelessWidget { const PolaroidMini(this.foto, this.tema, {super.key}); final String foto; final Tema tema; @override Widget build(BuildContext context) => BendaMini({'j': 'foto', 'f': foto, 'b': 'polaroid', 'w': 40.0, 'h': 45.2}, tema); }
