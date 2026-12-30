import 'dart:io';

import 'package:danish/bank.dart';
import 'package:danish/dompet.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/main.dart';
import 'package:danish/mutasi.dart';
import 'package:danish/ocr.dart';
import 'package:danish/periksa.dart' as periksa show siapkan;
import 'package:danish/periksa.dart' show simpanCalon;
import 'package:danish/tema.dart';
import 'package:danish/uang.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

const _bca = 'com.bca.mybca.omni.android', _gopay = 'com.gojek.gopay', _gojek = 'com.gojek.app';
Map<Object?, Object?> _n(String app, String judul, String isi, DateTime w) => {'app': app, 'judul': judul, 'isi': isi, 'w': w.millisecondsSinceEpoch};
Future<void> _dompet() => db.putBanyak({
  'b': {'k': 'dompet', 'nama': 'BCA', 'jenis': 'bank', 'awal': 2000000, 'sejak': '2020-01-01T00:00:00'}, 'g': {'k': 'dompet', 'nama': 'GoPay', 'jenis': 'ewallet', 'awal': 50000, 'sejak': '2020-01-01T00:00:00'},
  'lokal': {'k': 'lokal', 'tanpaDompet': true, 'notif': {_bca: 'b', _gopay: 'g', _gojek: 'g'}},
});
Widget _tombol(Future<void> Function(BuildContext) f) => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), debugShowCheckedModeBanner: false, home: Scaffold(body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => f(c), child: const Text('mulai'))))));

