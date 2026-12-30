import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:danish/asli.dart';
import 'package:danish/buku_tempel.dart';
import 'package:danish/cadangan.dart';
import 'package:danish/drive.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/notif.dart';
import 'package:danish/seni.dart';
import 'package:danish/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'alat.dart';

/// Google Drive tiruan: mengerjakan daftar yang ditulis Harikita persis seperti bagian Android, tetapi ke dalam ingatan.
class DriveTiruan {
  final isi = <String, ({String id, String nama, String folder, Uint8List b, String tanda})>{}; var nomor = 0, unduhan = 0, kirim = 0; var waktu = <String, DateTime>{}; String galat = ''; int? putusSetelah; Map<String, Object?> keadaan = {'akhir': 0, 'galat': '', 'sisa': 0, 'wifi': true, 'hp': 'Pixel 6', 'akun': 'contoh@danish.test', 'batas': 15000000000, 'pakai': 4200000000};
  Never gagal(String s) => throw PlatformException(code: 'drive', message: s, details: s);
  void pasang() {
    asli['driveKeadaan'] = (_) { final f = File(p.join(db.dasar.path, 'drive', 'daftar.json')), t = {for (final e in isi.entries) if (e.key.startsWith('drive/catatan-')) e.value.tanda}; return {...keadaan, 'beda': f.existsSync() && ((jsonDecode(f.readAsStringSync()) as Map)['berkas'] as List).any((x) => '${(x as Map)['jalur']}'.startsWith('drive/') && !t.contains(x['tanda']))}; }; asli['driveJadwal'] = (_) => null; asli['driveHenti'] = (_) => null; asli['driveLanjut'] = (_) => null; asli['driveKeluar'] = (_) => null; asli['sidik'] = (_) => {'paket': 'id.danish.app', 'sha1': 'AA:BB:CC'};
    asli['driveMasuk'] = (_) => galat.isNotEmpty ? gagal(galat) : {'akun': 'contoh@danish.test', 'batas': 15000000000, 'pakai': 4200000000};
    asli['driveCadangkan'] = (_) {
      if (galat.isNotEmpty) { keadaan = {...keadaan, 'galat': galat, 'sisa': 3}; gagal(galat); } final d = jsonDecode(File(p.join(db.dasar.path, 'drive', 'daftar.json')).readAsStringSync()) as Map; kirim = 0;
      for (final x in d['berkas'] as List) { final j = x['jalur'] as String, f = File(p.join('${d['dasar']}', j)), t = '${x['tanda'] ?? ''}'; if (!f.existsSync() || isi[j] != null && (x['ubah'] != true || isi[j]!.tanda == t)) continue; isi[j] = (id: isi[j]?.id ?? 'id${nomor++}', nama: '${x['nama']}', folder: '${x['folder']}', b: f.readAsBytesSync(), tanda: t); kirim++; }
      keadaan = {...keadaan, 'akhir': DateTime.now().millisecondsSinceEpoch, 'galat': '', 'sisa': 0}; return {'baru': kirim};
    };
    asli['driveIsi'] = (_) => [for (final e in isi.entries) {'jalur': e.key, 'id': e.value.id, 'besar': e.value.b.length, 'nama': e.value.nama, 'waktu': waktu[e.key]?.toUtc().toIso8601String() ?? ''}];
    asli['driveUnduh'] = (a) { if (putusSetelah != null && unduhan >= putusSetelah!) gagal('jaringan'); final x = isi.values.where((y) => y.id == (a as Map)['id']).firstOrNull; if (x == null) gagal('hilang'); unduhan++; File('${(a as Map)['ke']}').writeAsBytesSync(x.b); return true; };
    asli['perkecil'] = (a) { File('${(a as Map)['ke']}').writeAsStringSync('kecil'); return true; };
  }
}

