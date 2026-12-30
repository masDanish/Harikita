import 'dart:math';

import 'package:flutter/painting.dart' show Offset, Rect;

import 'cerita.dart' show ceritaTgl;
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'seni.dart';
import 'tata.dart';

/// Buku tempel: menyusun, mengganti tema, tata letak, dan ukurannya. Tanpa tampilan supaya mudah diuji.
/// Dokumennya {k: buku, trip, nama, tema, ukuran, jilid, hal: [halaman]}. Halaman pertama adalah sampul.

final _temaku = <String, (Object, Tema)>{};
/// Tema bawaan, atau tema buatan sendiri yang ditulis 'u:id'.
Tema temaBuku(String id) {
  if (!id.startsWith('u:')) return seni.cari(id); final d = db.docs[id.substring(2)]; if (d == null) return seni.tema.first; final a = _temaku[id]; if (a != null && identical(a.$1, d)) return a.$2;
  final t = Tema({...d.m('d'), 'id': id, 'nama': d.s('nama')}); _temaku[id] = (d, t); return t;
}
Juru juruBuku(Doc b, {double px = 0, bool cetak = false}) => Juru(temaBuku(b.s('tema')), ukuranBuku[b.i('ukuran').clamp(0, 4)].t, px: px, cetak: cetak, cariTema: temaBuku);

// ---------- Menyimpan ----------
/// Halaman disimpan satu per satu, jadi yang berubah saja yang ditulis ulang.
Doc rapikanHal(Doc h) => {...h, 'item': h.ld('item')};
Doc? bukuUtuh(String id) { final b = db.get(id); return b == null ? null : {...b, 'hal': [for (final h in b.l<Object>('hal')) if (h is Map) rapikanHal(Doc.from(h)) else if (db.get('$h') case final d?) rapikanHal(d)]}; }
Future<String> simpanBuku(Doc b, List<Doc> hal, [Map<String, Doc> lama = const {}]) async {
  final id = b.s('id').isEmpty ? db.baru() : b.s('id'), ada = {for (final h in hal) h.s('id')}, buang = [for (final k in lama.keys) if (!ada.contains(k)) k];
  await db.putBanyak({for (final h in hal) if (!identical(lama[h['id']], h)) h.s('id'): {...h, 'k': 'halaman', 'buku': id}, id: {...b, 'k': 'buku', 'hal': [for (final h in hal) h['id']], 'ubah': iso(DateTime.now())}}); if (buang.isNotEmpty) await db.buang(buang); return id;
}
/// Membuang buku beserta halamannya. Mengembalikan isinya supaya bisa diurungkan.
Future<Map<String, Doc>> hapusBuku(String id) async { final b = db.docs[id]; if (b == null) return {}; final m = {id: b, for (final h in b.l<Object>('hal')) '$h': ?db.docs['$h']}; await db.buang(m.keys); return m; }
Doc salinHal(Doc h) => {...h, 'id': idItem(), 'item': [for (final x in h.ld('item')) {...x, 'id': idItem()}]};
Future<String> gandakanBuku(String id) async { final b = bukuUtuh(id)!; return simpanBuku({...b, 'id': '', 'nama': '${b.s('nama')} (salinan)', 'dibuat': iso(DateTime.now())}..remove('hal'), [for (final h in b.ld('hal')) salinHal(h)]); }
List<Doc> bukuTrip(String? trip) => [for (final b in db.all('buku')) if (trip == null || b['trip'] == trip) b]..sort((a, b) => b.s('ubah').compareTo(a.s('ubah')));
Doc? sampulnya(Doc b) { final h = b.l<Object>('hal').firstOrNull; return h == null ? null : db.docs['$h']; }

// ---------- Memilih foto ----------
/// Foto terbaik sebanyak [n], tetap berurutan waktu: yang disukai dulu, sisanya diambil merata sepanjang hari.
List<Doc> pilihFoto(List<Doc> F, int n) {
  if (F.length <= n) return F; List<Doc> rata(List<Doc> l, int k) => k <= 0 ? [] : k >= l.length ? l : [for (var i = 0; i < k; i++) l[(i * (l.length - 1) / max(1, k - 1)).round()]];
  final suka = [for (final f in F) if (f.b('suka')) f], a = rata(suka, n), id = {for (final f in a) f['id']}, b = rata([for (final f in F) if (!f.b('suka')) f], n - a.length); id.addAll([for (final f in b) f['id']]); return [for (final f in F) if (id.contains(f['id'])) f];
}
/// Membagi [halaman] ke tiap hari menurut banyak fotonya; setiap hari yang berisi dapat paling sedikit satu.
List<int> bagiHalaman(List<int> foto, int halaman) {
  final n = [for (final _ in foto) 1]; var sisa = halaman - n.length; while (sisa > 0) { var p = -1; var b = 1.0; for (var i = 0; i < n.length; i++) { final x = foto[i] / n[i]; if (x > b && n[i] < foto[i]) { b = x; p = i; } } if (p < 0) break; n[p]++; sisa--; } return n;
}
const isiOtomatis = {'cap': 'Cap kota dan tanggal', 'cuaca': 'Cuaca tiap hari', 'nota': 'Nota belanja', 'peta': 'Peta dan rute', 'tiket': 'Tiket perjalanan', 'kutipan': 'Kutipan cerita', 'angka': 'Angka liburan', 'rasa': 'Suasana hati'};
const panjangBuku = [('Ringkas', 12), ('Sedang', 24), ('Lengkap', 40)];

