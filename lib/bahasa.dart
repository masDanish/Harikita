/// Memahami kalimat Indonesia sehari-hari: jumlah uang, kategori, tanggal, dan jam. Murni, tanpa Flutter.
library;

import 'hitung.dart';

class Kata { const Kata(this.t, this.a, this.z); final String t; final int a, z; }
List<Kata> pecahKata(String s) => [for (final m in RegExp(r"rp\b\.?|rp(?=\d)|\d+(?:[.,:/]\d+)*|[a-zÀ-ÿ&]+(?:[-'’.][a-zÀ-ÿ&]+)*|[^\s\w]", caseSensitive: false).allMatches(s)) Kata(m[0]!.toLowerCase().replaceFirst(RegExp(r'^rp\.$'), 'rp'), m.start, m.end)];

// ---------- Angka ----------
const _satuan = {'nol': 0, 'satu': 1, 'dua': 2, 'tiga': 3, 'empat': 4, 'lima': 5, 'enam': 6, 'tujuh': 7, 'delapan': 8, 'sembilan': 9};
const _skala = {'ribu': 1000, 'rb': 1000, 'rebu': 1000, 'ribuan': 1000, 'k': 1000, 'juta': 1000000, 'jt': 1000000, 'jutaan': 1000000, 'miliar': 1000000000, 'milyar': 1000000000};
const _utuh = {'sepuluh': 10, 'sebelas': 11, 'seratus': 100};
const _gaul = {'goceng': 5000, 'ceban': 10000, 'noban': 20000, 'gocap': 50000, 'seribu': 1000, 'sejuta': 1000000, 'semiliar': 1000000000};

/// "25.000" dan "25,000" dibaca ribuan, "1,5" dibaca pecahan.
num? angkaTulis(String t) {
  if (RegExp(r'^\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?$').hasMatch(t)) return digits(t.replaceFirst(RegExp(r'(?<=[.,]\d{3})[.,]\d{1,2}$'), ''));
  if (RegExp(r'^\d+[.,]\d+$').hasMatch(t)) return double.parse(t.replaceFirst(',', '.'));
  return RegExp(r'^\d{1,12}$').hasMatch(t) ? int.parse(t) : null;
}
/// Membaca bilangan mulai kata ke-[i]. `kuat` berarti jelas uang: ada Rp, ribu, juta, atau titik ribuan.
({num n, int z, bool kuat})? bacaAngka(List<Kata> k, int i) {
  num total = 0, ratus = 0, satuan = 0; var j = i, ada = false, kuat = false, tulis = false, skala = 1 << 40; ({num n, int z, bool kuat})? aman;
  if (j < k.length && k[j].t == 'rp') { kuat = true; j++; }
  for (; j < k.length; j++) {
    final t = k[j].t, u = _satuan[t], a = angkaTulis(t);
    if (_gaul[t] case final g? when !ada) { return (n: g, z: j + 1, kuat: true); }
    if (u != null) { if (satuan > 0 || tulis) break; satuan = u; }
    else if (a != null) { if (satuan > 0 || ratus > 0) break; satuan = a; tulis = true; if (a >= 1000) kuat = true; }
    else if (_utuh[t] case final x?) { if (satuan > 0) break; ratus += x; }
    else if (t == 'belas' && satuan > 0 && !tulis) { ratus += satuan + 10; satuan = 0; }
    else if (t == 'puluh' && satuan > 0) { ratus += satuan * 10; satuan = 0; tulis = false; }
    else if (t == 'ratus' && satuan > 0) { ratus += satuan * 100; satuan = 0; tulis = false; }
    else if (t == 'setengah') { satuan += .5; if (j + 1 >= k.length || !_skala.containsKey(k[j + 1].t)) return aman; }
    else if (t == 'koma' && ada && j + 1 < k.length && _satuan[k[j + 1].t] != null) { satuan += _satuan[k[j + 1].t]! / 10; j++; }
    else if (_skala[t] case final s?) {
      if (!ada || s >= skala) break; final x = ratus + satuan; total += (x == 0 ? 1 : x) * s; skala = s; ratus = satuan = 0; tulis = false; kuat = true; aman = (n: total, z: j + 1, kuat: true); ada = true; continue;
    } else { break; }
    ada = true;
  }
  if (!ada) return null; final sisa = ratus + satuan;
  // "dua juta lima ratus" berarti 2,5 juta; "25 ribu 2 orang" tetap 25 ribu
  if (aman != null) { if (j == aman.z || sisa < 100 || sisa != sisa.round()) return aman; return (n: total + sisa * (skala == 1000000 ? 1000 : 1), z: j, kuat: true); }
  return (n: sisa, z: j, kuat: kuat);
}

