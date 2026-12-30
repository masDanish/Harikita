import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:danish/album.dart';
import 'package:danish/atur_benda.dart';
import 'package:danish/atur_beranda.dart';
import 'package:danish/beranda.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/jelajah.dart' show hariMaju;
import 'package:danish/nama_tempat.dart';
import 'package:danish/panduan.dart';
import 'package:danish/pekan.dart';
import 'package:danish/rancangan.dart';
import 'package:danish/seni.dart' show barisOtomatis, seni;
import 'package:danish/tema.dart';
import 'package:danish/widget_layar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'alat.dart';

String h(int n) => hariMaju(hariIni, n);
Widget app(Widget w) => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), home: w);
Widget tombol(void Function(BuildContext) f) => app(Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => f(c), child: const Text('mulai')))));
Doc foto(int i, String trip, String kota, {Doc lebih = const {}}) => {'k': 'photo', 'a': 'f$i.jpg', 'waktu': '2026-05-0${i}T10:00:00', 'gps': true, 'lat': -8.7, 'lon': 115.1, 'kota': kota, 'tempat': 'Pantai $kota', 'negara': 'Indonesia', 'ket': '', 'trip': trip, ...lebih};
Doc trip(String nama, String tujuan) => {'k': 'trip', 'nama': nama, 'tujuan': tujuan, 'mulai': '2026-05-01', 'akhir': '2026-05-05', 'bawa': <Doc>[], 'rencana': <Doc>[]};
Future<void> berkasFoto(int i, String isi) async { await db.besar({'a': 'f$i.jpg'}).writeAsString(isi); await db.kecil({'id': 'f$i'}).writeAsString('kecil$i'); }
Future<Directory> ruang(String n) => Directory('${kerja.path}/$n').create(recursive: true);

Rancangan buku(Doc x) => Rancangan({'id': 'b', 'k': 'buku', 'nama': 'Buku Kuta', 'tema': 't1', 'trip': '', 'hal': [{'id': 'h1', 'k': 'halaman', 'item': [x]}]});

