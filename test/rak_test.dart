import 'package:danish/buku_tempel.dart';
import 'package:danish/gudang.dart';
import 'package:danish/halaman_buku.dart';
import 'package:danish/hitung.dart';
import 'package:danish/perancang.dart';
import 'package:danish/rak_buku.dart';
import 'package:danish/seni.dart';
import 'package:danish/tambah.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

void main() {
  siapkan('rak');
  Future<void> siap({int foto = 6}) async {
    await seni.muat(); await db.put({'k': 'trip', 'nama': 'Akhir tahun di Bali', 'tujuan': 'Bali', 'mulai': '2026-12-27', 'akhir': '2027-01-01', 'cerita': [{'tgl': '2026-12-28', 'rasa': 5, 'teks': 'Hujan, tapi senang'}]}, 't');
    await db.putBanyak({for (var i = 0; i < foto; i++) 'f$i': {'k': 'photo', 'a': 'f$i.jpg', 'trip': 't', 'waktu': '2026-12-${27 + i % 3}T1$i:00:00', 'kota': 'Kuta', 'suka': i == 1}});
  }
  Future<void> buka(WidgetTester t, Widget x, {Brightness b = Brightness.light, double skala = 1}) async { layar(t, b: b, skala: skala); await t.pumpWidget(MaterialApp(key: UniqueKey(), scaffoldMessengerKey: pesanKey, theme: tema(b), home: x)); await tunggu(t); }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }

  test('tema usulan mengikuti tujuan', () async { await seni.muat(); expect(temaUntuk({'tujuan': 'Bali'}), 't1'); expect(temaUntuk({'tujuan': 'Ubud, Bali'}), 't11'); expect(temaUntuk({'nama': 'Mudik 2026', 'tujuan': 'Solo'}), 't48'); expect(temaUntuk({'tujuan': 'Tokyo'}), 't17'); expect(temaUntuk({}), 't1'); });
  test('halaman hari ini masuk ke urutan tanggalnya', () {
    Doc h(String id, [String hari = '']) => {'id': id, 'tl': 1, if (hari.isNotEmpty) 'hari': hari, 'item': <Doc>[{'j': 'teks'}]}; List<String> id(List<Doc> x) => [for (final y in x) y.s('id')]; final baru = h('b', '2026-12-28');
    expect(id(sisipHari([h('s'), h('a', '2026-12-27'), h('c', '2026-12-29'), h('z')], baru, '2026-12-28')), ['s', 'a', 'b', 'c', 'z']); expect(id(sisipHari([h('s'), h('c', '2026-12-29')], baru, '2026-12-28')), ['s', 'b', 'c']); expect(id(sisipHari([h('s'), h('z')], baru, '2026-12-28')), ['s', 'z', 'b']);
    final kosong = [h('s'), {'id': 'k1', 'tl': -1, 'item': <Doc>[]}, {'id': 'k2', 'tl': -1, 'item': <Doc>[]}], r = sisipHari(kosong, baru, '2026-12-28'); expect(id(r), ['s', 'k1', 'k2']); expect(r[1]['hari'], '2026-12-28');
  });
  testWidgets('buku otomatis dibuat dengan tema, ukuran, dan sampul pilihan', (t) async {
    await t.runAsync(siap); await buka(t, const RakBuku(trip: 't')); expect(find.text('Jadikan liburan ini sebuah buku'), findsOneWidget); await t.tap(find.text('Buat buku')); await tunggu(t); expect(find.text('Disusun Harikita'), findsOneWidget); final s = t.state<BuatBukuState>(find.byType(BuatBuku)); expect(s.tema, 't1'); expect(s.halaman.length, greaterThan(4));
    await t.tap(find.text('Tema')); await tunggu(t); await t.tap(find.bySemanticsLabel('Bawah Laut')); await tunggu(t); expect(s.tema, 't2'); await t.tap(find.text('Ukuran')); await tunggu(t); await t.tap(find.bySemanticsLabel(RegExp('^Persegi'))); await tunggu(t); expect(s.ukuran, 2); await t.tap(find.text('Jilid')); await tunggu(t); await t.tap(find.bySemanticsLabel('Ikat pita')); await tunggu(t); await t.tap(find.descendant(of: find.byType(DeretTab<String>), matching: find.text('Sampul'))); await tunggu(t); await t.tap(find.bySemanticsLabel('Jendela bulat')); await tunggu(t);
    final n = s.halaman.length; await t.tap(find.textContaining('Buat buku, ')); await sampai(t, find.byType(Perancang)); final b = bukuTrip('t').single; expect(b['tema'], 't2'); expect(b['ukuran'], 2); expect(b['jilid'], 3); expect(b.l<Object>('hal'), hasLength(n)); expect(sampulnya(b)!['sp'], 2); await beres(t);
  });
  testWidgets('merancang dari kosong langsung membuka halaman polos', (t) async {
    await t.runAsync(() => siap(foto: 0)); await buka(t, const BuatBuku('t')); final s = t.state<BuatBukuState>(find.byType(BuatBuku)); expect(s.cara, 'kosong'); await t.ensureVisible(find.text('Halaman')); await t.pumpAndSettle(); await t.tap(find.text('Halaman')); await tunggu(t); await t.tap(find.text('4 halaman')); await tunggu(t); expect(s.halaman, hasLength(5)); await t.tap(find.text('Mulai merancang')); await sampai(t, find.byType(Perancang));
    final b = bukuUtuh(bukuTrip('t').single.s('id'))!; expect(b.ld('hal').skip(1).every((h) => isiHal(h).isEmpty && h['tl'] == -1), true); expect(t.state<PerancangState>(find.byType(Perancang)).r.i, 1); await beres(t);
  });
  testWidgets('tata letak pilihan dipakai berurutan', (t) async {
    await t.runAsync(siap); await buka(t, const BuatBuku('t')); await t.tap(find.text('Pilih tata letak sendiri')); await tunggu(t); await t.tap(find.bySemanticsLabel('Dua foto miring')); await tunggu(t); await t.tap(find.bySemanticsLabel('Satu foto penuh')); await tunggu(t); final s = t.state<BuatBukuState>(find.byType(BuatBuku)); expect(s.tata, [2, 0]); expect({for (final h in s.halaman.skip(1)) h['tl']}, {2, 0}); expect(s.halaman[1]['tl'], 2); await beres(t);
  });
  testWidgets('halaman hari ini ditempel ke buku', (t) async {
    await t.runAsync(() async { await siap(); await simpanBuku({'id': 'b1', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [{'id': 'h1', 'tl': 0, 'sampul': true, 'item': <Doc>[]}, {'id': 'h2', 'tl': 1, 'hari': '2026-12-27', 'item': <Doc>[{'j': 'teks', 't': 'a'}]}]); });
    await buka(t, Scaffold(body: ListenableBuilder(listenable: db, builder: (_, _) => HalamanMalam({...db.docs['t']!, 'id': 't'}, kini: '2026-12-28')))); expect(find.text('Halaman hari ini'), findsOneWidget); await t.tap(find.text('Acak')); await tunggu(t); await t.tap(find.text('Tempel')); await tunggu(t); expect(find.text('Halaman hari ini'), findsNothing); final b = bukuUtuh('b1')!; expect(b.ld('hal'), hasLength(3)); expect(b.ld('hal')[2]['hari'], '2026-12-28'); await beres(t);
  });
  testWidgets('buku di rak bisa digandakan, dihapus, dan diurungkan', (t) async {
    await t.runAsync(() async { await siap(); await simpanBuku({'id': 'b1', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [{'id': 'h1', 'tl': 0, 'sampul': true, 'item': <Doc>[]}]); }); await buka(t, const RakBuku(trip: 't')); await t.tap(find.byTooltip('Pilihan Buku Bali')); await t.pumpAndSettle(); await t.tap(find.text('Gandakan')); await tunggu(t); expect(bukuTrip('t'), hasLength(2)); await t.pump(const Duration(seconds: 4)); await t.pumpAndSettle();
    await t.tap(find.byTooltip('Pilihan Buku Bali')); await t.pumpAndSettle(); await t.tap(find.text('Hapus buku')); await tunggu(t); expect(db.docs.containsKey('b1'), false); expect(db.docs.containsKey('h1'), false); await t.tap(find.text('Urungkan')); await tunggu(t); expect(db.docs.containsKey('h1'), true); await beres(t);
  });
  testWidgets('tanpa liburan yang berjalan, buku dan rol film menanyakan liburannya', (t) async {
    await t.runAsync(() async { await siap(); await db.put({'k': 'trip', 'nama': 'Ke Solo', 'tujuan': 'Solo', 'mulai': '2025-01-02', 'akhir': '2025-01-04'}, 't2'); }); await buka(t, Builder(builder: (c) => Scaffold(body: Column(children: [Tombol('Buku', () => bukuBaru(c)), Tombol('Kamera', () => pilihKamera(c, ''))]))));
    await t.tap(find.text('Kamera')); await tunggu(t); await t.tap(find.text('Kamera sekali pakai')); await tunggu(t); expect(find.text('Rol ini untuk liburan mana?'), findsOneWidget); await t.binding.handlePopRoute(); await tunggu(t); await t.tap(find.text('Buku')); await tunggu(t); expect(find.text('Buku untuk liburan mana?'), findsOneWidget); await t.tap(find.text('Ke Solo')); await tunggu(t); expect(t.state<BuatBukuState>(find.byType(BuatBuku)).t['nama'], 'Ke Solo'); await beres(t);
  });
  testWidgets('tombol + juga membuka pembuat buku', (t) async {
    await t.runAsync(siap); await buka(t, Builder(builder: (c) => Scaffold(body: Tombol('Tambah', () => tambahApa(c, i: 2))))); await t.tap(find.text('Tambah')); await t.pumpAndSettle(); expect(find.text('Photo\u200Bbooth'), findsOneWidget); await t.tap(find.text('Buku baru')); await tunggu(t); expect(find.byType(BuatBuku), findsOneWidget); await beres(t);
  });
  testWidgets('rak di halaman Liburan ikut berubah saat buku bertambah', (t) async {
    await buka(t, const Scaffold(body: SingleChildScrollView(child: Column(children: [DeretBuku()])))); expect(find.text('Buku kenangan'), findsNothing, reason: 'belum ada liburan'); await t.runAsync(siap); await buka(t, const Scaffold(body: SingleChildScrollView(child: Column(children: [DeretBuku()])))); expect(find.text('Rak buku'), findsNothing); expect(find.text('Photobooth'), findsOneWidget); await t.ensureVisible(find.text('Buat buku')); await tunggu(t); await t.tap(find.text('Buat buku')); await tunggu(t); expect(find.byType(BuatBuku), findsOneWidget, reason: 'satu liburan, tidak perlu ditanya'); await buka(t, const Scaffold(body: SingleChildScrollView(child: Column(children: [DeretBuku()])))); await t.runAsync(() => simpanBuku({'id': 'b1', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [{'id': 'h1', 'tl': 0, 'sampul': true, 'item': <Doc>[]}])); await tunggu(t); expect(find.text('Rak buku'), findsOneWidget); expect(find.text('Buku kenangan'), findsNothing); expect(find.text('Buku Bali'), findsWidgets); await beres(t);
  });
  for (final (b, skala) in suasana) { testWidgets('rak dan pembuat buku rapi, ${b.name}', (t) async {
    await t.runAsync(siap); await buka(t, const Scaffold(body: SingleChildScrollView(padding: EdgeInsets.all(20), child: DeretBuku())), b: b, skala: skala); expect(find.text('Buku kenangan'), findsOneWidget); expect(t.takeException(), null); await buka(t, const RakBuku(trip: 't'), b: b, skala: skala); await geser(t, n: 2); expect(t.takeException(), null); await buka(t, const BuatBuku('t'), b: b, skala: skala); final s = t.state<BuatBukuState>(find.byType(BuatBuku));
    for (final c in ['otomatis', 'tata', 'kosong']) { for (final x in ['mulai', 'tema', 'sampul', 'ukuran', 'jilid', 'tata', 'isi', 'lembar', 'foto']) { s.atur(() { s.cara = c; s.tab = x; }); await tunggu(t); expect(t.takeException(), null, reason: '$c $x'); } } s.atur(() => s.ukuran = 1); await tunggu(t); expect(t.takeException(), null);
    await t.runAsync(() async { for (var i = 0; i < 3; i++) { await simpanBuku({'id': 'b$i', 'k': 'buku', 'trip': 't', 'nama': 'Buku yang judulnya cukup panjang $i', 'tema': 't${i + 1}', 'ukuran': i * 2, 'jilid': i}, [{'id': 'h$i', 'tl': 0, 'sampul': true, 'item': <Doc>[]}]); } }); await buka(t, const RakBuku(trip: 't'), b: b, skala: skala); await geser(t, n: 3); expect(t.takeException(), null); await buka(t, const Scaffold(body: SingleChildScrollView(child: DeretBuku())), b: b, skala: skala); expect(t.takeException(), null); await beres(t);
  }); }
}
