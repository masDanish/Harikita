import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:danish/alat_buku.dart';
import 'package:danish/asli.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/seni.dart';
import 'package:danish/studio.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

Finder label(String s) => find.bySemanticsLabel(RegExp('^${RegExp.escape(s)}'));

void main() {
  siapkan('alatbuku'); Doc? hasil; final hari = ymd(DateTime.now());
  Future<void> buka(WidgetTester t, String id, {Brightness b = Brightness.light, double skala = 1, Doc? dari, bool trip = true, bool menunggu = false}) async {
    layar(t, b: b, skala: skala); hasil = null; await t.runAsync(() async {
      await seni.muat(); await db.put({'k': 'trip', 'nama': 'Akhir tahun', 'tujuan': 'Bali, Indonesia', 'mulai': ymd(DateTime.now().subtract(const Duration(days: 2))), 'akhir': ymd(DateTime.now().add(const Duration(days: 3)))}, 't');
      final g = await lukisJadi(600, 800, (c) { c.drawColor(const Color(0xFF88BBDD), BlendMode.src); c.drawCircle(const Offset(300, 400), 160, Paint()..color = const Color(0xFFD9423F)); }); await simpanPng(g, File('${db.dasar.path}/foto/f1.jpg')); await db.put({'k': 'photo', 'a': 'f1.jpg', 'waktu': '${hari}T10:00:00', 'trip': 't'}, 'f1');
    });
    await t.pumpWidget(MaterialApp(key: UniqueKey(), scaffoldMessengerKey: pesanKey, theme: tema(b), home: Builder(builder: (c) => Scaffold(body: Center(child: Tombol('Buka', () async => hasil = await bukaAlat(c, id, trip: trip ? 't' : '', tema: seni.tema.first, dari: dari))))))); await t.pumpAndSettle(); await t.tap(find.text('Buka')); if (id == 'gunting' || id == 'otomatis') { await t.pump(); await t.pump(const Duration(milliseconds: 600)); if (!menunggu) await sampai(t, find.byType(CircularProgressIndicator), ada: false); } else { await t.pumpAndSettle(); }
  }
  /// Seperti sampai, untuk layar yang roda tunggunya masih berputar.
  Future<void> muncul(WidgetTester t, Finder f) async { for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30))); await t.pump(const Duration(milliseconds: 40)); } expect(f, findsOneWidget); }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }

  testWidgets('melingkari foto dengan jari menghasilkan stiker bertepi putih', (t) async {
    await buka(t, 'gunting', dari: {'j': 'foto', 'f': 'f1'}); await tunggu(t); final o = t.getCenter(label('Foto. Lingkari')), g = await t.startGesture(o + const Offset(90, 0)); for (var i = 1; i <= 40; i++) { final a = i * pi / 20; await g.moveTo(o + Offset(cos(a) * 90, sin(a) * 90)); await t.pump(); } await g.up(); await tunggu(t); expect(label('Hasil guntingan'), findsOneWidget); final s = t.state<HalamanGuntingState>(find.byType(HalamanGunting)), tipis = s.hasil!.width; await t.tap(find.text('Tepi tebal')); await tunggu(t); expect(s.hasil!.width, greaterThan(tipis));
    await t.tap(find.text('Pakai guntingan')); await tunggu(t); expect(hasil!['j'], 'gambar'); expect(hasil!.s('f'), startsWith('b:potong_')); final d = db.all('potong').single; expect(d['trip'], 't'); expect(d['dari'], 'f1');
    await t.runAsync(() async { final x = await bacaGambar(berkasBukuNya(d.s('a'))), b = (await x.toByteData(format: ui.ImageByteFormat.rawRgba))!; expect(b.getUint8(3), 0); final m = (x.height ~/ 2 * x.width + x.width ~/ 2) * 4; expect(b.getUint8(m), greaterThan(200)); expect(b.getUint8(m + 1), lessThan(90)); var putih = false; for (var i = 0; i < x.width; i++) { final k = (x.height ~/ 2 * x.width + i) * 4; if (b.getUint8(k + 3) > 250) { putih = b.getUint8(k) > 245 && b.getUint8(k + 1) > 245; break; } } expect(putih, true); }); await beres(t);
  });
  testWidgets('gunting otomatis memakai alat HP, dan menjelaskan bila belum siap', (t) async {
    asli['gunting'] = (a) => 'unduh'; await buka(t, 'otomatis', menunggu: true, dari: {'j': 'foto', 'f': 'f1'}); await muncul(t, find.textContaining('HP sedang menyiapkan')); asli['gunting'] = (a) async { final g = await lukisJadi(300, 300, (c) => c.drawCircle(const Offset(150, 150), 120, Paint()..color = const Color(0xFFD9423F))); await simpanPng(g, File((a as Map)['ke'] as String)); return 'ya'; };
    await t.pump(const Duration(seconds: 6)); await sampai(t, label('Hasil guntingan')); await t.tap(find.text('Lingkari sendiri')); await t.pumpAndSettle(); expect(label('Foto. Lingkari'), findsOneWidget); await t.tap(find.text('Otomatis')); await sampai(t, label('Hasil guntingan')); await t.tap(find.text('Pakai guntingan')); await tunggu(t); expect(hasil!['j'], 'gambar'); expect(hasil!.n('w'), closeTo(hasil!.n('h'), .01)); await beres(t);
  });
  testWidgets('alat gunting tidak kunjung siap: berhenti menunggu dan bisa diulang', (t) async {
    var n = 0; asli['gunting'] = (a) { n++; return 'unduh'; }; await buka(t, 'otomatis', menunggu: true, dari: {'j': 'foto', 'f': 'f1'}); await muncul(t, find.textContaining('HP sedang menyiapkan'));
    for (var i = 0; i < 60 && find.text('Coba lagi').evaluate().isEmpty; i++) { await t.pump(const Duration(seconds: 6)); await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40))); await t.pump(); }
    expect(find.textContaining('belum selesai disiapkan'), findsOneWidget); expect(n, 21); await t.tap(find.text('Coba lagi')); await muncul(t, find.textContaining('HP sedang menyiapkan')); expect(n, 22); await beres(t);
  });
  testWidgets('mesin label, pencetak tiket, dan pembuat cap', (t) async {
    await buka(t, 'label'); await t.enterText(find.byType(TextField), 'Pulang'); await t.pump(); await t.tap(find.text('Cetak label')); await t.pumpAndSettle(); expect(hasil!['t'], 'PULANG'); expect(hasil!.n('w'), lessThanOrEqualTo(78));
    await buka(t, 'tiket'); await t.tap(find.text('Kereta')); await t.pumpAndSettle(); await t.enterText(find.widgetWithText(TextField, 'Dari'), 'Gambir'); await t.enterText(find.widgetWithText(TextField, 'Ke'), 'Yogyakarta'); await t.pumpAndSettle(); await t.tap(find.text('Cetak tiket')); await t.pumpAndSettle(); expect(hasil!['jn'], 'kereta'); expect(hasil!['dr'], 'Gambir'); expect(hasil!['ke'], 'Yogyakarta'); expect(hasil!['tg'], hari);
    await buka(t, 'tiket'); await t.ensureVisible(find.text('Bioskop')); await t.pumpAndSettle(); await t.tap(find.text('Bioskop')); await t.pumpAndSettle(); expect(find.widgetWithText(TextField, 'Judul film'), findsOneWidget); await t.enterText(find.widgetWithText(TextField, 'Judul film'), 'Petualangan'); await t.pumpAndSettle(); await t.tap(find.text('Cetak tiket')); await t.pumpAndSettle(); expect(hasil!.containsKey('ke'), false);
    await buka(t, 'cap'); expect(find.text('Tekan kertasnya dulu'), findsOneWidget); panggilan.clear(); await t.tap(label('Kertas.')); await t.pumpAndSettle(); expect(panggilan.any((p) => p.method == 'bunyi' && p.arguments == 'cap'), true); await t.tap(label('Cap Oval').first); await t.pumpAndSettle(); await t.tap(label('Kertas.')); await t.pumpAndSettle(); await t.tap(find.text('Tempel cap terakhir')); await t.pumpAndSettle(); expect(hasil!['s'], 'Oval'); expect(hasil!['kt'], 'Bali'); expect(hasil!.n('r').abs(), lessThanOrEqualTo(11)); expect(hasil!.n('op'), inInclusiveRange(.72, .98)); await beres(t);
  });
  testWidgets('mesin kapsul memberi satu stiker untuk tiap hari liburan', (t) async {
    await buka(t, 'kapsul'); expect(find.text('3 kapsul menunggu dibuka'), findsOneWidget); final s = t.state<MesinKapsulState>(find.byType(MesinKapsul)); for (var i = 0; i < 3; i++) { await t.tap(find.text('Putar')); await sampai(t, find.text('Berputar'), ada: false); expect(s.dapat, isNotNull); } expect(find.text('Kapsul hari ini sudah dibuka'), findsOneWidget); expect(find.text('Putar'), findsNothing); final isi = isiKapsul('t'); expect(isi, hasLength(3)); expect(isi.toSet(), hasLength(3)); await t.tap(find.text('Tempel')); await t.pumpAndSettle(); expect(hasil!['j'], 'stiker'); expect(hasil!['s'], isi.last);
    await buka(t, 'kapsul', trip: false); expect(find.byType(MesinKapsul), findsNothing); expect(hasil, null); await beres(t);
  });
  test('jatah kapsul mengikuti hari liburan', () { const t = {'mulai': '2026-12-20', 'akhir': '2026-12-24'}; expect(jatahKapsul(t, '2026-12-19'), 0); expect(jatahKapsul(t, '2026-12-20'), 1); expect(jatahKapsul(t, '2026-12-22'), 3); expect(jatahKapsul(t, '2027-02-01'), 5); });
  testWidgets('kaset suara merekam, memutar, dan menempel', (t) async {
    var isi = 0; asli.addAll({'izinSuara': (_) => true, 'rekam': (a) { File(a as String).writeAsStringSync('suara'); return true; }, 'keras': (_) => 20 + isi++ * 7 % 60, 'rekamSelesai': (_) => true, 'putarSuara': (_) => true}); await buka(t, 'kaset'); final s = t.state<KasetSuaraState>(find.byType(KasetSuara)); await t.tap(label('Mulai merekam')); await t.pump(); expect(s.rekam, true); await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1150))); for (var i = 0; i < 4; i++) { await t.pump(const Duration(milliseconds: 130)); } expect(s.detik, greaterThanOrEqualTo(1)); expect(s.gelombang, isNotEmpty); await t.tap(label('Selesai merekam')); await tunggu(t); expect(s.file, isNotNull); expect(db.all('kaset'), hasLength(1));
    await t.tap(find.byTooltip('Dengarkan')); await t.pump(); expect(s.putar, true); Asli.kabar['suaraSelesai']!.value++; await t.pump(); expect(s.putar, false); await t.enterText(find.byType(TextField), 'Ombak Sanur'); await t.pumpAndSettle(); await t.tap(find.text('Tempel kaset')); await tunggu(t); expect(hasil!['t'], 'Ombak Sanur'); expect(hasil!.s('a'), startsWith('b:kaset_')); expect(db.all('kaset').single['nama'], 'Ombak Sanur');
    final lama = {...hasil!, 'x': 40, 'y': 50, 'id': 'z'}; await buka(t, 'kaset', dari: lama); expect(find.text('Ombak Sanur'), findsWidgets); await t.tap(find.text('Pakai rekaman')); await tunggu(t); expect(hasil!.containsKey('x'), false); expect(hasil!.containsKey('w'), false); expect(hasil!['a'], lama['a']); await beres(t);
  });
  for (final (b, skala) in suasana) {
    testWidgets('semua alat rapi di layar kecil, ${b.name}', (t) async { asli['izinSuara'] = (_) => true; for (final id in ['label', 'tiket', 'cap', 'kapsul', 'kaset', 'gunting']) { await buka(t, id, b: b, skala: skala, dari: id == 'gunting' ? {'j': 'foto', 'f': 'f1'} : null); expect(t.takeException(), null, reason: id); } await beres(t); });
  }
}
