import 'dart:convert';
import 'dart:io';

import 'package:danish/asli.dart';
import 'package:danish/cadangan.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/kenangan.dart';
import 'package:danish/kunci.dart';
import 'package:danish/main.dart';
import 'package:danish/notif.dart';
import 'package:danish/uang.dart';
import 'package:danish/video.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late Directory kerja;
Doc tx(num j, String kat, String tgl) => {'k': 'tx', 'tipe': 'keluar', 'jml': j, 'kat': kat, 'tgl': tgl, 'cat': ''};
/// Meniru folder pilihan pengguna dengan folder biasa.
void tiruFolder(Directory akar, {bool rusak = false}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(Asli.kanal, (c) async {
    if (rusak) throw PlatformException(code: 'asli'); final a = c.arguments is Map ? c.arguments as Map : {}, d = Directory(p.join(akar.path, '${a['sub'] ?? ''}'));
    switch (c.method) {
      case 'daftar': return d.existsSync() ? {for (final f in d.listSync().whereType<File>()) p.basename(f.path): f.lengthSync()} : <String, int>{};
      case 'simpan': d.createSync(recursive: true); for (final e in (a['berkas'] as Map).entries) { File('${e.value}').copySync(p.join(d.path, '${e.key}')); } return null;
      case 'ambil': return [for (final e in (a['berkas'] as Map).entries) if (File(p.join(d.path, '${e.key}')).existsSync()) () { File(p.join(d.path, '${e.key}')).copySync('${e.value}'); return '${e.key}'; }()];
      case 'hapus': for (final n in a['nama'] as List) { File(p.join(d.path, '$n')).deleteSync(); } return null;
    }
    return null;
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized(); sqfliteFfiInit(); kerja = await Directory.systemTemp.createTemp('danish_uji2');
    for (final (f, n) in [('Gabarito', 'Gabarito-Bold'), ('Figtree', 'Figtree-Regular')]) { await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$n.ttf'))).load(); }
    await db.buka(db: await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(version: 1, onCreate: Gudang.buat)), dir: Directory('${kerja.path}/data'));
  });
  setUp(() async { Kunci.terkunci.value = false; await db.buang([...db.docs.keys]); });
  tearDownAll(() async { try { await kerja.delete(recursive: true); } on FileSystemException { /* masih dipakai SQLite */ } });

  test('batas belanja', () {
    final b = cekBatas({'Hiburan': 100000, 'Belanja rumah': 200000, 'Liburan': 0}, [tx(90000, 'Hiburan', '2026-12-01'), tx(20000, 'Hiburan', '2026-12-31'), tx(500000, 'Hiburan', '2026-11-30'), {...tx(1, 'Hiburan', '2026-12-02'), 'tipe': 'masuk'}], '2026-12');
    expect(b.length, 2); expect(b.first.kat, 'Hiburan'); expect(b.first.pakai, 110000); expect(kataBatas(110000, 100000), 'Lewat Rp10.000 dari batas Rp100.000'); expect(b.last.f, 0);
  });
  test('rutin: tanggal 31, susulan, dan tidak ganda', () async {
    final r = prosesRutin({'id': 'g', 'tipe': 'masuk', 'nama': 'Gaji', 'jml': 5, 'kat': 'Gaji', 'siklus': 'bulan', 'tgl': '2027-01-31', 'hari': 31}, '2027-03-31');
    expect([for (final t in r.tx.values) t['tgl']], ['2027-01-31', '2027-02-28', '2027-03-31']); expect(r.rutin['tgl'], '2027-04-30');
    expect(prosesRutin({'id': 'g', 'siklus': 'minggu', 'tgl': '2027-01-02'}, '2027-01-01').tx, isEmpty);
    final g = {'k': 'rutin', 'tipe': 'masuk', 'nama': 'Gaji', 'jml': 5, 'kat': 'Gaji', 'siklus': 'bulan', 'tgl': '2026-12-25', 'hari': 25};
    await db.put(g, 'g'); expect(await jalankanRutin('2026-12-28'), 1); expect(await jalankanRutin('2026-12-28'), 0);
    // cadangan lama dipulihkan: jadwal mundur, transaksi yang sudah diubah tetap aman
    await db.put({...db.tx.single, 'jml': 7}); await db.put(g, 'g'); expect(await jalankanRutin('2026-12-28'), 0); expect(db.tx.single['jml'], 7); expect(db.docs['g']!['tgl'], '2027-01-25');
  });
  test('folder cadangan: salin bertahap, simpan 10, pulihkan', () async {
    final f = Directory('${kerja.path}/folder')..createSync(), t = Directory('${kerja.path}/t')..createSync(); tiruFolder(f);
    expect(await FolderCadangan.cadangkan(tmp: t), false);
    await db.setelLokal({'folder': 'x', 'pin': 'rahasia'}); expect(await FolderCadangan.cadangkan(tmp: t), false, reason: 'kosong tidak dicadangkan');
    await db.putBanyak({'a': tx(1, 'Hiburan', hariIni), for (var i = 0; i < 25; i++) 'p$i': {'k': 'photo', 'a': 'p$i.jpg', 'waktu': '2026-12-20T10:00:00'}});
    for (var i = 0; i < 25; i++) { db.besar(db.docs['p$i']!).writeAsStringSync('foto$i'); db.kecil({'id': 'p$i'}).writeAsStringSync('k$i'); } File('${db.dasar.path}/buku/strip_1.jpg').writeAsStringSync('strip'); await db.put({'k': 'strip', 'file': 'strip_1.jpg'}, 'st1');
    expect(await FolderCadangan.cadangkan(tmp: t), true); expect(Directory('${f.path}/foto').listSync().length, 25); expect(File('${f.path}/buku/strip_1.jpg').readAsStringSync(), 'strip'); expect(File('${f.path}/.nomedia').existsSync(), true); expect(await FolderCadangan.cadangkan(tmp: t), false, reason: 'sekali sehari');
    File('${f.path}/foto/p3.jpg').writeAsStringSync('f'); for (var i = 10; i < 25; i++) { File('${f.path}/danish-2026-01-$i-000000.json').writeAsStringSync('{}'); }
    expect(await FolderCadangan.cadangkan(paksa: true, tmp: t), true); expect(File('${f.path}/foto/p3.jpg').readAsStringSync(), 'foto3'); expect(f.listSync().where((x) => x.path.endsWith('.json')).length, 10);
    final isi = File(p.join(f.path, (await FolderCadangan.terbaru('x'))!)).readAsStringSync(); expect(isi.contains('rahasia'), false); expect((jsonDecode(isi)['docs'] as Map).containsKey('lokal'), false);
    await db.buang([...db.docs.keys]); for (final d in ['foto', 'kecil', 'buku']) { for (final x in Directory('${kerja.path}/data/$d').listSync()) { x.deleteSync(); } }
    final r = await FolderCadangan.pulih('x', tmp: Directory('${kerja.path}/pul')); expect((r.catatan, r.foto), (2, 25)); expect(db.besar(db.docs['p24']!).readAsStringSync(), 'foto24'); expect(db.kecil({'id': 'p0'}).readAsStringSync(), 'k0'); expect(File('${db.dasar.path}/buku/strip_1.jpg').readAsStringSync(), 'strip');
    tiruFolder(f, rusak: true); await db.setelLokal({'folder': 'x'}); expect(await FolderCadangan.cadangkan(paksa: true, tmp: t), false); expect(db.lokal['folderGalat'], true);
  });
  test('PIN: acak, salah berkali-kali, waktu tinggal', () async {
    tiruFolder(kerja); await Kunci.pasang('483920'); expect(jsonEncode(db.lokal).contains('483920'), false); expect(await Kunci.cocok('483920'), true); for (var i = 0; i < 5; i++) { expect(await Kunci.cocok('111111'), false); }
    expect(Kunci.sisaTunggu, greaterThan(25)); expect(await Kunci.cocok('483920'), false, reason: 'harus menunggu'); await db.setelLokal({'tunggu': 0}); expect(await Kunci.cocok('483920'), true); expect(db.lokal['salah'], 0);
    final n = DateTime.now(); Kunci.pergi(); Kunci.kembali(n.add(const Duration(seconds: 10))); expect(Kunci.terkunci.value, false); Kunci.pergi(); Kunci.kembali(n.add(const Duration(minutes: 1))); expect(Kunci.terkunci.value, true); await Kunci.lepas(); expect(Kunci.aktif, false);
  });
  test('pengingat cadangan bulanan', () async {
    final k = DateTime(2026, 12, 28, 8); expect(Notif.susun(k), isEmpty); await db.put(tx(1, 'Hiburan', '2026-12-01')); await db.setel({'cadangan': '2026-10-01'});
    final n = Notif.susun(k); expect(n.length, 3); expect(n.first.w, DateTime(2026, 12, 30, 10)); await db.setel({'ingatCadang': false}); expect(Notif.susun(k), isEmpty);
  });
  test('susunan klip video', () {
    final f = [for (final (k, t) in [('Kuta', '2026-12-20'), ('Kuta', '2026-12-20'), ('Ubud', '2026-12-21'), ('Ubud', '2026-12-22')]) {'kota': k, 'waktu': '${t}T10:00:00', 'video': k == 'Ubud', 'dur': 60000}];
    final r = susunKlip(f, 'Bali', (_) => 'x'); expect([for (final x in r) x['judul']], ['Bali', '', 'Ubud', '']); expect(r[1]['ket'], ''); expect(r[3]['ket'], 'Selasa, 22 Desember'); expect(r[2]['ms'], 6000); expect(r[0]['ms'], 3000); expect(lama(61000), '1:01');
  });

  Future<void> buka(WidgetTester t, {Brightness b = Brightness.light, double skala = 1}) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3); t.view.devicePixelRatio = 3; t.platformDispatcher.platformBrightnessTestValue = b; t.platformDispatcher.textScaleFactorTestValue = skala; t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true); addTearDown(() { t.view.reset(); t.platformDispatcher.clearAllTestValues(); });
    await t.pumpWidget(Harikita(siap: Future.value())); await t.pump(const Duration(seconds: 1)); await t.pump(const Duration(seconds: 1));
  }
  testWidgets('layar yang sedang terbuka ikut berubah', (t) async {
    tiruFolder(kerja); await buka(t); await t.tap(find.text('Uang')); await t.pump(const Duration(seconds: 1));
    for (final (tab, isi, cari) in [('transaksi', tx(77000, 'Hiburan', hariIni), 'Rp77.000'), ('rutin', {'k': 'rutin', 'tipe': 'masuk', 'nama': 'Gaji', 'jml': 5, 'siklus': 'bulan', 'tgl': '2099-01-01'}, 'Gaji'), ('tagihan', {'k': 'bill', 'nama': 'Air', 'jml': 5, 'hari': 3}, 'Air'), ('langganan', {'k': 'sub', 'nama': 'Vidio', 'jml': 5, 'siklus': 'bulan', 'tgl': '2099-01-01'}, 'Vidio'), ('utang', {'k': 'debt', 'arah': 'dia', 'orang': 'Sari', 'jml': 5, 'bayar': 0, 'tgl': hariIni}, 'Sari'), ('tabungan', {'k': 'goal', 'nama': 'Rumah', 'target': 10, 'kini': 1}, 'Rumah')]) {
      tabAktif.value = tab; await t.pump(); await t.pump(const Duration(seconds: 1)); expect(find.textContaining(cari), findsNothing, reason: tab); await t.runAsync(() => db.put(isi)); await t.pump(); await t.pump(const Duration(seconds: 1)); expect(find.textContaining(cari), findsWidgets, reason: tab);
    }
    await t.runAsync(() => db.put({'k': 'trip', 'nama': 'Lombok 2099', 'tujuan': '', 'mulai': '2099-01-01', 'akhir': '2099-01-02'}, 't')); await t.tap(find.text('Liburan').last); await t.pump(const Duration(seconds: 1)); await t.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, -250)); await t.pump(const Duration(seconds: 1)); expect(find.textContaining('Lombok 2099'), findsWidgets);
    await t.runAsync(() => db.put({...db.docs['t']!, 'nama': 'Flores 2099'}, 't')); await t.pump(const Duration(seconds: 1)); expect(find.textContaining('Flores 2099'), findsWidgets);
  });
  testWidgets('sakelar PIN mengikuti keadaan', (t) async { tiruFolder(kerja); await t.pumpWidget(const MaterialApp(home: Scaffold(body: PanelKunci()))); expect(t.widget<SwitchListTile>(find.byType(SwitchListTile)).value, false); await t.runAsync(() => Kunci.pasang('483920')); await t.pump(); expect(t.widget<SwitchListTile>(find.byType(SwitchListTile).first).value, true); });
  testWidgets('layar kunci menutup isi dan terbuka dengan PIN', (t) async {
    tiruFolder(kerja); await t.runAsync(() => Kunci.pasang('483920')); await buka(t, skala: 1.3); Kunci.terkunci.value = true; await t.pump(const Duration(seconds: 1)); expect(find.text('Masukkan PIN'), findsOneWidget); expect(t.takeException(), null); expect(find.text('Beranda'), findsOneWidget); expect(find.text('Beranda').hitTestable(), findsNothing);
    Future<void> pin(String x) async { for (final a in x.split('')) { await t.tap(find.text(a).hitTestable().last); await t.pump(const Duration(milliseconds: 100)); } await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300))); await t.pump(const Duration(seconds: 1)); }
    await pin('111222'); expect(find.text('PIN salah.'), findsOneWidget); await pin('483920'); expect(find.text('Masukkan PIN'), findsNothing);
  });
  for (final (b, s) in [(Brightness.light, 1.0), (Brightness.dark, 1.3)]) {
    testWidgets('layar baru muat di HP kecil $b $s', (t) async {
      tiruFolder(kerja); final ym = hariIni.substring(0, 7);
      await t.runAsync(() => db.putBanyak({'x': tx(95000, 'Belanja pribadi', '$ym-01'), 'batas': {'k': 'batas', 'isi': {'Belanja pribadi': 90000}}, 'r': {'k': 'rutin', 'tipe': 'masuk', 'nama': 'Gaji dengan nama yang cukup panjang', 'jml': 125000000, 'kat': 'Gaji', 'siklus': 'bulan', 'tgl': '2099-01-25', 'hari': 25}, 'lokal': {'k': 'lokal', 'mulai': '2026-01-01', 'folder': 'x', 'folderNama': 'Documents', 'folderTgl': hariIni, 'pin': 'x'}}));
      await buka(t, b: b, skala: s); expect(find.text('Waktunya mencadangkan'), findsOneWidget); expect(find.textContaining('Lewat Rp5.000'), findsOneWidget); tabAktif.value = 'rutin'; await t.tap(find.text('Uang')); await t.pump(const Duration(seconds: 1)); expect(find.textContaining('Gaji dengan'), findsOneWidget); expect(t.takeException(), null);
      Future<void> layar(Widget w) async { await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(brightness: b), home: w)); await t.pump(const Duration(seconds: 1)); for (var i = 0; i < 3; i++) { await t.drag(find.byType(Scrollable).last, const Offset(0, -400), warnIfMissed: false); await t.pump(const Duration(milliseconds: 300)); } expect(t.takeException(), null); }
      await layar(const HalamanSetelan()); final f = [{'id': 'a', 'k': 'photo', 'a': 'a.jpg', 'waktu': '2026-12-20T10:00:00', 'kota': 'Kuta'}, {'id': 'b', 'k': 'photo', 'a': 'b.mp4', 'video': true, 'dur': 5000, 'waktu': '2026-12-20T11:00:00', 'kota': 'Kuta'}];
      await layar(HalamanVideo(f, 'Bali')); await layar(HalamanPin((_) => BuatPin(() {}))); await t.pumpWidget(MaterialApp(home: Kenangan(f, 'Bali dan Lombok'))); await t.pump(const Duration(seconds: 1)); expect(find.byTooltip('Musik'), findsOneWidget); await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 2));
    });
  }
}
