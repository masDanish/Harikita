import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/notif.dart';
import 'package:danish/ringkasan.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

Widget _tab() => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), debugShowCheckedModeBanner: false, home: const Scaffold(body: SingleChildScrollView(padding: EdgeInsets.symmetric(horizontal: 18), child: TabRingkasan())));
Future<void> _isi() async {
  final a = geserBulan(hariIni.substring(0, 7), -1), z = geserBulan(a, -1); final m = <String, Doc>{}; var n = 0;
  void tx(String ym, int h, int jml, String kat, String cat, [String tipe = 'keluar']) => m['x${n++}'] = {'k': 'tx', 'tipe': tipe, 'tgl': tglDiBulan(ym, h), 'jml': jml, 'kat': kat, 'cat': cat, 'w': '${tglDiBulan(ym, h)}T10:00:00'};
  tx(a, 1, 8500000, 'Gaji', 'Gaji', 'masuk'); tx(z, 1, 8500000, 'Gaji', 'Gaji', 'masuk');
  for (final (kat, k, l) in [('Makan & minum', 2150000, 1780000), ('Tagihan', 1240000, 1265000), ('Transportasi', 640000, 910000), ('Belanja pribadi', 875000, 420000), ('Kesehatan', 310000, 0), ('Langganan', 186000, 186000), ('Hiburan', 0, 250000), ('Zakat & sedekah', 200000, 200000)]) { if (k > 0) { tx(a, 9, k ~/ 2, kat, 'Pertama $kat'); tx(a, 19, k - k ~/ 2, kat, 'Kedua $kat'); } if (l > 0) tx(z, 11, l, kat, 'Lama $kat'); }
  await db.putBanyak(m);
}

void main() {
  siapkan('danish_ringkasan');
  testWidgets('ringkasan bulan lalu dan pindah bulan', (t) async {
    layar(t); await t.runAsync(_isi); final a = geserBulan(hariIni.substring(0, 7), -1); bulanRingkas.value = a; await t.pumpWidget(_tab()); await t.pumpAndSettle(); expect(find.text(namaBulan(a)), findsOneWidget); expect(find.text('Makan & minum'), findsWidgets); expect(find.textContaining('naik'), findsWidgets); expect(find.textContaining('Tidak ada di'), findsOneWidget); await jepret(t, 'ringkas-1');
    await t.scrollUntilVisible(find.text('Pengeluaran terbesar'), 300, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle(); await jepret(t, 'ringkas-2');
    await t.scrollUntilVisible(find.textContaining('lainnya'), -200, scrollable: find.byType(Scrollable).first); await t.tap(find.textContaining('lainnya')); await t.pumpAndSettle(); expect(find.text('Hiburan'), findsOneWidget);
    await t.scrollUntilVisible(find.byTooltip('Bulan sebelumnya'), -300, scrollable: find.byType(Scrollable).first); await t.tap(find.byTooltip('Bulan sebelumnya')); await t.pumpAndSettle(); expect(find.text(namaBulan(geserBulan(a, -1))), findsOneWidget); bulanRingkas.value = null; await t.pumpAndSettle(); expect(find.text(namaBulan(hariIni.substring(0, 7))), findsOneWidget);
  });
  testWidgets('gelap, huruf besar, dan kosong', (t) async {
    layar(t, b: Brightness.dark, skala: 1.3); bulanRingkas.value = null; await t.pumpWidget(_tab()); await t.pumpAndSettle(); expect(find.textContaining('Catat pengeluaran'), findsOneWidget); await t.runAsync(_isi); bulanRingkas.value = geserBulan(hariIni.substring(0, 7), -1); await t.pumpAndSettle(); await jepret(t, 'ringkas-gelap'); expect(t.takeException(), null); bulanRingkas.value = null;
  });
  test('kabar tanggal satu hanya bila bulan ini terisi', () async {
    final k = DateTime.now(), j = 'Ringkasan ${namaBulan(hariIni.substring(0, 7))} siap'; expect(Notif.susun(k).any((x) => x.j == j), false); await db.putBanyak({for (var i = 0; i < 5; i++) 'z$i': {'k': 'tx', 'tipe': 'keluar', 'tgl': hariIni, 'jml': 1000, 'kat': 'Lainnya', 'cat': ''}}); expect(Notif.susun(k).where((x) => x.j == j).single.w, DateTime(k.year, k.month + 1, 1, 8));
  });
}