// ---------- Bahan dari catatan liburan ----------
Doc? fotoSampul(Doc t, List<Doc> F) => F.where((f) => f['id'] == t['sampul']).firstOrNull ?? F.where((f) => f.b('suka')).firstOrNull ?? F.firstOrNull;
List<Doc> fotoTrip(String id) => [for (final f in db.foto(id)) if (!f.b('video')) f];
String _awal(String s, [int n = 96]) { final x = s.replaceAll('\n', ' ').trim(); if (x.length <= n) return x; final i = x.indexOf(RegExp(r'[.!?](\s|$)')); if (i > 12 && i < n) return x.substring(0, i + 1); final j = x.lastIndexOf(' ', n); return '${x.substring(0, j < 12 ? n : j)}…'; }
/// Titik lokasi berurutan, digabung bila berdekatan.
List<List<Object>> titikRute(List<Doc> F) { final r = <List<Object>>[]; for (final f in F) { if (!adaTitik(f)) continue; final n = namaKota(f); if (r.isNotEmpty && (r.last[2] == n && n.isNotEmpty || jarak(r.last[1] as num, r.last[0] as num, f.n('lat'), f.n('lon')) < 2)) continue; r.add([f.n('lon'), f.n('lat'), n]); } if (r.length <= 12) return r; return [for (var i = 0; i < 12; i++) r[(i * (r.length - 1) / 11).round()]]; }
double kmRute(List<Doc> F) { var k = 0.0; Doc? l; for (final f in F) { if (!adaTitik(f) || f.b('kira')) continue; if (l != null) { final d = jarak(l.n('lat'), l.n('lon'), f.n('lat'), f.n('lon')); if (d < 1) continue; k += d; } l = f; } return k; }
List<List<Object>> angkaTrip(Doc t, List<Doc> F) { final kota = {for (final f in F) if (namaKota(f).isNotEmpty) namaKota(f)}.length, km = kmRute(F).round(); return [['${selisih(t.s('mulai'), t.s('akhir')) + 1}', 'hari'], [ribuan(db.foto(t.s('id')).length), 'foto'], if (kota > 0) ['$kota', 'kota'], if (km > 0) [ribuan(km), 'km']]; }
List<List<Object>> cuacaTrip(Doc t, [Iterable<String>? tgl]) { final h = t.m('cuaca').m('hari'); return [for (final k in tgl ?? (h.keys.toList()..sort())) if (h[k] case [final num kode, final num maks, ...]) [k, kode, maks]]; }
List<List<Object>> rasaTrip(Doc t) => [for (final c in t.ld('cerita')) if (c.i('rasa') > 0) [c.s('tgl'), c.i('rasa')]];
Doc kalenderTrip(Doc t, List<Doc> F) { final a = tg(t.s('mulai')), z = tg(t.s('akhir')), bl = t.s('mulai').substring(0, 7), akhir = z.year == a.year && z.month == a.month ? z.day : DateTime(a.year, a.month + 1, 0).day, ft = <String, String>{}; for (final f in [...F.where((f) => f.b('suka')), ...F]) { final h = f.s('waktu'); if (h.startsWith(bl)) ft.putIfAbsent('${int.parse(h.substring(8, 10))}', () => f.s('id')); } return {'bl': bl, 'ft': ft, 'tr': [for (var i = a.day; i <= akhir; i++) i]}; }
/// Pengeluaran liburan sebagai baris nota, yang terbesar lebih dulu.
List<List<Object>> notaTrip(Doc t, [String? tgl, int n = 8]) { final x = [for (final x in db.tx) if (x['trip'] == t['id'] && x['tipe'] != 'masuk' && (tgl == null || x['tgl'] == tgl)) x]..sort((a, b) => b.n('jml').compareTo(a.n('jml'))); final r = [for (final y in x.take(x.length > n ? n - 1 : n)) <Object>[y.s('cat').isEmpty ? y.s('kat') : y.s('cat'), y.n('jml')]]; if (x.length > n) r.add(['Lainnya', x.skip(n - 1).fold<num>(0, (a, y) => a + y.n('jml'))]); return r; }
String jenisTiketDari(String s) { final x = s.toLowerCase(); return x.contains(RegExp('kereta|argo|kai|whoosh')) ? 'kereta' : x.contains(RegExp(r'\bbus\b|\bbis\b|travel')) ? 'bus' : x.contains(RegExp('kapal|ferry|feri|boat')) ? 'kapal' : x.contains(RegExp('bioskop|film|cgv|xxi')) ? 'bioskop' : x.contains(RegExp('masuk|museum|taman|konser|wahana')) ? 'masuk' : 'pesawat'; }
/// Tiket dari halaman Dokumen. Nama seperti 'CGK ke DPS' atau 'Jakarta - Bali' dibaca sebagai asal dan tujuan.
List<Doc> tiketTrip(Doc t) => [for (final d in db.all('dok')) if (d['jenis'] == 'tiket' && (d['trip'] == t['id'] || d.s('trip').isEmpty && d.s('habis').compareTo(t.s('mulai')) >= 0 && d.s('habis').compareTo(t.s('akhir')) <= 0 && d.s('habis').isNotEmpty)) () {
  final n = d.s('nama'), jn = jenisTiketDari('$n ${d.s('cat')}'), m = RegExp(r'([A-Za-z.]+(?: [A-Z][a-z]+)?)\s*(?:-|–|→|\bke\b)\s*([A-Za-z.]+(?: [A-Z][a-z]+)?)').firstMatch(n.replaceFirst(RegExp(r'^(tiket|pesawat|kereta|bus|kapal)\s+(pesawat|kereta|bus|kapal)?\s*', caseSensitive: false), ''));
  return <String, dynamic>{'jn': jn, 'dr': m?[1] ?? n, 'ke': m?[2] ?? '', 'tg': d.s('habis'), 'kr': ''};
}()]..sort((a, b) => a.s('tg').compareTo(b.s('tg')));
List<List<String>> jamHari(Doc t, String tgl, List<Doc> F) {
  final R = [for (final r in t.ld('rencana')) if (r['tgl'] == tgl && r.s('jam').isNotEmpty) [r.s('jam').replaceAll(':', '.'), r.s('teks')]]..sort((a, b) => a[0].compareTo(b[0])); if (R.length >= 4) return R.take(4).toList();
  return [for (final (i, f) in F.take(4).indexed) [f.s('waktu').length > 15 ? f.s('waktu').substring(11, 16).replaceAll(':', '.') : const ['Pagi', 'Siang', 'Sore', 'Malam'][i], f.s('ket').isNotEmpty ? f.s('ket') : f.s('tempat').isNotEmpty ? f.s('tempat') : const ['Mulai jalan', 'Berhenti sebentar', 'Lanjut lagi', 'Penutup hari'][i]]];
}
String _bagianHari(String w) { final j = w.length > 12 ? int.tryParse(w.substring(11, 13)) ?? 12 : 12; return j < 4 ? 'Malam' : j < 11 ? 'Pagi' : j < 15 ? 'Siang' : j < 18 ? 'Sore' : 'Malam'; }
const _ke = ['pertama', 'kedua', 'ketiga', 'keempat', 'kelima', 'keenam', 'ketujuh', 'kedelapan', 'kesembilan', 'kesepuluh'];
String kataHari(int n) => n <= 0 ? '' : n <= 10 ? 'Hari ${_ke[n - 1]}' : 'Hari ke-$n';
/// Bahan umum sebuah liburan: untuk sampul, pembuka, peta, kalender, dan penutup.
Bahan bahanTrip(Doc t, List<Doc> F, {Iterable<Doc>? pilih}) {
  final s = fotoSampul(t, F), p = pilih?.toList() ?? pilihFoto(F, 9); return Bahan(foto: {if (s != null) s.s('id'), for (final f in p) f.s('id')}.toList(), judul: t.s('nama'), tulis: t.s('tujuan').isNotEmpty && t.s('tujuan').toLowerCase() != t.s('nama').toLowerCase() ? t.s('tujuan') : '', kota: F.map(namaKota).where((x) => x.isNotEmpty).firstOrNull ?? t.s('tujuan').split(',').first, tgl: t.s('mulai'), rentang: rentang(t), peta: titikRute(F), angka: angkaTrip(t, F), kalender: kalenderTrip(t, F), nota: notaTrip(t), tiket: tiketTrip(t).firstOrNull, orang: t.l<String>('orang').join(', '), jam: jamHari(t, t.s('mulai'), F));
}
/// Bahan untuk satu halaman pada hari tertentu.
Bahan bahanHari(Doc t, String tgl, List<Doc> f, {bool awal = true, int ke = 0}) {
  final kota = {for (final x in f) if (namaKota(x).isNotEmpty) namaKota(x)}.toList(), c = ceritaTgl(t, tgl)?.s('teks') ?? '', tempat = f.map((x) => x.s('tempat')).where((x) => x.isNotEmpty).firstOrNull ?? '', ket = f.map((x) => x.s('ket')).where((x) => x.isNotEmpty).firstOrNull ?? '', hari = kataHari(ke);
  final jdl = awal ? (kota.isNotEmpty ? gabung(kota.take(2).toList()) : hari.isEmpty ? tglPendek(tgl) : hari) : tempat.isNotEmpty ? tempat : kota.isNotEmpty ? '${_bagianHari(f.firstOrNull?.s('waktu') ?? '')} di ${kota.first}' : f.isEmpty ? tglPendek(tgl) : '${_bagianHari(f.first.s('waktu'))} hari';
  return Bahan(foto: [for (final x in f) x.s('id')], judul: jdl, tulis: awal ? (c.isNotEmpty ? _awal(c) : ket.isNotEmpty ? ket : [if (hari.isNotEmpty && kota.isNotEmpty) hari, tglPendek(tgl)].join(', ')) : ket.isNotEmpty ? ket : c.length > 96 ? _awal(c.substring(_awal(c).replaceAll('…', '').length).trim()) : '', cerita: c, kota: kota.firstOrNull ?? '', tgl: tgl, rentang: tglP(tgl), jam: jamHari(t, tgl, f), nota: notaTrip(t, tgl), peta: titikRute(f), tiket: tiketTrip(t).where((x) => x['tg'] == tgl).firstOrNull);
}