// ---------- Kategori ----------
const _kunciKeluar = {
  'Langganan': r'netflix|spotify|youtube|disney|hotstar|vidio|viu|prime video|hbo|icloud|google one|google play|apple\.com|canva|chatgpt|openai|claude|zoom|gym|langganan',
  'Cicilan': r'cicilan|angsuran|kpr|leasing|adira|fif|baf|kredivo|akulaku|\w*pay ?later|indodana|home credit|kartu kredit|kredit (?:motor|mobil|rumah|hp)',
  'Zakat & sedekah': r'zakat|infaq|infak|sedekah|donasi|baznas|dompet dhuafa|rumah zakat|kitabisa|wakaf|qurban|kurban|kotak amal',
  'Investasi': r'bibit|bareksa|ajaib|stockbit|saham|reksa ?dana|obligasi|sbn|emas|pluang|indodax|tokocrypto|kripto|crypto|deposito|investasi',
  'Tabungan': r'nabung|menabung|tabungan|celengan',
  'Makan & minum': r'go-?food|grab ?food|shopee ?food|makan(?:an)?|sarapan|jajan(?:an)?|minum(?:an)?|kopi|coffee|cafe|kafe|resto\w*|warung|warteg|kedai|depot|bakso|mie|nasi|ayam|sate|soto|seblak|martabak|boba|teh|jus|roti|bakery|kfc|mcd\w*|burger|pizza|hokben|solaria|starbucks|janji jiwa|kenangan|mixue|chatime|geprek|padang|snack|cemilan|camilan|gorengan|es (?:krim|teh|kopi)|katering|catering',
  'Liburan': r'hotel|traveloka|tiket\.com|agoda|airbnb|booking\.com|pesawat|garuda|lion ?air|citilink|air ?asia|batik air|villa|wisata|oleh-?oleh|penginapan|liburan',
  'Transportasi': r'gojek|go-?ride|go-?car|grab\w*|maxim|indrive|ojek|ojol|taksi|taxi|blue ?bird|bensin|pertalite|pertamax|pertamina|spbu|shell|bbm|solar|parkir|tol|e-?toll|krl|commuter|mrt|lrt|trans ?jakarta|busway|bus|angkot|kereta|kai|damri|bengkel|(?:servis|service) (?:motor|mobil)|ganti oli|tambal ban',
  'Kesehatan': r'bpjs|apotek|apotik|kimia farma|k-?24|obat|dokter|klinik|rumah sakit|rs|rsud|rsia|halodoc|alodokter|vitamin|prodia|gigi|kacamata|masker',
  'Pendidikan': r'sekolah|spp|ukt|kuliah|kampus|universitas|kursus|les|buku|gramedia|seragam|ruangguru|udemy|wisuda|fotokopi',
  'Hiburan': r'bioskop|xxi|cgv|cinepolis|nonton|konser|karaoke|game|steam|playstation|mobile legends?|free fire|dufan|ancol|mancing|futsal|badminton|biliar',
  'Belanja rumah': r'indomaret|alfamart|alfamidi|lawson|family ?mart|hypermart|super ?indo|transmart|carrefour|lotte\w*|pasar|sayur\w*|beras|sembako|telur|minyak|gula|galon|gas|elpiji|lpg|sabun|deterjen|popok|susu|mr\.? ?diy|ace hardware|azko|ikea|belanja (?:bulanan|harian|dapur|rumah)|swalayan|supermarket|minimarket|buah|daging|ikan|bumbu|perabot\w*',
  'Tagihan': r'pln|listrik|token|pdam|indihome|telkom\w*|wi-?fi|internet|biznet|first media|myrepublic|pulsa|paket data|kuota|xl|indosat|im3|axis|smartfren|pascabayar|iuran|ipl|kost?|kontrakan|sewa|pbb|pajak|stnk|samsat|tagihan',
  'Belanja pribadi': r'shopee|tokopedia|tokped|lazada|blibli|bukalapak|tik ?tok\w*|zalora|baju|kaos|celana|jaket|sepatu|sandal|tas|skincare|kosmetik|make ?up|sociolla|uniqlo|h&m|zara|matahari|salon|barber\w*|potong rambut|cukur|laundry|parfum|hp|handphone|laptop|charger|olshop',
  'Utang': r'(?:bayar )?h?utang',
};
const _kunciMasuk = {
  'Gaji': r'gaji\w*|payroll|salary|upah|honor\w*', 'Bonus & THR': r'bonus|thr|insentif|komisi', 'Pelunasan utang': r'pelunasan|(?:bayar|balikin|kembaliin|ganti) (?:h?utang|uang)|h?utang',
  'Usaha': r'jual\w*|penjualan|laku|dagang\w*|omzet|usaha|orderan|settlement|pelanggan|customer', 'Hadiah': r'hadiah|angpau?o?|kado|dikasih|uang saku|(?:dari|kiriman) (?:ibu|bapak|mama|papa|ayah|bunda|nenek|kakek|om|tante|kakak|suami|istri)',
};
final _katKeluar = {for (final e in _kunciKeluar.entries) e.key: RegExp('(?<![a-z0-9])(?:${e.value})(?![a-z0-9])')};
final _katMasuk = {for (final e in _kunciMasuk.entries) e.key: RegExp('(?<![a-z0-9])(?:${e.value})(?![a-z0-9])')};
/// Kategori dari kata kunci, atau null bila tidak dikenal.
String? tebakKategori(String teks, [String tipe = 'keluar']) { final s = teks.toLowerCase(); for (final e in (tipe == 'masuk' ? _katMasuk : _katKeluar).entries) { if (e.value.hasMatch(s)) return e.key; } return null; }

