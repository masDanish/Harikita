import 'package:danish/atur_benda.dart';
import 'package:danish/buku_tempel.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/laci_hias.dart';
import 'package:danish/meja.dart';
import 'package:danish/perancang.dart';
import 'package:danish/seni.dart';
import 'package:danish/tata.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

void main() {
  siapkan('perancang'); late String id;
  Future<PerancangState> bukaRancang(WidgetTester t, {Brightness b = Brightness.light, double skala = 1, int hal = 1}) async {
    layar(t, b: b, skala: skala);
    await t.runAsync(() async {
      await seni.muat(); await db.putBanyak({'t': {'k': 'trip', 'nama': 'Bali', 'tujuan': 'Bali', 'mulai': '2026-12-24', 'akhir': '2026-12-25', 'cerita': [{'tgl': '2026-12-24', 'rasa': 5, 'teks': 'Sampai sebelum makan siang.'}]}, for (var i = 0; i < 6; i++) 'f$i': {'k': 'photo', 'a': 'f$i.jpg', 'waktu': '2026-12-24T1$i:00:00', 'trip': 't', 'kota': 'Kuta', 'negara': 'Indonesia', 'lat': -8.7, 'lon': 115.1}});
      final tm = seni.cari('t1'); const x = Bahan(foto: ['f0', 'f1', 'f2'], judul: 'Kuta', tulis: 'Sore di pantai', tgl: '2026-12-24', kota: 'Kuta'); id = await simpanBuku({'nama': 'Bali', 'trip': 't', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [sampulBaru(0, tm, 0, x), halamanBaru(2, tm, 0, x), halamanKosong()]);
    });
    await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(b), home: Perancang(id, hal: hal))); await t.pumpAndSettle(); return t.state<PerancangState>(find.byType(Perancang));
  }
  Offset titik(WidgetTester t, num x, num y) => t.getTopLeft(find.byType(Meja)) + t.state<MejaState>(find.byType(Meja)).keLayar(Offset(x.toDouble(), y.toDouble()));
  Future<void> beres(WidgetTester t, PerancangState s) async { await t.runAsync(s.r.simpan); await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 8)); }

  testWidgets('ketuk memilih, geser memindahkan, urungkan mengembalikan', (t) async {
    final s = await bukaRancang(t), it = s.r.item.lastWhere((x) => x['j'] == 'foto'), x = it.n('x'), y = it.n('y'); await t.tapAt(titik(t, x, y)); await t.pumpAndSettle(); expect(s.r.terpilih?['j'], 'foto'); final id = s.r.pilih!, a = s.r.terpilih!;
    await t.dragFrom(titik(t, a.n('x'), a.n('y')), const Offset(0, 60)); await t.pumpAndSettle(); final b = s.r.terpilih!; expect(b['id'], id); expect(b.n('y'), greaterThan(a.n('y') + 8)); expect(b.n('x'), closeTo(a.n('x'), 3)); await t.tap(find.byTooltip('Urungkan')); await t.pumpAndSettle(); expect(s.r.item.firstWhere((x) => x['id'] == id).n('y'), a.n('y')); await t.tap(find.byTooltip('Ulangi')); await t.pumpAndSettle(); expect(s.r.item.firstWhere((x) => x['id'] == id).n('y'), b.n('y')); await beres(t, s);
    expect(isiHalaman(id).n('y'), b.n('y'));
  });
  testWidgets('dua jari memutar dan membesarkan', (t) async {
    final s = await bukaRancang(t); s.r.tambah({'j': 'stiker', 's': 'kelapa', 'w': 20, 'h': 20}, di: const Offset(50, 70)); await t.pumpAndSettle(); final o = titik(t, 50, 70), a = await t.startGesture(o - const Offset(40, 0)), b = await t.startGesture(o + const Offset(40, 0)); for (var i = 0; i < 10; i++) { await a.moveBy(const Offset(-4, -4)); await b.moveBy(const Offset(4, 4)); await t.pump(); } await a.up(); await b.up(); await t.pumpAndSettle();
    final x = s.r.terpilih!; expect(x.n('w'), greaterThan(28)); expect(x.n('r'), inInclusiveRange(15, 45)); expect(x.n('w') / x.n('h'), closeTo(1, .001)); await beres(t, s);
  });
  testWidgets('gagang sudut dan tombol hapus di pojok benda', (t) async {
    final s = await bukaRancang(t); s.r.tambah({'j': 'bentuk', 'g': 'kotak', 'c': 'a', 'w': 40, 'h': 30}, di: const Offset(50, 70)); await t.pumpAndSettle(); final m = t.state<MejaState>(find.byType(Meja)), kiri = t.getTopLeft(find.byType(Meja)); var g = m.gagang(s.r.terpilih!); await t.dragFrom(kiri + g['kanan']!, const Offset(40, 0)); await t.pumpAndSettle(); expect(s.r.terpilih!.n('w'), greaterThan(48)); expect(s.r.terpilih!.n('h'), 30); g = m.gagang(s.r.terpilih!); final w = s.r.terpilih!.n('w'); await t.dragFrom(kiri + g['putar']!, const Offset(-30, -22)); await t.pumpAndSettle(); expect(s.r.terpilih!.n('w'), lessThan(w)); expect(s.r.terpilih!.n('h'), lessThan(30)); g = m.gagang(s.r.terpilih!); final n = s.r.item.length; await t.tapAt(kiri + g['hapus']!); await t.pumpAndSettle(); expect(s.r.item.length, n - 1); expect(s.r.pilih, null); await beres(t, s);
  });
  testWidgets('menambah stiker, mengganti tata letak, tema, dan menulis judul', (t) async {
    final s = await bukaRancang(t), n = s.r.item.length; await t.tap(find.text('Stiker')); await t.pumpAndSettle(); await t.tap(find.byType(BendaMini).first); await t.pumpAndSettle(); expect(s.r.item.length, n + 1); expect(s.r.terpilih?['j'], 'stiker'); s.r.pilihkan(null); await t.pumpAndSettle();
    await t.tap(find.text('Tata letak')); await t.pumpAndSettle(); await t.tap(find.text('Foto dan cerita')); await t.pumpAndSettle(); expect(s.r.ini['tl'], 1); expect(s.r.item.where((x) => !x.b('tl')), hasLength(1), reason: 'stiker tambahan tetap ada'); await t.tap(find.byTooltip('Tutup')); await t.pumpAndSettle();
    final j = s.r.item.firstWhere((x) => x['pr'] == 'judul'); await t.tapAt(titik(t, j.n('x'), j.n('y'))); await t.pumpAndSettle(); expect(s.r.pilih, j['id']); await t.tap(find.text('Tulis')); await t.pumpAndSettle(); await t.enterText(find.byType(TextField), 'Pantai kami'); await t.tap(find.text('Selesai')); await t.pumpAndSettle(); expect(s.r.terpilih!['t'], 'Pantai kami'); s.r.pakaiTema('t9'); await t.pumpAndSettle(); expect(s.r.item.firstWhere((x) => x['pr'] == 'judul')['t'], 'Pantai kami'); await t.pump(const Duration(seconds: 1)); await beres(t, s);
  });
  testWidgets('foto digeser di dalam bingkainya', (t) async { final s = await bukaRancang(t), f = s.r.item.lastWhere((x) => x['j'] == 'foto'); s.r.pilihkan(f.s('id')); await t.pumpAndSettle(); await t.tap(find.text('Atur foto')); await t.pumpAndSettle(); expect(s.aturFoto, true); final o = titik(t, f.n('x'), f.n('y')), a = await t.startGesture(o - const Offset(20, 0)), b = await t.startGesture(o + const Offset(20, 0)); for (var i = 0; i < 6; i++) { await a.moveBy(const Offset(-5, 0)); await b.moveBy(const Offset(5, 0)); } await a.up(); await b.up(); await t.pumpAndSettle(); final x = s.r.item.firstWhere((x) => x['id'] == f['id']); expect(x.n('z'), greaterThan(1.5)); expect(x.n('w'), f.n('w')); expect(s.r.ini['gs'], null); await beres(t, s); });
  testWidgets('mencoret dengan jari menjadi satu benda', (t) async { final s = await bukaRancang(t, hal: 2); await t.drag(find.text('Stiker'), const Offset(-600, 0)); await t.pumpAndSettle(); await t.tap(find.text('Coret')); await t.pumpAndSettle(); for (var k = 0; k < 2; k++) { final g = await t.startGesture(titik(t, 20, 40 + k * 20)); for (var i = 0; i < 12; i++) { await g.moveBy(Offset(8, i.isEven ? 4 : -4)); } await g.up(); await t.pump(); } expect(s.coret!.goresan, hasLength(2)); await t.tap(find.byTooltip('Urungkan')); await t.pump(); expect(s.coret!.goresan, hasLength(1)); await t.tap(find.text('Selesai')); await t.pumpAndSettle(); expect(s.r.item.single['j'], 'coret'); expect(s.coret, null); await beres(t, s); });
  testWidgets('halaman bisa ditambah, dipindah, dan dihapus', (t) async { final s = await bukaRancang(t); await t.tap(find.text('2 dari 3')); await t.pumpAndSettle(); expect(find.text('Semua halaman'), findsOneWidget); await t.tap(find.byTooltip('Pilihan halaman').first); await t.pumpAndSettle(); await t.tap(find.text('Gandakan')); await t.pumpAndSettle(); expect(s.r.hal, hasLength(4)); await t.tap(find.byTooltip('Pilihan halaman').first); await t.pumpAndSettle(); await t.tap(find.text('Hapus')); await t.pumpAndSettle(); expect(s.r.hal, hasLength(3)); await t.tap(find.text('Tambah halaman')); await t.pumpAndSettle(); await t.tap(find.text('Dari satu hari')); await t.pumpAndSettle(); await t.tap(find.textContaining('6 foto')); await t.pumpAndSettle(); expect(s.r.hal, hasLength(4)); await beres(t, s); });
  for (final (b, k) in suasana) { testWidgets('semua laci terbuka rapi ${b.name}', (t) async {
    final s = await bukaRancang(t, b: b, skala: k); for (final p in ['tata', 'foto', 'stiker', 'teks', 'selotip', 'kertas', 'isi', 'sentuh', 'alat', 'latar', 'tema']) { s.laci(p); await t.pumpAndSettle(); for (final e in kategoriLaci(p).entries) { final f = find.text(e.value).hitTestable(); if (f.evaluate().isNotEmpty) { await t.tap(f.last); await t.pumpAndSettle(); } } }
    for (final d in [for (final x in s.r.item) x, sentuhBaru('amplop', s.r), sentuhBaru('kantong', s.r), {'j': 'garis', 'g': 'lurus', 'w': 40.0, 'h': 4.0, 'tb': .9}, {'j': 'cap', 's': 'Cap pos', 'w': 20.0, 'h': 20.0}, {'j': 'tiket', 'jn': 'kereta', 'w': 60.0, 'h': 20.0}, kataBaru('Halo', 'Pacifico', '#ff0000'), {'j': 'kartu', 's': 'Resep', 'w': 40.0, 'h': 30.0}]) { s.r.tambah(d); await t.pumpAndSettle(); for (final p in ['i:warna', 'i:bingkai', 'i:filter', 'i:huruf', 'i:gaya', 'i:motif', 'i:jenis', 'i:ukuran', 'i:urutan']) { if (const {'i:bingkai', 'i:filter'}.contains(p) && d['j'] != 'foto' || p == 'i:motif' && d['j'] != 'selotip' || p == 'i:gaya' && d['j'] != 'teks' || p == 'i:huruf' && !const {'teks', 'kata'}.contains(d['j']) || p == 'i:jenis' && const {'foto', 'teks', 'amplop', 'kantong', 'kata', 'selotip'}.contains(d['j'])) continue; s.laci(p); await t.pumpAndSettle(); } s.laci(null); }
    await beres(t, s);
  }); }
  test('nota dibaca dari tulisan bebas', () async { expect(bacaNota('Es kelapa 15000\nMakan malam: Rp 165.000\nParkir'), [['Es kelapa', 15000], ['Makan malam', 165000], ['Parkir', 0]]); });
}
Doc isiHalaman(String idItem) => [for (final h in db.all('halaman')) for (final x in h.ld('item')) if (x['id'] == idItem) x].single;