// ---------- Mencari tempat kosong ----------
const _berat = {'teks': 9.0, 'kata': 6.0, 'label': 6.0, 'stiker': 4.0, 'cap': 4.0, 'kertas': .4, 'selotip': 1.0, 'garis': .3, 'coret': .8, 'bentuk': .5};
/// Letak yang paling lapang untuk benda berukuran [w] × [t2].
Offset cariTempat(List<Doc> item, Tema t, double h, double w, double t2, {int acak = 0}) {
  final r = Random(acak), B = [for (final it in item) if (!(it.i('al') == 2 && t.alas != 2)) (it, batasItem(it, t).shift(Offset(it.n('x').toDouble(), it.n('y').toDouble())))]; var pilih = Offset(50, h / 2), nilai = double.infinity; final x0 = min(50.0, w / 2 + 4), y0 = min(h / 2, t2 / 2 + 4);
  for (var y = y0; y <= h - y0 + .1; y += max(3, h / 26)) { for (var x = x0; x <= 100 - x0 + .1; x += 4) {
    final k = Rect.fromCenter(center: Offset(x, y), width: w, height: t2); var n = 0.0; for (final (it, b) in B) { final i = k.intersect(b); if (i.width <= 0 || i.height <= 0) continue; final l = i.width * i.height / (w * t2), j = it.s('j'); if (j == 'foto' || j == 'hurufoto' || j == 'strip') { final d = k.intersect(b.deflate(min(b.width, b.height) * .24)); n += l * .8 + (d.width > 0 && d.height > 0 ? d.width * d.height / (w * t2) * 7 : 0); } else { n += l * (_berat[j] ?? 5); } }
    n += (x - 50).abs() * -.002 + r.nextDouble() * .02; if (n < nilai) { nilai = n; pilih = Offset(x, y); }
  } }
  return pilih;
}
/// Menambah hiasan kecil di tempat yang lapang.
void hiasi(List<Doc> item, Tema t, double h, Doc d, double w, {double r = 0, int acak = 0}) { final z = bidang({'w': 10, 'h': 10, ...d}), t2 = w * z.h / z.w, o = cariTempat(item, t, h, w, t2, acak: acak); item.add({'id': idItem(), 'x': o.dx, 'y': o.dy, 'w': w, 'h': t2, 'r': r, ...d}); }

