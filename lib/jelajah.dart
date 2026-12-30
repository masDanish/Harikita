/// Hitungan untuk fitur liburan, tanpa tampilan supaya mudah diuji.
library;

import 'dart:math';

import 'hitung.dart';

String hariMaju(String s, int n) { final d = tg(s); return ymd(DateTime(d.year, d.month, d.day + n)); }

// ---------- Cerita per hari ----------
/// Satu hari di liburan. [ke] nomor harinya, 0 bila di luar tanggal liburan.
typedef HariTrip = ({String tgl, int ke, Doc? cerita, List<Doc> foto, List<Doc> rencana, num biaya, List<String> kota});
List<HariTrip> hariTrip(Doc t, List<Doc> foto, Iterable<Doc> tx) {
  final a = t.s('mulai'), z = t.s('akhir'), id = t['id'], F = <String, List<Doc>>{}, R = <String, List<Doc>>{}, B = <String, num>{}, C = {for (final c in t.ld('cerita')) c.s('tgl'): c};
  for (final f in foto) { (F[f.s('waktu').substring(0, 10)] ??= []).add(f); } for (final r in t.ld('rencana')) { (R[r.s('tgl')] ??= []).add(r); }
  for (final x in tx) { if (x['trip'] == id && x['tipe'] != 'masuk') B[x.s('tgl')] = (B[x.s('tgl')] ?? 0) + x.n('jml'); }
  final hari = {for (var i = 0; i <= min(selisih(a, z), 400); i++) hariMaju(a, i), ...F.keys, ...C.keys}.toList()..sort();
  return [for (final h in hari) (tgl: h, ke: h.compareTo(a) < 0 || h.compareTo(z) > 0 ? 0 : selisih(a, h) + 1, cerita: C[h], foto: F[h] ?? const [], rencana: (R[h] ?? [])..sort((x, y) => x.s('jam').compareTo(y.s('jam'))), biaya: B[h] ?? 0, kota: {for (final f in F[h] ?? const <Doc>[]) if (namaKota(f).isNotEmpty) namaKota(f)}.toList())];
}

// ---------- Paspor ----------
/// Provinsi atau negara bagian sebuah foto, dari nama kotanya atau dari kota terdekat.
String wilayahFoto(Doc f, List<Kota> kota) {
  final n = (f.s('kotaAsli').isEmpty ? f.s('kota') : f.s('kotaAsli')).toLowerCase(), k = kota.where((k) => k.nama.toLowerCase() == n).firstOrNull ?? (adaTitik(f) ? terdekat(kota, f.n('lat'), f.n('lon'))?.kota : null); return k == null || k.negara != 'Indonesia' ? '' : k.wilayah;
}
typedef CapPaspor = ({String kota, String negara, String wilayah, String pertama, String akhir, int kali, int foto});
class Paspor { const Paspor(this.cap, this.provinsi, this.negara, this.hari, this.foto, this.km, this.trip); final List<CapPaspor> cap; final List<String> provinsi, negara; final int hari, foto, trip; final double km; }
/// Jejak semua perjalanan sampai [kini]. Jaraknya dijumlahkan dari urutan lokasi foto di setiap liburan.
Paspor paspor(List<Doc> foto, List<Doc> trip, List<Kota> kota, String kini) {
  final G = <String, List<Doc>>{}, W = <String, String>{}; for (final f in foto) { final k = f.s('kota'); if (k.isNotEmpty) (G[k] ??= []).add(f); }
  for (final e in G.entries) { W[e.key] = [for (final f in e.value.take(5)) wilayahFoto(f, kota)].firstWhere((x) => x.isNotEmpty, orElse: () => ''); }
  final cap = [for (final e in G.entries) (kota: e.key, negara: e.value.map((f) => f.s('negara')).firstWhere((x) => x.isNotEmpty, orElse: () => W[e.key]!.isEmpty ? '' : 'Indonesia'), wilayah: W[e.key]!, pertama: e.value.first.s('waktu').substring(0, 10), akhir: e.value.last.s('waktu').substring(0, 10), kali: {for (final f in e.value) f.s('trip').isEmpty ? f.s('waktu').substring(0, 7) : f.s('trip')}.length, foto: e.value.length)]..sort((a, b) => b.pertama.compareTo(a.pertama));
  final hari = <String>{}; var km = 0.0; for (final t in trip) { for (var i = 0; i <= min(selisih(t.s('mulai'), t.s('akhir')), 400); i++) { final h = hariMaju(t.s('mulai'), i); if (h.compareTo(kini) > 0) break; hari.add(h); } }
  final urut = <String, Doc>{}; for (final f in foto) { final t = f.s('trip'); if (t.isEmpty || !adaTitik(f) || f.b('kira')) continue; final l = urut[t]; if (l != null) { final d = jarak(l.n('lat'), l.n('lon'), f.n('lat'), f.n('lon')); if (d < 1) continue; km += d; } urut[t] = f; }
  return Paspor(cap, ({for (final c in cap) c.wilayah}..remove('')).toList()..sort(), ({for (final c in cap) c.negara}..remove('')).toList()..sort(), hari.length, foto.length, km, trip.where((t) => t.s('mulai').compareTo(kini) <= 0).length);
}
String bulanCap(String s) => tglP(s).toUpperCase();