// ---------- Tanggal ----------
const _bulan = {'januari': 1, 'jan': 1, 'january': 1, 'februari': 2, 'feb': 2, 'pebruari': 2, 'february': 2, 'maret': 3, 'mar': 3, 'march': 3, 'april': 4, 'apr': 4, 'mei': 5, 'may': 5, 'juni': 6, 'jun': 6, 'june': 6, 'juli': 7, 'jul': 7, 'july': 7, 'agustus': 8, 'agu': 8, 'ags': 8, 'agt': 8, 'aug': 8, 'august': 8, 'september': 9, 'sep': 9, 'sept': 9, 'oktober': 10, 'okt': 10, 'oct': 10, 'october': 10, 'november': 11, 'nov': 11, 'nopember': 11, 'desember': 12, 'des': 12, 'dec': 12, 'december': 12};
const _hari = {'senin': 1, 'selasa': 2, 'rabu': 3, 'kamis': 4, 'jumat': 5, "jum'at": 5, 'sabtu': 6, 'minggu': 7, 'ahad': 7};
int? nomorBulan(String s) => _bulan[s.toLowerCase().replaceAll('.', '')];
String geserHari(String s, int n) { final d = tg(s); return ymd(DateTime(d.year, d.month, d.day + n)); }
String? tanggalSah(int th, int bl, int hr) { if (th < 100) th += 2000; final d = DateTime(th, bl, hr); return th >= 1990 && th <= 2100 && d.month == bl && d.day == hr ? ymd(d) : null; }

