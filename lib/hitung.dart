/// Perhitungan murni tanpa Flutter, supaya mudah diuji.
library;

import 'dart:math';

typedef Doc = Map<String, dynamic>;

extension DocX on Doc {
  String s(String k) => (this[k] ?? '').toString();
  num n(String k) => this[k] is num ? this[k] as num : 0;
  int i(String k) => n(k).round();
  bool b(String k) => this[k] == true;
  List<T> l<T>(String k) => this[k] is List ? List<T>.from(this[k] as List) : <T>[];
  List<Doc> ld(String k) => this[k] is List ? [for (final x in this[k] as List) Doc.from(x as Map)] : [];
  Doc m(String k) => this[k] is Map ? Doc.from(this[k] as Map) : {};
}

// ---------- Angka & tanggal ----------
String ribuan(num n) {
  final t = n.round().abs().toString(), b = StringBuffer();
  for (var i = 0; i < t.length; i++) {
    if (i > 0 && (t.length - i) % 3 == 0) b.write('.');
    b.write(t[i]);
  }
  return b.toString();
}

String rp(num n) => '${n.round() < 0 ? '−' : ''}Rp${ribuan(n)}';
int digits(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

const _bln = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
String p2(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${p2(d.month)}-${p2(d.day)}';
DateTime tg(String s) => DateTime.parse(s.substring(0, 10));
String get hariIni => ymd(DateTime.now());
String tglP(String s) { final d = tg(s); return '${d.day} ${_bln[d.month - 1].substring(0, 3)} ${d.year}'; }
String tglPendek(String s) { final d = tg(s); return '${d.day} ${_bln[d.month - 1]}'; }
String tglHari(String s) { final d = tg(s); return '${_hari[d.weekday - 1]}, ${d.day} ${_bln[d.month - 1]}'; }
String namaBulan(String ym) => '${_bln[int.parse(ym.substring(5, 7)) - 1]} ${ym.substring(0, 4)}';
String blnPendek(String ym) => _bln[int.parse(ym.substring(5, 7)) - 1].substring(0, 3);
int selisih(String a, String b) { final x = tg(a), y = tg(b); return DateTime.utc(y.year, y.month, y.day).difference(DateTime.utc(x.year, x.month, x.day)).inDays; }
int hariKe(String s, [String? kini]) => selisih(kini ?? hariIni, s);
String kapan(String s, [String? kini]) { final n = hariKe(s, kini); return n == 0 ? 'hari ini' : n == 1 ? 'besok' : n < 0 ? 'lewat ${-n} hari' : '$n hari lagi'; }
String geserBulan(String ym, int n) { final d = DateTime(int.parse(ym.substring(0, 4)), int.parse(ym.substring(5, 7)) + n); return '${d.year}-${p2(d.month)}'; }
String tglDiBulan(String ym, int h) { final y = int.parse(ym.substring(0, 4)), m = int.parse(ym.substring(5, 7)); return '$ym-${p2(min(h, DateTime(y, m + 1, 0).day))}'; }
String tambahBulan(String s, int n, [int? hari]) => tglDiBulan(geserBulan(s, n), hari ?? int.parse(s.substring(8, 10)));
double bagian(num a, num b) => b > 0 ? (a / b).clamp(0, 1).toDouble() : 0;

// ---------- Kategori ----------
const kategori = {'Makan & minum': 'butuh', 'Belanja rumah': 'butuh', 'Transportasi': 'butuh', 'Tagihan': 'butuh', 'Kesehatan': 'butuh', 'Pendidikan': 'butuh', 'Cicilan': 'butuh', 'Zakat & sedekah': 'butuh', 'Utang': 'butuh', 'Belanja pribadi': 'senang', 'Hiburan': 'senang', 'Langganan': 'senang', 'Liburan': 'senang', 'Tabungan': 'tabung', 'Investasi': 'tabung', 'Lainnya': 'butuh'};
const kategoriMasuk = ['Gaji', 'Usaha', 'Bonus & THR', 'Hadiah', 'Pelunasan utang', 'Lainnya'];

// ---------- Tagihan & langganan ----------
({String ym, bool lunas, String due}) infoTagihan(Doc b, [String? kini]) {
  final ym = (kini ?? hariIni).substring(0, 7), lunas = b.m('lunas')[ym] != null;
  return (ym: ym, lunas: lunas, due: tglDiBulan(lunas ? geserBulan(ym, 1) : ym, b.i('hari')));
}
num perBulan(Doc s) => s['siklus'] == 'tahun' ? s.n('jml') / 12 : s['siklus'] == 'minggu' ? s.n('jml') * 52 / 12 : s.n('jml');
String subBerikut(Doc s) => s['siklus'] == 'minggu' ? ymd(tg(s.s('tgl')).add(const Duration(days: 7, hours: 2))) : tambahBulan(s.s('tgl'), s['siklus'] == 'tahun' ? 12 : 1, s.i('hari') > 0 ? s.i('hari') : null);

// ---------- Batas belanja & transaksi rutin ----------
/// Pengeluaran per kategori yang punya batas, dari yang paling mendekati habis.
List<({String kat, num pakai, num batas, double f})> cekBatas(Doc batas, Iterable<Doc> tx, String ym) => [
  for (final e in batas.entries) if (e.value is num && (e.value as num) > 0) () { final p = tx.where((t) => t['tipe'] != 'masuk' && t['kat'] == e.key && t.s('tgl').startsWith(ym)).fold<num>(0, (a, t) => a + t.n('jml')), b = e.value as num; return (kat: e.key, pakai: p, batas: b, f: p / b); }(),
]..sort((a, b) => b.f.compareTo(a.f));
String kataBatas(num pakai, num batas) => pakai > batas ? 'Lewat ${rp(pakai - batas)} dari batas ${rp(batas)}' : 'Sisa ${rp(batas - pakai)} dari batas ${rp(batas)}';
/// Transaksi yang sudah waktunya dicatat. Kuncinya tetap per tanggal supaya tidak pernah tercatat dua kali.
({Map<String, Doc> tx, Doc rutin}) prosesRutin(Doc r, String kini) {
  final x = <String, Doc>{}; var d = {...r};
  while (d.s('tgl').compareTo(kini) <= 0 && x.length < 400) { x['rt_${r['id']}_${d['tgl']}'] = {'k': 'tx', 'tipe': r['tipe'], 'jml': r['jml'], 'kat': r['kat'], 'tgl': d['tgl'], 'cat': r['nama'], 'rutin': r['id'], 'dompet': ?r['dompet'], if (r['tipe'] != 'masuk') 'wajib': true}; d = {...d, 'tgl': subBerikut(d)}; }
  return (tx: x, rutin: d);
}

// ---------- Patungan ----------
class HasilPatungan { const HasilPatungan(this.layanan, this.pajak, this.diskon, this.total, this.per); final num layanan, pajak, diskon; final int total; final List<int> per; }
HasilPatungan hitungPatungan(Doc s) {
  final orang = s.l<String>('orang'), dasar = List<double>.filled(orang.length, 0);
  for (final it in s.ld('item')) {
    final o = it.l<int>('oleh').isEmpty ? [for (var i = 0; i < orang.length; i++) i] : it.l<int>('oleh');
    for (final j in o) { dasar[j] += it.n('jml') / o.length; }
  }
  final sub = dasar.fold(0.0, (a, b) => a + b), lay = sub * s.n('layanan') / 100, pj = (sub + lay) * s.n('pajak') / 100, dis = min(s.n('diskon'), sub + lay + pj), tot = (sub + lay + pj - dis).round();
  final per = [for (final d in dasar) sub > 0 ? (d / sub * tot).round() : 0];
  final beda = tot - per.fold<int>(0, (a, b) => a + b), k = per.indexWhere((x) => x > 0);
  if (k >= 0) per[k] += beda; // selisih pembulatan
  return HasilPatungan(lay, pj, dis, tot, per);
}

// ---------- Cicilan ----------
class Cicilan { Cicilan(this.pokok, this.p, this.i, this.sisa); final double pokok; final List<double> p, i, sisa; double get awal => p.first + i.first; double get akhir => p.last + i.last; double get bunga => i.fold(0, (a, b) => a + b); }
Cicilan? simulasi({required double harga, required double dp, required double tahun, required double bunga, double tetap = 0, double lanjut = 0, bool flat = false}) {
  final pokok = harga * (1 - dp / 100), n = (tahun * 12).round();
  if (pokok <= 0 || n <= 0 || n > 1200) return null;
  final P = <double>[], I = <double>[], S = <double>[]; var sisa = pokok, c = 0.0;
  final batas = tetap > 0 && lanjut > 0 ? min(n, (tetap * 12).round()) : n;
  for (var k = 0; k < n; k++) {
    double p, i;
    if (flat) { p = pokok / n; i = pokok * bunga / 1200; }
    else {
      final r = (k < batas ? bunga : lanjut) / 1200;
      if (k == 0 || k == batas) c = r > 0 ? sisa * r / (1 - pow(1 + r, -(n - k))) : sisa / (n - k);
      i = sisa * r; p = c - i;
    }
    sisa = max(0, sisa - p); P.add(p); I.add(i); S.add(sisa);
  }
  return Cicilan(pokok, P, I, S);
}

// ---------- Zakat & THR ----------
({num hasil, num harta, num fitrah, num nisabBulan, num nisabTahun}) zakat({num emas = 0, num hasil = 0, num harta = 0, num utang = 0, num jiwa = 0, num fitrah = 0}) {
  final nis = emas * 85, h = harta - utang;
  return (hasil: emas > 0 && hasil >= nis / 12 ? hasil * .025 : 0, harta: emas > 0 && h >= nis ? h * .025 : 0, fitrah: jiwa * fitrah, nisabBulan: nis / 12, nisabTahun: nis);
}
num thr(num upah, num bulan) => bulan >= 12 ? upah : bulan >= 1 ? upah * bulan / 12 : 0;

// ---------- Lokasi ----------
class Kota { const Kota(this.nama, this.wilayah, this.lat, this.lon, this.negara); final String nama, wilayah, negara; final double lat, lon; }
List<Kota> bacaKota(String teks) {
  var luar = false; final r = <Kota>[];
  for (final b in teks.split('\n')) {
    final x = b.trim().split('|'); if (x.length < 4) continue;
    if (x[0] == 'Singapura') luar = true;
    r.add(Kota(x[0], x[1], double.parse(x[2]), double.parse(x[3]), luar ? x[1] : 'Indonesia'));
  }
  return r;
}
double jarak(num la1, num lo1, num la2, num lo2) {
  const r = pi / 180; final a = pow(sin((la2 - la1) * r / 2), 2) + cos(la1 * r) * cos(la2 * r) * pow(sin((lo2 - lo1) * r / 2), 2);
  return 12742 * asin(sqrt(min(1, a)));
}
({Kota kota, double km})? terdekat(List<Kota> k, num lat, num lon) {
  ({Kota kota, double km})? t;
  for (final c in k) { final d = jarak(lat, lon, c.lat, c.lon); if (d < (t?.km ?? 80)) t = (kota: c, km: d); }
  return t;
}
bool adaTitik(Doc p) => p['lat'] is num && p['lon'] is num;
String namaKota(Doc p) => p.s('kota').isNotEmpty ? p.s('kota') : p.s('tempat').isNotEmpty ? p.s('tempat') : p.s('negara');
String namaTempat(Doc p) => {p.s('tempat'), p.s('kota'), p.s('negara') == 'Indonesia' ? '' : p.s('negara')}.where((x) => x.isNotEmpty).join(', ');

/// Foto tanpa GPS meminjam lokasi foto ber-GPS yang waktunya paling dekat (maks. 3 jam).
List<Doc> warisiLokasi(List<Doc> foto) {
  final ada = foto.where((p) => adaTitik(p) && !p.b('kira') && DateTime.tryParse(p.s('waktu')) != null).toList(), ubah = <Doc>[];
  final t = [for (final p in ada) DateTime.parse(p.s('waktu'))];
  for (final p in foto) {
    final w = DateTime.tryParse(p.s('waktu')); if (w == null || adaTitik(p) || namaKota(p).isNotEmpty) continue; var d = const Duration(hours: 3, seconds: 1); Doc? s;
    for (var i = 0; i < ada.length; i++) { final x = t[i].difference(w).abs(); if (x < d) { d = x; s = ada[i]; } }
    if (s != null) ubah.add({...p, 'lat': s['lat'], 'lon': s['lon'], 'kota': s['kota'], 'tempat': '', 'negara': s['negara'], 'kira': true});
  }
  return ubah;
}
String? liburanUntuk(Iterable<Doc> trip, String tgl) { for (final t in trip) { if (t.s('mulai').compareTo(tgl) <= 0 && t.s('akhir').compareTo(tgl) >= 0) return t.s('id'); } return null; }

// ---------- Struk ----------
typedef Potongan = ({String teks, double x, double y, double t});
List<String> susunBaris(List<Potongan> p) {
  final u = [...p]..sort((a, b) => a.y.compareTo(b.y)); final baris = <List<Potongan>>[];
  for (final x in u) { if (baris.isNotEmpty && (x.y - baris.last.first.y).abs() < max(x.t, baris.last.first.t) * .6) { baris.last.add(x); } else { baris.add([x]); } }
  return [for (final b in baris) (b..sort((a, c) => a.x.compareTo(c.x))).map((e) => e.teks).join(' ')];
}
({int total, String? tgl, String toko, String kategori}) bacaStruk(List<String> baris, [String? kini]) {
  int angka(String s) {
    final m = RegExp(r'\d{1,3}(?:[.,\s]\d{3})+(?:[.,]\d{2})?(?!\d)|\d{3,9}').allMatches(s).toList(); if (m.isEmpty) return 0;
    var t = m.last.group(0)!; t = t.replaceFirst(RegExp(r'[.,]\d{2}$'), ''); return digits(t);
  }
  var total = 0, kuat = 0, maks = 0; String? tgl;
  for (final b in baris) {
    final l = b.toLowerCase(), a = angka(b);
    if (tgl == null) {
      final x = RegExp(r'\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b').firstMatch(b), y = RegExp(r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b').firstMatch(b);
      int? th, bl, hr;
      if (x != null) { th = int.parse(x[1]!); bl = int.parse(x[2]!); hr = int.parse(x[3]!); }
      else if (y != null) { hr = int.parse(y[1]!); bl = int.parse(y[2]!); th = int.parse(y[3]!); if (th < 100) th += 2000; }
      if (th != null) { final d = DateTime(th, bl!, hr!); if (d.month == bl && d.day == hr && th > 2015 && hariKe(ymd(d), kini) <= 1) tgl = ymd(d); }
    }
    if (a < 500 || a > 200000000) continue;
    if (RegExp(r'tunai|kembali|cash|change|telp|npwp|no\.|kartu|member|\d{1,2}[-/.]\d{1,2}[-/.]\d{2}').hasMatch(l)) continue;
    maks = max(maks, a);
    if (!l.contains('total') || RegExp(r'sub\s*-?total|total\s*(item|qty|disc|disk|hemat|poin)').hasMatch(l)) continue;
    final k = RegExp(r'grand|bayar|belanja|akhir|tagihan').hasMatch(l) ? 2 : 1;
    if (k >= kuat) { kuat = k; total = a; }
  }
  final toko = baris.map((b) => b.trim()).firstWhere((b) => RegExp(r'[A-Za-z]{3}').hasMatch(b), orElse: () => ''), s = baris.join(' ').toLowerCase();
  const kunci = {'Belanja rumah': 'indomaret|alfamart|alfamidi|hypermart|superindo|transmart|swalayan|minimarket|supermarket', 'Transportasi': 'spbu|pertamina|shell|parkir|tol|pertalite|pertamax', 'Kesehatan': 'apotek|apotik|kimia farma|klinik|farma', 'Makan & minum': 'resto|warung|cafe|kopi|coffee|bakso|ayam|nasi|kfc|mcd|pizza'};
  final kat = kunci.entries.firstWhere((e) => RegExp(e.value).hasMatch(s), orElse: () => const MapEntry('Lainnya', '')).key;
  return (total: total > 0 ? total : maks, tgl: tgl, toko: toko.length > 40 ? toko.substring(0, 40) : toko, kategori: kat);
}

// ---------- EXIF (untuk foto dari kamera / pemilih bawaan) ----------
({String? waktu, double? lat, double? lon}) bacaExif(List<int> b) {
  String? waktu; double? lat, lon;
  try {
    int be(int o) => b[o] << 8 | b[o + 1];
    if (be(0) != 0xFFD8) return (waktu: null, lat: null, lon: null);
    var p = 2, t = -1;
    while (p + 10 < b.length) { final m = be(p); if (m & 0xFF00 != 0xFF00 || m == 0xFFDA) break; if (m == 0xFFE1 && String.fromCharCodes(b.sublist(p + 4, p + 8)) == 'Exif') { t = p + 10; break; } p += 2 + be(p + 2); }
    if (t < 0) return (waktu: null, lat: null, lon: null);
    final l = be(t) == 0x4949;
    int u2(int o) => l ? b[o] | b[o + 1] << 8 : be(o);
    int u4(int o) => l ? u2(o) | u2(o + 2) << 16 : u2(o) << 16 | u2(o + 2);
    Map<int, (int, int)> ifd(int o) => {for (var i = 0; i < u2(t + o); i++) u2(t + o + 2 + i * 12): (u4(t + o + 6 + i * 12), t + o + 10 + i * 12)};
    String str((int, int) x) { final o = x.$1 > 4 ? t + u4(x.$2) : x.$2; return String.fromCharCodes(b.sublist(o, o + x.$1 - 1)); }
    final i0 = ifd(u4(t + 4));
    if (i0[0x8769] != null) { final x = ifd(u4(i0[0x8769]!.$2)), w = x[0x9003] ?? x[0x9004]; final m = w == null ? null : RegExp(r'^(\d{4}):(\d\d):(\d\d) (\d\d:\d\d:\d\d)').firstMatch(str(w)); if (m != null && m[1] != '0000') waktu = '${m[1]}-${m[2]}-${m[3]}T${m[4]}'; }
    if (i0[0x8825] != null) {
      final g = ifd(u4(i0[0x8825]!.$2));
      double f((int, int) x, (int, int)? r, String neg) { double q(int i) { final o = t + u4(x.$2) + i * 8, d = u4(o + 4); return u4(o) / (d == 0 ? 1 : d); } final n = q(0) + q(1) / 60 + q(2) / 3600; return r != null && str(r).startsWith(neg) ? -n : n; }
      if (g[2] != null && g[4] != null) { final a = f(g[2]!, g[1], 'S'), o = f(g[4]!, g[3], 'W'); if ((a != 0 || o != 0) && a.abs() <= 90 && o.abs() <= 180) { lat = a; lon = o; } }
    }
  } on RangeError { /* EXIF rusak */ }
  return (waktu: waktu, lat: lat, lon: lon);
}
String iso(DateTime d) => '${ymd(d)}T${p2(d.hour)}:${p2(d.minute)}:${p2(d.second)}';

// ---------- Nama tempat ----------
String rapiWilayah(String? s) => (s ?? '').replaceFirst(RegExp(r'^(Kabupaten|Kota Administrasi|Kota|Kecamatan|Kec\.|Kab\.|Desa|Kelurahan)\s+'), '').trim();
Doc susunNama({String? sub, String? lokal, String? kab, String? prov, String? negara, ({Kota kota, double km})? dekat}) {
  final k = dekat != null && dekat.km <= 15 ? dekat.kota.nama : rapiWilayah(kab).isNotEmpty ? rapiWilayah(kab) : rapiWilayah(lokal).isNotEmpty ? rapiWilayah(lokal) : dekat?.kota.nama ?? rapiWilayah(prov);
  final t = [rapiWilayah(sub), rapiWilayah(lokal)].firstWhere((x) => x.isNotEmpty && x != k, orElse: () => '');
  return {'tempat': t, 'kota': k, 'negara': (negara ?? '').isNotEmpty ? negara : dekat?.kota.negara ?? ''};
}

// ---------- Liburan ----------
String statusTrip(Doc t, [String? kini]) { final h = kini ?? hariIni, a = t.s('mulai'), z = t.s('akhir'); return a.compareTo(h) > 0 ? (hariKe(a, h) == 1 ? 'Berangkat besok' : 'Berangkat ${hariKe(a, h)} hari lagi') : z.compareTo(h) >= 0 ? 'Hari ke-${selisih(a, h) + 1}' : 'Selesai'; }
/// "2 sampai 6 Januari 2027", atau dengan bulan dan tahunnya bila berbeda.
String rentang(Doc t) { final a = t.s('mulai'), z = t.s('akhir'); if (a == z) return tglP(a); if (a.substring(0, 4) != z.substring(0, 4)) return '${tglP(a)} sampai ${tglP(z)}'; return '${a.substring(0, 7) == z.substring(0, 7) ? tg(a).day : tglPendek(a)} sampai ${tglPendek(z)} ${z.substring(0, 4)}'; }
const paketBawa = {'Umum': ['KTP dan SIM', 'Dompet dan uang tunai', 'Charger dan powerbank', 'Obat pribadi', 'Pakaian dalam', 'Sikat dan pasta gigi', 'Tiket dan bukti pesan'], 'Pantai': ['Sunscreen', 'Baju renang', 'Sandal', 'Kacamata hitam', 'Handuk', 'Kantong kedap air'], 'Gunung': ['Jaket tebal', 'Sepatu gunung', 'Senter kepala', 'Jas hujan', 'Botol minum', 'Kaus kaki cadangan'], 'Luar negeri': ['Paspor', 'Visa', 'Adaptor colokan', 'Uang asing', 'eSIM atau roaming', 'Asuransi perjalanan'], 'Umrah': ['Paspor dan visa', 'Kain ihram atau mukena', 'Buku doa', 'Sandal nyaman', 'Pelembap bibir', 'Masker']};