void main() {
  siapkan('drive'); late DriveTiruan D;
  setUp(() { D = DriveTiruan()..pasang(); Awan.jalan = false; Awan.tulisan = null; Awan.dihentikan = false; Awan.tahan = false; Awan.keadaan.value = const {}; Awan.ambil.value = null; Asli.drive.value = null; for (final d in ['foto', 'kecil', 'buku', 'dokumen', 'drive']) { for (final f in Directory(p.join(db.dasar.path, d)).listSync()) { f.deleteSync(); } } });
  File di(String j) => File(p.join(db.dasar.path, j));
  Future<void> contoh() async {
    await seni.muat(); await db.putBanyak({'t': {'k': 'trip', 'nama': 'Akhir tahun: Bali/Lombok', 'mulai': '2026-12-27', 'akhir': '2027-01-01'}, 'u': {'k': 'tx', 'tipe': 'keluar', 'jml': 5000, 'kat': 'Lainnya', 'tgl': '2026-12-28', 'cat': 'Es kelapa'},
      for (var i = 0; i < 9; i++) 'f$i': {'k': 'photo', 'a': 'f$i.jpg', 'trip': i < 7 ? 't' : '', 'waktu': '2026-12-28T1$i:05:00', 'kota': 'Kuta'}, 'v': {'k': 'photo', 'a': 'v.mp4', 'video': true, 'trip': 't', 'waktu': '2026-12-28T20:00:00'},
      's': {'k': 'strip', 'file': 'strip_a.jpg', 'trip': 't', 'waktu': '2026-12-28T19:30:00', 'judul': 'Malam di Kuta'}, 'd': {'k': 'dok', 'nama': 'Paspor', 'jenis': 'paspor', 'berkas': [{'a': 'paspor1.png'}]}});
    for (var i = 0; i < 9; i++) { di('foto/f$i.jpg').writeAsStringSync('foto$i'); di('kecil/f$i.jpg').writeAsStringSync('k$i'); } di('foto/v.mp4').writeAsStringSync('video'); di('kecil/v.jpg').writeAsStringSync('kv'); di('buku/strip_a.jpg').writeAsStringSync('strip'); di('buku/potong_b.png').writeAsStringSync('potong'); di('dokumen/paspor1.png').writeAsStringSync('paspor');
    await simpanBuku({'id': 'b', 'k': 'buku', 'trip': 't', 'nama': 'Buku Bali', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [{'id': 'h', 'tl': 0, 'hari': '2026-12-28', 'item': <Doc>[{'j': 'foto', 'f': 'b:potong_b.png'}]}]);
    await db.setelLokal({'drive': true, 'pin': 'rahasia'});
  }
  Future<void> hpBaru() async { await db.buang([...db.docs.keys]); for (final d in ['foto', 'kecil', 'buku', 'dokumen', 'drive']) { for (final f in Directory(p.join(db.dasar.path, d)).listSync()) { f.deleteSync(); } } }

  test('daftar berkas: nama rapi, video dan dokumen hanya kalau dinyalakan', () async {
    await contoh(); List<String> j() => [for (final x in Awan.berkas()) x.s('jalur')]; Doc satu(String n) => Awan.berkas().firstWhere((x) => x['jalur'] == n);
    expect(j(), containsAll(['foto/f0.jpg', 'foto/f8.jpg', 'buku/strip_a.jpg', 'buku/potong_b.png'])); expect(j().any((x) => x.contains('v.') || x.contains('paspor')), false);
    expect(satu('foto/f0.jpg')['nama'], '2026-12-28 10.05 Kuta.jpg'); expect(satu('foto/f0.jpg')['folder'], 'Foto/Akhir tahun Bali Lombok'); expect(satu('foto/f8.jpg')['folder'], 'Foto/Tanpa album'); expect(satu('buku/strip_a.jpg')['nama'], '2026-12-28 19.30 Malam di Kuta.jpg'); expect(satu('buku/strip_a.jpg')['folder'], 'Photobooth/Akhir tahun Bali Lombok');
    await db.setel({'driveVideo': true, 'driveDok': true}); expect(j(), containsAll(['foto/v.mp4', 'kecil/v.jpg', 'dokumen/paspor1.png'])); expect(satu('foto/v.mp4')['mime'], 'video/mp4'); expect(satu('dokumen/paspor1.png')['nama'], 'Paspor.png');
    await db.put({...db.get('t')!, 'nama': 'x' * 400}); expect(satu('foto/f0.jpg').s('folder').length, lessThan(100));
  });
  test('catatan harian tanpa PIN, hanya ditulis ulang kalau berubah', () async {
    await contoh(); await db.setelLokal({'drive': false}); await Awan.siapkan(); expect(di('drive/daftar.json').existsSync(), false, reason: 'mati berarti diam'); await db.setelLokal({'drive': true}); await Awan.siapkan();
    Map<dynamic, dynamic> catatan() => ((jsonDecode(di('drive/daftar.json').readAsStringSync()) as Map)['berkas'] as List).first as Map; final a = catatan(), isi = di('${a['jalur']}').readAsStringSync(); expect(isi.contains('rahasia'), false); expect(bacaCadangan(isi).keys, containsAll(['t', 'u', 'b', 'h', 's'])); expect(a['ubah'], true);
    await Awan.siapkan(); expect(catatan()['tanda'], a['tanda']); await db.put({'k': 'tx', 'tipe': 'keluar', 'jml': 1, 'kat': 'Lainnya', 'tgl': hariIni, 'cat': ''}, 'u2'); await Awan.siapkan(); expect(catatan()['tanda'], isNot(a['tanda'])); expect(Directory(p.join(db.dasar.path, 'drive')).listSync().where((x) => p.basename(x.path).startsWith('catatan-')), hasLength(1));
  });
  test('kaset suara ikut kembali, jepretan yang tidak jadi dipakai tidak ikut terkirim', () async {
    await contoh(); await db.put({'k': 'kaset', 'a': 'kaset_o.m4a', 'dur': 5, 'nama': 'Ombak Kuta', 'trip': 't'}, 'k_kaset_o.m4a'); di('buku/kaset_o.m4a').writeAsStringSync('ombak'); di('buku/instan_z.jpg').writeAsStringSync('batal');
    await Awan.cadangkan(); expect(D.isi.keys, contains('buku/kaset_o.m4a')); expect(D.isi.keys, isNot(contains('buku/instan_z.jpg'))); await hpBaru(); final I = await Asli.driveIsi(); await Awan.pulih(Awan.tersedia(I).single.id, I);
    expect(db.get('k_kaset_o.m4a')?['nama'], 'Ombak Kuta'); expect(di('buku/kaset_o.m4a').readAsStringSync(), 'ombak'); await gabungCadangan({'../jahat': {'k': 'tx'}, 'a..b': {'k': 'tx'}, 'a/b': {'k': 'tx'}, '.x': {'k': 'tx'}}.entries, Directory('${db.dasar.path}/tidak-ada')); expect(db.docs.keys.where((x) => x.contains('jahat') || x.contains('..') || x.contains('/') || x.startsWith('.')), isEmpty);
  });
  test('HP hilang: semuanya kembali dari Drive', () async {
    await contoh(); expect(await Awan.cadangkan(), true); expect(D.kirim, 1 + 9 + 2); expect(db.setelan['cadangan'], hariIni); await Awan.cadangkan(); expect(D.kirim, 0, reason: 'yang sudah ada tidak dikirim lagi'); await db.put({...db.get('u')!, 'jml': 6000}); await Awan.cadangkan(); expect(D.kirim, 1, reason: 'hanya catatannya yang berubah');
    await db.buangFoto([db.get('f3')!]); await Awan.cadangkan(); expect(D.isi.containsKey('foto/f3.jpg'), true, reason: 'yang dihapus di Harikita tetap di Drive'); await hpBaru();
    final I = await Asli.driveIsi(), A = Awan.tersedia(I); expect(A.single.hp, 'Pixel 6'); expect(A.single.tgl, hariIni); final r = await Awan.pulih(A.single.id, I);
    expect(r.foto, 8); expect(db.docs.containsKey('f3'), false); expect(di('foto/f3.jpg').existsSync(), false); expect(di('foto/f8.jpg').readAsStringSync(), 'foto8'); expect(di('kecil/f0.jpg').readAsStringSync(), 'kecil'); expect(di('buku/strip_a.jpg').readAsStringSync(), 'strip'); expect(bukuUtuh('b')!.ld('hal').single['hari'], '2026-12-28'); expect(db.docs['u']!['cat'], 'Es kelapa'); expect(db.docs.containsKey('v'), false, reason: 'videonya tidak ikut disalin'); expect(db.lokal.containsKey('pin'), false); expect(Awan.ambil.value, null);
  });
  test('pemulihan yang terputus dilanjutkan, bukan diulang', () async {
    await contoh(); await Awan.cadangkan(); await hpBaru(); final I = await Asli.driveIsi(), id = Awan.tersedia(I).single.id; D.putusSetelah = 6;
    await expectLater(Awan.pulih(id, I), throwsA(isA<PlatformException>())); expect(db.docs['t']!['nama'], startsWith('Akhir tahun')); final sudah = db.all('photo').length; expect(sudah, inInclusiveRange(1, 8)); expect(Awan.ambil.value, null);
    D..putusSetelah = null..unduhan = 0; final r = await Awan.pulih(id, I); expect(r.foto, 9); expect(D.unduhan, lessThan(9)); expect(db.all('photo'), hasLength(9));
  });
  test('melanjutkan pemulihan tidak menimpa yang sudah diubah sejak terputus', () async {
    await contoh(); await Awan.cadangkan(); await hpBaru(); await db.setelLokal({'drive': true}); final I = await Asli.driveIsi(), a = Awan.tersedia(I).single; D.putusSetelah = 0; await expectLater(Awan.pulih(a.id, I), throwsA(isA<PlatformException>())); expect(Awan.tertunda, a.kode); expect(db.lokal.b('pulihIsi'), false); expect(db.docs.containsKey('t'), false);
    D..putusSetelah = 7..unduhan = 0; await expectLater(Awan.pulih(a.id, I, lanjut: true), throwsA(isA<PlatformException>())); expect(Awan.tertunda, a.kode); expect(db.lokal.b('pulihIsi'), true); final ada = db.all('photo'); expect(ada.length, inInclusiveRange(2, 8));
    await db.put({...db.get('t')!, 'nama': 'Nama baru'}); await db.put({...ada[0], 'ket': 'Ditulis setelah terputus'}); await db.buangFoto([ada[1]]); D.putusSetelah = null; await Awan.pulih(a.id, I, lanjut: true);
    expect(Awan.tertunda, ''); expect(db.docs['t']!['nama'], 'Nama baru'); expect(db.get(ada[0].s('id'))!['ket'], 'Ditulis setelah terputus'); expect(db.docs.containsKey(ada[1].s('id')), false, reason: 'yang sudah dibuang tidak muncul lagi'); expect(db.all('photo'), hasLength(8)); await Awan.putus(); expect(db.lokal['pulih'], '');
  });
  test('Harikita yang masih kosong tidak menjadi cadangan terbaru', () async {
    int k() => panggilan.where((x) => x.method == 'driveCadangkan').length; await contoh(); await Awan.cadangkan(); await hpBaru(); await db.setelLokal({'drive': true}); await Awan.baca(); final a = k(); await Awan.segarkan(); await Awan.segarkan(baru: true); expect(k(), a); expect(D.isi.keys.where((x) => x.startsWith('drive/')), hasLength(1));
    await db.put({'k': 'tugas', 'teks': 'Beli koper'}, 'g'); await Awan.segarkan(baru: true); expect(k(), a + 1);
  });
  test('dua HP memakai Drive yang sama', () async {
    await contoh(); await Awan.cadangkan(); final satu = db.lokal['perangkat']; await hpBaru(); D.keadaan = {...D.keadaan, 'hp': 'Galaxy A54'}; await db.put({'k': 'trip', 'nama': 'Jogja', 'mulai': '2026-11-01', 'akhir': '2026-11-03'}, 'j'); await db.setelLokal({'drive': true}); await Awan.baca(); await Awan.cadangkan();
    final A = Awan.tersedia(await Asli.driveIsi()); expect(A.map((x) => x.hp).toSet(), {'Pixel 6', 'Galaxy A54'}); expect(db.lokal['perangkat'], isNot(satu)); expect(D.isi.keys.where((x) => x.startsWith('drive/')), hasLength(2));
    expect(Awan.tersedia([{'jalur': 'drive/catatan-2026-12-01-abc.json', 'id': 'a', 'nama': 'x'}, {'jalur': 'drive/catatan-2026-12-20-abc.json', 'id': 'b', 'nama': 'x'}, {'jalur': 'foto/a.jpg', 'id': 'c'}]).single.id, 'b');
    final B = Awan.tersedia([{'jalur': 'drive/catatan-2026-12-20-abc.json', 'id': 'a', 'nama': 'x', 'waktu': '2026-12-20T03:00:00.000Z'}, {'jalur': 'drive/catatan-2026-12-20-def.json', 'id': 'b', 'nama': 'x', 'waktu': '2026-12-20T09:30:00.000Z'}, {'jalur': 'drive/catatan-2026-12-19-ghi.json', 'id': 'c', 'nama': 'x'}]); expect(B.map((x) => x.id), ['b', 'a', 'c'], reason: 'jam menentukan kalau tanggalnya sama'); expect(B.first.waktu, DateTime.utc(2026, 12, 20, 9, 30).toLocal());
  });
  test('ditinggal: sisanya diserahkan ke belakang layar', () async {
    int n() => panggilan.where((x) => x.method == 'driveLanjut').length; await Awan.pergi(); expect(n(), 0); await contoh(); await Awan.pergi(); expect(n(), 1); await Awan.hentikan(); await Awan.pergi(); expect(n(), 1, reason: 'pengguna sendiri yang menghentikan'); await Awan.cadangkan(); await Awan.pergi(); expect(n(), 2);
    int k() => panggilan.where((x) => x.method == 'driveCadangkan').length; final a = k(); await Awan.segarkan(); expect(k(), a, reason: 'baru saja disalin'); await Awan.segarkan(baru: true); expect(k(), a + 1); int l() => panggilan.where((x) => x.method == 'driveLanjut').length; final b = l(); D.keadaan = {...D.keadaan, 'wifi': false}; await Awan.segarkan(baru: true); expect((k(), l()), (a + 1, b + 1), reason: 'menunggu Wi-Fi, dititipkan ke belakang layar'); expect((panggilan.last.method == 'driveKeadaan', (panggilan.lastWhere((x) => x.method == 'driveLanjut').arguments as Map)['seluler']), (true, false)); D.keadaan = {...D.keadaan, 'galat': 'masuk'}; await Awan.segarkan(baru: true); expect(l(), b + 1, reason: 'menunggu pengguna masuk lagi'); D.keadaan = {...D.keadaan, 'galat': ''}; await db.setelLokal({'driveSeluler': true}); await Awan.segarkan(baru: true); expect(k(), a + 2); D.keadaan = {...D.keadaan, 'jalan': true}; await Awan.segarkan(baru: true); expect(k(), a + 2, reason: 'tugas belakang layar sedang jalan'); expect(Awan.menyalin, true);
  });
  test('yang tertunda menyusul sendiri begitu gilirannya tiba', () async {
    int k() => panggilan.where((x) => x.method == 'driveCadangkan').length; int l() => panggilan.where((x) => x.method == 'driveLanjut').length; Future<void> usai() async { Asli.kabar['driveUsai']!.value++; await Future<void>.delayed(const Duration(milliseconds: 400)); }
    await contoh(); await Awan.baca(); await usai(); D.keadaan = {...D.keadaan, 'jalan': true}; var a = k(); await Awan.segarkan(); expect(k(), a, reason: 'tugas belakang layar masih jalan'); D.keadaan = {...D.keadaan, 'jalan': false}; await usai(); expect(k(), a + 1); await usai(); expect(k(), a + 1, reason: 'cukup sekali');
    D.galat = 'sibuk'; expect(await Awan.cadangkan(), false); D.galat = ''; a = k(); await usai(); expect(k(), a + 1); final b = l(); D.galat = 'jaringan'; await Awan.cadangkan(diam: true); expect(l(), b + 1, reason: 'sisanya dilanjutkan belakang layar'); D.galat = 'wifi'; await Awan.cadangkan(diam: true); expect(l(), b + 2); D.galat = 'masuk'; await Awan.cadangkan(diam: true); await Awan.pergi(); expect(l(), b + 2, reason: 'menunggu pengguna masuk lagi');
  });
  test('pilihan video dan dokumen ikut ke HP baru', () async {
    await contoh(); await db.setel({'driveVideo': true}); await Awan.cadangkan(); await hpBaru(); final I = await Asli.driveIsi(); expect(I.any((x) => x['jalur'] == 'foto/v.mp4'), true); await Awan.pulih(Awan.tersedia(I).single.id, I); expect(db.setelan.b('driveVideo'), true); expect(db.setelan.b('driveDok'), false); expect(di('foto/v.mp4').readAsStringSync(), 'video'); expect(di('kecil/v.jpg').readAsStringSync(), 'kv');
  });
  test('berkas buku yang tidak dipakai lagi disapu setelah dua hari', () async {
    await contoh(); di('buku/foto_lepas.jpg').writeAsStringSync('x'); expect(await db.sapuBuku(), 0); expect(await db.sapuBuku(DateTime.now().add(const Duration(days: 3))), 1); expect(di('buku/foto_lepas.jpg').existsSync(), false); expect(di('buku/strip_a.jpg').existsSync(), true); expect(di('buku/potong_b.png').existsSync(), true);
  });
  test('cadangan zip membawa berkas buku', () async {
    await contoh(); final z = await buatCadangan(Directory('${kerja.path}/zip')); await hpBaru(); await pulihkan(z, Directory('${kerja.path}/pulzip')); expect(di('buku/strip_a.jpg').readAsStringSync(), 'strip'); expect(di('foto/v.mp4').existsSync(), true); expect(bukuUtuh('b'), isNotNull);
  });
  test('pengingat halaman malam, film, dan cadangan', () async {
    await contoh(); await db.setelLokal({'drive': false}); final k = DateTime(2026, 12, 28, 9); List<({DateTime w, String j, String i})> n() => Notif.susun(k); Iterable<String> malam() => [for (final x in n()) if (x.w.hour == 20 && x.w.day == 29) x.i];
    expect(malam().single, 'Tulis ceritanya, lalu tempel satu halaman di Buku Bali.'); expect([for (final x in n()) if (x.w == DateTime(2026, 12, 28, 20)) x.i].single, startsWith('Tulis cerita'), reason: 'halaman tanggal itu sudah ada'); await db.setel({'ingatCerita': false}); expect(malam().single, 'Tempel foto hari ini di Buku Bali.'); await db.setel({'ingatHalaman': false}); expect(malam(), isEmpty);
    await db.put({'k': 'rol', 'trip': 't', 'mulai': '2026-12-28', 'foto': [{'f': 'a', 'w': '2026-12-28T08:00:00'}, {'f': 'b', 'w': '2026-12-28T08:30:00'}, {'f': 'c', 'w': '2026-12-20T08:30:00'}]}, 'r'); final f = n().singleWhere((x) => x.j == 'Filmnya sudah jadi'); expect(f.w, DateTime(2026, 12, 29, 7)); expect(f.i, startsWith('2 foto'));
    await db.setel({'cadangan': '2026-12-20'}); expect(n().any((x) => x.j == 'Waktunya mencadangkan Harikita'), true); await db.setelLokal({'drive': true}); expect(n().any((x) => x.j == 'Waktunya mencadangkan Harikita'), false); expect(n().any((x) => x.j == 'Cek cadangan Harikita'), true);
  });

  Future<void> buka(WidgetTester t, Widget x, {Brightness b = Brightness.light, double skala = 1}) async { layar(t, b: b, skala: skala); await t.pumpWidget(MaterialApp(key: UniqueKey(), scaffoldMessengerKey: pesanKey, theme: tema(b), home: x)); await tunggu(t); }
  Future<void> beres(WidgetTester t) async { await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 9)); }
  testWidgets('HP baru: hubungkan, ditawari memulihkan, lalu isinya kembali', (t) async {
    await t.runAsync(() async { await contoh(); await Awan.cadangkan(); await hpBaru(); D.keadaan = {...D.keadaan, 'akhir': 0}; }); await buka(t, const HalamanDrive()); await t.scrollUntilVisible(find.text('Hubungkan Google Drive'), 200); await t.pumpAndSettle(); await t.tap(find.text('Hubungkan Google Drive')); await sampai(t, find.text('Pulihkan dari Drive?')); expect(find.textContaining('Cadangan Pixel 6'), findsOneWidget); await t.tap(find.text('Pulihkan')); await sampai(t, find.textContaining('9 foto dan')); expect(db.all('photo'), hasLength(9)); await sampai(t, find.text('Semua sudah tersimpan')); expect(D.isi.keys.where((x) => x.startsWith('drive/')), hasLength(2), reason: 'HP baru langsung punya cadangannya sendiri'); expect(Awan.tahan, false); await beres(t);
  });
  testWidgets('belum terdaftar: dua kodenya bisa disalin', (t) async {
    D.galat = 'daftar'; await buka(t, const HalamanDrive()); await t.scrollUntilVisible(find.text('Hubungkan Google Drive'), 200); await t.pumpAndSettle(); await t.tap(find.text('Hubungkan Google Drive')); await sampai(t, find.text('Harikita perlu didaftarkan sekali')); expect(find.text('AA:BB:CC'), findsOneWidget); await t.tap(find.byTooltip('Salin Sidik jari SHA-1')); await tunggu(t, n: 2); await t.tap(find.text('Mengerti')); await tunggu(t); expect(Awan.aktif, false); expect(Awan.tahan, false); await beres(t);
  });
  testWidgets('izin Google gagal: disebut sebabnya, dibatalkan: diam saja', (t) async {
    D.galat = 'masuk'; await buka(t, const HalamanDrive()); await t.scrollUntilVisible(find.text('Hubungkan Google Drive'), 200); await t.pumpAndSettle(); await t.tap(find.text('Hubungkan Google Drive')); await sampai(t, find.text('Google belum memberi izin. Coba hubungkan sekali lagi.')); expect(Awan.aktif, false); await t.pump(const Duration(seconds: 6)); await t.pumpAndSettle();
    D.galat = 'batal'; await t.tap(find.text('Hubungkan Google Drive')); await tunggu(t, n: 4); expect(find.byType(SnackBar), findsNothing); expect(find.text('Hubungkan Google Drive'), findsOneWidget); expect(Awan.tahan, false); await beres(t);
  });
  testWidgets('Drive penuh, masuk lagi, dan putuskan', (t) async {
    await t.runAsync(contoh); D.galat = 'penuh'; await buka(t, const Scaffold(body: SingleChildScrollView(child: PanelDrive()))); expect(find.text('Cadangan Google Drive berhenti'), findsNothing); await t.runAsync(() => Awan.cadangkan(diam: true)); await tunggu(t); expect(find.text('Cadangan Google Drive berhenti'), findsOneWidget); await t.tap(find.text('Buka Google Drive')); await tunggu(t); expect(find.text('Drive Anda penuh'), findsOneWidget);
    D.galat = ''; await t.tap(find.text('Salin sekarang')); await sampai(t, find.text('Semua sudah tersimpan')); D.galat = 'masuk'; await t.tap(find.text('Salin sekarang')); await sampai(t, find.text('Perlu masuk lagi')); D.galat = ''; await t.tap(find.text('Sambungkan lagi')); await sampai(t, find.text('Semua sudah tersimpan')); await t.pump(const Duration(seconds: 6)); await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Putuskan Google Drive'), 200); await t.pumpAndSettle(); await t.tap(find.text('Putuskan Google Drive')); await t.pumpAndSettle(); await t.tap(find.text('Putuskan')); await sampai(t, find.text('Simpan semua kenangan di Google Drive Anda')); expect(Awan.aktif, false); expect(D.isi, isNotEmpty); expect(panggilan.any((x) => x.method == 'driveKeluar'), true); await beres(t);
  });
  testWidgets('perubahan setelah menyalin terlihat di halaman Drive', (t) async {
    Future<void> lihat() async { await buka(t, HalamanDrive(key: UniqueKey())); await t.runAsync(Awan.periksa); await tunggu(t); }
    await t.runAsync(() async { await contoh(); await db.setel({'tampilan': 'terang'}); await Awan.cadangkan(); }); expect(db.setelan['cadangan'], hariIni); await lihat(); expect(find.text('Semua sudah tersimpan'), findsOneWidget, reason: 'tanggal cadangan bukan perubahan');
    final u = db.docs.remove('u')!; db.docs['u'] = u; await lihat(); expect(find.text('Semua sudah tersimpan'), findsOneWidget, reason: 'urutannya saja yang berganti'); final b = {for (final e in D.isi.entries) if (e.key.startsWith('drive/catatan-')) e.key: (jsonDecode(utf8.decode(e.value.b)) as Map)['docs']}; expect((b.values.single as Map).keys, containsAll(['t', 'u', 'b', 'h', 'f8', 'setelan'])); expect((b.values.single as Map).containsKey('lokal'), false);
    await t.runAsync(() => db.put({...db.get('h')!, 'tl': 3})); await buka(t, HalamanDrive(key: UniqueKey())); await sampai(t, find.text('Ada perubahan baru')); expect(find.textContaining('Perubahan sesudahnya disalin sendiri nanti'), findsOneWidget); D.keadaan = {...D.keadaan, 'wifi': false}; await buka(t, HalamanDrive(key: UniqueKey())); await sampai(t, find.textContaining('Perubahan sesudahnya disalin saat HP tersambung Wi-Fi'));
    D.keadaan = {...D.keadaan, 'wifi': true}; await buka(t, HalamanDrive(key: UniqueKey())); await t.tap(find.text('Salin sekarang')); await sampai(t, find.text('Semua sudah tersimpan')); expect(D.kirim, 1, reason: 'hanya catatannya'); await beres(t);
  });
  testWidgets('menyalakan video langsung menyalin, dan yang menunggu Wi-Fi disebut jumlahnya', (t) async {
    int k() => panggilan.where((x) => x.method == 'driveCadangkan').length; await t.runAsync(() async { await contoh(); await Awan.cadangkan(); }); expect(D.isi.containsKey('foto/v.mp4'), false); await buka(t, const HalamanDrive()); expect(find.text('Semua sudah tersimpan'), findsOneWidget);
    Future<void> tekan(String s) async { await t.scrollUntilVisible(find.text(s), 200); await t.pumpAndSettle(); await t.tap(find.text(s)); await tunggu(t); } var a = k(); await tekan('Video'); for (var i = 0; i < 20 && k() == a; i++) { await tunggu(t, n: 2); } expect(k(), a + 1); expect(D.isi.containsKey('foto/v.mp4'), true, reason: 'tidak menunggu jadwal berikutnya');
    D.keadaan = {...D.keadaan, 'wifi': false, 'sisa': 2, 'pernah': true}; a = k(); await tekan('Dokumen'); await t.scrollUntilVisible(find.text('Belum selesai'), -200); expect(find.textContaining('2 berkas menunggu Wi-Fi'), findsOneWidget); expect(k(), a); await buka(t, const Scaffold(body: BarisDrive())); expect(find.text('2 berkas menunggu Wi-Fi'), findsOneWidget); await beres(t);
  });
  test('pilihan yang berubah di tengah kiriman: dihentikan dulu, lalu disusun ulang', () async {
    await contoh(); await db.setel({'driveVideo': true}); final biasa = asli['driveCadangkan']!; final henti = Completer<void>(); var kali = 0; asli['driveCadangkan'] = (a) async { if (kali++ > 0) return biasa(a); await henti.future; throw PlatformException(code: 'drive', message: 'henti', details: 'henti'); }; asli['driveHenti'] = (_) { if (!henti.isCompleted) henti.complete(); return null; };
    final satu = Awan.cadangkan(); await Future<void>.delayed(const Duration(milliseconds: 50)); expect(Awan.jalan, true); await db.setel({'driveVideo': false}); await Awan.ganti(); expect(await satu, false); expect(kali, 2); expect(Awan.dihentikan, false); expect(D.isi.containsKey('foto/f0.jpg'), true); expect(D.isi.containsKey('foto/v.mp4'), false, reason: 'videonya sudah tidak diminta');
  });
  testWidgets('pemulihan yang terputus tetap tertulis sampai dilanjutkan', (t) async {
    await t.runAsync(() async { await contoh(); await Awan.cadangkan(); await hpBaru(); await db.setelLokal({'drive': true, 'perangkat': 'lain'}); D.putusSetelah = 5; try { final I = await Asli.driveIsi(); await Awan.pulih(Awan.tersedia(I).single.id, I); } on PlatformException { /* terputus */ } D.putusSetelah = null; });
    await buka(t, const Scaffold(body: Column(children: [PanelDrive(pulih: true), PanelDrive(), BarisDrive()]))); expect(find.text('Pemulihan belum selesai'), findsNWidgets(2)); await t.tap(find.text('Lanjutkan')); await t.pumpAndSettle(); expect(find.text('Lewati'), findsOneWidget); await t.tap(find.text('Lanjutkan')); await sampai(t, find.text('Semua sudah tersimpan')); expect(db.all('photo'), hasLength(9)); expect(find.text('Lewati'), findsNothing); for (var i = 0; i < 80 && (Awan.jalan || !D.isi.keys.any((x) => x.endsWith('-lain.json'))); i++) { await tunggu(t, n: 2); } expect(Awan.jalan, false); await beres(t);
  });
  testWidgets('tanpa Wi-Fi, menyalin sekarang bertanya dulu', (t) async {
    await t.runAsync(contoh); D.keadaan = {...D.keadaan, 'wifi': false}; await buka(t, const HalamanDrive()); await t.tap(find.text('Salin sekarang')); await sampai(t, find.text('Salin lewat data seluler?')); await t.tap(find.text('Batal')); await tunggu(t); expect(D.isi, isEmpty); await t.tap(find.text('Salin sekarang')); await sampai(t, find.text('Salin')); await t.tap(find.text('Salin')); await sampai(t, find.text('Semua sudah tersimpan')); expect(D.isi, isNotEmpty); expect((panggilan.lastWhere((x) => x.method == 'driveCadangkan').arguments as Map)['seluler'], true); await beres(t);
  });
  testWidgets('dua cadangan dari HP yang sama bisa dibedakan', (t) async {
    late String lama; await t.runAsync(() async { await contoh(); await Awan.cadangkan(); lama = db.lokal.s('perangkat'); await hpBaru(); await db.setelLokal({'drive': true, 'perangkat': 'baru1'}); }); final kini = DateTime.now(), m = D.isi.entries.firstWhere((e) => e.key.startsWith('drive/')); D.kirim = 0; D.isi['drive/catatan-$hariIni-baru1.json'] = (id: 'kosong', nama: m.value.nama, folder: m.value.folder, b: m.value.b, tanda: 'x'); D.waktu = {m.key: kini.subtract(const Duration(minutes: 9)), 'drive/catatan-$hariIni-baru1.json': kini.subtract(const Duration(days: 3))}; expect(m.key, contains(lama));
    await buka(t, const Scaffold(body: PindahHp())); expect(find.text('Pindah dari HP lama?'), findsOneWidget, reason: 'sudah terhubung tetapi masih kosong'); await t.tap(find.text('Pindah dari HP lama?')); await sampai(t, find.text('Cadangan yang mana?')); expect(find.textContaining('Terbaru, '), findsOneWidget); expect(find.textContaining(RegExp(r'^Terakhir \d+ .+ pukul \d\d\.\d\d$')), findsOneWidget); expect(find.text('Pixel 6 (HP ini)'), findsOneWidget); expect(t.getTopLeft(find.text('Pixel 6')).dy, lessThan(t.getTopLeft(find.text('Pixel 6 (HP ini)')).dy));
    await t.tap(find.text('Pixel 6')); await sampai(t, find.text('Pulihkan dari Drive?')); await t.tap(find.text('Pulihkan')); for (var i = 0; i < 80 && (Awan.jalan || Awan.ambil.value != null || db.all('photo').length < 9 || D.kirim == 0); i++) { await tunggu(t, n: 2); } expect(Awan.jalan, false); expect(db.docs['t'], isNotNull); expect(db.all('photo'), hasLength(9)); await beres(t);
  });
  testWidgets('ajakan muncul setelah dua belas foto dan bisa ditunda', (t) async {
    await t.runAsync(() => db.putBanyak({for (var i = 0; i < 11; i++) 'f$i': {'k': 'photo', 'a': 'f$i.jpg', 'waktu': '2026-12-28T10:00:00'}})); await buka(t, const Scaffold(body: Column(children: [AjakDrive(), PindahHp()]))); expect(find.text('Hubungkan'), findsNothing); expect(find.text('Pindah dari HP lama?'), findsNothing); await t.runAsync(() => db.put({'k': 'photo', 'a': 'z.jpg', 'waktu': '2026-12-28T10:00:00'}, 'z')); await tunggu(t); expect(find.text('12 foto ini baru ada di HP'), findsOneWidget); await t.tap(find.text('Nanti')); await tunggu(t); expect(find.text('Hubungkan'), findsNothing); await t.runAsync(() => db.buang([...db.docs.keys])); await tunggu(t); expect(find.text('Pindah dari HP lama?'), findsOneWidget); await beres(t);
  });
  for (final (b, skala) in suasana) { testWidgets('semua keadaan halaman Drive rapi, ${b.name}', (t) async {
    await buka(t, const HalamanDrive(), b: b, skala: skala); await geser(t, n: 2); expect(t.takeException(), null); await t.runAsync(contoh); final awal = D.keadaan;
    for (final k in <Map<String, Object?>>[{...awal, 'akhir': 0}, {...awal, 'akhir': 1, 'sisa': 1200, 'lewat': 2, 'wifi': false}, {...awal, 'galat': 'penuh'}, {...awal, 'galat': 'masuk'}, {...awal, 'jalan': true}]) { D.keadaan = k; await buka(t, const HalamanDrive(), b: b, skala: skala); expect(t.takeException(), null, reason: '$k'); await geser(t, n: 2); expect(t.takeException(), null, reason: '$k'); }
    D.keadaan = awal; await t.runAsync(() => db.setelLokal({'pulih': 'abc'})); await buka(t, const HalamanDrive(), b: b, skala: skala); expect(find.text('Lanjutkan'), findsOneWidget); expect(t.takeException(), null); await buka(t, const Scaffold(body: SingleChildScrollView(child: Column(children: [PanelDrive(pulih: true), PanelDrive(), BarisDrive()]))), b: b, skala: skala); expect(t.takeException(), null); await t.runAsync(() => db.setelLokal({'pulih': ''}));
    Asli.drive.value = {'selesai': 120, 'total': 1890, 'kirim': 230000000, 'besar': 1900000000, 'nama': 'a'}; await buka(t, const HalamanDrive(), b: b, skala: skala); expect(find.text('120 dari 1.890 berkas, 230 MB dari 1,9 GB'), findsOneWidget); Awan.ambil.value = (35, 900); await tunggu(t); expect(find.text('35 dari 900 berkas'), findsOneWidget); expect(find.text('Biarkan Harikita terbuka sampai selesai.'), findsOneWidget); expect(t.takeException(), null); Awan.ambil.value = null; Asli.drive.value = null;
    await buka(t, const HalamanSetelan(), b: b, skala: skala); await geser(t, n: 4); expect(t.takeException(), null); expect(find.text('Satu halaman tiap malam', skipOffstage: false), findsWidgets); await beres(t);
  }); }
}
