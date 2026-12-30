/// Hitungan dompet, jatah belanja aman, dan ringkasan bulanan. Murni, tanpa Flutter.
library;

import 'dart:math';

import 'hitung.dart';

// ---------- Dompet ----------
/// Saat sebuah catatan dianggap terjadi. Tanpa jam yang jelas, dihitung dari awal harinya.
String momen(Doc t) { final w = t.s('w'), d = t.s('tgl'); return w.length > 10 && w.startsWith(d) ? w : '${d}T00:00:00'; }
bool _dihitung(Doc t, Doc d, String kini) => t.s('tgl').compareTo(kini) <= 0 && momen(t).compareTo(d.s('sejak')) > 0;
/// Saldo tiap dompet: saldo yang terakhir disamakan, ditambah semua catatan sesudahnya.
Map<String, num> hitungSaldo(Iterable<Doc> dompet, Iterable<Doc> tx, Iterable<Doc> pindah, String kini) {
  final d = {for (final x in dompet) x.s('id'): x}, s = {for (final x in dompet) x.s('id'): x.n('awal')}; void ubah(Object? id, Doc t, num n) { final x = d[id]; if (x != null && _dihitung(t, x, kini)) s[id as String] = s[id]! + n; }
  for (final t in tx) { ubah(t['dompet'], t, t['tipe'] == 'masuk' ? t.n('jml') : -t.n('jml')); } for (final p in pindah) { ubah(p['dari'], p, -p.n('jml')); ubah(p['ke'], p, p.n('jml')); } return s;
}

// ---------- Gajian ----------
/// Gajian berikutnya, selalu setelah [kini]. [hari] tanggal gajian yang diatur sendiri, 0 bila belum.
String gajianBerikut(String kini, {int hari = 0, Iterable<Doc> rutin = const [], Iterable<Doc> tx = const []}) {
  if (hari == 0) { final r = [for (final x in rutin) if (x['tipe'] == 'masuk' && x['kat'] == 'Gaji' && x.s('tgl').compareTo(kini) > 0) x.s('tgl')]..sort(); if (r.isNotEmpty) return r.first; }
  final h = hari > 0 ? hari : hariGajian(tx, kini), ini = tglDiBulan(kini.substring(0, 7), h); return ini.compareTo(kini) > 0 ? ini : tglDiBulan(geserBulan(kini, 1), h);
}
/// Tanggal gajian ditebak dari gaji terakhir yang tercatat, atau tanggal 1.
int hariGajian(Iterable<Doc> tx, String kini) { var a = ''; for (final t in tx) { if (t['tipe'] == 'masuk' && t['kat'] == 'Gaji' && t.s('tgl').compareTo(kini) <= 0 && t.s('tgl').compareTo(a) > 0) a = t.s('tgl'); } return a.isEmpty || selisih(a, kini) > 62 ? 1 : int.parse(a.substring(8, 10)); }
String gajianLalu(String kini, {int hari = 0, Iterable<Doc> tx = const []}) { final h = hari > 0 ? hari : hariGajian(tx, kini), ini = tglDiBulan(kini.substring(0, 7), h); return ini.compareTo(kini) <= 0 ? ini : tglDiBulan(geserBulan(kini, -1), h); }