// ---------- Susun otomatis ----------
const _kolam = <int, List<int>>{1: [1, 0, 25], 2: [2, 3, 24], 3: [5, 4, 15, 23, 26], 4: [6, 13, 14], 5: [7, 10, 12], 6: [8], 7: [8], 8: [8], 9: [9]};
/// Menyusun seluruh buku dari foto, cerita, cuaca, belanja, dan tiket sebuah liburan.
List<Doc> susunOtomatis(Doc t, Tema tema, int ukuran, {int sampul = 0, int panjang = 1, Set<String> isi = const {'cap', 'cuaca', 'nota', 'peta', 'tiket', 'kutipan', 'angka', 'rasa'}, List<int> tata = const [], List<Doc>? foto, String nama = ''}) {
  final F = foto ?? fotoTrip(t.s('id')), h = ukuranBuku[ukuran].t, umum = bahanTrip(t, F), B = nama.isEmpty ? umum : umum.salin(judul: nama), pakai = <int, int>{}, ks = const [1.0, .72, .84, 1.0, 1.08][ukuran], bebas = tata.isEmpty;
  Doc hal(int tl, Bahan b) { pakai[tl] = (pakai[tl] ?? 0) + 1; return halamanBaru(tl, tema, ukuran, b); }
  final H = [for (final x in hariTrip(t, F, db.tx)) if (x.foto.isNotEmpty || (x.cerita?.s('teks') ?? '').isNotEmpty) x], strip = [for (final s in db.all('strip')) if (s['trip'] == t['id']) s.s('file')], tiket = isi.contains('tiket') ? tiketTrip(t) : const <Doc>[], nota = isi.contains('nota') ? notaTrip(t) : const <List<Object>>[], adaPeta = isi.contains('peta') && B.peta.length >= 2;
  final awal = [sampulBaru(sampul, tema, ukuran, B), if (bebas || tata.contains(28)) hal(28, B), if (adaPeta && (bebas || tata.contains(16))) hal(16, B.salin(judul: 'Rute kami', tulis: [if (kmRute(F) >= 1) '${ribuan(kmRute(F).round())} km', '${{for (final x in B.peta) (x as List)[2]}.length} tempat'].join(', ')))];
  final akhir = <Doc>[if (tiket.isNotEmpty && (bebas || tata.contains(18))) hal(18, Bahan.dari({...B.doc, 'judul': 'Tiketnya', 'tiket': tiket.first, 'tulis': tiket.length > 1 ? 'Pulangnya naik ${tiket.last.s('jn')}' : 'Disimpan supaya ingat'})), if (nota.length >= 2 && (bebas || tata.contains(32))) hal(32, B.salin(foto: [for (final f in pilihFoto(F, 6).reversed) f.s('id')], judul: 'Uang jajan', tulis: rp(nota.fold<num>(0, (a, x) => a + (x[1] as num))))),
    if (strip.isNotEmpty && (bebas || tata.contains(11))) for (var i = 0; i < min(strip.length, 3); i++) hal(11, Bahan.dari({...B.doc, 'strip': ['b:${strip[i]}'], 'foto': [for (final f in pilihFoto(F, 5 + i)) f.s('id')].skip(i).toList(), 'judul': 'Photobooth', 'tulis': ''})),
    if (H.length >= 3 && panjang > 0 && (bebas || tata.contains(20))) hal(20, B.salin(judul: namaBulan(t.s('mulai')).split(' ').first, tulis: '')), if (bebas || tata.contains(29)) hal(29, B.salin(foto: [for (final f in pilihFoto(F, 13).reversed) f.s('id')]))];
  final target = panjangBuku[panjang.clamp(0, 2)].$2, sisa = max(2, target - awal.length - akhir.length); var hari = H; if (hari.length > sisa) { final urut = [...H]..sort((a, b) => (b.foto.length + (b.cerita == null ? 0 : 4)).compareTo(a.foto.length + (a.cerita == null ? 0 : 4))); final ambil = {for (final x in urut.take(sisa)) x.tgl}; hari = [for (final x in H) if (ambil.contains(x.tgl)) x]; }
  final jatah = bagiHalaman([for (final x in hari) max(1, x.foto.length)], sisa), tengah = <Doc>[], kutip = <String>{}; var putar = 0; final biasa = [for (final x in tata) if (x < 28 && tataLetak[x].n > 0) x];
  for (final (i, x) in hari.indexed) {
    final p = jatah[i], semua = pilihFoto(x.foto, panjang == 2 ? p * 6 : p * 4), cerita = x.cerita?.s('teks') ?? ''; var mulai = 0;
    for (var q = 0; q < p; q++) {
      final sisaFoto = semua.length - mulai, sisaHal = p - q; int tl; int n;
      if (biasa.isNotEmpty) { tl = biasa[putar++ % biasa.length]; n = min(tataLetak[tl].n, sisaFoto); }
      else {
        final rata = (sisaFoto / sisaHal).ceil().clamp(0, 9).toInt(), kira = sisaHal == 1 ? rata : (rata + const [0, 1, -1, 1, 0, -1][(i + q * 2) % 6]).clamp(1, max(1, min(6, sisaFoto - (sisaHal - 1)))).toInt(); n = min(kira, max(0, sisaFoto));
        if (q == 0 && isi.contains('kutipan') && cerita.length > 110 && n <= 2) { tl = 17; } else if (q == 0 && n == 4 && x.rencana.where((r) => r.s('jam').isNotEmpty).length >= 3 && (pakai[19] ?? 0) == 0) { tl = 19; } else if (n == 0) { tl = isi.contains('kutipan') && cerita.isNotEmpty ? 27 : 1; } else if (isi.contains('kutipan') && n == 1 && q > 0 && cerita.length > 20 && cerita.length < 90 && (pakai[27] ?? 0) < 2 && kutip.add(x.tgl)) { tl = 27; }
        else { final k = [for (final y in _kolam[n] ?? const [8]) if (!(y == 26 && x.kota.isEmpty) && !(y == 24 && (pakai[24] ?? 0) > 0)) y]..sort((a, b) => (pakai[a] ?? 0).compareTo(pakai[b] ?? 0)); tl = k.first; }
      }
      final f = semua.sublist(mulai, min(semua.length, mulai + n)); mulai += n; var b = bahanHari(t, x.tgl, f, awal: q == 0, ke: x.ke); if (tl == 26) b = b.salin(judul: x.kota.first.split(' ').first); if (tl == 27) b = b.salin(tulis: _awal(cerita, 90), judul: b.judul);
      final d = hal(tl, b)..['hari'] = x.tgl, it = d['item'] as List<Doc>;
      if (q == 0) {
        final c = isi.contains('cuaca') ? cuacaTrip(t, [x.tgl]) : const <List<Object>>[], rs = x.cerita?.i('rasa') ?? 0; if (isi.contains('cap') && !const {17, 18, 25}.contains(tl) && x.kota.isNotEmpty) hiasi(it, tema, h, {'j': 'cap', 's': const ['Cap pos', 'Oval', 'Lencana', 'Segi enam', 'Visa', 'Hati', 'Segitiga', 'Gapura'][i % 8], 'kt': x.kota.first, 'tg': x.tgl, 'c': 'a', 'tl': true}, 21 * ks, r: const [-12.0, 8.0, -6.0, 11.0][i % 4], acak: i);
        if (c.isNotEmpty) hiasi(it, tema, h, {'j': 'cuaca', 'is': c, 'tl': true}, 13 * ks, r: i.isEven ? 4 : -4, acak: i + 40); if (isi.contains('rasa') && rs > 0) hiasi(it, tema, h, {'j': 'suasana', 'is': [[x.tgl, rs]], 'tl': true}, 12 * ks, r: -3, acak: i + 80);
      }
      tengah.add(d);
    }
  }
  if (!isi.contains('angka')) { for (final d in akhir) { (d['item'] as List).removeWhere((x) => (x as Map)['j'] == 'angka'); } }
  return [...awal, ...tengah, ...akhir];
}
/// Cerita satu hari, untuk mengetahui apakah halamannya perlu disusun ulang.
String ceritaHari(Doc t, String tgl) => ceritaTgl(t, tgl)?.s('teks') ?? '';
/// Satu halaman untuk satu hari, dipakai pengingat malam dan tombol tambah halaman.
Doc halamanHari(Doc t, String tgl, Tema tema, int ukuran, {int putar = 0}) {
  final F = pilihFoto([for (final f in fotoTrip(t.s('id'))) if (f.s('waktu').startsWith(tgl)) f], 5), k = _kolam[max(1, F.length)]!, ke = tgl.compareTo(t.s('mulai')) < 0 || tgl.compareTo(t.s('akhir')) > 0 ? 0 : selisih(t.s('mulai'), tgl) + 1, b = bahanHari(t, tgl, F, ke: ke), d = halamanBaru(b.cerita.length > 110 && F.length <= 2 ? 17 : k[putar % k.length], tema, ukuran, b)..['hari'] = tgl, it = d['item'] as List<Doc>, h = ukuranBuku[ukuran].t, c = cuacaTrip(t, [tgl]);
  if (b.kota.isNotEmpty && d['tl'] != 17 && d['tl'] != 25) hiasi(it, tema, h, {'j': 'cap', 's': 'Cap pos', 'kt': b.kota, 'tg': tgl, 'c': 'a', 'tl': true}, 21, r: -10); if (c.isNotEmpty) hiasi(it, tema, h, {'j': 'cuaca', 'is': c, 'tl': true}, 13, r: 4, acak: 3); return d;
}

