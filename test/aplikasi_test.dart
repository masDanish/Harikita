import 'dart:convert';
import 'dart:io';

import 'package:danish/cadangan.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/kenangan.dart';
import 'package:danish/liburan.dart';
import 'package:danish/main.dart';
import 'package:danish/notif.dart';
import 'package:danish/tema.dart';
import 'package:danish/uang.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
late Directory kerja;
Doc foto(int i, String trip, {String w = '2026-12-20', double lat = -8.72, double lon = 115.17, String kota = 'Kuta'}) => {'k': 'photo', 'a': 'p$i.jpg', 'waktu': '${w}T${p2(i ~/ 60 % 24)}:${p2(i % 60)}:00', 'aset': 'a$i', 'gps': true, 'lat': lat, 'lon': lon, 'kota': kota, 'tempat': '', 'negara': 'Indonesia', 'ket': '', 'trip': trip};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized(); sqfliteFfiInit(); kerja = await Directory.systemTemp.createTemp('danish_uji');
    for (final (f, n) in [('Gabarito', 'Gabarito-Bold'), ('Figtree', 'Figtree-Regular')]) { await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$n.ttf'))).load(); }
    await db.buka(db: await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(version: 1, onCreate: Gudang.buat)), dir: Directory('${kerja.path}/data'));
  });
  setUp(() async { await db.buang([...db.docs.keys]); });
  tearDownAll(() async { try { await kerja.delete(recursive: true); } on FileSystemException { /* masih dipakai SQLite */ } });

  Future<void> isiContoh({int n = 6}) async {
    await db.putBanyak({
      'gaji': {'k': 'tx', 'tipe': 'masuk', 'jml': 8500000, 'kat': 'Gaji', 'tgl': hariIni, 'cat': 'Gaji bulan ini dengan catatan yang cukup panjang sekali'}, 'mkn': {'k': 'tx', 'tipe': 'keluar', 'jml': 45000, 'kat': 'Makan & minum', 'tgl': hariIni, 'cat': '', 'trip': 't1'},
      'b1': {'k': 'bill', 'nama': 'Listrik PLN', 'jml': 350000, 'hari': tg(hariIni).day, 'kat': 'Tagihan'}, 's1': {'k': 'sub', 'nama': 'Netflix', 'jml': 186000, 'siklus': 'bulan', 'tgl': hariIni, 'hari': 27}, 'd1': {'k': 'debt', 'arah': 'saya', 'orang': 'Budi', 'jml': 500000, 'bayar': 100000, 'tgl': hariIni, 'tempo': hariIni, 'cat': 'Pinjam'}, 'd2': {'k': 'debt', 'arah': 'dia', 'orang': 'Sari', 'jml': 75000, 'bayar': 0, 'tgl': hariIni, 'tempo': '', 'cat': ''},
      'g1': {'k': 'goal', 'nama': 'Dana darurat', 'target': 10000000, 'kini': 2500000, 'tenggat': '2099-12-31'}, 'p1': {'k': 'split', 'nama': 'Makan malam', 'tgl': hariIni, 'orang': ['Saya', 'Budi'], 'pembayar': 0, 'pajak': 10, 'layanan': 0, 'diskon': 0, 'item': [{'nama': 'Sate', 'jml': 60000, 'oleh': <int>[]}]},
      't1': {'k': 'trip', 'nama': 'Liburan akhir tahun di Bali dan Lombok', 'tujuan': 'Bali', 'mulai': '2026-12-20', 'akhir': '2026-12-25', 'anggaran': 5000000, 'bawa': [{'t': 'KTP', 'ok': true}, {'t': 'Handuk', 'ok': false}], 'rencana': [{'id': 'r', 'tgl': '2026-12-21', 'jam': '09:00', 'teks': 'Snorkeling', 'cat': ''}]},
      'f1': {'k': 'film', 'judul': 'Petualangan Sherina', 'jenis': 'Film', 'di': 'Netflix', 'status': 'ingin', 'nilai': 0, 'cat': ''},
      for (var i = 0; i < n; i++) 'p_$i': foto(i, 't1', w: i.isEven ? '2026-12-20' : '2026-12-22', lat: i.isEven ? -8.72 : -8.9, lon: i.isEven ? 115.17 : 116.3, kota: i.isEven ? 'Kuta' : 'Mandalika'),
    });
  }

  test('ribuan foto: simpan, baca ulang, cadangkan, pulihkan', () async {
    final d = Directory('${kerja.path}/x'), dbf = '${kerja.path}/x.db'; final g = Gudang(); Future<Database> op() => databaseFactoryFfi.openDatabase(dbf, options: OpenDatabaseOptions(version: 1, onCreate: Gudang.buat));
    await g.buka(db: await op(), dir: d); await g.putBanyak({for (var i = 0; i < 3000; i++) 'p_$i': foto(i, 't1')}); final h = Gudang(); await h.buka(db: await op(), dir: d); expect(h.foto('t1').length, 3000);
    await isiContoh(n: 300); for (var i = 0; i < 300; i++) { final f = db.get('p_$i')!; db.besar(f).writeAsBytesSync(base64Decode(png)); db.kecil(f).writeAsBytesSync(base64Decode(png)); }
    final z = await buatCadangan(Directory('${kerja.path}/cad')); final jml = db.docs.length; await db.buangFoto(db.foto()); await db.kosongkanSampah(); await db.buang([...db.docs.keys]); expect(Directory('${kerja.path}/data/foto').listSync(), isEmpty);
    final r = await pulihkan(z, Directory('${kerja.path}/pul')); expect(r.foto, 300); expect(db.docs.length, jml); expect(db.besar(db.get('p_7')!).lengthSync(), base64Decode(png).length);
    final palsu = File('${kerja.path}/palsu.zip')..writeAsBytesSync([80, 75, 5, 6, ...List.filled(18, 0)]); await expectLater(pulihkan(palsu, Directory('${kerja.path}/pul2')), throwsA(anything));
  }, timeout: const Timeout(Duration(minutes: 8)));
  test('membuka data memberi tahu tampilan', () async { final g = Gudang(); var n = 0; g.addListener(() => n++); await g.buka(db: await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(version: 1, singleInstance: false, onCreate: Gudang.buat)), dir: Directory('${kerja.path}/y')); expect(n, 1); });
  test('hapus foto bisa diurungkan', () async { await isiContoh(); final f = db.foto('t1'); db.besar(f.first).writeAsBytesSync([1]); await db.buangFoto([f.first]); expect(db.foto('t1').length, 5); await db.urungFoto([f.first]); await db.kosongkanSampah(); expect(db.foto('t1').length, 6); expect(db.besar(f.first).existsSync(), true); });
  test('kenangan memilih merata dan membawa favorit', () { final f = [for (var i = 0; i < 1000; i++) {'id': '$i', 'suka': i == 777}]; final k = pilihKenangan(f); expect(k.length, lessThanOrEqualTo(80)); expect(k.any((x) => x['id'] == '777'), true); expect(k.length, greaterThan(70)); });
  test('pengingat terjadwal', () async { await isiContoh(); final d = tg(hariIni); final n = Notif.susun(DateTime(d.year, d.month, d.day, 7)); expect(n.any((x) => x.j == 'Listrik PLN' && x.i.contains('hari ini')), true); expect(n.any((x) => x.j == 'Utang ke Budi'), true); expect(n.every((x) => x.w.isAfter(DateTime(d.year, d.month, d.day, 7))), true); });

  Future<void> buka(WidgetTester t, {Brightness b = Brightness.light, double skala = 1}) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3); t.view.devicePixelRatio = 3; t.platformDispatcher.platformBrightnessTestValue = b; t.platformDispatcher.textScaleFactorTestValue = skala; t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true); addTearDown(() { t.view.reset(); t.platformDispatcher.clearAllTestValues(); });
    await t.pumpWidget(Harikita(siap: Future.value())); await t.pump(const Duration(seconds: 1)); await t.pump(const Duration(seconds: 1));
  }
  Future<void> geser(WidgetTester t) async { for (var i = 0; i < 6; i++) { await t.drag(find.byType(Scrollable).hitTestable().last, const Offset(0, -500), warnIfMissed: false); await t.pump(const Duration(milliseconds: 400)); } }
  for (final (b, s) in [(Brightness.light, 1.0), (Brightness.dark, 1.3)]) {
    testWidgets('semua layar muat di HP kecil $b skala $s', (t) async {
      await t.runAsync(isiContoh); await buka(t, b: b, skala: s); expect(find.text(tglHari(hariIni)), findsOneWidget); await geser(t);
      await t.tap(find.text('Uang')); await t.pump(const Duration(seconds: 1));
      for (final k in tabUang.keys) { tabAktif.value = k; await t.pump(); await t.pump(const Duration(seconds: 1)); expect(t.takeException(), null, reason: k); await geser(t); expect(t.takeException(), null, reason: k); }
      tabAktif.value = 'transaksi'; await t.tap(find.text('Liburan').last); await t.pump(const Duration(seconds: 1)); expect(find.text('Mandalika'), findsWidgets); await geser(t);
      await t.tap(find.text('Jadwal').last); await t.pump(const Duration(seconds: 1)); await geser(t);
    });
    testWidgets('halaman liburan $b', (t) async {
      await t.runAsync(isiContoh); await buka(t, b: b, skala: s); await t.tap(find.text('Liburan').last); await t.pump(const Duration(seconds: 1)); await t.scrollUntilVisible(find.byType(KartuTrip).first, 200, scrollable: find.byType(Scrollable).hitTestable().first); await t.ensureVisible(find.byType(KartuTrip).first); await t.pump(const Duration(seconds: 1)); await t.tap(find.byType(KartuTrip).first); await t.pump(); await t.pump(const Duration(seconds: 1));
      expect(find.text('Putar'), findsOneWidget); expect(find.text('Hari ke-1'), findsWidgets); await t.drag(find.byType(CustomScrollView), const Offset(0, -330)); await t.pump(const Duration(seconds: 1));
      Finder bagian(String x) => find.descendant(of: find.byWidgetPredicate((w) => w is DeretTab), matching: find.text(x)); Future<void> ke(String x) async { await t.ensureVisible(bagian(x)); await t.pump(const Duration(milliseconds: 400)); await t.tap(bagian(x)); await t.pump(); await t.pump(const Duration(seconds: 1)); expect(t.takeException(), null, reason: x); }
      for (final x in ['Berkas', 'Rencana', 'Bawaan', 'Biaya']) { await ke(x); }
      expect(find.textContaining('Rp45.000 dari'), findsOneWidget);
      await ke('Foto'); await t.drag(find.byType(CustomScrollView), const Offset(0, -350)); await t.pump(const Duration(seconds: 1));
      await t.longPress(find.byType(KotakFoto).hitTestable().first); await t.pump(const Duration(milliseconds: 400)); expect(find.text('1 dipilih'), findsOneWidget); await t.tap(find.text('Semua').hitTestable().last); await t.pump(const Duration(milliseconds: 400)); expect(find.text('6 dipilih'), findsOneWidget);
    });
  }
  testWidgets('catat transaksi lewat formulir', (t) async {
    await buka(t); await t.tap(find.byIcon(Icons.add_rounded).last); await t.pumpAndSettle(); await t.tap(find.text('Uang keluar')); await t.pumpAndSettle();
    await t.tap(find.text('Simpan')); await t.pump(); expect(find.text('Jumlah belum diisi.'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('f-jml')), '25000'); expect(find.text('25.000'), findsOneWidget); await t.runAsync(() async { await t.tap(find.text('Simpan')); await Future<void>.delayed(const Duration(milliseconds: 100)); }); await t.pumpAndSettle(); expect(db.tx.single['jml'], 25000); await t.pump(const Duration(seconds: 7));
  });
  testWidgets('kosong pun rapi', (t) async { await buka(t, skala: 1.3); await geser(t); await t.tap(find.text('Liburan').last); await t.pump(const Duration(seconds: 1)); await geser(t); for (final k in tabUang.keys) { tabAktif.value = k; } await t.tap(find.text('Uang')); await t.pump(const Duration(seconds: 1)); expect(t.takeException(), null); });
}