// ---------- Kilas balik ----------
/// Ringkasan satu tahun atau satu liburan untuk layar kilas balik.
class Kilas { const Kilas(this.judul, this.ket, this.trip, this.hari, this.paspor, this.kota, this.foto, this.panjang, this.ramai, this.pilihan, this.rasa); final String judul, ket; final List<Doc> trip, pilihan; final int hari, foto; final Paspor paspor; final List<({String nama, int n})> kota; final Doc? panjang; final ({String tgl, int n})? ramai; final int rasa; }
Kilas _kilas(String judul, String ket, List<Doc> F, List<Doc> T, List<Kota> kota, String kini, String awalan) {
  final P = paspor(F, T, kota, kini), hari = <String>{}, perHari = <String, int>{}, rasa = <int, int>{};
  for (final t in T) { for (var i = 0; i <= min(selisih(t.s('mulai'), t.s('akhir')), 400); i++) { final h = hariMaju(t.s('mulai'), i); if (h.startsWith(awalan) && h.compareTo(kini) <= 0) hari.add(h); } for (final c in t.ld('cerita')) { if (c.i('rasa') > 0 && c.s('tgl').startsWith(awalan)) rasa[c.i('rasa')] = (rasa[c.i('rasa')] ?? 0) + 1; } }
  for (final f in F) { final h = f.s('waktu').substring(0, 10); perHari[h] = (perHari[h] ?? 0) + 1; } final r = perHari.entries.fold<MapEntry<String, int>?>(null, (a, e) => a == null || e.value > a.value ? e : a), suka = [for (final f in F) if (f.b('suka') && !f.b('video')) f], biasa = [for (final f in F) if (!f.b('suka') && !f.b('video')) f];
  final pilih = [...suka.take(12)]; for (var i = 0; pilih.length < 12 && i < biasa.length; i += max(1, biasa.length ~/ 12)) { pilih.add(biasa[i]); }
  final terasa = rasa.values.fold(0, (a, b) => a + b) < 3 ? 0 : (rasa.entries.toList()..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : b.key.compareTo(a.key))).first.key;
  return Kilas(judul, ket, T, hari.length, P, [for (final c in P.cap) (nama: c.kota, n: c.foto)]..sort((a, b) => b.n.compareTo(a.n)), F.length, T.isEmpty ? null : T.reduce((a, b) => selisih(b.s('mulai'), b.s('akhir')) > selisih(a.s('mulai'), a.s('akhir')) ? b : a), r == null ? null : (tgl: r.key, n: r.value), pilih, terasa);
}
Kilas kilasTahun(String tahun, List<Doc> foto, List<Doc> trip, List<Kota> kota, String kini) => _kilas(tahun, 'Perjalanan dalam setahun', [for (final f in foto) if (f.s('waktu').startsWith(tahun)) f], [for (final t in trip) if (t.s('mulai').compareTo(kini) <= 0 && t.s('mulai').compareTo('$tahun-12-31') <= 0 && t.s('akhir').compareTo('$tahun-01-01') >= 0) t]..sort((a, b) => a.s('mulai').compareTo(b.s('mulai'))), kota, kini, tahun);
Kilas kilasTrip(Doc t, List<Doc> foto, List<Kota> kota, String kini) => _kilas(t.s('nama'), rentang(t), foto, [t], kota, kini, '');
/// Tahun yang punya liburan atau foto, terbaru lebih dulu.
List<String> tahunJalan(List<Doc> foto, List<Doc> trip, String kini) => ({for (final f in foto) f.s('waktu').substring(0, 4), for (final t in trip) if (t.s('mulai').compareTo(kini) <= 0) t.s('mulai').substring(0, 4)}.toList()..sort()).reversed.toList();

// ---------- Patungan rombongan ----------
/// Saldo tiap orang: positif berarti harus menerima, negatif berarti harus membayar. Jumlahnya selalu nol.
List<int> saldoRombongan(int n, List<Doc> urunan) {
  final s = List.filled(n, 0); for (final u in urunan) {
    final o = [for (final i in u.l<int>('oleh')) if (i >= 0 && i < n) i], j = u.i('jml'), b = u.i('bayar'); final O = o.isEmpty ? [for (var i = 0; i < n; i++) i] : o; if (b < 0 || b >= n || j <= 0 || O.isEmpty) continue;
    s[b] += j; final per = j ~/ O.length, lebih = j - per * O.length; for (final (k, i) in O.indexed) { s[i] -= per + (k < lebih ? 1 : 0); }
  } return s;
}
/// Pembayaran sesedikit mungkin supaya semua impas.
List<({int dari, int ke, int jml})> penyelesaian(List<int> saldo) {
  final s = [...saldo], out = <({int dari, int ke, int jml})>[]; while (out.length < 200) {
    var a = 0, b = 0; for (var i = 1; i < s.length; i++) { if (s[i] < s[a]) a = i; if (s[i] > s[b]) b = i; } if (s.isEmpty || s[a] >= 0 || s[b] <= 0) break;
    // yang pas dibayar lunas ke satu orang lebih dulu, supaya jumlah transfernya sedikit
    final pas = [for (var i = 0; i < s.length; i++) if (s[i] == -s[a]) i].firstOrNull; if (pas != null) b = pas; final j = min(-s[a], s[b]); s[a] += j; s[b] -= j; out.add((dari: a, ke: b, jml: j));
  } return out;
}