// ---------- Jatah belanja aman ----------
typedef Wajib = ({String nama, num jml, String tgl});
/// Semua yang harus dibayar sebelum [sampai], termasuk yang sudah terlambat.
List<Wajib> kewajiban(String kini, String sampai, {Iterable<Doc> bill = const [], Iterable<Doc> sub = const [], Iterable<Doc> debt = const [], Iterable<Doc> rutin = const []}) {
  final r = <Wajib>[]; bool dekat(String t) => t.compareTo(sampai) < 0 && r.length < 500;
  for (final b in bill) { var ym = kini.substring(0, 7); for (var n = 0; n < 3; n++, ym = geserBulan(ym, 1)) { final t = tglDiBulan(ym, b.i('hari')); if (b.m('lunas')[ym] == null && dekat(t)) r.add((nama: b.s('nama'), jml: b.n('jml'), tgl: t)); } }
  for (final s in sub) { var x = s; while (dekat(x.s('tgl'))) { r.add((nama: s.s('nama'), jml: s.n('jml'), tgl: x.s('tgl'))); x = {...x, 'tgl': subBerikut(x)}; } }
  for (final u in debt) { final n = u.n('jml') - u.n('bayar'); if (u['arah'] == 'saya' && n > 0 && u.s('tempo').isNotEmpty && dekat(u.s('tempo'))) r.add((nama: 'Utang ke ${u['orang']}', jml: n, tgl: u.s('tempo'))); }
  for (final x in rutin) { if (x['tipe'] == 'masuk') continue; var y = x; while (dekat(y.s('tgl'))) { r.add((nama: x.s('nama'), jml: x.n('jml'), tgl: y.s('tgl'))); y = {...y, 'tgl': subBerikut(y)}; } }
  return r..sort((a, b) { final c = a.tgl.compareTo(b.tgl); return c != 0 ? c : a.nama.compareTo(b.nama); });
}
class Aman {
  const Aman({required this.tersedia, required this.wajib, required this.sisih, required this.belanja, required this.hari, required this.sampai, required this.dompet});
  final num tersedia, sisih, belanja; final List<Wajib> wajib; final int hari; final String sampai; final bool dompet;
  num get totalWajib => wajib.fold(0, (a, w) => a + w.jml);
  /// Uang bebas sampai gajian, dihitung sebelum belanja hari ini.
  num get bebas => tersedia + belanja - totalWajib - sisih;
  num get jatah => max<num>(0, bebas) / hari;
  num get aman => jatah - belanja;
}
/// Berapa yang masih aman dibelanjakan hari ini. Null bila belum ada dompet dan belum ada pemasukan.
Aman? hitungAman(String kini, {Iterable<Doc> dompet = const [], Iterable<Doc> tx = const [], Iterable<Doc> pindah = const [], Iterable<Doc> bill = const [], Iterable<Doc> sub = const [], Iterable<Doc> debt = const [], Iterable<Doc> rutin = const [], Doc setelan = const {}}) {
  final pakai = {for (final d in dompet) if (d['jenis'] != 'tabungan') d.s('id'): d}, hari = setelan.i('gajian'), sampai = gajianBerikut(kini, hari: hari, rutin: rutin, tx: tx), lalu = gajianLalu(kini, hari: hari, tx: tx), jangka = tx.where((t) => t.s('tgl').compareTo(lalu) >= 0 && t.s('tgl').compareTo(kini) <= 0).toList(); num tersedia;
  if (pakai.isNotEmpty) { final s = hitungSaldo(dompet, tx, pindah, kini); tersedia = pakai.keys.fold(0, (a, d) => a + s[d]!); }
  else { if (!jangka.any((t) => t['tipe'] == 'masuk')) return null; tersedia = jangka.fold(0, (a, t) => a + (t['tipe'] == 'masuk' ? t.n('jml') : -t.n('jml'))); }
  bool tabung(Doc t) => kategori[t['kat']] == 'tabung'; final belanja = jangka.where((t) => t['tgl'] == kini && t['tipe'] != 'masuk' && !t.b('wajib') && !tabung(t) && (pakai.isEmpty || pakai[t['dompet']] != null && _dihitung(t, pakai[t['dompet']]!, kini))).fold<num>(0, (a, t) => a + t.n('jml'));
  final gaji = setelan.n('gaji'), simpan = {for (final d in dompet) if (d['jenis'] == 'tabungan') d.s('id')}; var sisih = 0.0;
  if (gaji > 0) { final sudah = jangka.where((t) => t['tipe'] != 'masuk' && tabung(t)).fold<num>(0, (a, t) => a + t.n('jml')) + pindah.where((p) => simpan.contains(p['ke']) && !simpan.contains(p['dari']) && p.s('tgl').compareTo(lalu) >= 0 && p.s('tgl').compareTo(kini) <= 0).fold<num>(0, (a, p) => a + p.n('jml')); sisih = max(0, gaji * (setelan.m('bagi')['tabung'] as num? ?? 20) / 100 - sudah); }
  return Aman(tersedia: tersedia, wajib: kewajiban(kini, sampai, bill: bill, sub: sub, debt: debt, rutin: rutin), sisih: sisih, belanja: belanja, hari: max(1, selisih(kini, sampai)), sampai: sampai, dompet: pakai.isNotEmpty);
}

