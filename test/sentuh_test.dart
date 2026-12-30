import 'dart:io';

import 'package:danish/asli.dart';
import 'package:danish/buku_tempel.dart';
import 'package:danish/gudang.dart';
import 'package:danish/halaman_buku.dart';
import 'package:danish/hitung.dart';
import 'package:danish/seni.dart';
import 'package:danish/sentuh.dart';
import 'package:danish/studio.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

Finder label(String s) => find.bySemanticsLabel(RegExp('^${RegExp.escape(s)}'));
const _isi = <Doc>[
  {'id': 'am', 'j': 'amplop', 'x': 28, 'y': 26, 'w': 44, 'h': 30.1, 'r': -3, 't': 'Terima kasih sudah ikut', 'c': 'd'},
  {'id': 'li', 'j': 'lidah', 'x': 72, 'y': 24, 'w': 40, 'h': 28, 'r': 0, 'f': 'ad:pantai', 'f2': 'ad:gunung', 'c': 'a'},
  {'id': 'lp', 'j': 'lipat', 'x': 26, 'y': 62, 'w': 34, 'h': 26, 'r': 2, 'f': 'ad:sawah', 't': 'Kami tersesat di sini'},
  {'id': 'po', 'j': 'popup', 'x': 72, 'y': 60, 'w': 34, 'h': 26, 'r': 0, 'f': 'ad:pantai'},
  {'id': 'go', 'j': 'gosok', 'x': 28, 'y': 96, 'w': 44, 'h': 26, 'r': 0, 't': 'Tiket ke Lombok', 'c': 'a'},
  {'id': 'ka', 'j': 'kantong', 'x': 72, 'y': 96, 'w': 40, 'h': 34, 'r': 0, 'c': 'b', 'is': [{'j': 'tiket', 'jn': 'kereta', 'dr': 'Gambir', 'ke': 'Yogyakarta', 'tg': '2026-12-20', 'w': 60, 'h': 20.5}, {'j': 'nota', 'jd': 'Warung', 'tg': '2026-12-21', 'br': [['Es kelapa', 15000]], 'tt': 15000, 'w': 40, 'h': 40}]},
  {'id': 'su', 'j': 'kaset', 'x': 28, 'y': 126, 'w': 34, 'h': 22.3, 'r': 0, 't': 'Ombak', 'dt': 12, 'a': 'b:kaset_1.m4a', 'c': 'a'},
  {'id': 'st', 'j': 'stiker', 's': 'tema:0', 'x': 72, 'y': 126, 'w': 18, 'h': 18, 'r': 0, 'lp': true},
];