/// Tanggal yang disebut mulai kata ke-[i]. [lalu] berarti kalimatnya bercerita tentang yang sudah terjadi.
({String tgl, int z, String ulang})? bacaTanggal(List<Kata> k, int i, String kini, {bool lalu = false}) {
  String t(int n) => n < k.length ? k[n].t : ''; ({String tgl, int z, String ulang}) r(String d, int z, [String u = '']) => (tgl: d, z: z, ulang: u);
  String hariKeN(int h, {bool ini = false}) { final n = tg(kini).weekday; if (lalu) { final d = (n - h) % 7; return geserHari(kini, -(d == 0 && !ini ? 7 : d)); } final d = (h - n) % 7; return geserHari(kini, d == 0 && !ini ? 7 : d); }
  String tanggalN(int h) { var ym = kini.substring(0, 7); for (var n = 0; n < 14; n++) { final d = tglDiBulan(ym, h); if (int.parse(d.substring(8)) == h && (lalu ? d.compareTo(kini) <= 0 : d.compareTo(kini) >= 0)) return d; ym = geserBulan(ym, lalu ? -1 : 1); } return kini; }
  String denganBulan(int h, int b) { final y = tg(kini).year; final d = tanggalSah(y, b, h) ?? tglDiBulan('$y-${p2(b)}', h); if (lalu && d.compareTo(geserHari(kini, 1)) > 0) return tanggalSah(y - 1, b, h) ?? d; if (!lalu && d.compareTo(kini) < 0) return tanggalSah(y + 1, b, h) ?? d; return d; }
  final a = t(i), b = t(i + 1);
  if (a == 'setiap' || a == 'tiap' || a == 'tiap-tiap') {
    var n = i + 1; if (b == 'hari' && _hari.containsKey(t(i + 2))) n++;
    if (_hari[t(n)] case final h? when t(n) != 'minggu' || n > i + 1) return r(hariKeN(h, ini: true), n + 1, 'minggu');
    if (b == 'hari') return r(kini, i + 2, 'hari');
    if (b == 'minggu') return r(kini, i + 2, 'minggu');
    if (b == 'tanggal' || b == 'tgl') { final h = int.tryParse(t(i + 2)); if (h != null && h >= 1 && h <= 31) return r(tanggalN(h), i + 3, 'bulan'); }
    if (b == 'bulan' || b == 'tahun') { var z = i + 2; if (t(z) == 'tanggal' || t(z) == 'tgl') { final h = int.tryParse(t(z + 1)); if (h != null && h >= 1 && h <= 31) return r(tanggalN(h), z + 2, b); } return r(kini, z, b); }
    return null;
  }
  if (a == 'hari' && b == 'ini') return r(kini, i + 2);
  if (a == 'sekarang' || a == 'barusan') return r(kini, i + 1);
  if (a == 'tadi') return b == 'malam' && lalu ? r(geserHari(kini, -1), i + 2) : r(kini, i + 1);
  if (a == 'semalam') return r(geserHari(kini, -1), i + 1);
  if (a == 'nanti') return r(kini, i + 1);
  if (a == 'kemarin' || a == 'kemaren') return b == 'lusa' ? r(geserHari(kini, -2), i + 2) : _hari.containsKey(b) ? null : r(geserHari(kini, -1), i + 1);
  if (a == 'besok') return b == 'lusa' ? r(geserHari(kini, 2), i + 2) : _hari.containsKey(b) ? r(hariKeN(_hari[b]!), i + 2) : r(geserHari(kini, 1), i + 1);
  if (a == 'lusa') return r(geserHari(kini, 2), i + 1);
  if (a == 'akhir' && b == 'bulan') return r(tglDiBulan(kini.substring(0, 7), 31), i + 2 + (t(i + 2) == 'ini' ? 1 : 0));
  if (a == 'awal' && b == 'bulan') return r('${geserBulan(kini, lalu ? 0 : 1)}-01', i + 2 + (const {'depan', 'ini'}.contains(t(i + 2)) ? 1 : 0));
  if ((a == 'minggu' || a == 'bulan' || a == 'tahun') && (b == 'depan' || b == 'lalu' || b == 'kemarin')) { final n = b == 'depan' ? 1 : -1; return r(a == 'minggu' ? geserHari(kini, 7 * n) : tambahBulan(kini, a == 'bulan' ? n : 12 * n), i + 2); }
  final h0 = a == 'hari' ? i + 1 : i;
  if (_hari[t(h0)] case final h?) {
    final s = t(h0 + 1); if (s == 'lalu' || s == 'kemarin') { final d = (tg(kini).weekday - h) % 7; return r(geserHari(kini, -(d == 0 ? 7 : d)), h0 + 2); }
    if (s == 'depan') { final d = (h - tg(kini).weekday) % 7; return r(geserHari(kini, d == 0 ? 7 : d), h0 + 2); }
    final x = h0 + 1; final tepat = bacaTanggal(k, x < k.length && k[x].t == ',' ? x + 1 : x, kini, lalu: lalu); // "Senin, 4 Januari"
    if (tepat != null && RegExp(r'^\d').hasMatch(t(t(x) == ',' ? x + 1 : x)) || tepat != null && const {'tanggal', 'tgl'}.contains(t(x))) return tepat;
    return r(hariKeN(h, ini: s == 'ini'), h0 + 1 + (s == 'ini' ? 1 : 0));
  }
  final awal = a == 'tanggal' || a == 'tgl' ? i + 1 : i, teks = t(awal);
  if (RegExp(r'^(\d{1,2})/(\d{1,2})(?:/(\d{4}|\d{2}))?$').firstMatch(teks) case final m?) { final x = m[3] == null ? (tanggalSah(2024, int.parse(m[2]!), int.parse(m[1]!)) == null ? null : denganBulan(int.parse(m[1]!), int.parse(m[2]!))) : tanggalSah(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!)); if (x != null) return r(x, awal + 1); }
  final n = bacaAngka(k, awal);
  if (n != null && n.n == n.n.round() && n.n >= 1) {
    final h = n.n.round(), s = t(n.z);
    if (h <= 31) { final bl = _bulan[s]; if (bl != null) { final y = int.tryParse(t(n.z + 1)); if (y != null && y >= 2000 && y <= 2100) { final d = tanggalSah(y, bl, h); if (d != null) return r(d, n.z + 2); } return r(denganBulan(h, bl), n.z + 1); } if (awal > i) return r(tanggalN(h), n.z); }
    if (s == 'hari' || s == 'minggu' || s == 'bulan') {
      var z = n.z + 1; if (t(z) == 'yang') z++; final arah = t(z); if (const {'lagi', 'kemudian', 'depan', 'lalu'}.contains(arah)) { final q = arah == 'lalu' ? -h : h; return r(s == 'bulan' ? tambahBulan(kini, q) : geserHari(kini, s == 'hari' ? q : 7 * q), z + 1); }
    }
  }
  return null;
}

