import 'dart:io';
import 'dart:ui' as ui;

import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/photobooth.dart';
import 'package:danish/seni.dart';
import 'package:danish/strip.dart';
import 'package:danish/studio.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';
import 'lensa_palsu.dart';

/// Label tombol bisa menyatu dengan tulisan di dalamnya, jadi cukup dicocokkan awalnya.
Finder label(String s) => find.bySemanticsLabel(RegExp('^${RegExp.escape(s)}'));

void main() {
  siapkan('booth');
  Future<void> siap(WidgetTester t, Widget w, {Brightness b = Brightness.light, double skala = 1}) async {
    layar(t, b: b, skala: skala); await t.runAsync(() async { await seni.muat(); await LensaPalsu.siapkan(kerja); await db.setelLokal({'booth': null}); await db.put({'k': 'trip', 'nama': 'Akhir tahun', 'tujuan': 'Bali, Indonesia', 'mulai': '2026-12-20', 'akhir': '2027-01-03'}, 't'); });
    await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(b), home: w)); await t.pumpAndSettle();
  }
  Doc strip({String bentuk = 'strip4', int n = 4, Doc? tambah}) => {'k': 'strip', 'trip': 't', 'tgl': '2026-12-24', 'waktu': '2026-12-24T19:00:00', 'bentuk': bentuk, 'tema': 't1', 'filter': 'asli', 'judul': 'Bali', 'foto': [for (var i = 0; i < n; i++) {'f': 'ad:pose${i % 4 + 1}'}], 'prop': <Doc>[], ...?tambah};
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }

  testWidgets('empat jepretan dengan hitungan mundur menjadi satu strip di laci', (t) async {
    await siap(t, Builder(builder: (c) => Scaffold(body: Center(child: Tombol('Buka', () => bukaPhotobooth(c, trip: 't')))))); await t.tap(find.text('Buka')); await t.pumpAndSettle(); final s = t.state<PhotoboothState>(find.byType(Photobooth)); expect(find.text('4 jepretan'), findsOneWidget);
    await t.tap(find.text('Properti')); await t.pumpAndSettle(); await t.tap(label('Mahkota').first); await t.pumpAndSettle(); expect(s.prop, hasLength(1)); await t.tapAt(const Offset(180, 60)); await t.pumpAndSettle();
    await t.tap(label('Mulai berfoto')); await t.pump(); expect(s.hitung, 3); expect(find.text('3'), findsWidgets);
    for (var i = 0; i < 4; i++) { expect(s.ke, i); await t.pump(const Duration(seconds: 1)); expect(s.hitung, 2); await t.pump(const Duration(seconds: 1)); expect(s.hitung, 1); await t.pump(const Duration(seconds: 1)); await t.pump(); expect(LensaPalsu.jumlah, i + 1); await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60))); await t.pump(Duration(milliseconds: i == 3 ? 260 : 700)); await t.pump(); }
    await sampai(t, find.byType(EditStrip)); expect(panggilan.where((p) => p.method == 'bunyi' && p.arguments == 'jepret'), hasLength(4)); expect(LensaPalsu.dibereskan, 4, reason: 'berkas mentahnya dibuang'); expect(panggilan.where((p) => p.method == 'bunyi' && p.arguments == 'hitung'), hasLength(12));
    final S = db.all('strip'); expect(S, hasLength(1)); expect(S.first['trip'], 't'); expect(S.first['judul'], 'Bali'); expect(S.first.l<Object>('foto'), hasLength(4)); expect(S.first.ld('prop'), hasLength(4)); expect(berkasBukuNya(S.first.s('file')).existsSync(), true); expect(S.first.n('w'), 800); expect(S.first.n('h'), 2400); for (final f in berkasStrip(S.first)) { expect(berkasBukuNya(f).existsSync(), true, reason: f); } expect(berkasStrip(S.first), hasLength(5));
    expect(find.byType(EditStrip), findsOneWidget); await t.tap(find.text('Simpan')); await tunggu(t); expect(find.text('Buka'), findsOneWidget); await beres(t);
  });
  testWidgets('hitungan mundur bisa dihentikan, dan kamera yang ditolak menawarkan galeri', (t) async {
    await siap(t, const Photobooth(trip: 't')); final s = t.state<PhotoboothState>(find.byType(Photobooth)); await t.tap(find.text('10')); await t.pump(); await t.tap(label('Mulai berfoto')); await t.pump(const Duration(seconds: 2)); expect(s.hitung, 8); await t.tap(label('Berhenti').last); await t.pump(const Duration(seconds: 3)); expect(s.jalan, false); expect(LensaPalsu.jumlah, 0); expect(db.lokal.m('booth')['detik'], 10);
    LensaPalsu.ditolak = true; await t.runAsync(() => LensaPalsu.semua.last.buka()); await t.pumpAndSettle(); expect(find.text('Harikita belum boleh memakai kamera'), findsOneWidget); await t.tap(find.text('Buka pengaturan')); await t.pump(); expect(panggilan.any((p) => p.method == 'infoAplikasi'), true); expect(find.text('Pakai foto dari galeri'), findsOneWidget); await beres(t);
  });
  testWidgets('strip bisa dihias: bingkai, warna, bentuk, tulisan, properti, dan ulang satu foto', (t) async {
    late String id; await siap(t, const SizedBox()); await t.runAsync(() async => id = await db.put(await cetakStrip(strip()))); Doc? hasil; await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), home: Builder(builder: (c) => Scaffold(body: Center(child: Tombol('Buka', () async => hasil = await Navigator.push<Doc>(c, MaterialPageRoute(builder: (_) => EditStrip(id, tempel: true))))))))); await t.tap(find.text('Buka')); await t.pumpAndSettle(); final s = t.state<EditStripState>(find.byType(EditStrip));
    await t.tap(label('Bingkai ${seni.tema[1].nama}').first); await t.pumpAndSettle(); expect(s.s['tema'], 't2'); await t.tap(find.text('Warna')); await t.pumpAndSettle(); await t.tap(label('Hangat').first); await t.pumpAndSettle(); expect(s.s['filter'], 'hangat');
    await t.tap(find.text('Bentuk')); await t.pumpAndSettle(); await t.tap(label('Kotak 2 × 2').first); await t.pumpAndSettle(); expect(s.s['bentuk'], 'kotak'); await t.tap(find.text('Tulisan')); await t.pumpAndSettle(); await t.enterText(find.byType(TextField), 'Kuta sore'); await t.pumpAndSettle(); expect(s.s['judul'], 'Kuta sore'); await t.tap(find.text('Tanggal')); await t.pumpAndSettle(); expect(s.s['tgl'], '');
    final k = t.getRect(find.bySemanticsLabel(RegExp('Ketuk sebuah foto')).first); await t.tapAt(k.topLeft + Offset(k.width * .25, k.height * .2)); await t.pumpAndSettle(); expect(s.fokus, 0); await t.tap(label('Mahkota').first); await t.pumpAndSettle(); expect(propStrip(s.s, 0), hasLength(1)); final p = propStrip(s.s, 0).first, r = t.getRect(find.byType(PropDiFoto)); await t.dragFrom(r.topLeft + Offset(p.n('x') * r.width, p.n('y') * r.height), const Offset(20, 60)); await t.pumpAndSettle(); expect(propStrip(s.s, 0).first.n('y'), greaterThan(p.n('y') + .1));
    await t.tap(find.text('Ulang foto')); await t.pumpAndSettle(); expect(find.text('Satu jepretan'), findsOneWidget); await t.tap(label('Mulai berfoto')); for (var i = 0; i < 3; i++) { await t.pump(const Duration(seconds: 1)); } await t.pump(); await sampai(t, find.byType(Photobooth), ada: false); expect(fotoStrip(s.s, 0).s('f'), startsWith('b:booth_')); expect(fotoStrip(s.s, 1).s('f'), 'ad:pose2');
    await t.tap(find.text('Selesai')); await t.pumpAndSettle(); await t.tap(find.text('Tempel di halaman')); await tunggu(t, n: 16); expect(hasil!['j'], 'strip'); expect(hasil!.n('w') / hasil!.n('h'), closeTo(100 / 148, .01)); final d = db.get(id)!; expect(d['bentuk'], 'kotak'); expect(d['judul'], 'Kuta sore'); await beres(t);
  });
  test('kelima bentuk tercetak dengan ukuran yang benar, juga bila fotonya kurang', () async {
    await seni.muat(); for (final b in bentukStrip) { final s = await cetakStrip(strip(bentuk: b.id, n: 2)); final f = berkasBukuNya(s.s('file')); expect(f.existsSync(), true); final g = await bacaGambar(f); expect(g.width / g.height, closeTo(b.w / b.h, .01), reason: b.id); expect(g.width, greaterThanOrEqualTo(800)); g.dispose(); }
  });
  test('jepretan kamera depan dibalik seperti cermin', () async {
    await seni.muat(); final d = Directory('${kerja.path}/cermin')..createSync(recursive: true), a = await lukisJadi(100, 100, (c) { c.drawColor(const Color(0xFFFFFFFF), BlendMode.src); c.drawRect(const Rect.fromLTWH(0, 0, 50, 100), Paint()..color = const Color(0xFFFF0000)); }); await simpanPng(a, File('${d.path}/a.png'));
    Future<int> kiri(bool cermin) async { final g = await bacaGambar(berkasBukuNya(await rapikanJepretan(File('${d.path}/a.png'), cermin: cermin))), b = (await g.toByteData(format: ui.ImageByteFormat.rawRgba))!; return b.getUint8((50 * g.width + 10) * 4 + 1); }
    expect(await kiri(false), lessThan(40)); expect(await kiri(true), greaterThan(215));
  });
  for (final (b, skala) in suasana) {
    testWidgets('laci dan pilihan photobooth tidak meluber, ${b.name}', (t) async {
      await siap(t, const Photobooth(trip: 't'), b: b, skala: skala); for (final x in ['Strip 4', 'Bingkai', 'Properti']) { await t.tap(find.text(x).first); await t.pumpAndSettle(); expect(t.takeException(), null, reason: x); await t.tapAt(const Offset(180, 20)); await t.pumpAndSettle(); }
      await t.tap(find.byTooltip('Layar jadi lampu')); await t.pumpAndSettle(); expect(panggilan.any((p) => p.method == 'terang' && p.arguments == true), true); await t.tap(find.byTooltip('Laci strip')); await t.pumpAndSettle(); expect(find.text('Lacinya masih kosong'), findsOneWidget); await t.runAsync(() async { await db.put(await cetakStrip(strip())); await db.put(await cetakStrip(strip(bentuk: 'enam', n: 6))); }); await t.pumpAndSettle(); expect(find.byType(StripMini), findsNWidgets(2)); await t.tap(find.byType(StripMini).first); await t.pumpAndSettle(); for (final x in ['Warna', 'Bentuk', 'Tulisan', 'Bingkai']) { await t.tap(find.text(x).first); await t.pumpAndSettle(); expect(t.takeException(), null, reason: x); } await t.tap(find.byTooltip('Pilihan strip')); await t.pumpAndSettle(); expect(find.text('Jadikan video'), findsOneWidget); await beres(t);
    });
  }
}
