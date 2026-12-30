import 'package:material_ui/material_ui.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'rancangan.dart';
import 'tema.dart';

// Mengganti nama tempat di foto, cap paspor, kartu, judul, dan semua halaman buku sekaligus.

String _kecil(String s) => s.toLowerCase().trim();
bool _sama(String a, String b) => _kecil(a) == _kecil(b);
/// Mengganti kata [lama] yang berdiri utuh. [lain] nama lebih panjang yang memuatnya dan harus dibiarkan, misalnya Kuta Selatan saat mengganti Kuta.
String gantiKata(String s, String lama, String baru, [Iterable<String> lain = const []]) {
  lama = lama.trim(); if (lama.isEmpty || !_kecil(s).contains(_kecil(lama))) return s;
  final jaga = [for (final x in lain) if (x.length > lama.length && _kecil(x).contains(_kecil(lama))) x.trim()]..sort((a, b) => b.length.compareTo(a.length));
  return s.replaceAllMapped(RegExp('(?<![\\p{L}\\p{N}])(?:${[...jaga, lama].map(RegExp.escape).join('|')})(?![\\p{L}\\p{N}])', caseSensitive: false, unicode: true), (m) {
    final x = m[0]!; if (!_sama(x, lama)) return x; return x.length > 1 && x == x.toUpperCase() && x != lama ? baru.toUpperCase() : baru;
  });
}
const _teks = {'t', 'kt', 'dr', 'ke', 'jd', 'nm', 'tx', 'judul', 'tulis', 'cerita', 'kota', 'jam'};
/// Mengubah semua tulisan di sebuah benda atau bahan halaman dengan [f]. Kode jenis, warna, dan nama berkas tidak tersentuh.
Doc ubahTulisan(Doc d, String Function(String) f) {
  final j = d.s('j'); if (j == 'coret') return d; Object? isi(Object? v) => v is String ? f(v) : v is List ? [for (final x in v) isi(x)] : v;
  return {for (final e in d.entries) e.key: switch (e.key) {
    final k when _teks.contains(k) => isi(e.value), 'tt' || 'peta' => isi(e.value), 'is' when j == 'daftar' => isi(e.value),
    'is' when j == 'kantong' => [for (final x in d.l<Object>('is')) x is Map ? ubahTulisan(Doc.from(x), f) : x], 'tiket' when e.value is Map => ubahTulisan(d.m('tiket'), f), _ => e.value }};
}
Doc ubahHalaman(Doc h, String Function(String) f) => {...ubahTulisan(h, f), 'item': [for (final x in h.ld('item')) ubahTulisan(x, f)], if (h['bh'] is Map) 'bh': ubahTulisan(h.m('bh'), f)};

/// Nama tempat yang dikenal dari foto dan tujuan liburan. [trip] kosong berarti semua liburan.
Map<String, int> namaTempatFoto(String trip) {
  final r = <String, int>{}; void satu(String s, [int n = 0]) { if (s.trim().isNotEmpty) r[s.trim()] = (r[s.trim()] ?? 0) + n; }
  for (final f in db.foto(trip.isEmpty ? null : trip)) { for (final x in {f.s('kota'), f.s('tempat'), f.s('negara')}) { satu(x, 1); } }
  for (final t in db.all('trip')) { if (trip.isEmpty || t['id'] == trip) { for (final x in t.s('tujuan').split(',')) { satu(x); } } } return r;
}
/// Nama tempat yang tertulis di halaman-halaman [hal], beserta banyak halamannya.
Map<String, int> namaTempatBuku(List<Doc> hal, String trip) {
  final N = <String>{...namaTempatFoto(trip).keys}; void catat(Object? s) { if (s is String && s.trim().length > 1) N.add(s.trim()); }
  void benda(Doc x) { switch (x['j']) { case 'cap' || 'kartu': catat(x['kt']); case 'tiket': catat(x['ke']); if (x['jn'] != 'bioskop') catat(x['dr']); case 'peta': for (final p in x.l<Object>('tt')) { if (p is List && p.length > 2) catat(p[2]); } case 'kantong': for (final y in x.l<Object>('is')) { if (y is Map) benda(Doc.from(y)); } } }
  for (final h in hal) { for (final x in h.ld('item')) { benda(x); } }
  final r = <String, int>{}; for (final n in N) { var c = 0; for (final h in hal) { var ada = false; ubahHalaman({'item': h['item']}, (s) { ada = ada || gantiKata(s, n, '\u0000', N) != s; return s; }); if (ada) c++; } if (c > 0) r[n] = c; } return r;
}

