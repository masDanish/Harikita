import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:danish/buku_tempel.dart';
import 'package:danish/hasil.dart';
import 'package:danish/hitung.dart';
import 'package:danish/seni.dart';
import 'package:danish/studio.dart';
import 'package:danish/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

const _hal = <Doc>[
  {'id': 'h1', 'tl': 0, 'sampul': true, 'item': [{'id': 'a', 'j': 'teks', 't': 'Bali', 'f': 'judul', 'g': 'polos', 'u': 12, 'w': 60, 'x': 50, 'y': 60, 'h': 12, 'r': 0}]},
  {'id': 'h2', 'tl': 0, 'item': [{'id': 'b', 'j': 'stiker', 's': 'tema:0', 'x': 30, 'y': 40, 'w': 20, 'h': 20, 'r': 0}, {'id': 'c', 'j': 'cap', 's': 'Bulat', 'kt': 'Bali', 'tg': '2026-12-24', 'c': '#b01c42', 'x': 70, 'y': 40, 'w': 30, 'h': 30, 'r': 4}, {'id': 'd', 'j': 'gosok', 'x': 50, 'y': 100, 'w': 40, 'h': 24, 'r': 0, 't': 'Hore'}]},
  {'id': 'h3', 'tl': 0, 'item': [{'id': 'e', 'j': 'label', 't': 'PULANG', 'c': 'a', 'x': 50, 'y': 50, 'w': 40, 'h': 10, 'r': 0}]},
];

/// Memeriksa daftar letak di akhir PDF: setiap nomor harus benar-benar menunjuk awal bendanya.
String periksaPdf(Uint8List b) {
  final s = latin1.decode(b), x = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(s)!.group(1)!); expect(s.substring(x, x + 4), 'xref'); final n = int.parse(RegExp(r'xref\n0 (\d+)').matchAsPrefix(s, x)!.group(1)!), L = s.substring(x).split('\n').skip(3).take(n - 1).toList();
  for (final (i, l) in L.indexed) { expect(l.length, 19); if (l[17] == 'n') expect(s.substring(int.parse(l.substring(0, 10))), startsWith('${i + 1} 0 obj')); } return s;
}

