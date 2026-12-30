import 'dart:io';

import 'package:danish/buku_tempel.dart';
import 'package:danish/gudang.dart';
import 'package:danish/halaman_buku.dart';
import 'package:danish/hitung.dart';
import 'package:danish/laci_hias.dart';
import 'package:danish/rancangan.dart';
import 'package:danish/seni.dart';
import 'package:danish/strip.dart';
import 'package:danish/tata.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat.dart';

Doc _foto(String tgl, String jam, {String kota = '', double? lat, double? lon, bool suka = false, String ket = ''}) => {'k': 'photo', 'a': 'x.jpg', 'waktu': '${tgl}T$jam:00', 'trip': 't', 'kota': kota, 'negara': 'Indonesia', 'ket': ket, if (lat != null) ...{'lat': lat, 'lon': lon}, if (suka) 'suka': true};
void main() {
  siapkan('buku_tempel');
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized(); await seni.muat(); await db.buang([...db.docs.keys]);
    await db.putBanyak({
      't': {'k': 'trip', 'nama': 'Akhir tahun di Bali', 'tujuan': 'Bali', 'mulai': '2026-12-24', 'akhir': '2026-12-27', 'cerita': [{'tgl': '2026-12-24', 'rasa': 5, 'teks': 'Berangkat subuh dan sampai sebelum makan siang. Adik langsung minta ke pantai, padahal kopernya belum dibuka. Sorenya kami duduk di pasir sampai gelap.'}], 'rencana': <Doc>[], 'cuaca': {'w': '2026-12-24T08:00:00', 'hari': {'2026-12-24': [1, 31, 25, 20]}}},
      for (var i = 0; i < 14; i++) 'a$i': _foto('2026-12-24', '${(7 + i).toString().padLeft(2, '0')}:10', kota: 'Kuta', lat: -8.718, lon: 115.169, suka: i == 5), for (var i = 0; i < 6; i++) 'b$i': _foto('2026-12-25', '1$i:20', kota: 'Ubud', lat: -8.506, lon: 115.262), 'c0': _foto('2026-12-27', '09:00', kota: 'Denpasar', lat: -8.65, lon: 115.216),
      'x1': {'k': 'tx', 'trip': 't', 'tipe': 'keluar', 'jml': 165000, 'kat': 'Makan & minum', 'cat': 'Makan malam', 'tgl': '2026-12-24'}, 'x2': {'k': 'tx', 'trip': 't', 'tipe': 'keluar', 'jml': 380000, 'kat': 'Transportasi', 'cat': '', 'tgl': '2026-12-25'},
      'd1': {'k': 'dok', 'jenis': 'tiket', 'nama': 'Tiket pesawat CGK ke DPS', 'habis': '2026-12-24', 'trip': 't'},
    });
  });
  Iterable<String> dipakai(List<Doc> hal) => {for (final h in hal) for (final (f, _) in fotoHalaman(h, 1)) f};

  test('isi laci selengkap katalog yang disetujui', () {
    final r = Rancangan({'k': 'buku', 'trip': 't', 'tema': 't1', 'nama': 'Bali', 'hal': [halamanKosong()]}); int n(String p, String k) => {for (final (x, d) in isiLaci(p, k, r)) '$x $d'}.length;
    expect((seni.tema.length, tataLetak.length, sampulBuku.length, ukuranBuku.length, jilidBuku.length), (50, 34, 12, 5, 6)); expect({for (final k in grupStiker.keys) for (final (_, d) in isiLaci('stiker', k, r)) d['s']}.length, 210, reason: 'setiap stiker ada di salah satu laci');
    expect((n('stiker', 'kata'), n('selotip', 'semua'), n('selotip', 'tempel'), n('selotip', 'tali'), n('kertas', 'kartu'), n('isi', 'cap')), (50, 100, 12, 12, 20, 12)); expect((alatCoret.length, bentukStrip.length, seni.filter.length, seni.laci('prop').length), (8, 5, 12, 16)); expect(bingkaiFoto.length, greaterThanOrEqualTo(20));
    expect((n('teks', 'huruf'), n('teks', 'tangan')), (44, 19)); final ada = {for (final m in RegExp(r'- family: (.+)').allMatches(File('pubspec.yaml').readAsStringSync())) m[1]!.trim()}; expect([for (final f in hurufSemua()) if (!ada.contains(f)) f], isEmpty, reason: 'hurufnya ikut di dalam aplikasi');
  });
  test('buku tersusun dari foto, cerita, belanja, dan tiket', () {
    final t = db.get('t')!, tema = seni.cari('t1');
    for (final (p, (_, maks)) in panjangBuku.indexed) {
      final h = susunOtomatis(t, tema, 0, panjang: p); expect(h.first['sampul'], true); expect(h.length, lessThanOrEqualTo(maks)); expect(h.length, greaterThan(6)); expect([for (final x in h) x['tl']], containsAll([28, 16, 18, 32, 29]));
      expect({for (final x in h) x['id']}.length, h.length, reason: 'tiap halaman punya id sendiri'); if (p == 2) expect(dipakai(h).length, 21, reason: 'buku lengkap memuat semua foto');
    }
    final h = susunOtomatis(t, tema, 0), teks = [for (final x in h) for (final it in x.ld('item')) it.s('t')].join('|'); expect(teks, contains('Akhir tahun di Bali')); expect(teks, contains('Kuta')); expect(teks, contains('Ubud')); expect(teks, contains('Berangkat subuh'));
    final benda = [for (final x in h) for (final it in x.ld('item')) it.s('j')]; expect(benda, containsAll(['cap', 'cuaca', 'suasana', 'peta', 'nota', 'tiket', 'angka']));
    final kosong = [for (final x in susunOtomatis(t, tema, 0, isi: {})) for (final it in x.ld('item')) it.s('j')]; expect(kosong.toSet().intersection({'cuaca', 'suasana', 'nota', 'peta', 'angka'}), isEmpty);
  });
  test('hanya tata letak yang dicentang yang dipakai', () { final h = susunOtomatis(db.get('t')!, seni.cari('t9'), 2, tata: [2, 6]); expect({for (final x in h.skip(1)) x['tl']}, {2, 6}); });
  test('liburan tanpa foto tetap bisa jadi buku', () async { await db.put({'k': 'trip', 'nama': 'Kosong', 'mulai': '2026-05-01', 'akhir': '2026-05-01'}, 'z'); final h = susunOtomatis(db.get('z')!, seni.cari('t3'), 1); expect(h.length, greaterThanOrEqualTo(3)); });
  test('semua benda berada di dalam halaman pada semua ukuran', () {
    final t = db.get('t')!; for (var u = 0; u < 5; u++) { for (final id in ['t1', 't9', 't29', 't44']) { for (final (n, x) in susunOtomatis(t, seni.cari(id), u, sampul: (u * 3 + n0(id)) % 12).indexed) { for (final it in x.ld('item')) { for (final k in ['x', 'y', 'w', 'h', 'r']) { expect(it.n(k).isFinite, true, reason: '$id ukuran $u halaman $n ${it['j']} $k'); } expect(it.n('x'), inInclusiveRange(-12, 112), reason: '$id $u $n ${it['j']}'); expect(it.n('y'), inInclusiveRange(-16, ukuranBuku[u].t + 16), reason: '$id $u $n ${it['j']} ${it['t'] ?? ''}'); } } } }
  });
  test('ganti tema dan ukuran mempertahankan foto, tulisan, dan tambahan sendiri', () {
    final t = db.get('t')!; var b = <String, dynamic>{'k': 'buku', 'trip': 't', 'tema': 't1', 'ukuran': 0, 'jilid': 0, 'hal': susunOtomatis(t, seni.cari('t1'), 0)}; final h2 = b.ld('hal'), i = h2.indexWhere((x) => x['tl'] == 2 || x['tl'] == 3 || x['tl'] == 5 || x['tl'] == 4 || x['tl'] == 6 || x['tl'] == 7), foto = dipakai([h2[i]]).toSet();
    h2[i] = {...h2[i], 'item': [for (final it in h2[i].ld('item')) it['pr'] == 'judul' ? {...it, 't': 'Judul baru'} : it, {'id': 'punyaku', 'j': 'stiker', 's': 'kelapa', 'x': 50, 'y': 60, 'w': 20, 'h': 20, 'r': 0}]}; b = {...b, 'hal': h2};
    for (final c in [gantiTema(b, 't29'), gantiTema(b, 't48'), gantiUkuran(b, 1), gantiUkuran(gantiTema(b, 't9'), 4)]) { final x = c.ld('hal')[i]; expect(dipakai([x]).toSet(), foto); expect([for (final it in x.ld('item')) it['t']], contains('Judul baru')); expect([for (final it in x.ld('item')) it['id']], contains('punyaku')); }
    // halaman yang sudah digeser tidak disusun ulang, hanya disesuaikan
    final g = {...h2[i], 'gs': true}, y = gantiTema({...b, 'hal': [g]}, 't9').ld('hal').first; expect([for (final it in y.ld('item')) it['id']], [for (final it in g.ld('item')) it['id']]);
  });
  test('ganti tata letak membawa foto dan tulisan', () {
    final tm = seni.cari('t1'); final h = halamanBaru(6, tm, 0, const Bahan(foto: ['a1', 'a2', 'a3', 'a4'], judul: 'Kuta', tulis: 'Sore', cerita: 'Cerita panjang')); for (var i = 0; i < tataLetak.length; i++) { final x = gantiTata(h, i, tm, 0); expect(x['tl'], i); final y = gantiTata(x, 6, tm, 0); expect(dipakai([y]).toSet(), {'a1', 'a2', 'a3', 'a4'}, reason: tataLetak[i].nama); expect([for (final it in y.ld('item')) if (it['pr'] == 'judul') it['t']], ['Kuta'], reason: tataLetak[i].nama); }
    for (var n = 0; n < 20; n++) { final a = acakHalaman(h, tm, 0, n); expect(a['tl'], isNot(6)); expect(dipakai([a]).toSet(), {'a1', 'a2', 'a3', 'a4'}); }
  });
  test('pola sendiri mengosongkan foto lalu mengisinya lagi', () {
    final tm = seni.cari('t5'), h = halamanBaru(5, tm, 0, const Bahan(foto: ['a1', 'a2', 'a3'], judul: 'Kuta')), p = jadiPola(h, 'Polaku', 't5', 0); expect([for (final x in p.ld('item')) if (x['j'] == 'foto') x['f']], ['', '', '']);
    final y = pakaiPola(halamanBaru(2, tm, 2, const Bahan(foto: ['b1', 'b2'], judul: 'Ubud')), p, tm, 2); expect(dipakai([y]).toSet(), {'b1', 'b2'}); expect([for (final x in y.ld('item')) if (x['pr'] == 'judul') x['t']], ['Ubud']);
  });
  test('tema campuran memakai bagian dari tema mana pun', () async { final d = temaCampur('Punyaku', kertas: seni.cari('t9'), selotip: seni.cari('t1'), stiker: seni.cari('t2'), huruf: seni.cari('t44'), warna: seni.cari('t17')); await db.put(d, 'q'); final t = temaBuku('u:q'); expect(t.nama, 'Punyaku'); expect(t.latar, 'parang'); expect(t.selotip, seni.cari('t1').selotip); expect(t.stiker, seni.cari('t2').stiker); expect(t.gayaJudul, 'huruf'); });
  test('foto pilihan mengutamakan yang disukai dan tetap urut', () { final F = fotoTrip('t'), p = pilihFoto(F, 6); expect(p.length, 6); expect([for (final x in p) x['id']], contains('a5')); expect([for (final x in p) x.s('waktu')], [...[for (final x in p) x.s('waktu')]]..sort()); expect(bagiHalaman([14, 6, 1], 9).fold(0, (a, b) => a + b), 9); expect(bagiHalaman([1, 1], 9), [1, 1]); });
  test('tiket dibaca dari dokumen', () { final x = tiketTrip(db.get('t')!).single; expect((x['jn'], x['dr'], x['ke']), ('pesawat', 'CGK', 'DPS')); });
}
int n0(String s) => s.codeUnits.fold(0, (a, b) => a + b);