// ---------- Jam ----------
const _waktu = {'pagi', 'siang', 'sore', 'malam', 'subuh', 'dini'};
const _jamBawaan = {'subuh': '05:00', 'pagi': '08:00', 'siang': '13:00', 'sore': '16:00', 'malam': '19:00', 'dini': '02:00'};
String jamDari(int menit) => '${p2(menit ~/ 60 % 24)}:${p2(menit % 60)}';
int menitDari(String j) => int.parse(j.substring(0, 2)) * 60 + int.parse(j.substring(3, 5));
int _sesuai(int j, String w) => switch (w) { 'pagi' || 'subuh' || 'dini' => j == 12 ? 0 : j, 'siang' => j < 6 ? j + 12 : j, 'sore' => j < 12 ? j + 12 : j, 'malam' => j == 12 ? 0 : j >= 5 && j < 12 ? j + 12 : j, _ => j >= 1 && j <= 5 ? j + 12 : j };
/// Jam telanjang (tanpa pagi/sore): menit sejak tengah malam sebelum disesuaikan.
({int m, int z, bool lengkap})? _jamAngka(List<Kata> k, int i) {
  if (i >= k.length) return null; final t = k[i].t;
  if (RegExp(r'^([01]?\d|2[0-4])[.:]([0-5]\d)(?:[.:]\d\d)?$').firstMatch(t) case final m?) return (m: int.parse(m[1]!) * 60 + int.parse(m[2]!), z: i + 1, lengkap: true);
  final lewat = t == 'setengah', a = bacaAngka(k, lewat ? i + 1 : i); if (a == null || a.n != a.n.round() || a.n < 0 || a.n > 24 || k[a.z - 1].t.contains(RegExp('[.,]'))) return null; var m = a.n.round() * 60 - (lewat ? 30 : 0), z = a.z;
  if (z < k.length && (k[z].t == 'lewat' || k[z].t == 'lebih')) { final b = bacaAngka(k, z + 1); if (b != null && b.n < 60 && b.n == b.n.round()) { m += b.n.round(); z = b.z; if (z < k.length && k[z].t == 'menit') z++; } }
  return (m: m, z: z, lengkap: false);
}
({String jam, String sampai, int z})? bacaJam(List<Kata> k, int i) {
  final t = k[i].t, pakai = t == 'jam' || t == 'pukul' || t == 'jm', n = _jamAngka(k, pakai ? i + 1 : i); if (n == null) return null;
  String waktu(int z) => z < k.length && _waktu.contains(k[z].t) ? k[z].t : ''; int lewatWaktu(int z) => waktu(z).isEmpty ? z : z + (k[z].t == 'dini' && z + 1 < k.length && k[z + 1].t == 'hari' ? 2 : 1);
  var z = n.z, w = waktu(z); z = lewatWaktu(z);
  if (!pakai && !n.lengkap && w.isEmpty) return null;
  int? akhir; var wa = '';
  if (z < k.length && const {'sampai', 'sampe', 'hingga', '-', '–', 's'}.contains(k[z].t)) { var y = z + 1; if (k[z].t == 's' && y + 1 < k.length && k[y].t == '/') y += 2; if (y < k.length && (k[y].t == 'jam' || k[y].t == 'pukul')) y++; final e = _jamAngka(k, y); if (e != null) { wa = waktu(e.z); akhir = e.m; z = lewatWaktu(e.z); if (w.isEmpty) w = wa; if (wa.isEmpty) wa = w; } }
  if (w.isEmpty && !n.lengkap) { for (final x in k) { if (_waktu.contains(x.t)) { w = x.t; if (wa.isEmpty) wa = w; break; } } }
  int pas(int m, String w) => n.lengkap && w.isEmpty ? m : _sesuai(m ~/ 60, w) * 60 + m % 60;
  while (z < k.length && const {'wib', 'wita', 'wit'}.contains(k[z].t)) { z++; }
  final a = pas(n.m, w); var b = akhir == null ? null : pas(akhir, wa); if (b != null && b <= a && b + 720 > a && b < 720) b += 720;
  return (jam: jamDari(a), sampai: b == null ? '' : jamDari(b), z: z);
}

