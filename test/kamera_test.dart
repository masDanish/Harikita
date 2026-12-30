import 'dart:io';
import 'dart:ui' as ui;

import 'package:danish/alat_kamera.dart';
import 'package:danish/asli.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/impor.dart';
import 'package:danish/seni.dart';
import 'package:danish/studio.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';
import 'lensa_palsu.dart';

Finder label(String s) => find.bySemanticsLabel(RegExp('^${RegExp.escape(s)}'));

void main() {
  siapkan('kamera');
  Future<void> siap(WidgetTester t, Widget w, {Brightness b = Brightness.light, double skala = 1}) async {
    layar(t, b: b, skala: skala); await t.runAsync(() async { await seni.muat(); await LensaPalsu.siapkan(kerja); await db.put({'k': 'trip', 'nama': 'Akhir tahun', 'tujuan': 'Bali, Indonesia', 'mulai': '2026-12-20', 'akhir': '2027-01-03'}, 't'); });
    await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(b), home: w)); await t.pumpAndSettle();
  }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }

  testWidgets('foto instan keluar putih, muncul karena digoyang, lalu ditempel dengan tulisannya', (t) async {
    Doc? hasil; await siap(t, Builder(builder: (c) => Scaffold(body: Center(child: Tombol('Buka', () async => hasil = await bukaInstan(c, trip: 't', tempel: true)))))); asli['goyang'] = (_) => true; await t.tap(find.text('Buka')); await t.pumpAndSettle(); final s = t.state<KameraInstanState>(find.byType(KameraInstan)); expect(s.lensa.depan, false);
    await t.tap(label('Jepret')); await sampai(t, find.text('Goyang HP pelan-pelan')); await tunggu(t); expect(s.muncul, lessThan(.5)); final f = db.all('photo').single; expect(f['trip'], 't'); expect(db.besar(f).existsSync(), true); expect(db.kecil(f).existsSync(), true); expect(panggilan.any((p) => p.method == 'keGaleri'), true);
    for (var i = 0; i < 40 && !s.jadi; i++) { Asli.goyangan.add(1); await t.pump(const Duration(milliseconds: 100)); } expect(s.jadi, true); await t.pumpAndSettle(); await t.enterText(find.byType(TextField), 'Sampai di Kuta'); await t.pump(); await t.tap(find.text('Tempel')); await tunggu(t); expect(hasil!['b'], 'polaroid'); expect(hasil!['kt'], 'Sampai di Kuta'); expect(hasil!['f'], f['id']); expect(db.get(f.s('id'))!['ket'], 'Sampai di Kuta'); expect(berkasBukuNya('x').parent.listSync().where((x) => x.path.contains('instan_')), isEmpty); await beres(t);
  });
  testWidgets('kamera sekali pakai menyembunyikan jepretan sampai besok pagi', (t) async {
    await siap(t, const KameraSekaliPakai(trip: 't')); final s = t.state<KameraSekaliPakaiState>(find.byType(KameraSekaliPakai)); expect(find.text('24'), findsOneWidget); await t.tap(label('Jepret')); await sampai(t, find.text('23')); await tunggu(t); expect(find.text('1 foto sedang dicuci'), findsOneWidget); expect(db.all('photo'), isEmpty);
    await t.tap(label('Jepret')); await t.pump(); expect(find.textContaining('Putar rodanya dulu'), findsOneWidget); await t.pump(const Duration(seconds: 9)); await t.tap(label('Putar roda film')); await t.pumpAndSettle(); expect(s.siapPutar, true); await t.tap(label('Jepret')); await sampai(t, find.text('22')); await tunggu(t); final r = s.rol!, w = DateTime.parse(r.ld('foto').first.s('w')); expect(siapCuci(r, w.add(const Duration(minutes: 5))), isEmpty); expect(jumlahSiapCuci('t', jadiPada(iso(w))), 2); expect(jadiPada(iso(w)).hour, 7);
    // esok paginya
    await t.runAsync(() async { await db.put({...r, 'foto': [for (final f in r.ld('foto')) {...f, 'w': iso(w.subtract(const Duration(days: 2)))}]}, r.s('id')); }); await t.pumpAndSettle(); expect(find.text('2 foto sudah jadi'), findsOneWidget); await t.tap(find.text('Lihat')); await sampai(t, find.byType(GridView)); await tunggu(t); final F = db.all('photo'); expect(F, hasLength(2)); final gambar = [for (final x in t.widgetList<Image>(find.descendant(of: find.byType(GridView), matching: find.byType(Image)))) ((x.image as ResizeImage).imageProvider as FileImage).file]; expect({for (final f in gambar) f.path}, {for (final f in F) db.kecil(f).path}); expect(gambar.every((f) => f.existsSync()), true); expect(F.first.s('waktu').substring(0, 10), ymd(w.subtract(const Duration(days: 2)))); expect(sisaRol(db.get(r.s('id'))), 22); expect(db.get(r.s('id'))!.ld('foto'), isEmpty); await beres(t);
  });
  test('rol yang habis bisa diganti dan jumlahnya tidak pernah minus', () async {
    final id = await db.put({'k': 'rol', 'trip': 't', 'mulai': '2026-12-24T10:00:00', 'foto': [for (var i = 0; i < 20; i++) {'f': 'x$i.jpg', 'w': '2026-12-24T10:00:00'}], 'cuci': ['a', 'b', 'c', 'd', 'e']}); expect(sisaRol(db.get(id)), 0); expect(rolAktif('t')!['id'], id); await db.put({...db.get(id)!, 'tutup': true}, id); expect(rolAktif('t'), null); expect(sisaRol(null), 24);
  });
  test('foto dari kamera Harikita masuk album dengan tanggal, tempat, dan gambar kecilnya', () async {
    await seni.muat(); final g = await lukisJadi(1200, 1600, (c) => c.drawColor(const Color(0xFF3366CC), ui.BlendMode.src)), f = await simpanPng(g, File('${kerja.path}/x.png')); final id = await impor.jepretan(f, trip: 't', waktu: DateTime(2026, 12, 24, 9, 30), lat: -8.72, lon: 115.17), d = db.get(id)!; expect(d['waktu'], startsWith('2026-12-24T09:30')); expect(d.b('gps'), true); final k = await bacaGambar(db.kecil(d)); expect(k.width, lessThanOrEqualTo(560)); expect(k.height, 560);
  });
  test('gambar instan mulai putih dan berakhir persis seperti aslinya', () { final a = warnaMuncul(0), z = warnaMuncul(1); expect(a[0], 0); expect(a[4], greaterThan(220)); for (final (i, x) in const [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0].indexed) { expect(z[i], closeTo(x, .001)); } });
  for (final (b, skala) in suasana) {
    testWidgets('kedua kamera rapi di layar kecil, ${b.name}', (t) async { await siap(t, const KameraInstan(trip: 't'), b: b, skala: skala); expect(t.takeException(), null); await t.pumpWidget(MaterialApp(theme: tema(b), home: const KameraSekaliPakai(trip: 't'))); await t.pumpAndSettle(); expect(t.takeException(), null); await t.tap(find.byTooltip('Hasil cetak')); await t.pumpAndSettle(); expect(find.text('Belum ada hasil cetak'), findsOneWidget); await beres(t); });
  }
}