// ---------- Kesiapan & rencana ----------
/// Yang perlu siap sebelum berangkat. [tab] bagian halaman liburan tempat mengurusnya.
List<({String tab, String nama, String ket, double f})> kesiapan(Doc t, Iterable<Doc> dok) {
  final r = t.ld('rencana').length, B = t.ld('bawa'), ok = B.where((b) => b.b('ok')).length, d = dok.where((d) => d['trip'] == t['id']).length;
  return [(tab: 'rencana', nama: 'Rencana', ket: r == 0 ? 'Belum ada kegiatan' : '$r kegiatan', f: r > 0 ? 1 : 0), (tab: 'bawa', nama: 'Barang bawaan', ket: B.isEmpty ? 'Belum ada daftarnya' : '$ok dari ${B.length} siap', f: B.isEmpty ? 0 : ok / B.length), (tab: 'berkas', nama: 'Tiket dan penginapan', ket: d == 0 ? 'Belum disimpan' : '$d berkas', f: d > 0 ? 1 : 0), (tab: 'biaya', nama: 'Anggaran', ket: t.n('anggaran') > 0 ? rp(t.n('anggaran')) : 'Belum diisi', f: t.n('anggaran') > 0 ? 1 : 0)];
}
/// Rencana perjalanan sebagai tulisan yang enak dibaca di aplikasi pesan.
String teksRencana(Doc t) {
  final R = [...t.ld('rencana')]..sort((a, b) => (a.s('tgl') + a.s('jam')).compareTo(b.s('tgl') + b.s('jam'))), b = StringBuffer('*${t['nama']}*\n${rentang(t)}${t.s('tujuan').isEmpty ? '' : '\nTujuan: ${t['tujuan']}'}\n'); var h = '';
  for (final r in R) { if (r.s('tgl') != h) { h = r.s('tgl'); b.write('\n*Hari ke-${selisih(t.s('mulai'), h) + 1}, ${tglHari(h)}*\n'); } b.write('- ${r.s('jam').isEmpty ? '' : '${r['jam']} '}${r['teks']}${r.s('cat').isEmpty ? '' : ' (${r['cat']})'}\n'); } return b.toString().trimRight();
}

// ---------- Cuaca ----------
typedef CuacaHari = ({int kode, num maks, num min, num hujan});
/// Membaca jawaban Open-Meteo menjadi ramalan per tanggal.
Map<String, CuacaHari> bacaCuaca(Map<String, dynamic> j) {
  final d = j['daily']; if (d is! Map) return const {}; List<Object?> l(String k) => d[k] is List ? d[k] as List<Object?> : const []; num a(List<Object?> x, int i) => i < x.length && x[i] is num ? x[i]! as num : 0; final T = l('time'), k = l('weather_code'), x = l('temperature_2m_max'), n = l('temperature_2m_min'), h = l('precipitation_probability_max');
  return {for (var i = 0; i < T.length; i++) if (i < k.length && k[i] is num) '${T[i]}': (kode: a(k, i).round(), maks: a(x, i), min: a(n, i), hujan: a(h, i))};
}
/// Arti kode cuaca WMO dalam bahasa sehari-hari.
String kataCuaca(int k) => k == 0 ? 'Cerah' : k == 1 ? 'Cerah berawan' : k == 2 ? 'Berawan' : k == 3 ? 'Mendung' : k == 45 || k == 48 ? 'Berkabut' : k >= 51 && k <= 57 ? 'Gerimis' : k == 65 || k == 67 || k == 82 ? 'Hujan lebat' : k >= 61 && k <= 66 || k == 80 || k == 81 ? 'Hujan' : k >= 71 && k <= 77 || k == 85 || k == 86 ? 'Salju' : k >= 95 ? 'Hujan petir' : 'Berawan';

// ---------- Bantuan menulis cerita ----------
String gabung(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} dan ${l.last}';
/// Kerangka cerita dari catatan hari itu: tempat, kegiatan, foto, dan pengeluaran. Kosong bila tidak ada bahannya.
String drafCerita(HariTrip h) {
  final r = [for (final x in h.rencana) if (x.s('teks').isNotEmpty) x.s('teks')], s = [if (h.kota.isNotEmpty) h.kota.length == 1 ? 'Hari ini di ${h.kota.first}.' : 'Hari ini dari ${h.kota.first} ke ${gabung(h.kota.sublist(1))}.', if (r.isNotEmpty) 'Kegiatannya: ${gabung(r)}.', if (h.foto.isNotEmpty) 'Ada ${h.foto.length} foto dari hari ini.', if (h.biaya > 0) 'Pengeluarannya ${rp(h.biaya)}.']; return s.join(' ');
}