void main() {
  siapkan('hasil');
  Future<void> siap() async { await seni.muat(); await simpanBuku({'id': 'b1', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [for (final h in _hal) {...h}]); }
  Future<void> buka(WidgetTester t, String tab, {Brightness b = Brightness.light, double skala = 1}) async { layar(t, b: b, skala: skala); await t.runAsync(siap); await t.pumpWidget(MaterialApp(key: UniqueKey(), scaffoldMessengerKey: pesanKey, theme: tema(b), home: HalamanHasil('b1', tab: tab))); await tunggu(t); }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }

  test('PDF buku punya semua halaman dengan ukuran kertas yang benar', () async {
    await siap(); final f = (await pdfBuku(bukuUtuh('b1')!, titik: 60))!, s = periksaPdf(await f.readAsBytes()); expect(RegExp('/Type /Page ').allMatches(s).length, 3); expect(s, contains('/Count 3')); expect(s, contains('/MediaBox [0 0 595.28 841.89]')); expect(f.path, endsWith('Buku-Bali.pdf')); expect(s, contains('q 595.28 0 0'));
    final j = (await pdfBuku(bukuUtuh('b1')!, titik: 40, jilid: 1))!, y = periksaPdf(await j.readAsBytes()); expect(y, contains('q 566.93 0 0')); expect(y, contains('28.35')); final salinan = Platform.environment['SIMPAN']; if (salinan != null) await j.copy('$salinan/uji.pdf');
    expect(await pdfBuku(bukuUtuh('b1')!, titik: 40, batal: () => true), null); expect(lebarCetak(0, 300), 2480); expect(lebarCetak(1, 300), 3508); expect(lebarCetak(3, 300), 1748);
  });
  test('lembar stiker muat di A4 dan mengulang sampai penuh', () async {
    await siap(); expect(muatStiker(3), (5, 8)); expect(muatStiker(4.5), (3, 5)); expect(muatStiker(6), (3, 4)); final S = stikerBuku(bukuUtuh('b1')!); expect(S.map((x) => x['j']).toSet(), containsAll(['stiker', 'cap', 'label'])); final L = lembarStiker(S.take(2).toList(), 4.5); expect(L, hasLength(1)); final it = L.single.ld('item'); expect(it.where((x) => x['j'] != 'potonggaris'), hasLength(15)); for (final x in it) { expect(x.n('x') - x.n('w') / 2, greaterThan(4)); expect(x.n('x') + x.n('w') / 2, lessThan(96)); expect(x.n('y') + x.n('h') / 2, lessThan(137)); }
    expect(lembarStiker([for (var i = 0; i < 17; i++) S.first], 4.5, penuh: false), hasLength(2)); expect(lembarStiker(const [], 3), isEmpty);
  });
  test('bunyi kertas jatuh tepat saat halaman dibalik', () async {
    TestWidgetsFlutterBinding.ensureInitialized(); final w = (await rootBundle.load('assets/bunyi/kertas.wav')).buffer.asUint8List(), r = susunBunyi(w, 4, 1400, 600), d = ByteData.sublistView(r), laju = d.getUint32(24, Endian.little); expect(latin1.decode(r.sublist(0, 4)), 'RIFF'); expect(d.getUint32(40, Endian.little), r.length - 44); double keras(int dari, int sampai) { var n = 0, s = 0.0; for (var k = dari * laju ~/ 1000; k < sampai * laju ~/ 1000; k++) { s += d.getInt16(44 + k * 2, Endian.little).abs(); n++; } return s / n; }
    expect(keras(200, 1300), 0); expect(keras(1500, 1900), greaterThan(50)); expect(keras(2300, 3300), 0); expect(keras(3500, 3900), greaterThan(50)); expect((r.length - 44) / 2 / laju * 1000, closeTo(lamaVideo(4, 'cepat') - 120, 5));
  });
  testWidgets('membuat PDF ringan lalu siap dibagikan', (t) async { await buka(t, 'pdf'); expect(find.textContaining('3 halaman, A4 tegak'), findsOneWidget); expect(find.textContaining('Kartu gosok dicetak terbuka'), findsOneWidget); await t.tap(find.text('Untuk dikirim')); await t.pumpAndSettle(); await t.tap(find.text('Buat PDF')); await sampai(t, find.text('Bagikan PDF')); expect(find.text('Lihat'), findsOneWidget); await t.tap(find.text('Untuk dicetak')); await t.pumpAndSettle(); expect(find.text('Buat PDF'), findsOneWidget); await beres(t); });
  testWidgets('halaman pilihan disimpan ke galeri', (t) async { asli['keGaleri'] = (_) => true; await buka(t, 'gambar'); expect(find.text('Semua halaman'), findsOneWidget); await t.tap(find.bySemanticsLabel('Halaman 2')); await t.pumpAndSettle(); expect(find.text('2 halaman dipilih'), findsOneWidget); await t.tap(find.text('Simpan')); await sampai(t, find.textContaining('2 gambar tersimpan')); expect(panggilan.where((p) => p.method == 'keGaleri').length, 2); expect(folderSementara, isNotNull); await beres(t); });
  testWidgets('video buku mengirim halaman, jilid, musik, dan bunyi kertas', (t) async {
    Map<Object?, Object?>? a; asli['buatVideo'] = (x) { a = x as Map; File(a!['ke']! as String).writeAsStringSync('mp4'); return true; }; await buka(t, 'video'); expect(find.text('Buat video, 8 detik'), findsOneWidget); await t.tap(find.text('Cepat')); await t.pumpAndSettle(); await t.tap(find.textContaining('Buat video')); for (var i = 0; i < 60 && a == null; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40))); await t.pump(const Duration(milliseconds: 60)); } final b = a!['buku']! as Map; expect(b['hal'], hasLength(3)); expect(b['tiap'], 1400); expect(a!['lebar'], 1080); expect(File(a!['bunyi']! as String).existsSync(), true); final g = await t.runAsync(() async => ukuranGambar(File((b['hal'] as List).first as String))); expect(g!.width, lessThanOrEqualTo(951)); expect(g.height, lessThanOrEqualTo(1614)); await beres(t);
  });
  for (final (b, skala) in suasana) { testWidgets('layar hasil rapi, ${b.name}', (t) async { for (final x in ['pdf', 'gambar', 'video', 'stiker']) { await buka(t, x, b: b, skala: skala); expect(t.takeException(), null, reason: x); await geser(t, n: 2); expect(t.takeException(), null, reason: x); } await beres(t); }); }
}
