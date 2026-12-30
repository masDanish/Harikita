import 'dart:convert';
import 'dart:io';

import 'package:danish/cari.dart';
import 'package:danish/cerita.dart';
import 'package:danish/cuaca.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/impian.dart';
import 'package:danish/jelajah.dart';
import 'package:danish/kartu.dart';
import 'package:danish/kilas.dart';
import 'package:danish/liburan.dart';
import 'package:danish/notif.dart';
import 'package:danish/paspor.dart';
import 'package:danish/rombongan.dart';
import 'package:danish/tambah.dart';
import 'package:danish/tema.dart';
import 'package:danish/uang.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

String h(int n) => hariMaju(hariIni, n);
Widget app(Widget w) => MaterialApp(scaffoldMessengerKey: pesanKey, debugShowCheckedModeBanner: false, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), home: w);
/// Halaman kosong dengan satu tombol, untuk membuka lembar.
Widget tombol(void Function(BuildContext) f) => app(Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => f(c), child: const Text('mulai')))));
Doc _foto(int i, String trip, int hari, double lat, double lon, String kota, {bool suka = false}) => {'k': 'photo', 'a': 'f$i.jpg', 'waktu': '${h(hari)}T1${i % 9}:00:00', 'gps': true, 'lat': lat, 'lon': lon, 'kota': kota, 'tempat': '', 'negara': 'Indonesia', 'ket': '', 'trip': trip, 'suka': suka};
Future<void> isi() async {
  await db.putBanyak({
    't': {'k': 'trip', 'nama': 'Akhir tahun di Bali', 'tujuan': 'Bali', 'mulai': h(-2), 'akhir': h(2), 'anggaran': 5000000, 'bawa': [{'t': 'KTP', 'ok': true}], 'rencana': [{'id': 'r', 'tgl': h(-1), 'jam': '16:00', 'teks': 'Uluwatu', 'cat': '', 'tempat': 'Pura Uluwatu'}]},
    'l': {'k': 'trip', 'nama': 'Yogya lama', 'tujuan': 'Yogyakarta', 'mulai': h(-40), 'akhir': h(-38), 'anggaran': 0, 'bawa': <Doc>[], 'rencana': <Doc>[]},
    'x': {'k': 'tx', 'tipe': 'keluar', 'jml': 330000, 'kat': 'Makan & minum', 'tgl': h(-1), 'w': '', 'cat': 'Makan malam Jimbaran', 'trip': 't'},
    for (final (i, (trip, hari, lat, lon, kota)) in const [('t', -2, -8.72, 115.17, 'Kuta'), ('t', -2, -8.721, 115.171, 'Kuta'), ('t', -1, -8.83, 115.09, 'Kuta Selatan'), ('t', -1, -8.5, 115.26, 'Ubud'), ('l', -40, -7.79, 110.37, 'Yogyakarta'), ('l', -39, -7.6, 110.2, 'Magelang')].indexed) 'f$i': _foto(i, trip, hari, lat, lon, kota, suka: i == 3),
  });
  for (var i = 0; i < 6; i++) { final g = im.encodeJpg(im.fill(im.Image(width: 60, height: 40), color: im.ColorRgb8(40 * i, 120, 160))); File('${db.dasar.path}/foto/f$i.jpg').writeAsBytesSync(g); File('${db.dasar.path}/kecil/f$i.jpg').writeAsBytesSync(g); }
}
/// Menggulir sampai [f] terlihat, untuk bagian yang baru dibuat saat digulir.
Future<void> sampai(WidgetTester t, Finder f) async { await t.scrollUntilVisible(f, 160, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle(); }
Future<void> bukaLembar(WidgetTester t) async { await t.tap(find.text('mulai')); await t.pumpAndSettle(); }
Future<void> ketik(WidgetTester t, String k, String v) async { await t.enterText(find.byKey(ValueKey('f-$k')), v); await t.pumpAndSettle(); }

void main() {
  siapkan('danish_liburan'); final asliUnduh = Cuaca.unduh; tearDown(() => Cuaca.unduh = asliUnduh);

  test('cuaca hanya diambil setelah disetujui, dibulatkan, dan tidak berulang', () async {
    await isi(); final minta = <(double, double)>[]; Cuaca.unduh = (a, b) async { minta.add((a, b)); return jsonEncode({'daily': {'time': [for (var i = 0; i < 16; i++) h(i)], 'weather_code': [for (var i = 0; i < 16; i++) 61], 'temperature_2m_max': [for (var i = 0; i < 16; i++) 31.4], 'temperature_2m_min': [for (var i = 0; i < 16; i++) 24], 'precipitation_probability_max': [for (var i = 0; i < 16; i++) 80]}}); };
    expect(await Cuaca.segarkan(db.get('t')!), false); expect(minta, isEmpty); await db.setelLokal({'cuaca': true}); expect(await Cuaca.segarkan(db.get('t')!), true); expect(minta, hasLength(1)); expect(Cuaca.isi(db.get('t')!).keys, [h(0), h(1), h(2)], reason: 'hanya hari liburan'); expect(Cuaca.isi(db.get('t')!)[h(1)], (kode: 61, maks: 31.4, min: 24, hujan: 80));
    expect(await Cuaca.segarkan(db.get('t')!), true); expect(minta, hasLength(1), reason: 'belum tiga jam'); expect(Cuaca.perlu(db.get('l')!), false); Cuaca.unduh = (_, _) async => throw const SocketException('putus'); expect(await Cuaca.segarkan(db.get('t')!, paksa: true), false); expect(Cuaca.isi(db.get('t')!), hasLength(3), reason: 'ramalan lama tetap ada');
  });
  test('pengingat menulis cerita berhenti setelah ditulis atau dimatikan', () async {
    await isi(); final d = tg(hariIni), pagi = DateTime(d.year, d.month, d.day, 7); int n() => Notif.susun(pagi).where((x) => x.j == 'Bagaimana hari ini?').length; expect(n(), 3); await simpanCerita('t', hariIni, 4, 'Seru'); expect(n(), 2); await db.setel({'ingatCerita': false}); expect(n(), 0);
  });
  test('cerita kosong tidak disimpan dan urutannya menurut tanggal', () async {
    await isi(); await simpanCerita('t', h(-1), 5, ' Uluwatu '); await simpanCerita('t', h(-2), 0, 'Berangkat'); expect([for (final c in db.get('t')!.ld('cerita')) c['teks']], ['Berangkat', 'Uluwatu']); await simpanCerita('t', h(-1), 0, '  '); expect(db.get('t')!.ld('cerita'), hasLength(1));
  });

  for (final (b, s) in suasana) {
    testWidgets('semua layar liburan muat ${b.name} huruf $s', (t) async {
      await t.runAsync(isi); layar(t, b: b, skala: s); final trip = db.get('t')!, F = db.foto('t'); Future<void> cek(Widget w, String n, {int g = 3}) async { await t.pumpWidget(app(w)); await tunggu(t); expect(t.takeException(), null, reason: n); await jepret(t, 'lb-$n-${b.name}'); if (g > 0) { await geser(t, n: g); expect(t.takeException(), null, reason: '$n digulir'); } }
      await cek(const HalamanPaspor(), 'paspor'); await cek(HalamanTulis('t', hariIni), 'tulis'); await cek(HalamanKartu(F, trip: trip), 'kartu', g: 0); for (final x in Templat.values) { await tekan(t, find.text(x.nama).first); expect(t.takeException(), null, reason: x.nama); await jepret(t, 'lb-kartu-${x.name}-${b.name}'); }
      final k = kilasTahun(hariIni.substring(0, 4), db.foto(), db.all('trip'), db.kota, hariIni); await cek(LayarKilas(k), 'kilas', g: 0); for (var i = 0; i < 9 && find.text('Putar lagi').evaluate().isEmpty; i++) { await t.tapAt(const Offset(300, 420)); await t.pumpAndSettle(); expect(t.takeException(), null, reason: 'kilas $i'); } expect(find.text('Putar lagi'), findsOneWidget); expect(find.text('Bagikan'), findsOneWidget);
      for (final x in ['t', 'l']) { await cek(HalamanTrip(x), 'trip-$x'); } await cek(HalamanCari((_, [_]) {}), 'cari');
    });
  }
  testWidgets('menulis cerita hari ini, melihatnya di lini masa, lalu mengubahnya', (t) async {
    layar(t); await t.runAsync(isi); await t.pumpWidget(app(const HalamanTrip('t'))); await tunggu(t); expect(find.text('Hari ke-1'), findsOneWidget);
    await t.runAsync(() => simpanCerita('t', h(-2), 4, 'Sampai di pantai sore hari')); await tunggu(t); expect(find.text('Sampai di pantai sore hari'), findsOneWidget); await tekan(t, find.text('Sampai di pantai sore hari')); expect(find.text('Cerita hari ke-1'), findsOneWidget); expect(find.text('Kuta'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Sampai di pantai, langsung berenang'); await t.tap(find.bySemanticsLabel('Luar biasa')); await t.pumpAndSettle(); await t.tap(find.text('Selesai')); await tunggu(t); final c = ceritaTgl(db.get('t')!, h(-2))!; expect((c['rasa'], c['teks']), (5, 'Sampai di pantai, langsung berenang')); expect(find.text('Sampai di pantai, langsung berenang'), findsOneWidget); await habiskanPesan(t);
  });
  testWidgets('kerangka cerita diisi dari catatan hari itu', (t) async {
    layar(t); await t.runAsync(isi); await t.pumpWidget(app(HalamanTulis('t', h(-1)))); await tunggu(t); await tekan(t, find.text('Isi dari catatan hari ini')); expect(find.textContaining('Kegiatannya: Uluwatu.'), findsOneWidget); expect(find.textContaining('Pengeluarannya Rp330.000.'), findsOneWidget); expect(find.text('Isi dari catatan hari ini'), findsNothing);
  });
  testWidgets('patungan rombongan: atur orang, catat, hitung, masukkan ke utang', (t) async {
    layar(t); await t.runAsync(isi); await t.pumpWidget(app(const HalamanTrip('t', tab: 'biaya'))); await tunggu(t); await sampai(t, find.text('Atur rombongan')); await tekan(t, find.text('Atur rombongan')); await ketik(t, 'org', 'Saya'); await t.tap(find.text('Simpan')); await t.pumpAndSettle(); expect(find.text('Tulis minimal dua orang.'), findsOneWidget); await ketik(t, 'org', 'Saya, Budi, Sari'); await simpan(t, find.text('Simpan')); expect(db.get('t')!['orang'], ['Saya', 'Budi', 'Sari']); expect(find.text('3 orang'), findsOneWidget);
    await tekan(t, find.text('Tambah').last); await ketik(t, 'nama', 'Hotel'); await ketik(t, 'jml', '900000'); await simpan(t, find.text('Simpan')); expect(db.get('t')!.ld('urunan').single['jml'], 900000); expect(find.text('Rp300.000'), findsNWidgets(2)); expect(teksPatungan(db.get('t')!), contains('- Budi bayar ke Saya Rp300.000'));
    await simpan(t, find.text('Catat utang')); expect([for (final u in db.all('debt')) (u['orang'], u['arah'], u['jml'])], unorderedEquals([('Budi', 'dia', 300000), ('Sari', 'dia', 300000)])); await habiskanPesan(t); await simpan(t, find.text('Catat utang')); expect(db.all('debt'), hasLength(2), reason: 'catatan lama diganti, tidak dobel'); await habiskanPesan(t);
  });
  testWidgets('impian: disimpan dengan tabungan, lalu menjadi liburan', (t) async {
    layar(t); await t.pumpWidget(tombol((c) => ubahImpian(c, tujuan: 'Labuan Bajo'))); await bukaLembar(t); await ketik(t, 'biaya', '9000000'); await simpan(t, find.text('Simpan')); final d = db.all('impian').single, g = db.all('goal').single; expect((d['tujuan'], d['goal'], g['nama'], g['target']), ('Labuan Bajo', g['id'], 'Liburan Labuan Bajo', 9000000)); await habiskanPesan(t);
    await t.pumpWidget(tombol((c) => bukaImpian(c, d.s('id')))); await bukaLembar(t); expect(find.text('Kurang Rp9.000.000 dari Rp9.000.000'), findsOneWidget); await tekan(t, find.text('Jadikan liburan')); await simpan(t, find.text('Simpan')); expect(db.all('impian'), isEmpty); final v = db.all('trip').single; expect((v['tujuan'], v['goal'], v['anggaran']), ('Labuan Bajo', g['id'], 9000000)); expect(t.takeException(), null); await habiskanPesan(t);
  });
  testWidgets('satu tombol tambah: kalimat, pratinjau, dan pilihan', (t) async {
    layar(t); await t.runAsync(isi); await t.pumpWidget(tombol((c) => tambahApa(c, i: 2))); await bukaLembar(t); expect(t.getTopLeft(find.text('Liburan')).dy, lessThan(t.getTopLeft(find.text('Uang')).dy), reason: 'kelompok halaman ini lebih dulu'); expect(find.text('Cerita hari ini'), findsOneWidget); expect(find.text('Pindah dana'), findsNothing);
    await t.enterText(find.byType(TextField), 'makan siang 25 ribu'); await t.pumpAndSettle(); expect(find.text('Pengeluaran Rp25.000'), findsOneWidget); await t.enterText(find.byType(TextField), 'rapat besok jam 2 siang'); await t.pumpAndSettle(); expect(find.text('Acara besok pukul 14:00'), findsOneWidget); await t.enterText(find.byType(TextField), 'beli beras'); await t.pumpAndSettle(); expect(find.text('Tugas tanpa tanggal'), findsOneWidget);
    await t.tap(find.byTooltip('Lanjut')); await t.pumpAndSettle(); expect(find.text('Beli beras'), findsWidgets); await simpan(t, find.text('Simpan')); expect(db.all('tugas').single['judul'], 'Beli beras'); await habiskanPesan(t);
    for (final (x, judul) in [('Cerita hari ini', 'Cerita hari ke-3'), ('Liburan baru', 'Liburan baru'), ('Tujuan impian', 'Mau ke mana?'), ('Acara', 'Acara baru'), ('Dokumen', 'STNK')]) { await t.pumpWidget(const SizedBox()); await t.pumpWidget(tombol((c) => tambahApa(c, i: 2))); await bukaLembar(t); await tekan(t, find.text(x).last); expect(find.textContaining(judul), findsWidgets, reason: x); expect(t.takeException(), null, reason: x); }
  });
  testWidgets('pencarian menemukan semua jenis catatan dan membuka tempatnya', (t) async {
    layar(t); await t.runAsync(isi); await t.runAsync(() => db.putBanyak({'b': {'k': 'bill', 'nama': 'Listrik PLN', 'jml': 350000, 'hari': 5, 'kat': 'Tagihan'}, 'a': {'k': 'acara', 'judul': 'Rapat Bali', 'tgl': h(1), 'jam': '10:00', 'lokasi': '', 'ket': '', 'ulang': ''}})); final ke = <(int, String?)>[]; await t.pumpWidget(tombol((c) => bukaCari(c, (n, [x]) => ke.add((n, x))))); await bukaLembar(t); expect(find.text('Semua fitur'), findsOneWidget);
    Future<void> cari(String q) async { await t.enterText(find.byType(TextField), q); await t.pumpAndSettle(); } await cari('bali'); expect(find.text('Akhir tahun di Bali'), findsOneWidget); expect(find.text('Rapat Bali'), findsOneWidget); await cari('ubud'); expect(find.text('Foto di Ubud'), findsOneWidget); await cari('330.000'); expect(find.text('Makan malam Jimbaran'), findsOneWidget); await cari('zzz'); expect(find.text('Tidak ada yang cocok'), findsOneWidget);
    for (final (x, y) in [('scrapbook', 'Buku kenangan'), ('polaroid', 'Kamera liburan'), ('photobox', 'Photobooth')]) { await cari(x); expect(find.text(y), findsOneWidget, reason: x); } await t.runAsync(() => db.put({'k': 'buku', 'trip': 't', 'nama': 'Buku kecil Sanur', 'tema': 't1', 'hal': ['h1', 'h2'], 'ubah': ''}, 'bk')); await cari('sanur'); expect(find.text('Buku kecil Sanur'), findsOneWidget); expect(find.text('Buku kenangan, 2 halaman'), findsOneWidget);
    await cari('listrik'); expect(find.text('Listrik PLN'), findsOneWidget); await tekan(t, find.text('Listrik PLN')); expect(ke, [(1, 'tagihan')]); expect(find.text('mulai'), findsOneWidget);
  });
  testWidgets('tombol kembali di alat Uang membuka Kelola, lalu Beranda', (t) async {
    await buka(t); await t.tap(find.text('Uang').last); await t.pumpAndSettle(); tabAktif.value = 'zakat'; await t.pumpAndSettle(); expect(find.text('Kelola'), findsOneWidget); expect(find.byWidgetPredicate((w) => w is Segmen), findsNothing, reason: 'di dalam alat hanya ada jalan kembali'); await t.binding.handlePopRoute(); await t.pumpAndSettle(); expect(tabAktif.value, 'kelola'); expect(find.text('Batas belanja'), findsOneWidget); await t.binding.handlePopRoute(); await t.pumpAndSettle(); expect(find.text(tglHari(hariIni)), findsOneWidget); tabAktif.value = 'transaksi';
  });
}
