import 'package:danish/dompet.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/tema.dart';
import 'package:danish/uang.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

void main() {
  siapkan('danish_dompet'); final lalu = geserTgl(hariIni, -3);
  Future<void> isi() => db.putBanyak({
    'b': {'k': 'dompet', 'nama': 'BCA', 'jenis': 'bank', 'awal': 2500000, 'sejak': '${lalu}T08:00:00'}, 'g': {'k': 'dompet', 'nama': 'GoPay', 'jenis': 'ewallet', 'awal': 150000, 'sejak': '${lalu}T08:00:00'}, 'n': {'k': 'dompet', 'nama': 'Tabungan nikah yang namanya panjang', 'jenis': 'tabungan', 'awal': 12000000, 'sejak': '${lalu}T08:00:00'},
    'x1': {'k': 'tx', 'tipe': 'keluar', 'jml': 40000, 'kat': 'Makan & minum', 'tgl': hariIni, 'w': '${hariIni}T07:00:00', 'cat': 'Sarapan', 'dompet': 'b'}, 'p1': {'k': 'pindah', 'dari': 'b', 'ke': 'g', 'jml': 100000, 'tgl': hariIni, 'w': '${hariIni}T07:30:00'}, 'set': {'k': 'x'}, 'setelan': {'k': 'set', 'gajian': 1},
  });
  for (final (b, s) in suasana) {
    testWidgets('dompet muat di HP kecil $b', (t) async {
      await buka(t, b: b, skala: s); expect(find.text('Berapa yang aman dibelanjakan?'), findsOneWidget); await t.runAsync(isi); await t.pumpAndSettle();
      expect(find.text('Aman dibelanjakan hari ini'), findsOneWidget); expect(find.text('BCA'), findsOneWidget); expect(find.text('Rp2.360.000'), findsOneWidget); await jepret(t, 'beranda_${b.name}'); await t.drag(find.byType(DeretDompet), const Offset(-400, 0)); await t.pumpAndSettle(); expect(t.takeException(), null);
      await tekan(t, find.text('Aman dibelanjakan hari ini')); expect(find.text('Dari mana angkanya'), findsOneWidget); expect(find.text('Rp2.610.000'), findsWidgets, reason: 'BCA dan GoPay, tanpa tabungan'); await jepret(t, 'aman_${b.name}'); expect(t.takeException(), null); await t.tapAt(const Offset(180, 20)); await t.pumpAndSettle();
      await t.tap(find.text('Uang')); await t.pumpAndSettle(); tabAktif.value = 'dompet'; await t.pumpAndSettle(); expect(find.text('Rp14.610.000'), findsOneWidget); await jepret(t, 'dompet_${b.name}'); await geser(t, n: 2); expect(t.takeException(), null);
      tabAktif.value = 'transaksi'; await t.pumpAndSettle(); await t.scrollUntilVisible(find.text('BCA ke GoPay'), 300, scrollable: find.byType(Scrollable).hitTestable().last); expect(t.takeException(), null);
    });
  }
  testWidgets('kartu dompet di Beranda mengikuti catatan baru', (t) async {
    Finder isi(String x) => find.descendant(of: find.byType(DeretDompet), matching: find.text(x));
    await t.runAsync(() => db.put({'k': 'dompet', 'nama': 'BCA', 'jenis': 'bank', 'awal': 1000000, 'sejak': '${hariIni}T00:00:00'}, 'd')); await buka(t); expect(isi('Rp1.000.000'), findsOneWidget);
    await t.runAsync(() => db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 100000, 'kat': 'Lainnya', 'tgl': hariIni, 'w': '${hariIni}T00:00:01', 'cat': '', 'dompet': 'd'})); await tunggu(t); expect(isi('Rp900.000'), findsOneWidget);
  });
  testWidgets('membuat dompet, mencatat, memindahkan, dan menyamakan saldo', (t) async {
    await buka(t); await tekan(t, find.text('Buat dompet').first); expect(find.text('Uang Anda ada di mana?'), findsOneWidget); await jepret(t, 'pilih_dompet'); for (final x in ['Uang tunai', 'BCA', 'GoPay']) { await tekan(t, find.widgetWithText(Cip, x)); } await tekan(t, find.text('Lanjut'));
    for (final (n, j) in [('Uang tunai', '200000'), ('BCA', '3000000'), ('GoPay', '50000')]) { await t.enterText(find.byKey(ValueKey('f-$n')), j); } await simpan(t, find.text('Selesai')); expect(semuaDompet.map((d) => d['nama']), ['Uang tunai', 'BCA', 'GoPay']); final id = {for (final d in semuaDompet) d.s('nama'): d.s('id')}; await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await t.tap(find.byIcon(Icons.add_rounded).last); await t.pumpAndSettle(); await tekan(t, find.text('Uang keluar')); await t.enterText(find.byKey(const ValueKey('f-jml')), '25000'); await tekan(t, find.textContaining('Uang tunai, ')); await t.tap(find.textContaining('BCA, ').last); await t.pumpAndSettle(); await simpan(t, find.text('Simpan')); expect(saldo[id['BCA']], 2975000); expect(db.tx.single['w'], isNotEmpty);
    await t.tap(find.byIcon(Icons.add_rounded).last); await t.pumpAndSettle(); await tekan(t, find.text('Pindah dana')); await t.enterText(find.byKey(const ValueKey('f-jml')), '100000'); await t.enterText(find.byKey(const ValueKey('f-biaya')), '1000'); expect(find.textContaining('BCA, '), findsOneWidget, reason: 'dompet terakhir dipakai'); await simpan(t, find.text('Simpan')); expect(saldo[id['BCA']], 2874000); expect(saldo[id['Uang tunai']], 300000); expect(find.text('Rp100.000 pindah ke Uang tunai'), findsOneWidget); expect(db.tx.where((x) => x['cat'] == 'Biaya admin').length, 1);
    final e = tester(t); Navigator.push(e, MaterialPageRoute<void>(builder: (_) => HalamanDompet(id['BCA']!))); await t.pumpAndSettle(); expect(find.text('Rp2.874.000'), findsOneWidget); expect(find.text('Ke Uang tunai'), findsOneWidget); await jepret(t, 'satu_dompet');
    await tekan(t, find.text('Samakan saldo')); await t.enterText(find.byKey(const ValueKey('f-awal')), '2800000'); await tekan(t, find.text('Samakan saja')); await t.tap(find.textContaining('Catat selisihnya').last); await t.pumpAndSettle(); await simpan(t, find.text('Simpan')); expect(saldo[id['BCA']], 2800000); expect(db.tx.singleWhere((x) => x['cat'] == 'Penyesuaian BCA')['jml'], 74000); expect(t.takeException(), null); await habiskanPesan(t);
  });
  testWidgets('tagihan baru yang tanggalnya lewat ditanyakan dulu', (t) async {
    layar(t); await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => ubahTagihan(c), child: const Text('mulai')))))); final lewat = DateTime.now().day > 1, ym = hariIni.substring(0, 7);
    Future<Doc> tambah(String nama, String? jawab) async {
      await t.tap(find.text('mulai')); await t.pumpAndSettle(); await t.enterText(find.byKey(const ValueKey('f-nama')), nama); await t.enterText(find.byKey(const ValueKey('f-jml')), '350000'); await t.enterText(find.byKey(const ValueKey('f-hari')), '1'); await t.pumpAndSettle(); await simpan(t, find.text('Simpan'));
      if (lewat) { expect(find.text('$nama bulan ini sudah dibayar?'), findsOneWidget); await t.tap(find.text(jawab!)); await tunggu(t); } return db.all('bill').firstWhere((b) => b['nama'] == nama);
    }
    final a = await tambah('Internet', 'Sudah'), b = await tambah('Air PDAM', 'Belum'); expect(infoTagihan(a).lunas, lewat); expect(infoTagihan(b).lunas, isFalse); expect(db.tx.where((x) => x['cat'] == 'Internet'), isEmpty);
    if (lewat) { batalBayar(a); await tunggu(t); expect(db.get(a.s('id'))!.m('lunas')[ym], isNull); } await t.runAsync(() => db.buang([a.s('id'), b.s('id')]));
  });
  test('tagihan dan transaksi rutin memakai dompet yang dipilih', () async {
    await isi(); await db.put({'k': 'bill', 'nama': 'Listrik', 'jml': 300000, 'hari': 28, 'dompet': 'g'}, 'l'); bayarTagihan(db.get('l')!); await Future<void>.delayed(const Duration(milliseconds: 100)); final x = db.tx.firstWhere((t) => t['cat'] == 'Listrik'); expect((x['dompet'], x['wajib']), ('g', true)); expect(saldo['g'], -50000);
    await db.put({'k': 'rutin', 'tipe': 'keluar', 'nama': 'Arisan', 'jml': 1000, 'kat': 'Lainnya', 'siklus': 'bulan', 'tgl': hariIni}, 'r'); await jalankanRutin(); expect(db.tx.firstWhere((t) => t['cat'] == 'Arisan')['dompet'], 'b', reason: 'dompet terakhir dipakai');
  });
}
BuildContext tester(WidgetTester t) => t.element(find.byType(Scaffold).first);
String geserTgl(String s, int n) { final d = tg(s); return ymd(DateTime(d.year, d.month, d.day + n)); }
