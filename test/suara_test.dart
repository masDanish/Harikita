import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/kurs.dart';
import 'package:danish/suara.dart';
import 'package:danish/tema.dart';
import 'package:danish/uang.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

const _jawab = '{"result":"success","time_last_update_unix":1782604801,"base_code":"USD","rates":{"USD":1,"IDR":16250,"SGD":1.25,"JPY":156.25,"MYR":0}}';
Widget _tombol(Future<void> Function(BuildContext) f) => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), debugShowCheckedModeBanner: false, home: Scaffold(body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => f(c), child: const Text('mulai'))))));
Future<void> _dompet() => db.putBanyak({'t': {'k': 'dompet', 'nama': 'Dompet saku', 'jenis': 'tunai', 'awal': 300000, 'sejak': '2020-01-01T00:00:00'}, 'g': {'k': 'dompet', 'nama': 'GoPay', 'jenis': 'ewallet', 'awal': 200000, 'sejak': '2020-01-01T00:00:00'}});

void main() {
  siapkan('danish_suara');
  setUp(() => Kurs.unduh = () async => _jawab);

  test('membaca dan menulis kurs', () {
    final k = bacaKurs(_jawab)!; expect((k['USD'], k['SGD'], k['JPY']), (16250, 13000, 104)); expect(k.containsKey('MYR'), false); expect(bacaKurs('{"result":"error"}'), null); expect(bacaKurs('<html>'), null);
    expect([angkaAsing(12.5), angkaAsing(1250), angkaAsing(0.999), angkaAsing(7.05)], ['12,50', '1.250', '1', '7,05']); expect([angkaKurs(16250.4), angkaKurs(104.27), angkaKurs(.6512)], ['16.250', '104,27', '0,6512']); expect([bacaKursKetik('16.250'), bacaKursKetik('104,27'), bacaKursKetik('0.65'), bacaKursKetik('')], [16250, 104.27, .65, 0]);
  });

  testWidgets('satu ucapan mengisi formulir', (t) async {
    layar(t); await t.runAsync(_dompet); asli['ucapkan'] = (_) => ['bensin pakai gopay', 'bensin 50 ribu pakai gopay kemarin']; await t.pumpWidget(_tombol(ucapkan)); await tekan(t, find.text('mulai')); expect(find.text('50.000'), findsOneWidget); expect(find.textContaining('kemarin'), findsOneWidget); await jepret(t, 'suara-satu');
    await simpan(t, find.text('Simpan')); final x = db.tx.single; expect((x['jml'], x['kat'], x['dompet'], hariKe(x.s('tgl'))), (50000, 'Transportasi', 'g', -1)); await habiskanPesan(t);
  });
  testWidgets('beberapa transaksi sekaligus diperiksa dulu', (t) async {
    layar(t); await t.runAsync(_dompet); asli['ucapkan'] = (_) => ['makan 25 ribu terus parkir dua ribu tunai']; await t.pumpWidget(_tombol(ucapkan)); await tekan(t, find.text('mulai')); expect(find.text('Simpan 2 transaksi'), findsOneWidget); await jepret(t, 'suara-banyak'); await simpan(t, find.text('Simpan 2 transaksi')); expect(db.tx.map((x) => x['jml']), unorderedEquals([25000, 2000])); await habiskanPesan(t);
  });
  testWidgets('tidak ada uang, dibatalkan, dan HP tanpa pendengar suara', (t) async {
    layar(t); await t.pumpWidget(_tombol(ucapkan)); asli['ucapkan'] = (_) => ['halo apa kabar']; await tekan(t, find.text('mulai')); expect(find.textContaining('tidak ada jumlah uangnya'), findsOneWidget); await habiskanPesan(t); asli['ucapkan'] = (_) => null; await tekan(t, find.text('mulai')); expect(find.byType(SnackBar), findsNothing);
    asli['ucapkan'] = (_) => throw PlatformException(code: 'buka'); await tekan(t, find.text('mulai')); expect(find.textContaining('belum punya pendengar suara'), findsOneWidget); await habiskanPesan(t);
  });
  testWidgets('belanja mata uang asing dihitung ke rupiah', (t) async {
    layar(t); await t.runAsync(() async { await _dompet(); await db.put({'k': 'trip', 'nama': 'Jepang', 'mulai': hariIni, 'akhir': hariIni, 'mata': 'JPY', 'bawa': <Doc>[], 'rencana': <Doc>[]}, 'jp'); });
    await t.pumpWidget(_tombol((c) => catat(c, awal: {'tipe': 'keluar'}))); await t.tap(find.text('mulai')); await tunggu(t); expect(find.text('JPY'), findsWidgets); await t.enterText(find.byKey(const ValueKey('asing')), '1200'); await t.pumpAndSettle(); expect(find.text('124.800'), findsOneWidget); await jepret(t, 'asing');
    await simpan(t, find.text('Simpan')); var x = db.tx.single; expect((x['jml'], x['trip'], x['kat']), (124800, 'jp', 'Liburan')); expect(x.m('asing'), {'m': 'JPY', 'n': 1200, 'kurs': 104.0}); expect(teksAsing(x), '1.200 JPY'); await habiskanPesan(t);
    // tagihan bank ternyata 126.000: kursnya ikut menyesuaikan
    await t.pumpWidget(_tombol((c) => catat(c, lama: db.tx.single))); await t.tap(find.text('mulai')); await tunggu(t); await t.enterText(find.byKey(const ValueKey('f-jml')), '126000'); await simpan(t, find.text('Simpan')); x = db.tx.single; expect((x['jml'], x.m('asing')['kurs']), (126000, 105)); await habiskanPesan(t);
  });
  testWidgets('tanpa internet kurs diisi sendiri', (t) async {
    layar(t); Kurs.unduh = () async => throw Exception('mati'); await t.pumpWidget(_tombol((c) => catat(c, awal: {'tipe': 'keluar'}, asing: true))); await t.tap(find.text('mulai')); await tunggu(t); expect(find.textContaining('Kurs belum bisa diambil'), findsOneWidget); await t.enterText(find.byKey(const ValueKey('kurs')), '16.000'); await t.enterText(find.byKey(const ValueKey('asing')), '12,5'); await t.pumpAndSettle(); expect(find.text('200.000'), findsOneWidget); await simpan(t, find.text('Simpan')); expect(db.tx.single['jml'], 200000); await habiskanPesan(t);
  });
}