// ---------- Mengubah tata letak, tema, dan ukuran ----------
List<Doc> _item(Doc hal) => hal.ld('item');
/// Bahan sebuah halaman dengan foto dan tulisan yang sekarang tampil di sana.
Bahan bahanHalaman(Doc hal) {
  final b = Bahan.dari(hal.m('bh')), it = _item(hal), foto = <String>[for (final x in it) if (x.b('tl') && const {'foto', 'hurufoto'}.contains(x['j']) && x.s('f').isNotEmpty) x.s('f'), if (hal.s('latar').startsWith('f:') && hal.b('sampul')) hal.s('latar').substring(2)]; String? tk(String pr) { final x = it.where((x) => x.b('tl') && x['pr'] == pr).firstOrNull; return x?.s('t'); }
  final amplop = it.where((x) => x.b('tl') && x['j'] == 'amplop').firstOrNull; return b.salin(foto: [...foto, for (final f in b.foto) if (!foto.contains(f)) f], judul: const {29, 33}.contains(hal['tl']) ? null : tk('judul'), tulis: tk('tulis') ?? amplop?.s('t'), cerita: tk('cerita'));
}
/// Mengganti tata letak. Yang ditambahkan sendiri tetap tinggal di halamannya.
Doc gantiTata(Doc hal, int tl, Tema t, int ukuran) { if (hal.b('sampul')) return hal; final b = bahanHalaman(hal), lama = {for (final x in _item(hal)) if (x.b('tl') && x['j'] == 'foto' && x.s('f').isNotEmpty) x.s('f'): x}, baru = susunHalaman(tl, t, ukuran, b); for (final x in baru) { final a = lama[x['f']]; if (x['j'] == 'foto' && a != null) { for (final k in const ['z', 'px', 'py', 'fl']) { if (a[k] != null) x[k] = a[k]; } } } return {...hal, 'tl': tl, 'bh': b.doc, 'item': [...baru, for (final x in _item(hal)) if (!x.b('tl')) x]}..remove('gs')..remove('am'); }
Doc gantiSampul(Doc hal, int n, Tema t, int ukuran) { final b = bahanHalaman(hal), s = sampulBaru(n, t, ukuran, b); return {...s, 'id': hal['id'], 'item': [...s.ld('item'), for (final x in _item(hal)) if (!x.b('tl')) x]}; }
Doc _petakan(Doc x, Offset Function(Offset) f, double k) { final o = f(Offset(x.n('x').toDouble(), x.n('y').toDouble())); return {...x, 'x': o.dx, 'y': o.dy, 'w': x.n('w') * k, 'h': x.n('h') * k, if (x['u'] is num) 'u': x.n('u') * k, if (x.n('lh') > 0) 'lh': x.n('lh') * k}; }
Doc _isiGanti(Doc hal, Doc Function(Doc) f) => {...hal, 'item': [for (final x in _item(hal)) f(x)]};
/// Mengganti tema satu halaman: foto dan tulisannya tetap, hiasannya ikut tema baru.
/// Halaman yang sudah diatur sendiri dipindahkan utuh, supaya tulisan tetap di atas kertasnya. [am] bidang aman tema asalnya, jadi bolak-balik ganti tema kembali ke ukuran semula.
Doc temaHalaman(Doc hal, Tema lama, Tema baru, int ukuran) {
  if (!hal.b('gs')) { if (hal.b('sampul')) return hal['sp'] is num ? gantiSampul(hal, hal.i('sp'), baru, ukuran) : hal; if (hal['tl'] is num && hal.i('tl') >= 0) return gantiTata(hal, hal.i('tl'), baru, ukuran); }
  final a = lama.aman, b = baru.aman; if (hal.b('sampul') || a.join() == b.join()) return hal; final asal = hal['am'] is List ? [for (final x in hal['am'] as List) (x as num).toDouble()] : a;
  double muat(List<double> x) => min(x[2] / asal[2], x[3] / asal[3]); Offset tengah(List<double> x) => Offset(x[0] + 50 * x[2], (x[1] + 70.7 * x[3]) * ukuranBuku[ukuran].t / 141.4); final k = muat(b) / muat(a), m = tengah(a), n = tengah(b); return {..._isiGanti(hal, (x) => _petakan(x, (o) => n + (o - m) * k, k)), 'am': asal};
}
Doc ukuranHalaman(Doc hal, Tema t, int lama, int baru) {
  if (!hal.b('gs')) { if (hal.b('sampul')) return hal['sp'] is num ? gantiSampul(hal, hal.i('sp'), t, baru) : hal; if (hal['tl'] is num && hal.i('tl') >= 0) { final b = gantiTata({...hal, 'item': [for (final x in _item(hal)) if (x.b('tl')) x]}, hal.i('tl'), t, baru), q = ukuranBuku[baru].t / ukuranBuku[lama].t; return {...b, 'item': [...b.ld('item'), for (final x in _item(hal)) if (!x.b('tl')) _petakan(x, (o) => Offset(o.dx, o.dy * q), min(1, sqrt(q)))]}; } }
  final q = ukuranBuku[baru].t / ukuranBuku[lama].t; return _isiGanti(hal, (x) => _petakan(x, (o) => Offset(o.dx, o.dy * q), q < 1 ? sqrt(q) : min(1.1, sqrt(q))));
}
Doc gantiTema(Doc buku, String id) { final a = temaBuku(buku.s('tema')), b = temaBuku(id), u = buku.i('ukuran'); return {...buku, 'tema': id, 'hal': [for (final h in buku.ld('hal')) temaHalaman(h, a, b, u)]}; }
Doc gantiUkuran(Doc buku, int u) { final t = temaBuku(buku.s('tema')), a = buku.i('ukuran'); return {...buku, 'ukuran': u, 'hal': [for (final h in buku.ld('hal')) ukuranHalaman(h, t, a, u)]}; }
/// Mengacak susunan: tata letak lain untuk jumlah foto yang sama, stiker dan urutannya ikut berganti.
Doc acakHalaman(Doc hal, Tema t, int ukuran, [int? benih]) {
  final r = Random(benih); if (hal.b('sampul')) return gantiSampul(hal, (hal.i('sp') + 1 + r.nextInt(11)) % 12, t, ukuran);
  final n = _item(hal).where((x) => x.b('tl') && const {'foto', 'hurufoto'}.contains(x['j']) && x.s('f').isNotEmpty).length, k = [for (final (i, x) in tataLetak.indexed) if (i < 28 && i != 20 && i != hal['tl'] && (n == 0 ? x.n <= 2 : x.n == n || x.n == n + 1 && n > 4)) i], b = gantiTata(hal, k.isEmpty ? (hal.i('tl') + 1) % 28 : k[r.nextInt(k.length)], t, ukuran), geser = r.nextInt(6);
  return {...b, 'item': [for (final x in b.ld('item')) x.b('tl') && x['j'] == 'stiker' && x.s('s').startsWith('tema:') ? {...x, 's': 'tema:${(int.parse(x.s('s').substring(5)) + geser) % t.stiker.length}', 'r': x.n('r') + r.nextInt(17) - 8} : x.b('tl') && x['j'] == 'foto' && x.n('r') != 0 ? {...x, 'r': x.n('r') * (r.nextBool() ? 1 : -1)} : x]};
}
// ---------- Pola dan tema buatan sendiri ----------
/// Menyimpan susunan halaman sebagai pola: letaknya diingat, foto dan tulisannya dikosongkan.
Doc jadiPola(Doc hal, String nama, String tema, int ukuran) => {'k': 'pola', 'nama': nama, 'tema': tema, 'ukuran': ukuran, if (hal.s('latar').isNotEmpty && !hal.s('latar').startsWith('f:')) 'latar': hal['latar'], if (hal['plat'] != null) 'plat': hal['plat'], 'item': [for (final x in _item(hal)) x['j'] == 'foto' ? ({...x, 'f': ''}..removeWhere((k, _) => const {'z', 'px', 'py', 'kt'}.contains(k))) : x]};
/// Memakai pola di sebuah halaman: foto diisikan berurutan, judul dan keterangannya dipindahkan.
Doc pakaiPola(Doc hal, Doc pola, Tema t, int ukuran) {
  final b = bahanHalaman(hal), q = ukuranBuku[ukuran].t / ukuranBuku[pola.i('ukuran').clamp(0, 4)].t; var n = 0; final it = <Doc>[for (final x in pola.ld('item')) () { final y = (q == 1 ? {...x} : _petakan(x, (o) => Offset(o.dx, o.dy * q), q < 1 ? sqrt(q) : 1))..['id'] = idItem()..['tl'] = true; if (y['j'] == 'foto') { y['f'] = n < b.foto.length ? b.foto[n] : ''; n++; } if (y['pr'] == 'judul' && b.judul.isNotEmpty) y['t'] = b.judul; if (y['pr'] == 'tulis' && b.tulis.isNotEmpty) y['t'] = b.tulis; return y; }()];
  return {...hal, 'tl': -1, 'gs': true, 'item': [...temaHalaman({'gs': true, 'item': it}, temaBuku(pola.s('tema')), t, ukuran).ld('item'), for (final x in _item(hal)) if (!x.b('tl')) x], if (pola['latar'] != null) 'latar': pola['latar'], if (pola['plat'] != null) 'plat': pola['plat']}..remove('am');
}
/// Tema campuran: kertas, selotip, stiker, huruf, dan warna boleh dari tema mana saja.
Doc temaCampur(String nama, {required Tema kertas, required Tema selotip, required Tema stiker, required Tema huruf, required Tema warna, String? latar}) => {'k': 'tema', 'nama': nama, 'd': {...kertas.d, 'nama': nama, 'latar': latar ?? kertas.latar, 'sl': selotip.d['sl'], 's': stiker.d['s'], 'h': huruf.d['h'], 'jj': huruf.d['jj'] == 'huruf' || huruf.d['jj'] == 'neon' ? huruf.d['jj'] : kertas.alas == 2 && huruf.d['jj'] == 'polos' ? 'sobek' : huruf.d['jj'], 'k': {...(warna.d['k'] as Map), if (kertas.alas == 0) 'i': (kertas.d['k'] as Map)['i']}, 'b': stiker.d['b']}};
/// Semua berkas di folder buku yang dipakai sebuah dokumen buku.
Set<String> berkasBuku(Doc b) { final r = <String>{}; void cari(Object? x) { if (x is Map) { x.values.forEach(cari); } else if (x is List) { x.forEach(cari); } else if (x is String && x.startsWith('b:')) { r.add(x.substring(2)); } else if (x is String && x.startsWith('f:b:')) { r.add(x.substring(4)); } } cari(b['hal'] ?? b['item']); return r; }