/// Akhir bagian yang jelas menyebut jam ("jam 2 siang", "12.30", "9 pagi"), supaya tidak dikira jumlah uang.
int? _jamSaja(List<Kata> k, int i) { final j = bacaJam(k, i); if (j == null) return null; final a = bacaAngka(k, i); return const {'jam', 'pukul', 'jm'}.contains(k[i].t) || a == null || a.n <= 12 || k[i].t.contains(RegExp('[.:]')) ? j.z : null; }

// ---------- Catat dengan suara ----------
typedef Ucapan = ({String tipe, int jml, String cat, String kat, String tgl, String dompet});
final _buangTepi = RegExp(r"^(?:dan|terus|lalu|trus|sama|juga|buat|untuk|seharga|sebesar|senilai|catat|tolong|pengeluaran|pemasukan|rupiah|perak|tadi|habis|abis|total|totalnya|harganya|dengan|harga|pakai|pake|lewat|via|dari|,|\.|;|-|\s)+(?=[\s,.;]|$)|[\s,.;-]+$|\s+(?:dan|terus|lalu|sama|buat|untuk|seharga|sebesar|senilai|rupiah|dari|pakai|pake|lewat|via|habis|abis|total|totalnya|harganya|harga|di|ke)$", caseSensitive: false);
String rapikan(String s) { var x = s.replaceAll(RegExp(r'\s+'), ' ').trim(); for (var i = 0; i < 6; i++) { final y = x.replaceAll(_buangTepi, '').trim(); if (y == x) break; x = y; } return x.isEmpty ? '' : x[0].toUpperCase() + x.substring(1); }
/// "Makan siang 25 ribu terus parkir dua ribu pakai GoPay" menjadi daftar transaksi. [dompet]: nama ke id.
List<Ucapan> bacaUcapan(String teks, String kini, {Map<String, String> dompet = const {}}) {
  final k = pecahKata(teks), pakai = <int>{}; var tgl = kini;
  // "bayar listrik 350 ribu besok" belum terjadi, jadi itu jadwal
  for (var i = 0; i < k.length; i++) { final d = bacaTanggal(k, i, kini, lalu: true); if (d != null && d.tgl.compareTo(kini) > 0 && k.sublist(i, d.z).any((x) => const {'besok', 'lusa', 'depan', 'lagi', 'kemudian'}.contains(x.t))) return []; if (d != null && d.tgl.compareTo(kini) <= 0) { tgl = d.tgl; for (var j = i; j < d.z; j++) { pakai.add(j); } if (d.z < k.length && _waktu.contains(k[d.z].t)) pakai.add(d.z); i = d.z - 1; } }
  final uang = <({int n, int a, int z, bool kuat})>[];
  for (var i = 0; i < k.length; i++) { if (pakai.contains(i)) continue; if (_jamSaja(k, i) case final z?) { i = z - 1; continue; } final a = bacaAngka(k, i); if (a == null) continue; if (a.n > 0) uang.add((n: a.n.round(), a: i, z: a.z, kuat: a.kuat)); i = a.z - 1; }
  var u = uang.where((x) => x.kuat).toList(); if (u.isEmpty) u = [for (final x in uang.reversed.take(1)) (n: x.n < 1000 ? x.n * 1000 : x.n, a: x.a, z: x.z, kuat: true)]; if (u.isEmpty) return [];
  String potong(int a, int b) { final s = StringBuffer(); for (var i = a; i < b; i++) { if (pakai.contains(i) || u.any((x) => i >= x.a && i < x.z)) continue; if (s.isNotEmpty && k[i].a > k[i - 1].z) s.write(' '); s.write(teks.substring(k[i].a, k[i].z)); } return s.toString(); }
  final depan = rapikan(potong(0, u.first.a)).isNotEmpty, r = <Ucapan>[]; var pake = '';
  final semua = ' ${k.map((x) => x.t).join(' ')} '; for (final e in dompet.entries) { final n = e.key.toLowerCase(); if (semua.contains(' $n ') || (n == 'tunai' && semua.contains(' cash '))) { pake = e.value; if (RegExp('(?:pakai|pake|lewat|via|dari|dgn|dengan) ${RegExp.escape(n)} ').hasMatch(semua)) break; } }
  String tanpaDompet(String s) { for (final n in [...dompet.keys, 'cash', 'tunai']) { s = s.replaceAll(RegExp('\\s*(?:pakai|pake|lewat|via|dari|dengan|dgn|ke)\\s+${RegExp.escape(n)}(?=\\s|[,.]|\$)', caseSensitive: false), ''); } return s.replaceAll(RegExp(r'\s+(?:tunai|cash)$', caseSensitive: false), ''); }
  for (final (i, x) in u.indexed) {
    var s = depan ? potong(i == 0 ? 0 : u[i - 1].z, i == u.length - 1 ? k.length : x.a) : potong(x.z, i == u.length - 1 ? k.length : u[i + 1].a); s = rapikan(tanpaDompet(s));
    final l = s.toLowerCase(), masuk = RegExp(r'^(?:gaji\w*|gajian|terima|menerima|dapat|dapet|nerima|dikasih|dibayar|bonus|thr|uang masuk|transfer(?:an)? masuk|refund|cashback|jual\w*|laku|hadiah|angpao)\b|\b(?:masuk|diterima|menerima|pemasukan|gajian|pelunasan)\b').hasMatch(l) && !RegExp(r'^(?:bayar|kasih|kirim|beli|transfer ke)\b').hasMatch(l) || i == 0 && RegExp(r'\bpemasukan\b').hasMatch(semua);
    final tipe = masuk ? 'masuk' : 'keluar'; r.add((tipe: tipe, jml: x.n, cat: s, kat: tebakKategori(s, tipe) ?? 'Lainnya', tgl: tgl, dompet: pake));
  }
  return r;
}