/// Nama pengganti yang sudah dipilih, supaya foto baru dari tempat yang sama langsung memakainya.
Doc pakaiNamaTempat(Doc f) {
  final m = {...db.setelan.m('gantiTempat'), ...?db.docs[f['trip']]?.m('gantiTempat')}; if (m.isEmpty) return f; final r = {...f};
  for (final k in const ['kota', 'tempat', 'negara']) { final b = m[_kecil(f.s(k))]; if (b is String && f.s(k).isNotEmpty) { if (k == 'kota' && f.s('kotaAsli').isEmpty) r['kotaAsli'] = f['kota']; r[k] = b; } } return r;
}
/// Tujuan sebelum diganti namanya, dipakai untuk mencari prakiraan cuaca dan ide tempat.
String tujuanAsli(Doc t) => t.s('tujuanAsli').isNotEmpty && t['tujuanBaru'] == t['tujuan'] ? t.s('tujuanAsli') : t.s('tujuan');

/// Semua dokumen yang berubah bila [lama] diganti menjadi [baru]. [trip] kosong berarti di semua liburan.
Map<String, Doc> rencanaGanti(String lama, String baru, {String trip = ''}) {
  final r = <String, Doc>{}, lain = namaTempatFoto(trip).keys.toList(); String f(String s) => gantiKata(s, lama, baru, lain); bool ikut(Doc d) => trip.isEmpty || d['trip'] == trip;
  for (final x in db.foto(trip.isEmpty ? null : trip)) {
    final k = [for (final k in const ['kota', 'tempat', 'negara']) if (x.s(k).isNotEmpty && _sama(x.s(k), lama)) k]; if (k.isEmpty) continue; final d = {...db.docs[x['id']]!, for (final n in k) n: baru, 'manual': true};
    if (k.contains('kota')) { final asli = x.s('kotaAsli').isEmpty ? x.s('kota') : x.s('kotaAsli'); if (asli == baru) { d.remove('kotaAsli'); } else { d['kotaAsli'] = asli; } } r[x.s('id')] = d;
  }
  for (final x in db.all('trip')) {
    if (trip.isNotEmpty && x['id'] != trip) continue; final d = {...db.docs[x['id']]!}; var beda = f(x.s('nama')) != x.s('nama'); d['nama'] = f(x.s('nama'));
    if (f(x.s('tujuan')) case final b when b != x.s('tujuan')) { final asli = tujuanAsli(x); d['tujuan'] = b; if (asli == b) { d..remove('tujuanAsli')..remove('tujuanBaru'); } else { d..['tujuanAsli'] = asli..['tujuanBaru'] = b; } beda = true; }
    if (trip.isNotEmpty) { d['gantiTempat'] = _peta(x.m('gantiTempat'), lama, baru); beda = true; } if (beda) r[x.s('id')] = d;
  }
  for (final s in db.all('strip')) { if (ikut(s) && f(s.s('judul')) != s.s('judul')) r[s.s('id')] = {...db.docs[s['id']]!, 'judul': f(s.s('judul'))}; }
  for (final b in db.all('buku')) { if (!ikut(b)) continue; if (f(b.s('nama')) != b.s('nama')) r[b.s('id')] = {...db.docs[b['id']]!, 'nama': f(b.s('nama'))}; for (final h in b.l<Object>('hal')) { final d = db.docs['$h']; if (d == null) continue; var beda = false; final x = ubahHalaman(d, (s) { final n = f(s); beda = beda || n != s; return n; }); if (beda) r['$h'] = x; } }
  if (trip.isEmpty) r['setelan'] = {...db.setelan, 'k': 'set', 'gantiTempat': _peta(db.setelan.m('gantiTempat'), lama, baru)}; return r;
}
/// Kuta menjadi Rumah Nenek, lalu Rumah Nenek menjadi Rumah Eyang: Kuta langsung menjadi Rumah Eyang.
Doc _peta(Doc m, String lama, String baru) => {for (final e in m.entries) if (e.key != _kecil(baru)) e.key: _sama('${e.value}', lama) ? baru : e.value, if (!_sama(lama, baru)) _kecil(lama): baru};