void main() {
  siapkan('danish_bank');
  Bank.keadaan.value = (ada: true, izin: true, aplikasi: const [_bca, _gopay]);

  test('notifikasi menjadi kotak masuk tanpa rangkap', () async {
    await _dompet(); final w = DateTime.now().subtract(const Duration(hours: 1));
    final L = [_n(_bca, 'myBCA', 'Transfer ke SITI AMINAH sebesar Rp150.000 berhasil', w), _n(_gopay, 'Pembayaran berhasil', 'Rp25.000 ke Kopi Kenangan', w), _n(_gojek, 'Pembayaran berhasil', 'Rp25.000 ke Kopi Kenangan', w.add(const Duration(seconds: 20))), _n(_bca, 'Promo akhir tahun', 'Diskon hingga Rp50.000 untuk kamu', w), _n('com.lain', 'Transfer', 'Transfer Rp90.000 berhasil', w)];
    expect(await Bank.masukkan(L), 0); final k = db.all('kotak'); expect(k.length, 2, reason: '$k'); expect(k.map((x) => (x['jml'], x['dompet'], x['tipe'])), [(150000, 'b', 'keluar'), (25000, 'g', 'keluar')]);
    await Bank.masukkan(L); expect(db.all('kotak').length, 2); expect(panggilan.where((c) => c.method == 'selesaiNotif').length, 2); expect(kataKotak(db.all('kotak')), '2 transaksi dari BCA dan GoPay');
  });

  test('catat langsung hanya untuk yang jelas', () async {
    await _dompet(); await db.setelLokal({'notifLangsung': true}); await db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 45000, 'kat': 'Makan & minum', 'tgl': hariIni, 'w': iso(DateTime.now()), 'dompet': 'b'});
    final w = DateTime.now().subtract(const Duration(minutes: 1)); expect(await Bank.masukkan([_n(_bca, 'myBCA', 'Pembayaran QRIS Rp32.000 ke Bakso Pak Kumis berhasil', w), _n(_bca, 'myBCA', 'Top up GoPay Rp100.000 berhasil', w), _n(_bca, 'myBCA', 'Pembayaran QRIS Rp45.000 di Warteg Bahari berhasil', w)]), 1);
    expect(db.tx.map((t) => t['jml']), unorderedEquals([45000, 32000])); final t = db.tx.firstWhere((t) => t['jml'] == 32000); expect((t['asal'], t['dompet'], t['kat']), ('notif', 'b', 'Makan & minum'));
    expect(db.all('kotak').single['ke'], 'GoPay');
  });

  test('isi e-wallet sendiri menjadi satu pindah dana, lalu tidak tercatat ulang', () async {
    await _dompet(); final w = DateTime.now().subtract(const Duration(hours: 2));
    await Bank.masukkan([_n(_bca, 'myBCA', 'Top up GoPay Rp101.000 berhasil', w), _n(_gopay, 'Top up berhasil', 'Saldo GoPay kamu bertambah Rp100.000 dari BCA', w.add(const Duration(minutes: 1)))]);
    final L = periksa.siapkan(calonKotak()); expect(L.length, 1); expect((L.first.tipe, L.first.dompet, L.first.ke, L.first.jml, L.first.biaya), ('pindah', 'b', 'g', 100000, 1000));
    await simpanCalon(L); expect(db.all('kotak'), isEmpty); expect((saldo['b'], saldo['g']), (1899000, 150000));
    await Bank.masukkan([_n(_gopay, 'Top up berhasil', 'Saldo GoPay kamu bertambah Rp100.000 dari BCA', w.add(const Duration(minutes: 1)))]); expect(periksa.siapkan(calonKotak()).single.ganda, true);
  });

  testWidgets('memeriksa kotak masuk: ubah kategori, buang sisanya, urungkan', (t) async {
    layar(t); await t.runAsync(_dompet); final w = DateTime.now().subtract(const Duration(minutes: 5));
    await t.runAsync(() => Bank.masukkan([_n(_bca, 'myBCA', 'Pembayaran QRIS Rp32.000 ke Toko Maju Jaya berhasil', w), _n(_bca, 'myBCA', 'Transfer ke BUDI Rp75.000 berhasil', w)]));
    await buka(t); expect(find.text('2 transaksi dari BCA'), findsOneWidget); await jepret(t, 'kotak-beranda'); await tekan(t, find.text('Periksa')); expect(find.text('Simpan 2 transaksi'), findsOneWidget); await jepret(t, 'kotak-periksa');
    final baris = find.ancestor(of: find.text('Toko Maju Jaya'), matching: find.byWidgetPredicate((w) => w is InkWell && w.onTap != null)).first; await tekan(t, find.descendant(of: baris, matching: find.byIcon(Icons.expand_more))); await tekan(t, find.text('Belanja rumah')); await tekan(t, find.bySemanticsLabel('Budi').first);
    await tekan(t, find.text('Simpan 1 transaksi')); expect(find.text('1 tidak dicentang'), findsOneWidget); await simpan(t, find.text('Buang'));
    expect(db.tx.single['kat'], 'Belanja rumah'); expect(db.all('kotak'), isEmpty); expect(db.docs['hafal']!.m('isi').values, ['Belanja rumah']); expect(find.text('1 transaksi tercatat'), findsOneWidget);
    await simpan(t, find.text('Urungkan')); expect(db.tx, isEmpty); expect(db.all('kotak').length, 2); await habiskanPesan(t);
  });

  testWidgets('impor mutasi CSV menyamakan saldo dan melewati yang sudah ada', (t) async {
    layar(t); await t.runAsync(_dompet); final f = File('${kerja.path}/mutasi.csv'), a = hariIni.substring(0, 4);
    await t.runAsync(() async { await db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 25000, 'kat': 'Makan & minum', 'tgl': '$a-01-03', 'w': '$a-01-03T12:00:00', 'cat': 'Kopi', 'dompet': 'b'}); await f.writeAsString('BCA\nTanggal,Keterangan,Cabang,Jumlah,,Saldo\n02/01/$a,SETORAN TUNAI,0000,"500,000.00",CR,"2,500,000.00"\n03/01/$a,QRIS KOPI KENANGAN,0000,"25,000.00",DB,"2,475,000.00"\n04/01/$a,KARTU DEBIT INDOMARET CIPETE,0000,"110,500.00",DB,"2,364,500.00"\n'); });
    await t.pumpWidget(_tombol((c) => imporMutasi(c, berkas: [f.path]))); await t.tap(find.text('mulai')); await tunggu(t, n: 14); expect(find.text('Periksa mutasi'), findsOneWidget); expect(find.textContaining('3 transaksi'), findsOneWidget); await jepret(t, 'mutasi'); await t.scrollUntilVisible(find.text('1 sudah tercatat'), 200, scrollable: find.byType(Scrollable).first); await tekan(t, find.text('1 sudah tercatat')); await jepret(t, 'mutasi-bawah');
    await simpan(t, find.text('Simpan 2 transaksi')); expect(db.tx.length, 3); expect(saldo['b'], 2364500); await habiskanPesan(t);
  });

  testWidgets('tangkapan layar riwayat dan bukti transfer', (t) async {
    layar(t); await t.runAsync(_dompet); final lama = bacaGambar; addTearDown(() => bacaGambar = lama); Sel s(String x, double kiri, double y) => (t: x, x: kiri, z: kiri + x.length * 9, y: y, h: 18.0);
    bacaGambar = (p) async => p.endsWith('bukti.jpg') ? [s('Transfer Berhasil', 20, 40), s('Penerima', 20, 90), s('SITI AMINAH', 20, 120), s('Total', 20, 170), s('Rp152.500', 260, 170)] : [if (!p.endsWith('3.png')) s('GoPay', 20, 10), s('20 Des 2026', 20, 40), s('Kopi Kenangan', 20, 80), s('-Rp25.000', 260, 80), s('10:15', 20, 100), s('Transfer dari Budi', 20, 140), s('+Rp50.000', 260, 140), s('11:20', 20, 160)];
    asli['ambilBagi'] = (_) => [{'path': 'x/bukti.jpg', 'mime': 'image/jpeg', 'nama': 'bukti.jpg'}]; await t.pumpWidget(_tombol(terimaBagi)); await tekan(t, find.text('mulai')); expect(find.text('Mau diapakan?'), findsOneWidget); await jepret(t, 'bagi'); await tekan(t, find.text('Catat struk atau bukti transfer')); expect(find.text('152.500'), findsOneWidget); expect(find.text('Siti Aminah'), findsOneWidget);
    await simpan(t, find.text('Simpan')); expect(db.tx.single['jml'], 152500); await habiskanPesan(t);
    asli['ambilBagi'] = (_) => [{'path': 'x/1.png', 'mime': 'image/png', 'nama': '1.png'}, {'path': 'x/2.png', 'mime': 'image/png', 'nama': '2.png'}]; await tekan(t, find.text('mulai')); await tekan(t, find.text('Baca riwayat transaksi')); expect(find.text('Simpan 2 transaksi'), findsOneWidget); await simpan(t, find.text('Simpan 2 transaksi')); expect(saldo['g'], 75000); await habiskanPesan(t);
    // nama e-wallet tidak tertulis di gambarnya: ditanyakan dulu
    asli['ambilBagi'] = (_) => [{'path': 'x/3.png', 'mime': 'image/png', 'nama': '3.png'}]; await tekan(t, find.text('mulai')); await tekan(t, find.text('Baca riwayat transaksi')); expect(find.text('Pilih dompetnya dulu'), findsOneWidget); await jepret(t, 'mutasi-pilih'); await tekan(t, find.text('Pilih dompetnya')); await t.tap(find.text('BCA').last); await t.pumpAndSettle(); expect(find.text('Simpan 2 transaksi'), findsOneWidget);
  });

  for (final (b, skala) in suasana) {
    testWidgets('halaman bank rapi (${b.name}, $skala)', (t) async {
      asli['pendengar'] = (_) => {'ada': true, 'izin': false, 'aplikasi': [_bca, 'id.dana']}; asli['ambilNotif'] = (_) => <Object?>[]; await t.runAsync(_dompet); await buka(t, b: b, skala: skala); tabAktif.value = 'dompet'; await tekan(t, find.text('Uang')); await jepret(t, 'bank-dompet-${b.name}'); await t.scrollUntilVisible(find.text('Hubungkan bank dan e-wallet'), 200, scrollable: find.byType(Scrollable).hitTestable().last); await tekan(t, find.text('Hubungkan bank dan e-wallet')); await tunggu(t); await jepret(t, 'bank-${b.name}'); await t.scrollUntilVisible(find.text('Satu langkah lagi'), 200, scrollable: find.byType(Scrollable).hitTestable().last); await geser(t); await jepret(t, 'bank-bawah-${b.name}');
      await t.scrollUntilVisible(find.widgetWithText(SwitchListTile, 'DANA'), -150, scrollable: find.byType(Scrollable).hitTestable().last); await tekan(t, find.widgetWithText(SwitchListTile, 'DANA')); await t.enterText(find.byType(TextField), '75000'); await simpan(t, find.text('Hubungkan')); expect(find.text('Izinkan membaca notifikasi'), findsOneWidget); await jepret(t, 'bank-izin-${b.name}'); await jepret(t, 'bank-izin2-${b.name}'); await tekan(t, find.text('Buka pengaturan')); expect(panggilan.map((c) => c.method), contains('bukaIzinNotif'));
      expect(semuaDompet.map((d) => d['nama']), contains('DANA')); expect((panggilan.lastWhere((c) => c.method == 'aturNotif').arguments as List).length, 4); tabAktif.value = 'transaksi';
    });
  }

  testWidgets('berkas kiriman menunggu sampai kunci terbuka', (t) async { asli['ambilAksi'] = (_) => null; await buka(t); expect(find.byType(Rangka), findsOneWidget); });
}
