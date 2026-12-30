import 'dart:math';

import 'package:danish/buku_tempel.dart';
import 'package:danish/gudang.dart';
import 'package:danish/halaman_buku.dart';
import 'package:danish/hitung.dart';
import 'package:danish/rancangan.dart';
import 'package:danish/seni.dart';
import 'package:danish/tata.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat.dart';

void main() {
  siapkan('rancangan'); late Rancangan r; late String id;
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized(); await seni.muat(); await db.buang([...db.docs.keys]); final t = seni.cari('t1'); const b = Bahan(foto: ['a', 'b', 'c'], judul: 'Kuta', tulis: 'Sore di pantai');
    id = await simpanBuku({'nama': 'Coba', 'trip': 't', 'tema': 't1', 'ukuran': 0, 'jilid': 0}, [sampulBaru(0, t, 0, b), halamanBaru(2, t, 0, b), halamanBaru(5, t, 0, b)]); r = Rancangan(bukuUtuh(id)!, mulai: 1);
  });
  test('buku disimpan per halaman dan hanya yang berubah ditulis', () async {
    expect(db.docs[id]!['hal'], hasLength(3)); expect(db.all('halaman'), hasLength(3)); final lama = db.docs[r.hal[2]['id']]; r.tambah({'j': 'stiker', 's': 'kelapa', 'w': 20, 'h': 20}); await r.simpan();
    expect(identical(db.docs[r.hal[2]['id']], lama), true); expect((db.docs[r.hal[1]['id']]!['item'] as List).last['s'], 'kelapa'); r.hapusHal(2); await r.simpan(); expect(db.all('halaman'), hasLength(2)); r.urungkan(); await r.simpan(); expect(db.all('halaman'), hasLength(3)); expect(bukuUtuh(id)!.ld('hal'), hasLength(3));
  });
  test('urungkan dan ulangi sampai lima puluh langkah', () {
    final n = r.item.length; for (var i = 0; i < 60; i++) { r.tambah({'j': 'stiker', 's': 'kelapa', 'w': 10, 'h': 10}); } expect(r.item.length, n + 60); var k = 0; while (r.bisaUrung) { r.urungkan(); k++; } expect(k, 50); expect(r.item.length, n + 10); while (r.bisaUlang) { r.ulangi(); } expect(r.item.length, n + 60);
  });
  test('menggeser benda bawaan menandai halaman, mengganti foto tidak', () {
    final f = r.item.firstWhere((x) => x['j'] == 'foto'), j = r.item.firstWhere((x) => x['pr'] == 'judul'); r.ubah(f.s('id'), {'f': 'c'}); r.ubah(j.s('id'), {'t': 'Judul lain'}); expect(r.ini['gs'], null); r.ubah(f.s('id'), {'x': 40}); expect(r.ini['gs'], true);
  });
  test('lapisan, gandakan, dan hapus', () {
    final a = r.tambah({'j': 'stiker', 's': 'kelapa', 'w': 10, 'h': 10}); expect(r.letak(a), r.item.length - 1); r.urut(a, 0); expect(r.letak(a), 0); r.gandakan(a); expect(r.pilih, isNot(a)); final n = r.item.length; r.hapus(r.pilih!); expect(r.item.length, n - 1); expect(r.pilih, null);
  });
  test('judul panjang di sampul dipecah, jadi lebih besar, dan tidak menimpa tulisan lain', () {
    const nama = 'Liburan keluarga besar ke Labuan Bajo dan Wae Rebo';
    for (var u = 0; u < 5; u++) {
      for (var i = 0; i < sampulBuku.length; i++) {
        final t = seni.tema[(i * 9 + 2) % 50], X = [for (final x in sampulBaru(i, t, u, const Bahan(foto: ['a'], ulang: true, judul: nama, tulis: 'Lima hari bersama keluarga', tgl: '2026-06-12', rentang: '12 sampai 16 Juni 2026')).ld('item')) if (x['j'] == 'teks') x];
        final j = X.singleWhere((x) => x['t'] == nama), z = tataTeks(j, t), satu = tataTeks({...j, 'm': 1, 'u': 20.0}, t), apa = '${sampulBuku[i].nama}, ukuran $u'; expect(z.b.length, greaterThan(1), reason: apa); expect(z.u, greaterThan(satu.u * 1.25), reason: apa);
        final kotak = [for (final x in X) if (x.n('r') == 0) batasItem(x, t).shift(Offset(x.n('x').toDouble(), x.n('y').toDouble())).deflate(.1)]; for (var a = 0; a < kotak.length; a++) { for (var b = a + 1; b < kotak.length; b++) { expect(kotak[a].overlaps(kotak[b]), false, reason: apa); } }
      }
    }
    final t = seni.cari('t1'), pendek = <String, dynamic>{'j': 'teks', 't': 'Bali', 'f': 'judul', 'g': 'polos', 'u': 20.0, 'w': 80.0, 'm': 1}; expect(identical(pecahJudul(pendek, t), pendek), true);
  });
  test('tulisan di semua tata letak terbaca: tidak tertutup foto, stiker, atau tepi halaman', () {
    Rect bungkus(Doc d, [double susut = 0]) { final w = d.n('w') - susut * 2, h = d.n('h') - susut * 2, a = d.n('r') * pi / 180, s = sin(a).abs(), k = cos(a).abs(); return Rect.fromCenter(center: Offset(d.n('x').toDouble(), d.n('y').toDouble()), width: w * k + h * s, height: w * s + h * k); } final salah = <String>[];
    for (final (judul, tulis) in const [('Akhir tahun di Bali', 'Lima hari bersama keluarga'), ('Liburan keluarga besar ke Labuan Bajo dan Wae Rebo', 'Sarapan di pinggir sawah, lalu naik perahu sampai sore bersama semua orang')]) {
      for (var u = 0; u < ukuranBuku.length; u++) { for (var i = 0; i < tataLetak.length; i++) { for (var m = 0; m < 50; m += 3) {
        final t = seni.tema[m], h = ukuranBuku[u].t, X = halamanBaru(i, t, u, Bahan(foto: const ['a', 'b'], ulang: true, judul: judul, tulis: tulis, kota: 'Sanur', tgl: '2026-06-12', rentang: '12 sampai 16 Juni 2026', angka: const [['5', 'hari'], ['212', 'foto']], orang: 'Ayah, Ibu, Adik')).ld('item');
        for (final (n, d) in X.indexed) {
          if (d['j'] != 'teks' || !const {'judul', 'tulis'}.contains(d['pr'])) continue; final q = batasItem(d, t).shift(Offset(d.n('x').toDouble(), d.n('y').toDouble())), luas = q.width * q.height; double tertutup(Rect r) { final o = q.intersect(r); return o.width <= 0 || o.height <= 0 ? 0 : o.width * o.height / luas; }
          if (tertutup(Rect.fromLTRB(0, 0, 100, h)) < .8) salah.add('${tataLetak[i].nama}, ${ukuranBuku[u].nama}, ${t.nama}: ${d['pr']} keluar halaman'); for (final e in X.skip(n + 1)) { final s = e['j'] == 'stiker' ? e.n('w') * .12 : 0.0; if (const {'foto', 'stiker', 'tiket', 'amplop', 'kalender', 'nota', 'angka'}.contains(e['j']) && tertutup(bungkus(e, s)) > .25) salah.add('${tataLetak[i].nama}, ${ukuranBuku[u].nama}, ${t.nama}: ${d['pr']} tertutup ${e['j']}'); }
        }
      } } }
    }
    expect(salah, isEmpty);
  });
  test('kartu pos, halaman koran, dan papan neon terbaca di semua tema', () {
    final salah = <String>[]; Rect kotak(Doc d, [double tambah = 0]) => Rect.fromCenter(center: Offset(d.n('x').toDouble(), d.n('y').toDouble()), width: d.n('w') + tambah * 2, height: d.n('h') + tambah * 2);
    for (var u = 0; u < ukuranBuku.length; u++) { for (final t in seni.tema.take(50)) {
      List<Doc> isi(String nama) => halamanBaru(tataLetak.indexWhere((x) => x.nama == nama), t, u, const Bahan(foto: ['a', 'b'], judul: 'Akhir tahun di Bali', tulis: 'Lima hari bersama keluarga', cerita: 'Berangkat subuh.', tgl: '2026-06-12')).ld('item');
      Rect huruf(Doc d) => batasItem(d, t).shift(Offset(d.n('x').toDouble(), d.n('y').toDouble())); bool dalam(Doc luar, Doc d) { final a = kotak(luar, .8), q = huruf(d); return a.expandToInclude(q) == a; } void catat(String apa) => salah.add('$apa, ${ukuranBuku[u].nama}, ${t.nama}'); bool teks(Doc d) => d['j'] == 'teks';
      final K = isi('Kartu pos'), kartu = K.firstWhere((e) => e['g'] == 'pos'); for (final d in K.where((e) => teks(e) && e['t'] == 'Akhir tahun di Bali')) { if (kotak(kartu, -.5).overlaps(huruf(d).deflate(.3))) catat('judul tertutup kartu pos'); }
      final N = isi('Halaman koran'); if (t.latar != 'koran') { if (N.first['j'] != 'kertas') catat('tanpa lembar koran'); for (final d in N.where(teks)) { if (!dalam(N.first, d)) catat('"${d['t']}" keluar dari lembar koran'); if (!gelapkah(t.warna(d.s('c')))) catat('"${d['t']}" terlalu terang di atas koran'); } }
      final P = isi('Papan neon'); for (final d in P.where(teks)) { if (!P.any((e) => e['g'] == 'papan' && dalam(e, d))) catat('"${d['t']}" di luar papan'); }
    } }
    expect(salah, isEmpty);
  });
  test('halaman yang sudah diatur sendiri pindah tema dengan utuh', () {
    const b = Bahan(foto: ['a', 'b', 'c', 'd'], judul: 'Akhir tahun di Bali', tulis: 'Lima hari bersama keluarga', cerita: 'Berangkat subuh.', tgl: '2026-06-12', kota: 'Sanur'); final salah = <String>[];
    for (var u = 0; u < ukuranBuku.length; u++) { for (final asal in const [0, 8, 34, 38, 48]) { for (final nama in const ['Halaman koran', 'Sebelum dan sesudah', 'Kartu pos', 'Halaman kesan', 'Dua foto miring']) {
      final a = seni.tema[asal], awal = {...halamanBaru(tataLetak.indexWhere((x) => x.nama == nama), a, u, b), 'gs': true}; var h = awal, lama = a;
      for (final ke in const [38, 48, 10, 14, 0, 35]) { final t = seni.tema[ke]; h = temaHalaman(h, lama, t, u); lama = t; final langsung = temaHalaman(awal, a, t, u).ld('item'); for (final (i, x) in h.ld('item').indexed) { for (final k in const ['x', 'y', 'w', 'h']) { if ((x.n(k) - langsung[i].n(k)).abs() > .01) salah.add('$nama ${a.nama} ke ${t.nama}: $k beda bila lewat tema lain'); } } }
      final m = awal.ld('item'), z = h.ld('item'), k = z.first.n('w') / m.first.n('w'); expect(k, inInclusiveRange(.6, 1.5)); for (var i = 1; i < m.length; i++) { for (final s in const ['x', 'y']) { if (((z[i].n(s) - z[0].n(s)) - (m[i].n(s) - m[0].n(s)) * k).abs() > .01) salah.add('$nama ${a.nama}: benda $i bergeser dari tetangganya'); } }
      final pulang = temaHalaman(h, lama, a, u).ld('item'); for (final (i, x) in pulang.indexed) { for (final k in const ['x', 'y', 'w', 'h', 'u']) { if (m[i][k] is num && (x.n(k) - m[i].n(k)).abs() > .01) salah.add('$nama ${a.nama}: $k tidak kembali'); } }
    } } }
    expect(salah.toSet(), isEmpty); expect(gantiTata({...halamanBaru(2, seni.tema[0], 0, b), 'gs': true, 'am': const [0, 0, 1, 1]}, 3, seni.tema[0], 0).containsKey('am'), false);
  });
  test('tinta tulisan mengikuti alasnya, warna pilihan sendiri tidak diubah', () {
    final salah = <String>[]; for (final t in seni.tema.take(50)) {
      final j = Juru(t, 141.4), q = t.k['q']!; for (final w in const ['i', 'a', 'b', 'd']) { if (bedaTerang(tintaDi(q, t.k[w]!, t), q) < 2.6) salah.add('${t.nama} $w di kertas'); }
      Alas? di(Doc? alas, {Doc hal = const {}, Doc x = const {}}) { final it = <String, dynamic>{'id': 'x', 'j': 'teks', 't': 'Sampai di Ubud', 'f': 'tulis', 'g': 'polos', 'u': 6, 'w': 40, 'h': 6, 'x': 50, 'y': 60, ...x}; return alasTulisan(it, {...hal, 'item': <Doc>[?alas, it, {'id': 'atas', 'j': 'bentuk', 'c': '#ff0000', 'x': 50, 'y': 60, 'w': 90, 'h': 90}]}, j); }
      final kertas = <String, dynamic>{'id': 'k', 'j': 'kertas', 'g': 'sobek', 'x': 50, 'y': 60, 'w': 60, 'h': 30, 'r': 4}, foto = <String, dynamic>{'id': 'f', 'j': 'foto', 'b': 'putih', 'x': 50, 'y': 60, 'w': 60, 'h': 40}, i = t.k['i']!;
      void baca(String apa, Alas? a, Color alas) { if (bedaTerang(a?.tinta ?? i, alas) < 2.6) salah.add('${t.nama} $apa'); }
      baca('kertas', di(kertas), q); baca('halaman putih', di(null, hal: const {'latar': '#ffffff'}), putih); baca('halaman hitam', di(null, hal: const {'latar': '#101010'}), const Color(0xFF101010)); baca('alas putih', di(null, hal: const {'plat': true}), q); baca('bentuk', di({'id': 'b', 'j': 'bentuk', 'g': 'bulat', 'c': '#ffee88', 'x': 50, 'y': 60, 'w': 50, 'h': 50}), const Color(0xFFFFEE88));
      expect(di(foto)?.bayang, isNotNull); expect(di(foto)?.tinta, null); expect(di(null), null); expect(di({...kertas, 'x': 12, 'y': 12, 'w': 10, 'h': 10}), null); expect(di(kertas, x: const {'c': '#ffffff'}), null); expect(di(kertas, x: const {'g': 'garis'}), null); baca('huruf aksen di kertas', di(kertas, x: const {'c': 'a'}) ?? (tinta: t.k['a'], bayang: null), q);
    }
    expect(salah, isEmpty);
  });
  test('sampul tetap di depan dan tidak bisa dihapus', () { expect(r.hapusHal(0), false); r.pindahHal(2, 0); expect(r.hal.first['sampul'], true); expect(r.hal[1]['tl'], 5); r.gandakanHal(0); expect([for (final h in r.hal) if (h['sampul'] == true) h], hasLength(1)); });
  test('ganti tema dan ukuran satu langkah yang bisa diurungkan', () { r.pakaiTema('t9'); expect(r.tema.id, 't9'); r.pakaiUkuran(2); expect(r.h, 100); r.urungkan(); r.urungkan(); expect((r.tema.id, r.ukuran), ('t1', 0)); });
  test('goresan menjadi satu benda dan bisa dilanjutkan', () {
    final c = Coretan()..mulai(const Offset(20, 30)); for (var i = 1; i < 20; i++) { c.tarik(Offset(20 + i * 2, 30 + i * 1)); } c.lepas(); final d = c.jadi()!; expect(d.n('x'), closeTo(39, .6)); expect(d.n('w'), closeTo(39.5, 1)); final id = r.tambah(d, di: Offset(d.n('x').toDouble(), d.n('y').toDouble())), l = Coretan(r.item.firstWhere((x) => x['id'] == id)); expect((l.goresan.single['t'] as List).first, closeTo(20, .2)); l..atur(() => l.penghapus = true)..mulai(const Offset(40, 40)); expect(l.goresan, isEmpty);
  });
  test('menghapus buku mengembalikan isinya untuk diurungkan', () async { final m = await hapusBuku(id); expect(m, hasLength(4)); expect(db.docs, isEmpty); await db.putBanyak(m); expect(bukuUtuh(id)!.ld('hal'), hasLength(3)); final s = await gandakanBuku(id); expect(db.all('halaman'), hasLength(6)); expect(bukuUtuh(s)!.s('nama'), 'Coba (salinan)'); });
}