/// Mengganti nama di foto, paspor, kartu, judul, strip, dan buku. Bisa diurungkan.
Future<void> gantiNamaTempat(String lama, String baru, {String trip = ''}) async {
  final r = rencanaGanti(lama, baru.trim(), trip: trip), dulu = {for (final k in r.keys) k: ?db.docs[k]}, F = r.values.where((d) => d['k'] == 'photo').length, H = r.values.where((d) => d['k'] == 'halaman').length;
  await db.putBanyak(r); pesan('$lama menjadi ${baru.trim()}${F + H == 0 ? '' : ' di ${[if (F > 0) '${ribuan(F)} foto', if (H > 0) '$H halaman buku'].join(' dan ')}'}', urung: () => db.putBanyak({...dulu, if (!dulu.containsKey('setelan') && r.containsKey('setelan')) 'setelan': {...r['setelan']!, 'gantiTempat': <String, dynamic>{}}}));
}
Future<String?> _tanya(BuildContext c, String lama, String ket) async { final o = await isian(c, 'Ganti $lama', [F('n', 'Nama baru', wajib: true, h: ket)], nilai: {'n': lama}); final n = o?.s('n').trim(); return n == null || n.isEmpty || n == lama ? null : n; }
Future<({String lama, String baru})?> _tanyaBebas(BuildContext c) async { final o = await isian(c, 'Ganti tulisan lain', const [F('a', 'Tulisan sekarang', wajib: true), F('b', 'Diganti menjadi', wajib: true)]); return o == null || o.s('a').trim() == o.s('b').trim() ? null : (lama: o.s('a').trim(), baru: o.s('b').trim()); }
Widget _daftar(BuildContext c, Map<String, int> N, String satuan, void Function(String) buka) => Grup([for (final e in (N.entries.toList()..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key)))) Baris(ikon: Icons.place_outlined, warna: Warnanya.emas, judulnya: e.key, ket: e.value == 0 ? 'Tujuan liburan' : '${ribuan(e.value)} $satuan', aksi: Icon(Icons.edit_outlined, size: 20, color: c.w.redup), onTap: () => buka(e.key))]);

/// Dari cap paspor: mengganti satu nama di semua liburan. Mengembalikan true bila jadi diganti.
Future<bool> gantiNamaKota(BuildContext c, String kota) async { final n = await _tanya(c, kota, 'Berlaku di foto, cap paspor, kartu, judul, dan buku dari semua liburan'); if (n == null) return false; await gantiNamaTempat(kota, n); return true; }

Future<void> bukaNamaTempat(BuildContext c, {String trip = ''}) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanNamaTempat(trip: trip)));
class HalamanNamaTempat extends StatelessWidget {
  const HalamanNamaTempat({super.key, this.trip = ''}); final String trip;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, t = db.docs[trip], N = namaTempatFoto(trip), di = trip.isEmpty ? 'semua liburan' : 'liburan ini';
    return Scaffold(appBar: AppBar(title: const Text('Ganti nama tempat')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Text('${t == null ? '' : '${t['nama']}. '}Nama baru dipakai di foto, cap paspor, kartu pos, judul, strip photobooth, dan buku dari $di. Letaknya di peta tidak berubah.', style: TextStyle(color: w.redup, height: 1.45)), const SizedBox(height: 16),
      if (N.isEmpty) const Kosong('Belum ada nama tempat', 'Nama tempat muncul setelah ada foto yang menyimpan lokasi, atau tujuan liburan diisi.', ikon: Icons.place_outlined)
      else _daftar(context, N, 'foto', (n) async { final b = await _tanya(context, n, 'Berlaku di $di'); if (b != null) await gantiNamaTempat(n, b, trip: trip); }),
      const SizedBox(height: 16), Align(alignment: Alignment.centerLeft, child: Tombol('Ganti tulisan lain', () async { final x = await _tanyaBebas(context); if (x != null) await gantiNamaTempat(x.lama, x.baru, trip: trip); }, gaya: Gaya.lembut, ikon: Icons.find_replace_rounded)),
    ]));
  });
}
/// Mengganti nama di buku yang sedang dirancang saja.
Future<void> gantiTempatBuku(BuildContext c, Rancangan r) async {
  final N = namaTempatBuku(r.hal, r.trip), x = await lembar<String>(c, 'Nama tempat di buku ini', ket: 'Berlaku di semua halaman: judul, cap, tiket, kartu, dan peta. Nama di foto dan paspor tidak berubah.', (c) => [
    if (N.isEmpty) Text('Belum ada nama tempat yang dikenali di buku ini.', style: TextStyle(color: c.w.redup)) else _daftar(c, N, 'halaman', (n) => Navigator.pop(c, n)), const SizedBox(height: 16), Tombol('Ganti tulisan lain', () => Navigator.pop(c, ''), gaya: Gaya.lembut, ikon: Icons.find_replace_rounded, penuh: true)]);
  if (x == null || !c.mounted) return; final ({String lama, String baru})? g; if (x.isEmpty) { g = await _tanyaBebas(c); } else { final b = await _tanya(c, x, 'Berlaku di semua halaman buku ini'); g = b == null ? null : (lama: x, baru: b); } if (g == null) return;
  final n = r.gantiTulisan((s) => gantiKata(s, g!.lama, g.baru, N.keys)); pesan(n == 0 ? '${g.lama} tidak ditemukan di buku ini' : '${g.lama} menjadi ${g.baru} di $n halaman', urung: n == 0 ? null : r.urungkan);
}