// ---------- Ringkasan bulanan ----------
typedef Banding = ({String kat, num kini, num lalu});
class Ringkasan { const Ringkasan(this.ym, this.masuk, this.keluar, this.keluarLalu, this.masukLalu, this.perHari, this.kat, this.besar, this.sampaiHari, this.jumlahTx, this.adaLalu); final String ym; final num masuk, keluar, keluarLalu, masukLalu, perHari; final List<Banding> kat; final List<Doc> besar; final int sampaiHari, jumlahTx; final bool adaLalu; num get sisa => masuk - keluar; bool get berjalan => sampaiHari > 0; }
/// Dibandingkan dengan bulan sebelumnya. Untuk bulan yang sedang berjalan, hanya sampai tanggal yang sama.
Ringkasan ringkas(String ym, Iterable<Doc> tx, String kini) {
  final berjalan = kini.startsWith(ym), lalu = geserBulan(ym, -1), h = berjalan ? int.parse(kini.substring(8, 10)) : 31, batas = berjalan ? tglDiBulan(lalu, h) : '$lalu-31'; num m = 0, k = 0, ml = 0, kl = 0; final a = <String, num>{}, b = <String, num>{}, besar = <Doc>[]; var n = 0;
  for (final t in tx) {
    final d = t.s('tgl'), masuk = t['tipe'] == 'masuk', j = t.n('jml');
    if (d.startsWith(ym) && d.compareTo(kini) <= 0) { n++; if (masuk) { m += j; } else { k += j; a[t.s('kat')] = (a[t.s('kat')] ?? 0) + j; besar.add(t); } }
    else if (d.startsWith(lalu) && d.compareTo(batas) <= 0) { if (masuk) { ml += j; } else { kl += j; b[t.s('kat')] = (b[t.s('kat')] ?? 0) + j; } }
  }
  final hari = berjalan ? h : DateTime(int.parse(ym.substring(0, 4)), int.parse(ym.substring(5, 7)) + 1, 0).day; besar.sort((x, y) => y.n('jml').compareTo(x.n('jml')));
  return Ringkasan(ym, m, k, kl, ml, k / hari, [for (final x in {...a.keys, ...b.keys}) (kat: x, kini: a[x] ?? 0, lalu: b[x] ?? 0)]..sort((x, y) => y.kini.compareTo(x.kini)), besar.take(5).toList(), berjalan ? h : 0, n, ml + kl > 0);
}
/// Satu kalimat yang paling berguna dari ringkasan.
String kesimpulan(Ringkasan r) {
  if (r.jumlahTx == 0) return 'Belum ada catatan di bulan ini.'; final beda = r.keluar - r.keluarLalu, naik = [...r.kat]..sort((a, b) => (b.kini - b.lalu).compareTo(a.kini - a.lalu));
  if (r.adaLalu && r.keluarLalu > 0) { final p = (beda.abs() / r.keluarLalu * 100).round(); if (p < 5) return 'Pengeluaran hampir sama dengan bulan sebelumnya.'; return beda > 0 ? 'Pengeluaran naik $p%, terutama karena ${naik.first.kat}.' : 'Pengeluaran turun $p%. ${naik.last.kat} paling banyak berkurang.'; }
  return r.kat.isEmpty || r.keluar == 0 ? 'Belum ada pengeluaran tercatat.' : 'Pengeluaran terbesar untuk ${r.kat.first.kat}, ${(r.kat.first.kini / r.keluar * 100).round()}% dari total';
}