// ---------- Jadwal dari kalimat ----------
typedef RencanaJadwal = ({String judul, String tgl, String jam, String sampai, String lokasi, String ulang});
/// "Rapat sama Andi besok jam 3 sore di kantor" menjadi isian jadwal.
RencanaJadwal bacaJadwal(String teks, String kini) {
  final k = pecahKata(teks), pakai = <int>{}; var tgl = '', ulang = '', jam = '', sampai = '', lokasi = ''; int? menit; void tandai(int a, int z) { for (var i = a; i < z; i++) { pakai.add(i); } }
  for (var i = 0; i < k.length; i++) {
    if (jam.isEmpty) { final j = bacaJam(k, i); if (j != null) { jam = j.jam; sampai = j.sampai; tandai(i, j.z); i = j.z - 1; continue; } }
    if (tgl.isEmpty) { final d = bacaTanggal(k, i, kini); if (d != null) { tgl = d.tgl; ulang = d.ulang; tandai(i, d.z); i = d.z - 1; continue; } }
    if (k[i].t == 'selama' || k[i].t == 'durasi') { final st = i + 1 < k.length && k[i + 1].t == 'setengah', n = st ? (n: .5, z: i + 2, kuat: false) : bacaAngka(k, i + 1); if (n != null && n.z < k.length && (k[n.z].t == 'jam' || k[n.z].t == 'menit')) { menit = (n.n * (k[n.z].t == 'jam' ? 60 : 1)).round(); tandai(i, n.z + 1); i = n.z; } }
  }
  // "nanti malam" atau "besok pagi" tanpa angka memakai jam yang lazim
  if (jam.isEmpty) { for (var i = 0; i < k.length; i++) { if (!pakai.contains(i) && _waktu.contains(k[i].t) && (i == 0 || pakai.contains(i - 1) || i + 1 < k.length && k[i + 1].t == 'ini')) { jam = _jamBawaan[k[i].t]!; tandai(i, i + 1 + (i + 1 < k.length && (k[i + 1].t == 'ini' || k[i].t == 'dini') ? 1 : 0)); break; } } }
  else { for (var i = 0; i < k.length; i++) { if (!pakai.contains(i) && _waktu.contains(k[i].t) && i > 0 && pakai.contains(i - 1)) pakai.add(i); } }
  if (menit != null && jam.isNotEmpty && sampai.isEmpty) sampai = jamDari((menitDari(jam) + menit).clamp(0, 1439));
  String potong(int a, int b) { final s = StringBuffer(); for (var i = a; i < b; i++) { if (pakai.contains(i)) continue; if (s.isNotEmpty && k[i].a > k[i - 1].z || s.isNotEmpty && pakai.contains(i - 1)) s.write(' '); s.write(teks.substring(k[i].a, k[i].z)); } return s.toString(); }
  for (var i = 1; i < k.length - 1; i++) { if (k[i].t == 'di' && !pakai.contains(i) && !pakai.contains(i + 1)) { var z = i + 1; while (z < k.length && !pakai.contains(z) && !const {'sama', 'dengan', 'bareng', 'bersama', 'untuk', 'buat', 'tentang', 'soal', ',', 'pada'}.contains(k[z].t)) { z++; } lokasi = potong(i + 1, z).trim(); tandai(i, z); break; } }
  for (var i = 0; i < k.length; i++) { if (!pakai.contains(i) && const {'pada', 'hari', 'mulai', 'ingatkan', 'ingetin', 'jadwalkan', 'jadwal', 'catat', 'tolong', 'dari'}.contains(k[i].t) && (i == 0 || pakai.contains(i - 1) || i + 1 < k.length && pakai.contains(i + 1))) pakai.add(i); }
  final judul = rapikan(potong(0, k.length));
  if (ulang.isEmpty && jam.isEmpty && tgl.isNotEmpty && RegExp(r'^(?:ulang tahun|ultah|hari jadi|hari lahir|anniversary)\b', caseSensitive: false).hasMatch(judul)) ulang = 'tahun';
  return (judul: judul, tgl: tgl.isEmpty ? kini : tgl, jam: jam, sampai: sampai, lokasi: lokasi.isEmpty ? '' : lokasi[0].toUpperCase() + lokasi.substring(1), ulang: ulang);
}
