import 'dart:io';

import 'package:danish/cadangan.dart';
import 'package:danish/dokumen.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/liburan.dart';
import 'package:danish/notif.dart';
import 'package:danish/ocr.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

Widget _app(Widget h) => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), debugShowCheckedModeBanner: false, home: h);
Widget _daftar() => _app(ListenableBuilder(listenable: db, builder: (c, _) => Scaffold(body: Builder(builder: (c) => ListView(padding: const EdgeInsets.symmetric(horizontal: 18), children: dokumenku(c))))));
String _hari(int n) => ymd(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + n));
/// Gambar kecil sungguhan untuk lampiran.
Future<File> _gambar(String nama) async { final f = File('${kerja.path}/$nama'); await f.writeAsBytes(await File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png').readAsBytes()); return f; }

void main() {
  siapkan('danish_dokumen');
  const kini = '2026-12-28';

  test('menebak tanggal dari tulisan dokumen', () {
    expect(tebakHabis('paspor', ['REPUBLIK INDONESIA', 'Tgl. habis berlaku / Date of expiry', '12 MEI/MAY 2032', 'P<IDNSANTOSO<<BUDI<<<<<<<<<<<<<<<<<<<<<<<<<<<', 'C1234567<8IDN9001011M3205124<<<<<<<<<<<<<<06'], kini), '2032-05-12');
    expect(tebakHabis('paspor', ['Date of issue', '12 MEI/MAY 2022', 'Date of expiry', '12 MEI/MAY 2032'], kini), '2032-05-12');
    expect(tebakHabis('sim', ['SURAT IZIN MENGEMUDI', 'JAKARTA, 03-02-1990', 'Berlaku s/d 14-08-2029'], kini), '2029-08-14');
    expect(tebakHabis('stnk', ['TANGGAL 10-01-2026', 'BERLAKU SAMPAI', '10-01-2027', 'NO RANGKA MH1234567890'], kini), '2027-01-10');
    expect(tebakHabis('garansi', ['Toko Elektronik Jaya', '20/11/2026 14:33', 'TOTAL 4.500.000'], kini), '2027-11-20');
    expect(tebakHabis('tiket', ['Booking 20 Des 2026', 'Berangkat 14 Jan 2027 08:30', 'Pulang 20 Jan 2027'], kini), '2027-01-14'); expect(tebakHabis('tiket', ['Tidak ada tanggal'], kini), null);
  });
  test('status dan pengingat', () async {
    Doc d(String j, String h) => {'jenis': j, 'habis': h, 'nama': 'X'};
    expect([statusDok(d('sim', '2027-01-10'), kini).teks, statusDok(d('sim', '2026-12-28'), kini).teks, statusDok(d('sim', '2028-01-10'), kini).teks, statusDok(d('sim', '2026-12-01'), kini).teks, statusDok(d('garansi', '2026-12-01'), kini).teks, statusDok(d('paspor', '2027-06-20'), kini).teks, statusDok(d('tiket', '2026-12-29'), kini).teks, statusDok(d('lain', ''), kini).teks], ['Habis 13 hari lagi, 10 Jan 2027', 'Habis hari ini, 28 Des 2026', 'Berlaku sampai 10 Jan 2028', 'Habis sejak 1 Des 2026', 'Garansi habis sejak 1 Des 2026', 'Habis 5 bulan lagi, 20 Jun 2027', 'Selasa, 29 Desember, besok', '']);
    await db.putBanyak({'a': {'k': 'dok', 'nama': 'SIM A', 'jenis': 'sim', 'habis': _hari(20)}, 'b': {'k': 'dok', 'nama': 'Paspor', 'jenis': 'paspor', 'habis': _hari(400)}, 'c': {'k': 'dok', 'nama': 'Tiket', 'jenis': 'tiket', 'habis': _hari(5)}, 'd': {'k': 'dok', 'nama': 'Kulkas', 'jenis': 'garansi', 'habis': _hari(-5)}, 'e': {'k': 'dok', 'nama': 'STNK', 'jenis': 'stnk', 'habis': _hari(-90)}});
    expect(dokPerlu().map((x) => x['nama']), ['SIM A']); final n = [for (final x in Notif.susun(DateTime.now())) if (!x.j.contains('Harikita')) x]; expect(n.where((x) => x.j == 'SIM A').length, 2); expect(n.where((x) => x.j == 'Paspor').map((x) => x.i.contains('6 bulan')), [true, false, false]); expect(n.singleWhere((x) => x.j == 'Tiket').w.hour, 18); expect(n.any((x) => x.j == 'Kulkas' || x.j == 'STNK'), false);
  });
  test('paspor diperiksa untuk liburan luar negeri', () async {
    await db.put({'k': 'dok', 'nama': 'Paspor', 'jenis': 'paspor', 'habis': _hari(100)}, 'p'); Doc t(int a, int z, {String mata = '', String tujuan = ''}) => {'mulai': _hari(a), 'akhir': _hari(z), 'mata': mata, 'tujuan': tujuan};
    expect(cekPaspor(t(10, 20)), null); expect(cekPaspor(t(10, 20, mata: 'JPY')), contains('6 bulan')); expect(cekPaspor(t(95, 120, mata: 'JPY')), contains('sebelum liburan ini selesai')); expect(cekPaspor(t(-20, -10, mata: 'JPY')), null); await db.put({'k': 'dok', 'nama': 'Paspor', 'jenis': 'paspor', 'habis': _hari(900)}, 'p'); expect(cekPaspor(t(10, 20, mata: 'JPY')), null);
  });

  testWidgets('menyimpan garansi dengan foto, tanggal terbaca sendiri', (t) async {
    layar(t); bacaGambar = (_) async => [(t: 'Toko Jaya', x: 0, z: 100, y: 10, h: 10), (t: 'Tanggal ${tglP(_hari(-10))}', x: 0, z: 100, y: 40, h: 10)]; late File g; await t.runAsync(() async => g = await _gambar('struk.png')); await t.pumpWidget(_app(Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => isiDok(c, jenis: 'garansi', berkas: [g.path]), child: const Text('mulai'))))));
    await t.tap(find.text('mulai')); await tunggu(t); expect(find.text('Simpan garansi'), findsOneWidget); expect(find.textContaining('Tanggal terisi'), findsOneWidget); final habis = tambahBulan(_hari(-10), 12); expect(find.text(tglP(habis)), findsOneWidget); await jepret(t, 'dok-isi'); await t.enterText(find.byKey(const ValueKey('f-nama')), 'Kulkas'); await simpan(t, find.text('Simpan'));
    final d = db.all('dok').single; expect((d['nama'], d['jenis'], d['habis']), ('Kulkas', 'garansi', habis)); expect(berkasDok(d.ld('berkas').single).existsSync(), true); await habiskanPesan(t);
  });
  for (final (b, skala) in suasana) { testWidgets('daftar, halaman, dan hapus ($skala)', (t) async {
    layar(t, b: b, skala: skala); await t.runAsync(() async {
      final g = await _gambar('x.png'); for (final a in ['a1.png', 'a2.png']) { await g.copy('${db.dasar.path}/dokumen/$a'); }
      await db.putBanyak({'t': {'k': 'trip', 'nama': 'Tokyo', 'mulai': _hari(20), 'akhir': _hari(27), 'mata': 'JPY', 'tujuan': '', 'bawa': <Doc>[], 'rencana': <Doc>[]}, 'a': {'k': 'dok', 'nama': 'SIM A', 'jenis': 'sim', 'habis': _hari(12), 'berkas': [{'a': 'a1.png', 'n': 'depan.png'}, {'a': 'hilang.png', 'n': 'x'}]}, 'b': {'k': 'dok', 'nama': 'Paspor', 'jenis': 'paspor', 'habis': _hari(150), 'berkas': <Doc>[]}, 'c': {'k': 'dok', 'nama': 'Tiket pesawat', 'jenis': 'tiket', 'habis': _hari(20), 'trip': 't', 'berkas': [{'a': 'a2.png', 'n': 'tiket.png'}]}, 'd': {'k': 'dok', 'nama': 'Kartu keluarga', 'jenis': 'identitas', 'habis': '', 'berkas': <Doc>[]}});
    });
    await t.pumpWidget(_daftar()); await t.pumpAndSettle(); expect(find.text('Perjalanan'), findsOneWidget); await jepret(t, 'dok-daftar-${b.name}'); await tekan(t, find.text('SIM A')); await tunggu(t); expect(find.textContaining('tidak ikut di cadangan'), findsOneWidget); expect(find.text('Sudah diperpanjang'), findsOneWidget); await jepret(t, 'dok-sim-${b.name}');
    await tekan(t, find.text('Sudah diperpanjang')); expect(find.text(tglP(tambahBulan(_hari(12), 60))), findsOneWidget); await simpan(t, find.text('Simpan')); expect(db.get('a')!['habis'], tambahBulan(_hari(12), 60)); await habiskanPesan(t);
    await tekan(t, find.byTooltip('Ubah dokumen')); await simpan(t, find.text('Hapus')); expect(db.get('a'), null); expect(find.text('Dokumen'), findsOneWidget); await t.tap(find.text('Urungkan')); await tunggu(t); expect(db.get('a'), isNotNull); await habiskanPesan(t);
    await t.pumpWidget(_app(const HalamanTrip('t'))); await tunggu(t); await tekan(t, find.text('Berkas')); expect(find.textContaining('6 bulan'), findsOneWidget); await geser(t, n: 1); await t.pumpAndSettle(); expect(find.text('Tiket pesawat'), findsOneWidget); expect(find.text('Selalu dibawa'), findsOneWidget); await jepret(t, 'dok-trip-${b.name}'); expect(t.takeException(), null);
  }); }
  test('berkas yang dilepas dibuang, dan cadangan membawa dokumen', () async {
    final g = await _gambar('y.png'); for (final a in ['b1.png', 'b2.png']) { await g.copy('${db.dasar.path}/dokumen/$a'); } await db.putBanyak({'a': {'k': 'dok', 'nama': 'SIM A', 'jenis': 'sim', 'habis': '', 'berkas': [{'a': 'b1.png', 'n': ''}]}, 's_z': {'k': 'sampah', 'dok': ['b1.png', 'b2.png']}});
    await db.kosongkanSampah(); expect([File('${db.dasar.path}/dokumen/b1.png').existsSync(), File('${db.dasar.path}/dokumen/b2.png').existsSync()], [true, false]);
    final z = await buatCadangan(Directory('${kerja.path}/zip')); await db.buang(['a']); await File('${db.dasar.path}/dokumen/b1.png').delete(); final d = await Directory('${kerja.path}/pulih').create(); await pulihkan(z, d); expect(db.get('a')!['nama'], 'SIM A'); expect(File('${db.dasar.path}/dokumen/b1.png').existsSync(), true);
  });
}