void main() {
  siapkan('sentuh');
  Future<BacaBukuState> siap(WidgetTester t, {Brightness b = Brightness.light, double skala = 1, int mulai = 0}) async {
    layar(t, b: b, skala: skala); await t.runAsync(() async { await seni.muat(); await db.setelLokal({'gosok': <String>[], 'baca': false}); await Directory('${db.dasar.path}/buku').create(recursive: true); berkasBukuNya('kaset_1.m4a').writeAsStringSync('suara'); await simpanBuku({'id': 'b1', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [{'id': 'h1', 'tl': 0, 'sampul': true, 'item': <Doc>[]}, {'id': 'h2', 'tl': 0, 'item': [for (final x in _isi) {...x}]}, {'id': 'h3', 'tl': 0, 'item': <Doc>[]}]); });
    await t.pumpWidget(MaterialApp(key: UniqueKey(), scaffoldMessengerKey: pesanKey, theme: tema(b), home: BacaBuku('b1', mulai: mulai))); await t.pumpAndSettle(); return t.state<BacaBukuState>(find.byType(BacaBuku));
  }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }
  Offset di(WidgetTester t, double x, double y) { final r = t.getRect(label('Amplop')), s = r.width / 44, p = r.center - Offset(28, 26) * s; return p + Offset(x, y) * s; }

  testWidgets('halaman dibalik dengan jari, tombol geser, dan ketukan di tepi', (t) async {
    final s = await siap(t); expect(find.text('Sampul'), findsOneWidget); await t.fling(find.byType(BacaBuku), const Offset(-240, 0), 900); await t.pumpAndSettle(); expect(s.i, 1); expect(find.text('2 dari 3'), findsOneWidget); expect(panggilan.any((p) => p.method == 'bunyi' && p.arguments == 'kertas'), true); expect(db.lokal['baca'], true); await t.fling(find.byType(BacaBuku), const Offset(240, 0), 900); await t.pumpAndSettle(); expect(s.i, 0);
    final kotak = t.getRect(find.byType(BacaBuku)); await t.tapAt(Offset(kotak.right - 12, kotak.center.dy)); await t.pumpAndSettle(); expect(s.i, 1); await t.tapAt(Offset(kotak.right - 12, kotak.center.dy)); await t.pumpAndSettle(); expect(s.i, 2); await t.fling(find.byType(BacaBuku), const Offset(-240, 0), 900); await t.pumpAndSettle(); expect(s.i, 2); await t.tapAt(Offset(12, kotak.center.dy)); await t.pumpAndSettle(); expect(s.i, 1); await beres(t);
  });
  testWidgets('kertasnya bergerak mengikuti jari dan kembali bila dilepas terlalu cepat', (t) async {
    final s = await siap(t); t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(); await t.pumpAndSettle(); final g = await t.startGesture(const Offset(280, 380)); for (var k = 0; k < 6; k++) { await g.moveBy(const Offset(-14, 0)); await t.pump(const Duration(milliseconds: 40)); } expect(s.lembar, 0); await t.pump(const Duration(milliseconds: 400)); await g.moveBy(const Offset(1, 0)); await t.pump(const Duration(milliseconds: 100)); await g.up(); await t.pumpAndSettle(); expect(s.lembar, null); expect(s.i, 0);
    unawaitedKe(s, 1); await t.pump(); await t.pump(const Duration(milliseconds: 200)); expect(s.lembar, 0); await t.pumpAndSettle(); expect(s.i, 1); expect(t.takeException(), null); expect(s.nilai(isiHal(s.hal[1].hal).firstWhere((x) => x['j'] == 'popup')), closeTo(1, .001)); await beres(t);
  });
  testWidgets('amplop, foto lipat, dan kantong dibuka dengan ketukan', (t) async {
    await siap(t, mulai: 1); expect(label('Amplop, tertutup'), findsOneWidget); await t.tapAt(di(t, 28, 26)); await t.pumpAndSettle(); expect(label('Amplop, terbuka'), findsOneWidget); await t.tapAt(di(t, 28, 12)); await t.pumpAndSettle(); expect(label('Amplop, tertutup'), findsOneWidget); await t.tapAt(di(t, 26, 62)); await t.pumpAndSettle(); expect(label('Foto lipat, terbuka'), findsOneWidget);
    await t.tapAt(di(t, 72, 96)); await t.pumpAndSettle(); expect(label('Kantong kartu, terbuka'), findsOneWidget); await t.tapAt(di(t, 72, 96)); await t.pumpAndSettle(); expect(find.text('Geser untuk melihat 2 isi kantong'), findsOneWidget); await t.tapAt(const Offset(180, 700)); await t.pumpAndSettle(); expect(label('Kantong kartu, tertutup'), findsOneWidget); await beres(t);
  });
  testWidgets('lidah ditarik, kartu digosok, dan stiker dipindahkan', (t) async {
    final s = await siap(t, mulai: 1), lidah = isiHal(s.hal[1].hal).firstWhere((x) => x['j'] == 'lidah'); var g = await t.startGesture(di(t, 80, 24)); for (var k = 0; k < 8; k++) { await g.moveBy(const Offset(11, 0)); await t.pump(); } await g.up(); await t.pumpAndSettle(); expect(s.nilai(lidah), 1); expect(s.i, 1);
    g = await t.startGesture(di(t, 10, 87)); for (var y = 87.0; y < 106; y += 4) { for (final x in [18.0, 28.0, 38.0, 46.0, 38.0, 28.0, 18.0, 10.0]) { await g.moveTo(di(t, x, y)); await t.pump(); } } await g.up(); await tunggu(t); expect(label('Kartu gosok, terbuka'), findsOneWidget); expect(db.lokal['gosok'], ['go']); await t.tapAt(di(t, 28, 96)); await tunggu(t); expect(label('Kartu gosok, tertutup'), findsOneWidget); expect(find.textContaining('dilapisi lagi'), findsOneWidget);
    g = await t.startGesture(di(t, 72, 126)); for (var k = 0; k < 10; k++) { await g.moveBy(Offset(-6, k.isEven ? -3 : 1)); await t.pump(); } await g.up(); await tunggu(t); final x = db.get('h2')!.ld('item').firstWhere((x) => x['id'] == 'st'); expect(x.n('x'), lessThan(60)); expect(x['lp'], true); expect(s.i, 1); await beres(t);
  });
  testWidgets('kaset diputar dan berhenti saat pindah halaman', (t) async {
    asli['putarSuara'] = (_) => true; final s = await siap(t, mulai: 1); await t.tapAt(di(t, 28, 126)); await tunggu(t); expect(s.putar, 'su'); expect(label('Kaset Ombak, sedang diputar'), findsOneWidget); Asli.kabar['suaraSelesai']!.value++; await t.pumpAndSettle(); expect(s.putar, null); await t.tapAt(di(t, 28, 126)); await tunggu(t); expect(s.putar, 'su'); await s.ke(2); await t.pumpAndSettle(); expect(s.putar, null); expect(panggilan.any((p) => p.method == 'hentiSuara'), true); await beres(t);
  });
  test('kertas yang rebah tetap di tempatnya dan bayangannya mengikuti tepinya', () { expect(tepiBalik(300, 0), closeTo(300, .5)); expect(tepiBalik(300, 1), closeTo(-300, 1)); expect(tepiBalik(300, .5), lessThan(200)); });
  for (final (b, skala) in suasana) { testWidgets('pembaca rapi di layar kecil, ${b.name}', (t) async { await siap(t, b: b, skala: skala, mulai: 1); expect(t.takeException(), null); t.view.physicalSize = const Size(740 * 3, 360 * 3); await t.pumpAndSettle(); expect(t.takeException(), null); await t.tapAt(const Offset(370, 200)); await t.pumpAndSettle(); await beres(t); }); }
}
void unawaitedKe(BacaBukuState s, int k) { s.ke(k); }