void main() {
  siapkan('danish_baru');
  setUpAll(() => seni.muat());
  setUp(() => asli['perkecil'] = (a) { File('${a['ke']}').writeAsStringSync('bersih'); return true; });

  group('nama tempat', () {
    test('hanya kata utuh yang diganti, nama lebih panjang dibiarkan', () {
      expect(gantiKata('Salam dari Kuta', 'Kuta', 'Rumah Nenek'), 'Salam dari Rumah Nenek'); expect(gantiKata('SALAM DARI KUTA', 'Kuta', 'Rumah Nenek'), 'SALAM DARI RUMAH NENEK');
      expect(gantiKata('Kutai dan Kuta Selatan, lalu Kuta', 'Kuta', 'X', ['Kuta Selatan']), 'Kutai dan Kuta Selatan, lalu X'); expect(gantiKata('Bali (Kuta)', 'kuta', r'$1'), r'Bali ($1)'); expect(gantiKata('Kuta', '', 'x'), 'Kuta');
    });
    test('berlaku di foto, liburan, strip, dan buku, lalu bisa diurungkan', () async {
      await db.putBanyak({'t': trip('Liburan Kuta', 'Kuta, Bali'), 'u': trip('Lain', 'Kuta'), 'f1': foto(1, 't', 'Kuta'), 'f2': foto(2, 'u', 'Kuta'), 's': {'k': 'strip', 'judul': 'Kuta 2026', 'trip': 't'}, 'b': {'k': 'buku', 'nama': 'Buku Kuta', 'trip': 't', 'hal': ['x1']},
        'x1': {'k': 'halaman', 'buku': 'b', 'bh': {'judul': 'Kuta', 'kota': 'Kuta'}, 'item': [{'j': 'teks', 't': 'Pagi di Kuta'}, {'j': 'cap', 's': 'Visa', 'kt': 'Kuta', 'tg': '2026-05-01'}, {'j': 'tiket', 'jn': 'pesawat', 'dr': 'Jakarta', 'ke': 'Kuta'}, {'j': 'peta', 'tt': [[115.1, -8.7, 'Kuta']]}, {'j': 'foto', 'f': 'Kuta'}]}});
      final semula = jsonEncode(db.docs); await gantiNamaTempat('Kuta', 'Rumah Nenek', trip: 't'); final d = db.docs, it = d['x1']!.ld('item');
      expect((d['f1']!['kota'], d['f1']!['tempat'], d['f1']!['kotaAsli'], d['t']!['nama'], d['t']!['tujuan'], d['s']!['judul'], d['b']!['nama']), ('Rumah Nenek', 'Pantai Kuta', 'Kuta', 'Liburan Rumah Nenek', 'Rumah Nenek, Bali', 'Rumah Nenek 2026', 'Buku Rumah Nenek'));
      expect((it[0]['t'], it[1]['kt'], it[1]['s'], it[2]['ke'], jsonEncode(it[3]['tt']), it[4]['f'], d['x1']!.m('bh')['judul']), ('Pagi di Rumah Nenek', 'Rumah Nenek', 'Visa', 'Rumah Nenek', '[[115.1,-8.7,"Rumah Nenek"]]', 'Kuta', 'Rumah Nenek')); expect((d['f2']!['kota'], d['u']!['tujuan']), ('Kuta', 'Kuta'));
      expect(tujuanAsli(d['t']!), 'Kuta, Bali'); expect(jsonEncode(d), isNot(semula));
    });
    test('foto baru dari tempat yang sama langsung memakai nama baru', () async {
      await db.put(trip('L', 'Kuta'), 't'); await gantiNamaTempat('Kuta', 'Rumah Nenek', trip: 't'); await gantiNamaTempat('Rumah Nenek', 'Rumah Eyang', trip: 't');
      final f = pakaiNamaTempat(foto(3, 't', 'Kuta')); expect((f['kota'], f['kotaAsli']), ('Rumah Eyang', 'Kuta')); expect(pakaiNamaTempat(foto(3, '', 'Kuta'))['kota'], 'Kuta');
    });
    testWidgets('dari daftar: pilih, tulis, simpan, urungkan', (t) async {
      layar(t); await t.runAsync(() => db.putBanyak({'t': trip('Liburan Kuta', 'Kuta'), 'f1': foto(1, 't', 'Kuta')})); await t.pumpWidget(app(const HalamanNamaTempat(trip: 't'))); await tekan(t, find.text('Kuta')); await t.enterText(find.byType(TextField).last, 'Rumah Nenek'); await simpan(t, find.text('Simpan'));
      expect(db.docs['f1']!['kota'], 'Rumah Nenek'); await t.tap(find.text('Urungkan')); await tunggu(t); expect((db.docs['f1']!['kota'], db.docs['t']!['nama']), ('Kuta', 'Liburan Kuta')); await habiskanPesan(t);
    });
    testWidgets('cap: nama tempat dan tulisan tetapnya bisa diganti', (t) async {
      layar(t); final r = buku({'id': 'i', 'j': 'cap', 's': 'Visa', 'kt': 'Kuta', 'tg': '2026-05-01'}); await t.pumpWidget(tombol((c) => suntingIsi(c, r, r.item.last, alat: (_) {}))); await tekan(t, find.text('mulai')); expect(find.text('Diizinkan masuk'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextField, 'Kuta'), 'Rumah Nenek'); await t.enterText(find.widgetWithText(TextField, 'Diizinkan masuk'), 'Selamat datang'); await tekan(t, find.text('Simpan')); expect(r.item.last['kt'], 'Rumah Nenek'); expect(r.item.last['tx'], allOf(contains('Selamat datang'), contains(barisOtomatis))); await t.pump(const Duration(seconds: 2));
    });
    testWidgets('peta: nama tiap titik bisa diganti atau dikosongkan', (t) async {
      layar(t); final r = buku({'id': 'i', 'j': 'peta', 'tt': [[115.1, -8.7, 'Kuta'], [115.2, -8.5, 'Ubud']]}); await t.pumpWidget(tombol((c) => suntingIsi(c, r, r.item.last, alat: (_) {}))); await tekan(t, find.text('mulai')); await t.enterText(find.widgetWithText(TextField, 'Kuta'), 'Rumah'); await t.enterText(find.widgetWithText(TextField, 'Ubud'), ''); await tekan(t, find.text('Simpan')); expect(r.item.last['tt'], [[115.1, -8.7, 'Rumah'], [115.2, -8.5, '']]); await t.pump(const Duration(seconds: 2));
    });
  });

  test('satu buku saja: semua halaman dan nama bukunya, satu langkah urungkan', () {
    final r = buku({'id': 'i', 'j': 'cap', 's': 'Visa', 'kt': 'Kuta'}); expect(r.gantiTulisan((s) => gantiKata(s, 'Kuta', 'Ubud')), 1); expect((r.item.last['kt'], r.buku['nama']), ('Ubud', 'Buku Ubud')); r.urungkan(); expect((r.item.last['kt'], r.buku['nama']), ('Kuta', 'Buku Kuta')); expect(r.gantiTulisan((s) => s), 0);
  });

  group('beranda', () {
    testWidgets('susunan, urutan, dan bagian yang dimatikan tersimpan', (t) async {
      layar(t); await t.runAsync(() => db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 5000, 'kat': 'Makan', 'tgl': hariIni})); await t.pumpWidget(app(const HalamanAturBeranda())); expect(urutBeranda().last, 'liburan'); expect(matiBeranda, {'pekan'});
      await simpan(t, find.widgetWithText(Cip, 'Jadwal')); expect(urutBeranda().take(4), ['pintas', 'hariini', 'tempo', 'liburan']); expect(pintasBeranda, ['acara', 'tugas', 'keluar', 'foto']); await simpan(t, find.widgetWithText(Cip, 'Kamera')); expect(pintasBeranda, hasLength(4)); await habiskanPesan(t);
      await t.pumpWidget(app(Scaffold(body: HalamanBeranda((_, [_]) {})))); await t.pump(const Duration(seconds: 1)); expect(find.text('Transaksi terakhir'), findsNothing); expect(find.text('Atur beranda'), findsOneWidget);
    });
    test('uang pekan ini dibanding hari yang sama pekan lalu', () {
      Doc x(String d, num j, [String k = 'Makan']) => {'tipe': 'keluar', 'jml': j, 'kat': k, 'tgl': d}; final r = hitungPekan([x('2026-12-28', 10), x('2026-12-30', 20, 'Belanja'), x('2026-12-31', 99), x('2026-12-21', 5), x('2026-12-24', 7), {...x('2026-12-29', 500), 'tipe': 'masuk'}], '2026-12-30');
      expect((r.senin, r.keluar, r.lalu, r.kat.first.$1, r.jumlah), ('2026-12-28', 30, 5, 'Belanja', 2));
    });
    test('kabar Minggu sore, tanpa jumlah saat dikunci, dan bisa dimatikan', () async {
      await db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 25000, 'kat': 'Makan', 'tgl': '2026-12-30'}); final kini = DateTime(2026, 12, 30, 9), k = kabarPekan(kini)!; expect(k.w, DateTime(2027, 1, 3, 18)); expect(k.i, contains('25.000'));
      await db.setelLokal({'pin': 'x'}); expect(kabarPekan(kini)!.i, isNot(contains('25'))); await db.setel({'kabarPekan': false}); expect(db.setelan['kabarPekan'], false);
    });
  });

  group('panduan', () {
    testWidgets('empat langkah, tersimpan, lalu tertutup', (t) async {
      layar(t); await t.pumpWidget(tombol(bukaPanduan)); await tekan(t, find.text('mulai')); expect(find.text('Langkah 1 dari 4'), findsOneWidget); for (var i = 0; i < 3; i++) { await tekan(t, find.text('Lanjut')); } expect(find.text('Lewati'), findsNothing); await simpan(t, find.widgetWithText(Cip, 'Uang')); expect(pintasBeranda.first, 'keluar'); expect(berandaDiatur, true); await tekan(t, find.text('Mulai')); expect(find.text('mulai'), findsOneWidget);
    });
    for (final (b, k) in suasana) { testWidgets('muat di layar ${b.name} huruf $k', (t) async { layar(t, b: b, skala: k); await t.pumpWidget(app(const Panduan())); for (var i = 0; i < 4; i++) { await t.pump(const Duration(milliseconds: 400)); expect(t.takeException(), isNull); await jepret(t, 'panduan$i-${b.name}'); if (i < 3) await tekan(t, find.text('Lanjut')); } }); }
  });

  test('widget: liburan, sisa anggaran, foto, dan tanpa jumlah saat dikunci', () async {
    await db.putBanyak({'t': {...trip('Bali', 'Bali'), 'mulai': h(3), 'akhir': h(5)}, 'lalu': trip('Lama', 'Solo'), 'batas': {'k': 'batas', 'isi': {'Makan': 100000}}, 'x': {'k': 'tx', 'tipe': 'keluar', 'jml': 40000, 'kat': 'Makan', 'tgl': hariIni}, 'f1': foto(1, 'lalu', 'Solo')});
    final w = isiWidget(), a = jsonDecode('${w['anggaran']}') as Map; expect([for (final x in jsonDecode('${w['liburan']}') as List) x['nama']], ['Bali']); expect((a['sisa'], a['aksi'], a['lewat']), (rp(60000), 'batas', false)); expect((jsonDecode('${w['foto']}') as List).single['t'], contains('Solo'));
    await db.putBanyak({'t': {...trip('Bali', 'Bali'), 'mulai': h(-1), 'akhir': h(1), 'anggaran': 1000000}}); expect((jsonDecode('${isiWidget()['anggaran']}') as Map)['aksi'], 'biaya:t'); await db.setelLokal({'pin': 'x'}); expect(isiWidget()['anggaran'], '{"kunci":true}'); expect(isiWidget()['teks'], 'Catat uang Anda');
  });

  group('album bersama', () {
    Future<void> isi() async { await db.putBanyak({'t': {...trip('Liburan Bali', 'Kuta'), 'anggaran': 5000000, 'orang': ['Saya', 'Rani']}, 'f1': foto(1, 't', 'Kuta', lebih: {'ket': 'Pagi'}), 'f2': foto(2, 't', 'Ubud'), 'v': {...foto(3, 't', 'Ubud'), 'a': 'v.mp4', 'video': true, 'dur': 900}, 'x': {'k': 'tx', 'jml': 77123, 'tipe': 'keluar', 'trip': 't', 'tgl': hariIni, 'kat': 'Makan'}}); await berkasFoto(1, 'satu'); await berkasFoto(2, 'dua'); await db.besar({'a': 'v.mp4'}).writeAsString('video'); await db.kecil({'id': 'v'}).writeAsString('kv'); }
    test('dikirim, diterima di HP lain, lalu dikirim balik tanpa ganda', () async {
      await isi(); final a = await buatAlbum('t', db.foto('t'), await ruang('a1'), nama: 'Budi'); expect((a.foto, a.lewat), (3, 0)); final teks = await bacaTeks(a.berkas); expect(teks, isNot(contains('77123'))); expect(teks, isNot(contains('5000000'))); expect(teks, isNot(contains('Rani'))); final hpBudi = {for (final e in db.docs.entries) e.key: {...e.value}};
      // HP Rani masih kosong
      await db.buang([...db.docs.keys]); final k = await bacaAlbum(a.berkas); expect((k.dari, k.foto.length), ('Budi', 3)); final r = await gabungAlbum(k, a.berkas, ''); expect((r.foto.length, r.gagal), (3, 0)); final g = db.foto(r.trip); expect({for (final f in g) f['oleh']}, {'Budi'}); expect(await db.besar(g.firstWhere((f) => f['ket'] == 'Pagi')).readAsString(), 'satu'); expect(db.docs[r.trip]!['nama'], 'Liburan Bali');
      expect(fotoBaru(k, r.trip), isEmpty); await db.buang([r.foto.first]); expect(fotoBaru(k, r.trip), isEmpty, reason: 'yang dihapus tidak kembali');
      await db.put(foto(4, r.trip, 'Sanur'), 'f4'); await berkasFoto(4, 'empat'); final b = await buatAlbum(r.trip, db.foto(r.trip), await ruang('a2'), nama: 'Rani');
      // kembali ke HP Budi: hanya foto Rani yang baru
      await db.buang([...db.docs.keys]); await db.putBanyak(hpBudi); final k2 = await bacaAlbum(b.berkas); expect(k2.id, k.id); expect([for (final f in fotoBaru(k2, 't')) f['oleh']], ['Rani']); final z = await gabungAlbum(k2, b.berkas, 't'); expect(z.foto, hasLength(1)); expect(db.foto('t'), hasLength(4)); expect(penyumbang(db.foto('t')), {'Rani': 1}); expect(db.docs['t']!['anggaran'], 5000000);
    });
    test('tanpa lokasi: tidak ada titik, nama tempat, video, atau berkas asli', () async {
      await isi(); final a = await buatAlbum('t', db.foto('t'), await ruang('a3'), nama: 'Budi', lokasi: false); expect((a.foto, a.lewat), (2, 1)); final s = await bacaTeks(a.berkas); for (final x in ['Kuta', 'Ubud', '115.1', 'lat']) { expect(s, isNot(contains(x))); }
      final z = ZipDecoder().decodeBytes(await a.berkas.readAsBytes()); expect([for (final f in z) if (f.name.startsWith('foto/')) utf8.decode(f.content)], ['bersih', 'bersih']); asli['perkecil'] = (_) => false; expect((await buatAlbum('t', db.foto('t'), await ruang('a4'), nama: 'B', lokasi: false)).foto, 0);
    });
    test('berkas asing dan isi yang tidak wajar ditolak', () async {
      final d = await ruang('a5'); Future<File> zip(Object? j, [Map<String, String> isi = const {}]) async { final a = Archive()..addFile(ArchiveFile.string('album.json', jsonEncode(j))); isi.forEach((n, s) => a.addFile(ArchiveFile.string(n, s)..compression = CompressionType.none)); final f = File(p.join(d.path, '${db.baru()}.zip')); await f.writeAsBytes(ZipEncoder().encode(a)); return f; }
      final acak = File(p.join(d.path, 'x.zip')); await acak.writeAsString('bukan zip'); for (final f in [acak, await zip({'aplikasi': 'danish'}), await zip([1]), await zip({'harikita': 'album', 'album': '../x', 'trip': {}, 'foto': []})]) { await expectLater(bacaAlbum(f), throwsA(isA<BukanAlbum>())); }
      Doc f(String pid, [Doc x = const {}]) => {'pid': pid, 'x': '.jpg', 'waktu': '2026-05-01T10:00:00', ...x}; const a = 'aaaaaaaa', b = 'bbbbbbbb';
      final k = await bacaAlbum(await zip({'harikita': 'album', 'album': '0123456789abcdef', 'dari': 'x' * 200, 'trip': {'nama': 5, 'mulai': 'kapan', 'akhir': '2026-99-99'}, 'foto': [f(a, {'lat': 999, 'lon': 1, 'kota': 'K' * 500}), f(a), f('../../jahat'), f(b, {'x': '.exe'}), f(b, {'waktu': 'x'}), f('cccccccc'), 7]}, {'foto/$a.jpg': 'ok', 'foto/$b.exe': 'x', 'foto/../../jahat.jpg': 'x'}));
      expect(k.foto, hasLength(1)); expect((k.foto.first['gps'], k.foto.first.s('kota').length, k.dari.length, k.trip['nama'], k.trip['mulai']), (false, 80, 40, 'Liburan bersama', '2026-05-01'));
    });
    testWidgets('dibuka dari WhatsApp lalu digabung ke liburan yang tanggalnya sama', (t) async {
      layar(t); final f = (await t.runAsync(() async { await isi(); final a = await buatAlbum('t', db.foto('t'), await ruang('a6'), nama: 'Budi'); await db.buang([...db.docs.keys]); await db.put(trip('Bali Rani', 'Bali'), 'r'); return a.berkas; }))!;
      await t.pumpWidget(tombol((c) => terimaAlbum(c, f.path))); await t.tap(find.text('mulai')); await sampai(t, find.text('Gabungkan ke Bali Rani')); expect(find.textContaining('dari Budi'), findsOneWidget); await jepret(t, 'album-terima'); await t.tap(find.text('Gabungkan ke Bali Rani')); await sampai(t, find.textContaining('masuk ke Bali Rani')); expect(db.foto('r'), hasLength(3)); expect(db.docs['r']!['nama'], 'Bali Rani'); await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 10));
    });
    for (final (b, k) in suasana) { testWidgets('halaman album ${b.name}', (t) async { layar(t, b: b, skala: k); await t.runAsync(() async { await isi(); await db.put(foto(4, 't', 'Ubud', lebih: {'oleh': 'Rani'}), 'f4'); }); await t.pumpWidget(app(const HalamanAlbum('t'))); await t.pump(const Duration(seconds: 1)); expect(find.text('Rani'), findsOneWidget); await jepret(t, 'album-${b.name}'); await geser(t, n: 2); expect(t.takeException(), isNull); await jepret(t, 'album2-${b.name}'); }); }
  });
}
Future<String> bacaTeks(File f) async => utf8.decode(ZipDecoder().decodeBytes(await f.readAsBytes()).findFile('album.json')!.content);
