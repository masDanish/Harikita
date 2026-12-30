/// Membaca transaksi dari notifikasi, mutasi bank, dan tangkapan layar. Murni, tanpa Flutter.
library;

import 'dart:math';

import 'bahasa.dart';
import 'hitung.dart';

typedef Aplikasi = ({String nama, String jenis});
/// Aplikasi yang boleh dibaca notifikasinya. Aplikasi lain tidak pernah disentuh.
const aplikasiUang = <String, Aplikasi>{
  'com.bca': (nama: 'BCA', jenis: 'bank'), 'com.bca.mybca.omni.android': (nama: 'BCA', jenis: 'bank'), 'com.bcadigital.blu': (nama: 'blu', jenis: 'bank'), 'id.bmri.livin': (nama: 'Mandiri', jenis: 'bank'), 'id.co.bri.brimo': (nama: 'BRI', jenis: 'bank'), 'id.bni.wondr': (nama: 'BNI', jenis: 'bank'),
  'co.id.bankbsi.superapp': (nama: 'BSI', jenis: 'bank'), 'com.bsm.activity2': (nama: 'BSI', jenis: 'bank'), 'id.co.cimbniaga.mobile.android': (nama: 'CIMB Niaga', jenis: 'bank'), 'net.myinfosys.PermataMobileX': (nama: 'Permata', jenis: 'bank'), 'com.jago.digitalBanking': (nama: 'Jago', jenis: 'bank'),
  'id.co.bankbkemobile.digitalbank': (nama: 'SeaBank', jenis: 'bank'), 'com.btpn.dc': (nama: 'Jenius', jenis: 'bank'), 'com.bnc.finance': (nama: 'neobank', jenis: 'bank'), 'id.co.btn.mobilebanking.android': (nama: 'BTN', jenis: 'bank'), 'com.alloapp.yump': (nama: 'Allo Bank', jenis: 'bank'), 'com.ocbcnisp.onemobileapp': (nama: 'OCBC', jenis: 'bank'),
  'com.gojek.gopay': (nama: 'GoPay', jenis: 'ewallet'), 'com.gojek.app': (nama: 'GoPay', jenis: 'ewallet'), 'ovo.id': (nama: 'OVO', jenis: 'ewallet'), 'id.dana': (nama: 'DANA', jenis: 'ewallet'), 'com.shopeepay.id': (nama: 'ShopeePay', jenis: 'ewallet'), 'com.shopee.id': (nama: 'ShopeePay', jenis: 'ewallet'), 'com.telkom.mwallet': (nama: 'LinkAja', jenis: 'ewallet'),
};

/// Nama aplikasinya bila berbeda dari nama dompetnya.
const namaAplikasi = {'com.bca': 'BCA mobile', 'com.bca.mybca.omni.android': 'myBCA', 'com.gojek.app': 'Gojek', 'com.shopee.id': 'Shopee', 'co.id.bankbsi.superapp': 'BYOND by BSI', 'com.bsm.activity2': 'BSI Mobile', 'id.bmri.livin': 'Livin\' by Mandiri', 'id.co.bri.brimo': 'BRImo', 'id.bni.wondr': 'wondr by BNI'};

// ---------- Angka ----------
/// "1,234,567.89", "1.234.567,89", "50000.00", dan "25.000" dibaca dengan benar.
num? uangTeks(String s) {
  var t = s.replaceAll(RegExp(r'[^\d.,]'), '').replaceAll(RegExp(r'^[.,]+|[.,]+$'), ''); if (t.isEmpty || t.length > 20) return null; var sen = 0.0;
  final m = RegExp(r'[.,](\d{1,2})$').firstMatch(t); if (m != null) { sen = int.parse(m[1]!.padRight(2, '0')) / 100; t = t.substring(0, m.start); }
  final n = int.tryParse(t.replaceAll(RegExp(r'\D'), '')); return n == null ? null : sen == 0 ? n : n + sen;
}
String _rapiNama(String s) {
  var x = s.replaceAll(RegExp(r'[*xX•]{2,}\d*|\b\d{4,}\b|\ba\.?n\.?\s', caseSensitive: false), ' ').replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'^[\s\-:,.()]+|[\s\-:,.(]+$'), '').trim(); if (x.length > 48) x = x.substring(0, 48).trim();
  return x == x.toUpperCase() ? x.split(' ').map((k) => k.isEmpty || _singkatan.contains(k) || k.length <= 3 && !RegExp(r'[AIUEO]').hasMatch(k) ? k : k[0] + k.substring(1).toLowerCase()).join(' ') : x;
}
const _singkatan = {'BCA', 'BRI', 'BNI', 'BSI', 'BTN', 'CIMB', 'OCBC', 'SMBC', 'OVO', 'DANA', 'ATM', 'QRIS', 'BPJS', 'PDAM', 'PLN', 'KAI', 'SPBU', 'XXI', 'UD', 'IPL', 'SPP', 'UKT', 'RSUD', 'RSIA', 'DKI', 'PBB', 'STNK', 'AEON', 'IKEA', 'KPR', 'USB', 'EDC'};

// ---------- Notifikasi ----------
const _lawan = {'GoPay': r'go-?pay', 'OVO': r'ovo', 'ShopeePay': r'shopee ?pay|spay', 'LinkAja': r'link ?aja', 'DANA': r'dana'};
/// Nama dompet tujuan bila transaksinya hanya memindahkan uang sendiri: isi e-wallet atau tarik tunai.
String? tujuanSendiri(String teks) {
  final s = teks.toLowerCase(); if (RegExp(r'tarik(?:an)? (?:tunai|atm)|penarikan tunai|cash withdrawal|atm withdrawal').hasMatch(s)) return 'Tunai';
  if (!RegExp(r'top ?-?up|isi (?:saldo|ulang)|e-?wallet|dompet digital').hasMatch(s)) return null;
  for (final e in _lawan.entries) { if (RegExp('(?<![a-z])(?:${e.value})(?![a-z])').hasMatch(s)) return e.key; } return null;
}
/// Nama bank asal bila uang masuk ke e-wallet itu hasil isi saldo sendiri.
String? asalSendiri(String teks) { final s = teks.toLowerCase(); if (!RegExp(r'top ?-?up|isi (?:saldo|ulang)|bertambah').hasMatch(s)) return null; for (final e in _bank.entries) { if (!_lawan.containsKey(e.key) && RegExp(e.value).hasMatch(s)) return e.key; } return null; }
final _rp = RegExp(r'([+\-−–])?\s*(?:\brp|\bidr)\.?\s*([+\-−–])?\s*(\d[\d.,]*)', caseSensitive: false), _tanpaRp = RegExp(r'(?:sebesar|senilai|sejumlah|nominal|jumlah)\s*:?\s*()()(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{2})?)', caseSensitive: false);
final _bukanJumlah = RegExp(r'\b(?:saldo\w*|sisa|balance|biaya|admin|fee|limit|maks(?:imal|imum)?|min(?:imal|imum)?|poin|points?|koin|coins?|cashback|diskon|hemat|potongan|hingga|s/d|s\.d\.?|sampai|mulai dari|kena)\b\D{0,18}$', caseSensitive: false);
/// "menerima saldo Rp50.000" dan "saldo bertambah Rp50.000" menyebut uang yang pindah, bukan isi rekening.
final _saldoPindah = RegExp(r'\b(?:(?:me)?nerima|terima|diterima|(?:me)?(?:ngirim|kirim)|terkirim|dikirim|transfer|(?:meng)?isi|isi ulang|pengisian|top ?-?up|(?:me)?(?:nambah|tambah)\w*|tarik|penarikan|pengembalian|refund) saldo(?: (?!min|maks|hingga|sampai|mulai|sisa|jadi|menjadi|sekarang|kini)\w+){0,2}$|\bsaldo(?: \w+){0,3} (?:masuk|keluar|bertambah|berkurang|terpotong|dipotong)(?: (?:sebesar|senilai|sejumlah))?$', caseSensitive: false);
/// "saldo kamu bertambah menjadi Rp150.000" menyebut isi rekening sesudahnya.
final _saldoKini = RegExp(r'\bsaldo\b[^.!?\d]{0,44}\b(?:menjadi|jadi|sekarang|saat ini|kini|adalah)\W*$', caseSensitive: false);
bool _isiRekening(String depan) { String ujung(int n) => depan.substring(max(0, depan.length - n)); return (_bukanJumlah.hasMatch(ujung(26)) || _saldoKini.hasMatch(ujung(60))) && !_saldoPindah.hasMatch(ujung(60)); }
final _selesai = RegExp(r'\b(?:berhasil|sukses|telah|sudah|diterima|menerima|masuk|keluar|successful\w*|success|terkirim|selesai|completed|received|didebit|didebet|dikredit\w*|debited|credited|paid|sent|mengirim\w*)\b');
const _arahMasuk = <(String, int)>[(r'\b(?:kamu|anda|kak)?\s*(?:telah |baru saja |berhasil |sudah )?(?:menerima|nerima|dapat|dapet|terima)\b(?! kasih)', 3), (r'\b(?:dana|uang|saldo|transfer|transaksi) masuk\b|\bpemasukan\b', 4), (r'\bditerima dari\b', 4), (r'\bdari\b.*\b(?:masuk|diterima)\b', 3), (r'\btransaksi (?:kredit|credit|cr)\b|\bdikredit\w*\b|\bcredited\b', 4), (r'\bmasuk ke (?:rekening|saldo|akun|kantong|dompet|tabungan)', 3), (r'\brefund\b|\bpengembalian dana\b|\bdikembalikan\b', 5), (r'\bsaldo\b(?: \w+){0,3} bertambah\b', 4), (r'\bsetor(?:an)? tunai\b', 4), (r'\b(?:mengirim\w*|kirim|transfer)\s+(?:uang |dana |saldo )?(?:ke |untuk |kepada )?(?:kamu|anda|kakak)\b', 5), (r'\breceived\b|\bincoming\b', 4), (r'\bbunga\b|\bcashback\b|\bgaji\b|\bpayroll\b', 2)];
const _arahKeluar = <(String, int)>[(r'\b(?:pembayaran|membayar|bayar|dibayar\w*|terbayar|payment|paid)\b', 3), (r'\b(?:transfer|kirim|mengirim|terkirim|dikirim|pengiriman)\b.*\bke(?:pada)?\b(?! (?:kamu|anda|rekening anda|rekening kamu))', 3), (r'\btransaksi (?:debit|debet|db)\b|\bdidebi?e?t\b|\bdebited\b|\bkartu debit\b', 3), (r'\btarik tunai\b|\bpenarikan\b|\bwithdraw\w*\b', 4), (r'\b(?:pembelian|belanja|beli|purchase|qris)\b', 2), (r'\bauto ?-?debe?i?t\b', 3), (r'\b(?:uang|dana|saldo|transfer|transaksi) keluar\b|\bpengeluaran\b', 4), (r'\bsent\b', 3), (r'\bsaldo\b(?: \w+){0,3} (?:berkurang|terpotong|dipotong)\b', 4)];
int _nilaiArah(String s, List<(String, int)> p) => p.fold(0, (a, x) => a + (RegExp(x.$1).hasMatch(s) ? x.$2 : 0));
/// masuk, keluar, atau null bila kalimatnya tidak jelas.
String? arahKata(String teks) { final s = teks.toLowerCase(), m = _nilaiArah(s, _arahMasuk), k = _nilaiArah(s, _arahKeluar); return m > k ? 'masuk' : k > m ? 'keluar' : null; }

typedef Terbaca = ({String? tipe, int jml, String ket, String? ke});
/// Null bila notifikasinya bukan transaksi: promo, OTP, tagihan, atau transaksi gagal.
Terbaca? bacaNotif(String jenis, String judul, String isi) {
  final teks = '$judul. $isi'.replaceAll(RegExp(r'\s+'), ' ').trim(), s = teks.toLowerCase(), balik = RegExp(r'refund|dikembalikan|pengembalian dana').hasMatch(s);
  if (!balik && RegExp(r'\b(?:gagal|ditolak|dibatalkan|tidak berhasil|belum berhasil|kedaluwarsa|kadaluarsa|expired|failed|declined|menunggu|pending|tertunda|sedang diproses|akan diproses)\b').hasMatch(s)) return null;
  final jadi = _selesai.hasMatch(s); if (!jadi && RegExp(r'\botp\b|\bkode\b|verification|\bpin\b').hasMatch(s)) return null; if (RegExp(r'\b(?:kode otp|kode verifikasi|otp)\b[^.]{0,30}\b\d{4,8}\b').hasMatch(s)) return null;
  if (!RegExp(r'\b(?:berhasil|sukses|telah|diterima|menerima|successful|received|didebit|terkirim)\b').hasMatch(s) && RegExp(r'\b(?:promo|diskon|voucher|kupon|gratis|menangkan|undian|hingga rp|s\.?d\.? ?rp|s/d|sampai rp|mulai (?:dari )?rp|min(?:imal|imum|\.)?\s*(?:transaksi|belanja|pembelian|rp)|klaim|buruan|yuk|cuma|hanya rp|cukup|ajukan|limit|pinjam\w*|flash sale|spesial|nikmati|dapatkan|ayo|kesempatan|ekstra|undang|serbu|jatuh tempo|segera bayar|belum (?:di)?bayar|bayar sebelum|tagihan (?:kamu|anda|bulan|baru)|pengingat|jangan lupa)\b').hasMatch(s)) return null;
  var m = _rp.allMatches(teks).toList(); if (m.isEmpty) m = _tanpaRp.allMatches(teks).toList(); if (m.isEmpty) return null;
  final baik = [for (final x in m) if (!_isiRekening(teks.substring(0, x.start)) && (uangTeks(x[3]!) ?? 0) >= 1) x]; if (baik.isEmpty && !RegExp(r'cashback|bunga').hasMatch(s)) return null; if (baik.isEmpty) baik.add(m.first);
  final p = baik.where((x) => RegExp(r'total\D{0,12}$', caseSensitive: false).hasMatch(teks.substring(max(0, x.start - 20), x.start))).firstOrNull ?? baik.first, jml = uangTeks(p[3]!)!.round(), tanda = p[1] ?? p[2]; if (jml < 1 || jml > 100000000000) return null;
  final isiUlang = RegExp(r'top ?-?up|isi (?:saldo|ulang)').hasMatch(s); String? tipe = tanda == '+' ? 'masuk' : tanda != null && tanda.isNotEmpty ? 'keluar' : balik ? 'masuk' : isiUlang ? (jenis == 'ewallet' && !RegExp(r'\b(?:pulsa|token|game|diamond|voucher)\b').hasMatch(s) ? 'masuk' : 'keluar') : arahKata(teks);
  if (tipe == null && !jadi && !s.contains('transaksi')) return null;
  const henti = r'(?=\s+(?:sebesar|senilai|sejumlah|rp|idr|ke|pada|tgl|tanggal|jam|pukul|berhasil|telah|sudah|sukses|melalui|via|lewat|dengan|di|untuk|masuk|diterima|dari|menggunakan|pakai|telah|on|using|with|dan)\b|\s*[,;!\n(]|\.\s|\.?$|\s+\+?-?rp)';
  String? nama; for (final r in tipe == 'masuk' ? [r'(?:^|\. )([^.]{2,40}?)\s+(?:telah |baru saja )?(?:mengirim\w*|transfer|kirim)\b', r'\b(?:dari|from)\s+(?:rekening\s+|sdr\.?\s+|bpk\.?\s+|ibu\s+)?(.{2,48}?)' '$henti'] : [r'\b(?:kepada|ke merchant|di merchant|merchant|di toko|ke|di|untuk|pembelian(?: (?:di|ke|dari|pada|melalui|via))?(?: (?:merchant|toko))?|at|to)\s+(?:rekening\s+(?=[a-z]))?(.{2,48}?)' '$henti']) {
    for (final x in RegExp(r, caseSensitive: false).allMatches(teks)) { final c = _rapiNama(x[1]!); if (c.length < 2 || !RegExp(r'[A-Za-z]{2}').hasMatch(c) || RegExp(r'^(?:rekening|aplikasi|akun|saldo|nomor|no\.?|kartu|sini|atas|kamu|anda|brimo|livin.*|mybca|bca mobile|indonesia|transaksi|pembayaran|transfer|detail|cek|dana|uang|qris|virtual account)$', caseSensitive: false).hasMatch(c)) continue; if (RegExp(r'\b(?:anda|kamu|menerima|terima|diterima|berhasil)\b', caseSensitive: false).hasMatch(c)) continue; nama = c; break; } if (nama != null) break;
  }
  final ke = tipe == 'keluar' ? tujuanSendiri(teks) : null, umum = RegExp(r'^(?:transaksi|pembayaran|transfer|notifikasi|info|berhasil|sukses|dana|uang|saldo|\W|masuk|keluar|debit|kredit|qris|top ?up|mobile|bca|livin|brimo|gopay|ovo|bank|by|mandiri|shopeepay|linkaja|wondr|bni|bri|jago|seabank|jenius)+$', caseSensitive: false);
  return (tipe: tipe, jml: jml, ket: nama ?? (ke != null ? 'Isi $ke' : isiUlang ? 'Isi saldo' : umum.hasMatch(judul) || judul.length > 48 || judul.isEmpty ? (tipe == 'masuk' ? 'Uang masuk' : tipe == 'keluar' ? 'Pembayaran' : 'Transaksi') : _rapiNama(judul)), ke: ke == 'Tunai' ? 'Tunai' : ke);
}

// ---------- Hasil bacaan mutasi ----------
class Mutasi { Mutasi(this.tgl, this.asli, this.ket, {this.jam = '', this.tipe, this.saldo}); String tgl, jam, ket; num asli; String? tipe; num? saldo;
  /// Jumlahnya tidak cocok dengan perubahan saldo, jadi perlu dilihat.
  bool ragu = false; int get jml => asli.round(); @override String toString() => '$tgl $jam ${tipe ?? '?'} $jml "$ket" ${saldo ?? ''}'; }
class HasilMutasi {
  HasilMutasi(this.isi, {this.bank = '', this.saldoAkhir, this.cocok = 0, this.cek = 0}); final List<Mutasi> isi; final String bank; final num? saldoAkhir;
  /// Berapa baris yang saldonya cocok dengan hitungan, dari yang bisa diperiksa.
  final int cocok, cek;
}
const _bank = {'BCA': r'bank central asia|\bbca\b|tahapan', 'blu': r'bca digital|\bblu\b', 'Mandiri': r'bank mandiri|livin|tabungan mandiri', 'BRI': r'bank rakyat|brimo|britama|simpedes|\bbri\b', 'BNI': r'bank negara|\bbni\b|wondr', 'BSI': r'bank syariah indonesia|\bbsi\b', 'CIMB Niaga': r'cimb', 'Permata': r'permata', 'Jago': r'bank jago|\bjago\b', 'SeaBank': r'seabank', 'Jenius': r'jenius|btpn|smbc indonesia', 'neobank': r'neo commerce|neobank', 'BTN': r'tabungan negara|\bbtn\b', 'Allo Bank': r'allo ?bank', 'OCBC': r'ocbc', 'GoPay': r'go-?pay|dompet anak bangsa', 'OVO': r'\bovo\b|visionet', 'DANA': r'dana indonesia|espay|dompet digital dana', 'ShopeePay': r'shopeepay|airpay', 'LinkAja': r'linkaja|fintek karya'};
String tebakBank(String teks) { final s = teks.toLowerCase(); var b = '', n = 1 << 30; for (final e in _bank.entries) { final m = RegExp(e.value).firstMatch(s); if (m != null && m.start < n) { n = m.start; b = e.key; } } return b; }

/// Mencocokkan setiap baris dengan perubahan saldo. Arah yang belum jelas atau terbalik ikut diperbaiki.
({int cocok, int cek}) cocokkanSaldo(List<Mutasi> m, num? awal) {
  ({int cocok, int cek}) jalan(Iterable<Mutasi> isi, num? s, bool ubah) {
    var antre = <Mutasi>[], cocok = 0, cek = 0; num arah(Mutasi x) => x.tipe == 'masuk' ? x.asli : x.tipe == 'keluar' ? -x.asli : 0;
    for (final x in isi) {
      antre.add(x); if (x.saldo == null) continue;
      if (s != null) {
        cek++; final beda = x.saldo! - s, ragu = antre.where((a) => a.tipe == null).toList(), n = antre.fold<num>(0, (a, b) => a + arah(b)); bool pas(num a) => (beda - a).abs() < 1.01;
        if (ragu.isEmpty && pas(n)) { cocok++; } else if (ragu.length == 1 && pas(n + ragu.single.asli)) { cocok++; if (ubah) ragu.single.tipe = 'masuk'; } else if (ragu.length == 1 && pas(n - ragu.single.asli)) { cocok++; if (ubah) ragu.single.tipe = 'keluar'; } else if (antre.length == 1 && ragu.isEmpty && pas(-n)) { cocok++; if (ubah) x.tipe = x.tipe == 'masuk' ? 'keluar' : 'masuk'; } else if (ubah) { for (final a in antre) { a.ragu = true; } }
      }
      s = x.saldo; antre = [];
    }
    return (cocok: cocok, cek: cek);
  }
  final maju = jalan(m, awal, false), mundur = jalan(m.reversed, null, false), balik = m.length > 1 && (m.first.tgl.compareTo(m.last.tgl) > 0 || mundur.cocok > maju.cocok);
  return balik ? jalan(m.reversed.toList(), awal != null && jalan(m.reversed, awal, false).cocok > mundur.cocok ? awal : null, true) : jalan(m, awal, true);
}
void _lengkapiArah(List<Mutasi> m, {required bool adaDb, required bool adaCr}) { for (final x in m) { if (x.tipe == null && adaDb) { x.tipe = 'masuk'; } else if (x.tipe == null && adaCr) { x.tipe = 'keluar'; } } }
String _rapiKet(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

// ---------- Tanggal di mutasi ----------
final _tglAngka = RegExp(r'(?<!\d)(?:(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})|(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2}))(?!\d)'), _tglBulan = RegExp(r'(?<![\d.,])(\d{1,2})(?:\s+|-)([A-Za-z]{3,9})\.?(?:[\s,\-]+(\d{4}|\d{2})(?![\d:.,]))?'), _tglInggris = RegExp(r'\b([A-Za-z]{3,9})\.?\s+(\d{1,2}),?\s+(\d{4})\b');
String _tebakTahun(int b, int h, String kini, int? th) { if (th != null) { final d = tanggalSah(th, b, h); if (d != null) return d; } final y = int.parse(kini.substring(0, 4)), d = tanggalSah(y, b, h); return d != null && d.compareTo(geserHari(kini, 1)) <= 0 ? d : tanggalSah(y - 1, b, h) ?? tanggalSah(y, b, h) ?? kini; }
/// Tanggal di mana saja dalam teks. [th] tahun yang dipakai bila tidak tertulis.
String? cariTanggal(String s, String kini, {int? th}) {
  if (_tglAngka.firstMatch(s) case final m?) { final d = m[1] != null ? tanggalSah(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)) : tanggalSah(int.parse(m[6]!), int.parse(m[5]!), int.parse(m[4]!)); if (d != null) return d; }
  for (final m in _tglBulan.allMatches(s)) { final b = nomorBulan(m[2]!), h = int.parse(m[1]!); if (b == null || h < 1 || h > 31) continue; if (m[3] != null) { final d = tanggalSah(int.parse(m[3]!), b, h); if (d != null) return d; } if (tanggalSah(2024, b, h) != null) return _tebakTahun(b, h, kini, th); }
  if (_tglInggris.firstMatch(s) case final m?) { final b = nomorBulan(m[1]!); if (b != null) { final d = tanggalSah(int.parse(m[3]!), b, int.parse(m[2]!)); if (d != null) return d; } }
  final l = s.toLowerCase(); return RegExp(r'\bhari ini\b|\btoday\b').hasMatch(l) ? kini : RegExp(r'\bkemarin\b|\byesterday\b').hasMatch(l) ? geserHari(kini, -1) : null;
}
final _jam = RegExp(r'(?<![\d:.,])([01]?\d|2[0-3])[:.]([0-5]\d)(?:[:.][0-5]\d)?(?![\d:]|[.,]\d)');
String _cariJam(String s) { final m = _jam.firstMatch(s); return m == null ? '' : '${m[1]!.padLeft(2, '0')}:${m[2]}'; }
/// Rentang bulan mutasi, supaya tanggal tanpa tahun seperti 28/12 tidak salah tahun.
String? Function(int b, int h) _tahunMutasi(String teks, String kini) {
  final s = teks.toLowerCase(), i = s.indexOf(RegExp(r'\bperiode?\b')), dekat = i < 0 ? s : s.substring(i, min(s.length, i + 90)), th = <int>{}; int? satu;
  final m = RegExp(r'([a-z]{3,9})\.?\s+(20\d\d)').allMatches(dekat).where((m) => nomorBulan(m[1]!) != null).toList(); if (m.isNotEmpty) { satu = nomorBulan(m.first[1]!); th.addAll([for (final x in m) int.parse(x[2]!)]); }
  if (th.isEmpty) { for (final x in _tglAngka.allMatches(dekat)) { final y = int.parse(x[1] ?? x[6]!); th.add(y < 100 ? 2000 + y : y); } } if (th.isEmpty) { final y = RegExp(r'\b20\d\d\b').firstMatch(s); if (y != null) th.add(int.parse(y[0]!)); }
  final u = th.toList()..sort(); return (b, h) { if (u.isEmpty) return tanggalSah(2024, b, h) == null ? null : _tebakTahun(b, h, kini, null); final y = u.length > 1 ? (b >= 7 ? u.first : u.last) : satu != null && satu == 1 && b == 12 ? u.first - 1 : u.first; return tanggalSah(y, b, h); };
}
/// Tanggal di awal baris mutasi, boleh didahului nomor urut. Mengembalikan panjang teks yang terpakai.
({String tgl, int z})? _tglAwal(String s, String kini, String? Function(int, int) tahun) {
  final d = RegExp(r"^'?(?:\d{1,4}[.)]?\s+(?=\d))?'?((?:\d{4})[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.](?:\d{4}|\d{2})(?!\d)|\d{1,2}/\d{1,2}(?![\d/])|\d{1,2}(?:\s+|-)[A-Za-z]{3,9}\.?(?:[\s,\-]+(?:\d{4}|\d{2})(?![\d:.,]))?)").firstMatch(s); if (d == null) return null;
  if (RegExp(r'^(\d{1,2})/(\d{1,2})$').firstMatch(d[1]!) case final m?) { final x = int.parse(m[2]!) > 12 ? null : tahun(int.parse(m[2]!), int.parse(m[1]!)); return x == null ? null : (tgl: x, z: d.end); }
  if (_tglBulan.firstMatch(d[1]!) case final m? when m[3] == null) { final b = nomorBulan(m[2]!); final x = b == null ? null : tahun(b, int.parse(m[1]!)); return x == null ? null : (tgl: x, z: d.end); }
  final x = cariTanggal(d[1]!, kini); return x == null ? null : (tgl: x, z: d.end);
}

// ---------- Tabel: CSV dan Excel ----------
List<List<String>> bacaCsv(String teks) {
  final s = teks.replaceFirst('\ufeff', '').replaceAll('\r\n', '\n').replaceAll('\r', '\n'), kepala = s.split('\n').take(40).join('\n'); final p = [',', ';', '\t', '|'].map((x) => (x, x.allMatches(kepala).length)).reduce((a, b) => b.$2 > a.$2 ? b : a).$1;
  final out = <List<String>>[]; var baris = <String>[], sel = StringBuffer(), kutip = false;
  for (var i = 0; i < s.length; i++) { final c = s[i]; if (kutip) { if (c == '"') { if (i + 1 < s.length && s[i + 1] == '"') { sel.write('"'); i++; } else { kutip = false; } } else { sel.write(c); } } else if (c == '"') { kutip = true; } else if (c == p) { baris.add(sel.toString().trim()); sel = StringBuffer(); } else if (c == '\n') { baris.add(sel.toString().trim()); sel = StringBuffer(); out.add(baris); baris = []; } else { sel.write(c); } }
  if (sel.isNotEmpty || baris.isNotEmpty) out.add([...baris, sel.toString().trim()]); return out;
}
String? _jenisKolom(String s) {
  final t = s.toLowerCase(); bool a(String r) => RegExp(r).hasMatch(t); if (t.length > 45 || t.isEmpty) return null; final db = a(r'debi?e?t|\bdb\b|keluar|withdraw|pengeluaran'), cr = a(r'kredit|credit|\bcr\b|masuk|deposit|pemasukan');
  if (a(r'saldo|balance')) return 'saldo'; if (db && cr) return a(r'jumlah|nominal|amount|mutasi') ? 'jml' : 'jenis'; if (a(r'tanggal|\btgl\b|\bdate\b|^waktu')) return 'tgl'; if (db) return 'debit'; if (cr) return 'kredit'; if (a(r'jumlah|nominal|mutasi|amount|nilai')) return 'jml'; if (a(r'\btipe\b|\bjenis\b|\btype\b|d/k')) return 'jenis';
  if (a(r'\bjam\b|\btime\b')) return 'jam'; if (a(r'keterangan|uraian|rincian|remark|descri|deskripsi|detail|berita|transaksi|merchant|penerima|catatan|nama|sumber|tujuan')) return 'ket'; return null;
}
String? _arahKode(String s) { final t = s.trim().toLowerCase(); return RegExp(r'^(?:db|dr|d|debi?e?t|keluar|pengeluaran|out|uang keluar)$').hasMatch(t) ? 'keluar' : RegExp(r'^(?:cr|c|k|kredit|credit|masuk|pemasukan|in|uang masuk)$').hasMatch(t) ? 'masuk' : null; }
String? _tandaUang(String s) { final t = s.trim(); return RegExp(r'^\(.*\)$|^(?:rp|idr)?\.?\s*[-−–]|[-−]$', caseSensitive: false).hasMatch(t) ? 'keluar' : RegExp(r'^(?:rp|idr)?\.?\s*\+', caseSensitive: false).hasMatch(t) ? 'masuk' : _arahKode(RegExp(r'[A-Za-z]+$').stringMatch(t) ?? ''); }
HasilMutasi bacaTabel(List<List<String>> r, String kini) {
  var h = -1; var kol = <int, String>{};
  for (var i = 0; i < min(r.length, 60) && h < 0; i++) { final k = {for (final (j, s) in r[i].indexed) j: ?_jenisKolom(s)}, v = k.values.toSet(); if (v.contains('tgl') && v.any(const {'jml', 'debit', 'kredit'}.contains) && v.length >= 3) { h = i; kol = k; } }
  if (h < 0) return HasilMutasi([]); int? c(String n) => kol.entries.where((e) => e.value == n).firstOrNull?.key; final atas = r.take(h + 1).map((x) => x.join(' ')).join(' '), tahun = _tahunMutasi(atas, kini), out = <Mutasi>[]; var adaDb = false, adaCr = false; num? awal;
  for (final b in r.skip(h + 1)) {
    String s(int? i) => i != null && i < b.length ? b[i].trim() : ''; final t = s(c('tgl')), seri = num.tryParse(t), d = seri != null && seri > 36526 && seri < 73050 ? (tgl: ymd(DateTime(1899, 12, 30 + seri.floor())), z: 0) : _tglAwal(t, kini, tahun); final ket = _rapiKet({for (final e in kol.entries) if (e.value == 'ket') s(e.key)}.join(' ').replaceAll(RegExp(r"^'"), ''));
    if (d == null) { if (RegExp(r'saldo awal|opening balance', caseSensitive: false).hasMatch(b.join(' '))) awal ??= b.map(uangTeks).whereType<num>().lastOrNull; continue; }
    if (RegExp(r'^saldo awal', caseSensitive: false).hasMatch(ket)) { awal = uangTeks(s(c('saldo'))) ?? awal; continue; }
    String? tipe; num? j; final db = uangTeks(s(c('debit'))) ?? 0, cr = uangTeks(s(c('kredit'))) ?? 0;
    if (db > 0) { j = db; tipe = 'keluar'; } else if (cr > 0) { j = cr; tipe = 'masuk'; }
    else { final i = c('jml'), u = s(i); j = uangTeks(u); tipe = _tandaUang(u) ?? (c('jenis') == null ? null : _arahKode(s(c('jenis'))) ?? arahKata(s(c('jenis')))); if (tipe == null && i != null && i + 1 < b.length && !kol.containsKey(i + 1)) tipe = _arahKode(b[i + 1]); }
    if (j == null || j < 1) continue; if (RegExp(r'\bdb\b', caseSensitive: false).hasMatch(s(c('jml')))) adaDb = true; if (RegExp(r'\bcr\b', caseSensitive: false).hasMatch(s(c('jml')))) adaCr = true; final sisa = s(c('saldo'));
    out.add(Mutasi(d.tgl, j, ket, jam: c('jam') != null ? _cariJam(s(c('jam'))) : seri != null && seri != seri.floor() ? jamDari(((seri - seri.floor()) * 1440).round()) : _cariJam(t), tipe: tipe, saldo: RegExp(r'\d').hasMatch(sisa) ? (uangTeks(sisa) ?? 0) * (RegExp(r'^\s*-').hasMatch(sisa) ? -1 : 1) : null));
  }
  _lengkapiArah(out, adaDb: adaDb, adaCr: adaCr); final x = cocokkanSaldo(out, awal); for (final m in out) { m.tipe ??= arahKata(m.ket); } return HasilMutasi(out, bank: tebakBank(atas), saldoAkhir: _akhir(out), cocok: x.cocok, cek: x.cek);
}
num? _akhir(List<Mutasi> m) { final s = m.where((x) => x.saldo != null).toList(); return s.isEmpty ? null : s.first.tgl.compareTo(s.last.tgl) > 0 ? s.first.saldo : s.last.saldo; }

// ---------- PDF: potongan teks berposisi ----------
typedef Sel = ({String t, double x, double z, double y, double h});
List<List<Sel>> susunSel(List<Sel> s) {
  final u = [...s]..sort((a, b) => a.y.compareTo(b.y)), out = <List<Sel>>[]; var y = double.negativeInfinity;
  for (final x in u) { if (out.isNotEmpty && (x.y - y).abs() <= max(2, min(x.h, out.last.first.h) * .55)) { out.last.add(x); } else { out.add([x]); y = x.y; } } for (final b in out) { b.sort((a, c) => a.x.compareTo(c.x)); } return out;
}
class _Kol { _Kol(this.n, this.x, this.z); final String n; double x, z; }
String? _kataKolom(String s) { for (final k in s.toLowerCase().split(RegExp(r'[/&()]')).where((x) => x.isNotEmpty)) { final n = switch (k.replaceAll(RegExp(r'[^a-z]'), '')) { 'tanggal' || 'tgl' || 'date' => 'tgl', 'keterangan' || 'uraian' || 'rincian' || 'remarks' || 'remark' || 'description' || 'deskripsi' || 'detail' || 'details' || 'berita' || 'sumber' || 'tujuan' || 'catatan' => 'ket', 'debit' || 'debet' || 'keluar' || 'pengeluaran' => 'debit', 'kredit' || 'credit' || 'masuk' || 'pemasukan' => 'kredit', 'mutasi' || 'nominal' || 'jumlah' || 'amount' => 'jml', 'saldo' || 'balance' => 'saldo', 'cbg' || 'cabang' || 'branch' || 'teller' || 'reff' || 'ref' || 'referensi' => 'lain', _ => null }; if (n != null) return n; } return null; }
({List<_Kol> kol, int z})? _kepala(List<List<Sel>> r) {
  bool judul(List<Sel> b) { final h = b.where((x) => RegExp('[A-Za-z]{2}').hasMatch(x.t)).toList(); return h.isNotEmpty && h.length <= 16 && h.where((x) => _kataKolom(x.t) != null).length >= h.length * .34; }
  for (var i = 0; i < r.length; i++) {
    if (!judul(r[i])) continue; final k = <_Kol>[]; var z = i, y = r[i].first.y;
    for (var j = i; j < r.length && r[j].first.y - y <= r[i].first.h * 2.6 && (j == i || judul(r[j]) || r[j].every((x) => RegExp(r'^\(?(?:idr|rp|waktu|time|transaksi|akhir|awal|transaction)\)?$', caseSensitive: false).hasMatch(x.t))); j++) { for (final s in r[j]) { final n = _kataKolom(s.t); if (n == null) continue; final a = k.where((c) => c.n == n && s.x < c.z + 40 && s.z > c.x - 40).firstOrNull; if (a == null) { k.add(_Kol(n, s.x, s.z)); } else { a.x = min(a.x, s.x); a.z = max(a.z, s.z); } } z = j + 1; y = r[j].first.y; }
    final v = {for (final c in k) c.n}; if (v.contains('tgl') && v.any(const {'jml', 'debit', 'kredit'}.contains) && v.length >= 3) return (kol: k..sort((a, b) => a.x.compareTo(b.x)), z: z);
  }
  return null;
}
final _angkaMutasi = RegExp(r'^[+\-−–(]?(?:rp\.?|idr)?[+\-−–]?\d[\d.,]*\)?-?(?:db|cr)?$', caseSensitive: false), _kaki = RegExp(r'^(?:halaman|page|hal\b|(?:sub ?)?total|jumlah|mutasi (?:cr|db|debe?i?t|kredit)|saldo (?:akhir|awal|penutup)|bersambung|closing|opening|catatan|ini adalah|dokumen ini|pt\.? bank|www\.|e-?statement|disclaimer|biaya admin total)', caseSensitive: false);
class _Blok { _Blok(this.tgl, this.y); final String tgl; double y; String jam = ''; final ket = <String>[]; final n = <String, num>{}; String? arah; bool get isi => n.keys.any(const {'jml', 'debit', 'kredit'}.contains); }
HasilMutasi bacaHalaman(List<List<Sel>> halaman, String kini) {
  if (halaman.isEmpty) return HasilMutasi([]); final barisHal = [for (final h in halaman) susunSel(h)], tulisan = barisHal.first.map((b) => b.map((s) => s.t).join(' ')).toList(), teks = tulisan.join('\n'), atas = tulisan.take(_kepala(barisHal.first)?.z ?? tulisan.length).join('\n'), tahun = _tahunMutasi(teks, kini); List<_Kol>? kol; final out = <Mutasi>[]; num? awal, akhir; var adaDb = false, adaCr = false, tglLalu = ''; _Blok? kini_;
  void tutup() { final b = kini_; kini_ = null; if (b == null || !b.isi) return; final d = b.n['debit'] ?? 0, k = b.n['kredit'] ?? 0, j = d > 0 ? d : k > 0 ? k : b.n['jml'] ?? 0; if (j < 1) return; out.add(Mutasi(b.tgl, j, _rapiKet(b.ket.join(' ')), jam: b.jam, tipe: d > 0 ? 'keluar' : k > 0 ? 'masuk' : b.arah, saldo: b.n['saldo'])); }
  for (final r in barisHal) {
    final kp = _kepala(r); if (kp != null) kol = kp.kol; final K = kol; if (K == null) continue; final angka = K.where((c) => const {'jml', 'debit', 'kredit', 'saldo'}.contains(c.n)).toList(), ketX = K.where((c) => c.n == 'ket').firstOrNull?.x ?? double.infinity, batasTgl = min(ketX, angka.first.x);
    String zonaTeks(Sel s) { var n = K.first.n; for (final c in K) { if (c.x <= s.x + s.h) n = c.n; } return n; }
    String zonaAngka(Sel s) { final kena = angka.where((c) => s.x < c.z && s.z > c.x).toList(), polos = RegExp(r'^\d+$').hasMatch(s.t); if (polos && (s.t.length > 9 || s.t.length > 3 && kena.isEmpty)) return zonaTeks(s); if (kena.length == 1) return kena.single.n; final p = s.x + (s.z - s.x) * .72; var n = K.first.n; for (var i = 1; i < K.length; i++) { if (p >= (K[i - 1].z + K[i].x) / 2) n = K[i].n; } return n; }
    for (var i = kp?.z ?? 0; i < r.length; i++) {
      final b = r[i], t = b.map((s) => s.t).join(' '), h = b.first.h; if (kini_ != null && b.first.y - kini_!.y > h * 4.5) tutup();
      final d = b.first.x < batasTgl ? _tglAwal(t, kini, tahun) : null;
      if (RegExp(r'\bsaldo awal\b', caseSensitive: false).hasMatch(t)) { final n = b.where((s) => _angkaMutasi.hasMatch(s.t) && RegExp(r'[.,]\d').hasMatch(s.t)).map((s) => uangTeks(s.t)).whereType<num>().lastOrNull; if (n != null) awal ??= n; tutup(); continue; }
      if (d == null && _kaki.hasMatch(t.trim())) { if (RegExp(r'^saldo akhir', caseSensitive: false).hasMatch(t.trim())) akhir = b.map((s) => uangTeks(s.t)).whereType<num>().lastOrNull ?? akhir; tutup(); continue; }
      // kata yang sudah terpakai sebagai tanggal tidak ikut keterangan
      var lewat = 0; if (d != null) { var n = 0; for (final s in b) { if (n >= d.z) break; n += s.t.length + 1; lewat++; } }
      final uang = <String, num>{}, ket = <String>[]; String? arah; var jam = '';
      for (var j = lewat; j < b.length; j++) {
        final s = b[j]; if (_jam.hasMatch(s.t) && s.t.contains(':') && s.x < (K.where((c) => c.n == 'ket').firstOrNull?.x ?? 1e9) + 1) { jam = _cariJam(s.t); continue; } if (s.x < ketX - s.h && RegExp(r'^(?:wib|wita|wit)$', caseSensitive: false).hasMatch(s.t)) continue;
        if (_angkaMutasi.hasMatch(s.t)) {
          final z = zonaAngka(s); if (const {'jml', 'debit', 'kredit', 'saldo'}.contains(z)) {
            final n = uangTeks(s.t); if (n == null) continue; final minus = j > 0 && RegExp(r'^[-−–]$').hasMatch(b[j - 1].t) && s.x - b[j - 1].z < h * 1.6, plus = j > 0 && b[j - 1].t == '+' && s.x - b[j - 1].z < h * 1.6, kode = j + 1 < b.length && b[j + 1].x - s.z < h * 3 ? RegExp(r'^(?:DB|CR|DR|D|K|C)$').stringMatch(b[j + 1].t) : null; if (minus || plus) { if (ket.isNotEmpty && RegExp(r'^[-−–+]$').hasMatch(ket.last)) ket.removeLast(); }
            if (z == 'saldo') { uang['saldo'] ??= _tandaUang(s.t) == 'keluar' || minus || kode == 'DB' || kode == 'D' ? -n : n; if (kode != null) j++; continue; }
            if (n == 0 && z != 'jml') { uang[z] ??= 0; continue; } uang[z] ??= n; final a = minus ? 'keluar' : plus ? 'masuk' : _tandaUang(s.t) ?? _arahKode(kode ?? ''); if (z == 'jml') arah ??= a; if (z == 'jml' && a == 'keluar' && (kode != null || s.t.toUpperCase().endsWith('DB'))) adaDb = true; if (z == 'jml' && a == 'masuk' && (kode != null || s.t.toUpperCase().endsWith('CR'))) adaCr = true; if (kode != null) j++; continue;
          }
          if (z == 'lain') continue;
        }
        if (RegExp(r'^(?:rp\.?|idr)$', caseSensitive: false).hasMatch(s.t)) continue; final z = zonaTeks(s); if (z == 'lain' && RegExp(r'^\d+$').hasMatch(s.t)) continue; ket.add(s.t);
      }
      final adaUang = uang.entries.any((e) => e.key != 'saldo' && e.value > 0);
      if (d != null) { tutup(); kini_ = _Blok(d.tgl, b.first.y); tglLalu = d.tgl; } else if (adaUang && tglLalu.isNotEmpty && (kini_ == null || kini_!.isi && kini_!.n.values.any((x) => x > 0))) { tutup(); kini_ = _Blok(tglLalu, b.first.y); } else if (kini_ == null) { continue; }
      final k = kini_!; k.y = b.first.y; k.ket.addAll(ket); if (k.jam.isEmpty) k.jam = jam; k.arah ??= arah; uang.forEach((a, n) => k.n[a] ??= n);
    }
    if (kp == null && kini_ != null) tutup(); // halaman tanpa kepala tabel: jangan menyambung ke kaki halaman
  }
  tutup(); _lengkapiArah(out, adaDb: adaDb, adaCr: adaCr); final x = cocokkanSaldo(out, awal); for (final m in out) { m.tipe ??= arahKata(m.ket); }
  final bank = tebakBank(atas); return HasilMutasi(out, bank: bank.isEmpty ? tebakBank(teks) : bank, saldoAkhir: akhir ?? _akhir(out), cocok: x.cocok, cek: x.cek);
}

// ---------- Tangkapan layar riwayat ----------
final _uangLayar = RegExp(r'^[+\-−–—~]?\s*(?:rp|idr|r p)\.?\s*[+\-−–—]?\s*\d[\d.,\s]*$|^[+\-−–—]\s*\d{1,3}(?:[.,]\d{3})+$', caseSensitive: false), _bukanBaris = RegExp(r'^\W*(?:saldo|total|pengeluaran|pemasukan|uang (?:masuk|keluar)$|limit|sisa|tagihan (?:bulan|anda|kamu)|poin|(?:\w+ )?coins?|(?:available )?balance|biaya admin)\b', caseSensitive: false);
/// Daftar riwayat dari layar GoPay, OVO, DANA, atau aplikasi bank: nama di kiri, jumlah di kanan, tanggal di atas atau di bawahnya.
HasilMutasi bacaRiwayat(List<Sel> s, String kini) {
  if (s.isEmpty) return HasilMutasi([]); final u = [...s]..sort((a, b) => a.y.compareTo(b.y)), kiri = u.map((x) => x.x).reduce(min), kanan = u.map((x) => x.z).reduce(max), lebar = kanan - kiri, out = <Mutasi>[];
  bool uang(Sel x) => _uangLayar.hasMatch(x.t.trim()); bool huruf(Sel x) => RegExp(r'[A-Za-z]{2}').hasMatch(x.t) && !uang(x) && !(cariTanggal(x.t, kini) != null && x.t.length < 26) && !RegExp(r'^\d{1,2}[:.]\d\d').hasMatch(x.t);
  final j = u.where((x) => uang(x) && (x.z > kiri + lebar * .62)).toList(); var tglAtas = '';
  for (final (i, x) in j.indexed) {
    final atas = i == 0 ? double.negativeInfinity : j[i - 1].y + j[i - 1].h * .4, bawah = i + 1 < j.length ? j[i + 1].y - j[i + 1].h * .6 : double.infinity; for (final c in u) { if (c.y < x.y - x.h * .5 && !uang(c)) { final d = cariTanggal(c.t, kini); if (d != null && RegExp(r'^\W*(?:(?:senin|selasa|rabu|kamis|jumat|sabtu|minggu|sen|sel|rab|kam|jum|sab|min)\W+)?(?:\d{1,2}[\s/\-]|hari ini|kemarin|today|yesterday)', caseSensitive: false).hasMatch(c.t.trim()) && !_jam.hasMatch(c.t)) tglAtas = d; } }
    final sebaris = u.where((c) => huruf(c) && c.x < x.x && (c.y - x.y).abs() <= max(c.h, x.h) * .9).toList()..sort((a, b) => (a.y - x.y).abs().compareTo((b.y - x.y).abs())); final dekat = sebaris.isNotEmpty ? sebaris : (u.where((c) => huruf(c) && c.y > atas && c.y < x.y && x.y - c.y <= x.h * 2.6).toList()..sort((a, b) => b.y.compareTo(a.y))); if (dekat.isEmpty) continue; final nama = dekat.first; if (_bukanBaris.hasMatch(nama.t)) continue;
    final blok = u.where((c) => c.y >= min(nama.y, x.y) - x.h * .5 && c.y < bawah && c.y - x.y <= x.h * 4.5 && !uang(c)).toList(), sub = blok.where((c) => c != nama).map((c) => c.t).join(' '), n = uangTeks(x.t); if (n == null || n < 1) continue;
    final jamnya = blok.map((c) => _cariJam(c.t)).firstWhere((q) => q.isNotEmpty, orElse: () => ''), tglnya = blok.where((c) => c.y >= nama.y - 1 && (c.x < x.x || (c.y - x.y).abs() < x.h * 2.5)).map((c) => _jam.hasMatch(c.t) || sebaris.isEmpty || c.y - nama.y < nama.h * 2.4 ? cariTanggal(c.t, kini) : null).whereType<String>().firstOrNull; final tanda = RegExp(r'^\s*[+]|^(?:rp|idr)\.?\s*\+', caseSensitive: false).hasMatch(x.t) ? 'masuk' : RegExp(r'^\s*[-−–—~]|^(?:rp|idr)\.?\s*[-−–—]', caseSensitive: false).hasMatch(x.t) ? 'keluar' : null;
    out.add(Mutasi(tglnya ?? (tglAtas.isEmpty ? kini : tglAtas), n, _rapiNama(nama.t), jam: jamnya, tipe: tanda ?? arahKata('${nama.t}. $sub')));
  }
  // satu tanda minus saja sudah cukup: yang tanpa tanda berarti uang masuk
  if (out.any((m) => m.tipe == 'keluar') && j.any((x) => RegExp(r'^\s*[-−–—]').hasMatch(x.t)) && !j.any((x) => x.t.contains('+'))) { for (final m in out) { m.tipe ??= 'masuk'; } }
  return HasilMutasi(out, bank: tebakBank(u.map((x) => x.t).join(' ')));
}

// ---------- Bukti transfer ----------
typedef Bukti = ({String tipe, int jml, String ket, String tgl, String jam, String? ke});
/// Bukti transfer atau pembayaran dari satu gambar. Null bila bukan, misalnya struk belanja biasa.
Bukti? bacaBukti(List<String> baris, String kini) {
  final s = baris.join('\n').toLowerCase(); if (!RegExp(r'\b(?:transfer|pembayaran|transaksi|top ?-?up|qris|payment|transaction|kirim uang|pengiriman)\b').hasMatch(s) || !RegExp(r'\b(?:berhasil|sukses|success\w*|selesai|completed|terkirim)\b').hasMatch(s)) return null;
  num total = 0, besar = 0, biasa = 0; for (final b in baris) {
    final l = b.toLowerCase(), lain = RegExp(r'\b(?:biaya|admin|saldo\w*|fee|diskon|cashback|poin|points?|coins?|limit)\b').hasMatch(l); for (final m in RegExp(r'(?:\brp|\bidr)\.?\s*(\d[\d.,]*)').allMatches(l)) { final n = uangTeks(m[1]!) ?? 0; if (l.contains('total') && !lain) { total = max(total, n); } else if (!lain) { besar = max(besar, n); } }
    if (!lain && RegExp(r'nominal|jumlah|total|amount').hasMatch(l)) { final m = RegExp(r'\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{2})?').firstMatch(l); if (m != null) biasa = max(biasa, uangTeks(m[0]!) ?? 0); }
  }
  final jml = (total > 0 ? total : besar > 0 ? besar : biasa).round(); if (jml < 1) return null; final masuk = RegExp(r'(?:dana|uang|transfer) masuk|diterima dari|menerima (?:uang|dana|transfer)').hasMatch(s); String nama = '';
  final label = RegExp(masuk ? r'^\W*(?:nama pengirim|pengirim|dari|from|sumber dana)\b[\s:]*(.*)$' : r'^\W*(?:nama penerima|penerima|nama merchant|merchant|nama toko|kepada|tujuan|rekening tujuan|dikirim ke|transfer ke|bayar ke|pembayaran ke|ke|to|recipient|beneficiary(?: name)?)\b[\s:]*(.*)$', caseSensitive: false); bool baik(String x) => RegExp(r'[A-Za-z]{3}').hasMatch(x) && !RegExp(r'^(?:rekening|bank|nomor|no\.|rp|idr|detail|metode|sumber|bca|mandiri|bri|bni)\b', caseSensitive: false).hasMatch(x) && !RegExp(r'\d{6}').hasMatch(x.replaceAll(RegExp(r'[\s-]'), ''));
  for (var i = 0; i < baris.length && nama.isEmpty; i++) { final m = label.firstMatch(baris[i].trim()); if (m == null) continue; for (final c in [m[1]!, for (var j = i + 1; j < min(i + 3, baris.length); j++) baris[j]]) { final n = _rapiNama(c); if (baik(n)) { nama = n; break; } } }
  final tgl = baris.map((b) => cariTanggal(b, kini)).whereType<String>().firstWhere((d) => d.compareTo(geserHari(kini, 1)) <= 0, orElse: () => kini), ke = masuk ? null : tujuanSendiri(baris.take(8).join(' '));
  return (tipe: masuk ? 'masuk' : 'keluar', jml: jml, ket: nama.isNotEmpty ? nama : ke != null ? 'Isi $ke' : masuk ? 'Uang masuk' : 'Transfer', tgl: tgl, jam: baris.map(_cariJam).firstWhere((j) => j.isNotEmpty, orElse: () => ''), ke: ke);
}

// ---------- Calon transaksi ----------
/// Transaksi yang menunggu diperiksa sebelum dicatat.
class Calon {
  Calon({this.id = '', required this.tgl, this.jam = '', this.tipe, required this.jml, this.ket = '', this.kat = '', this.dompet = '', this.ke = '', this.keNama = '', this.asal = '', this.asli = '', this.pilih = true, this.ganda = false});
  /// [keNama] nama dompet tujuan yang tertulis, [ke] id dompetnya setelah dikenali. [asli] kalimat semula. [tagihan] id tagihan atau langganan yang cocok.
  String id, tgl, jam, ket, kat, dompet, ke, keNama, asal, asli, katAsal = '', tagihan = ''; String? tipe; int jml, biaya = 0; bool pilih, ganda, ragu = false; List<String> ikut = [];
  String get w => jam.isEmpty ? '${tgl}T00:00:00' : '${tgl}T$jam:00';
  bool get siap => tipe != null && (tipe != 'pindah' || ke.isNotEmpty && ke != dompet);
  Doc jadi() => tipe == 'pindah' ? {'k': 'pindah', 'dari': dompet, 'ke': ke, 'jml': jml, 'tgl': tgl, 'w': w, 'cat': '', 'asal': asal} : {'k': 'tx', 'tipe': tipe ?? 'keluar', 'jml': jml, 'kat': kat.isEmpty ? 'Lainnya' : kat, 'tgl': tgl, 'w': w, 'cat': ket, 'dompet': dompet, 'asal': asal};
}
/// Jam yang tertulis di kedua sumber dan berjauhan berarti dua transaksi berbeda, walau jumlahnya sama. Batasnya longgar karena zona waktu HP dan bank bisa berlainan.
bool _bedaJam(Calon x, Doc a) { final w = a.s('w'); return x.jam.isNotEmpty && const {'notif', 'mutasi'}.contains(a['asal']) && w.length >= 16 && !w.endsWith('T00:00:00') && DateTime.parse(x.w).difference(DateTime.parse(w)).inMinutes.abs() > 180; }
/// Menandai yang sudah tercatat, satu catatan hanya untuk satu calon. Tanggal yang paling dekat dipasangkan lebih dulu.
void tandaiGanda(List<Calon> c, Iterable<Doc> tx, Iterable<Doc> pindah, {int hari = 3}) {
  final ada = <int, List<Doc>>{}, pakai = <Object>{}; for (final t in tx.followedBy(pindah)) { (ada[t.i('jml')] ??= []).add(t); } for (final x in c) { x.ganda = false; }
  bool cocok(Calon x, Doc a) {
    if (_bedaJam(x, a)) return false;
    if (a['k'] == 'pindah') return x.dompet.isNotEmpty && (x.tipe == 'keluar' && a['dari'] == x.dompet || x.tipe == 'masuk' && a['ke'] == x.dompet || x.tipe == 'pindah' && a['dari'] == x.dompet && a['ke'] == x.ke);
    final t = a['tipe'] == 'masuk' ? 'masuk' : 'keluar'; return (x.tipe == t || x.tipe == null || x.tipe == 'pindah' && t == 'keluar') && (const {'', '-'}.contains(a.s('dompet')) || x.dompet.isEmpty || a['dompet'] == x.dompet);
  }
  for (var d = 0; d <= hari; d++) { for (final x in c) { if (x.ganda) continue; for (final a in ada[x.jml] ?? const <Doc>[]) { if (!pakai.contains(a) && selisih(a.s('tgl'), x.tgl).abs() == d && cocok(x, a)) { pakai.add(a); x.ganda = true; break; } } } }
  for (final x in c) { x.pilih = !x.ganda && x.siap; }
}
/// Uang keluar dari satu dompet dan masuk ke dompet lain dijadikan satu pindah dana. Selisih kecil ke dompet yang disebut dianggap biaya admin.
List<Calon> pasangkan(List<Calon> c, {int menit = 90, String? Function(String nama)? dompet}) {
  final buang = <Calon>{}, out = [...c];
  for (final k in c) {
    if (k.tipe != 'keluar' || k.dompet.isEmpty || buang.contains(k)) continue; final tuju = k.keNama.isEmpty ? null : dompet?.call(k.keNama);
    final m = c.where((x) => x.tipe == 'masuk' && !buang.contains(x) && x.dompet.isNotEmpty && x.dompet != k.dompet && (x.jml == k.jml || x.dompet == tuju && k.jml > x.jml && k.jml - x.jml <= 7500) && (x.jam.isEmpty || k.jam.isEmpty ? selisih(x.tgl, k.tgl).abs() <= 1 : DateTime.parse(x.w).difference(DateTime.parse(k.w)).inMinutes.abs() <= menit)).firstOrNull;
    if (m == null) continue; buang.add(m); k..tipe = 'pindah'..ke = m.dompet..biaya = k.jml - m.jml..jml = m.jml..ikut = [m.id, ...m.ikut];
  }
  return out..removeWhere(buang.contains);
}
/// Tagihan belum lunas atau langganan yang jumlahnya sama dan namanya mirip. Nama kosong berarti cukup jumlahnya.
String cocokTagihan(Calon x, Iterable<Doc> bill, Iterable<Doc> sub) {
  if (x.tipe != 'keluar') return ''; Set<String> kata(String s) => {for (final k in s.toLowerCase().split(RegExp(r'[^a-z]+'))) if (k.length > 2 && !const {'bayar', 'pembayaran', 'dan', 'untuk', 'bank', 'transfer', 'ke'}.contains(k)) k}; final t = kata('${x.ket} ${x.asli}'), ym = x.tgl.substring(0, 7);
  for (final b in bill) { if (b.i('jml') == x.jml && b.m('lunas')[ym] == null && (kata(b.s('nama')).any(t.contains) || x.kat == (b.s('kat').isEmpty ? 'Tagihan' : b['kat']))) return b.s('id'); }
  for (final s in sub) { if (s.i('jml') == x.jml && kata(s.s('nama')).any(t.contains) && selisih(s.s('tgl'), x.tgl).abs() <= 6) return s.s('id'); } return '';
}
/// Gabungan beberapa tangkapan layar yang saling menumpuk: baris yang sama di gambar berbeda dihitung sekali.
List<Mutasi> gabungLayar(List<List<Mutasi>> g) {
  final out = <Mutasi>[], hitung = <String, int>{}; for (final l in g) { final di = <String, int>{}; for (final m in l) { final k = '${m.tgl}|${m.jam}|${m.jml}|${m.tipe}|${kunciKet(m.ket)}', n = di[k] = (di[k] ?? 0) + 1; if (n > (hitung[k] ?? 0)) { hitung[k] = n; out.add(m); } } } return out;
}
/// Kunci untuk mengingat kategori sebuah toko: tiga kata pertama tanpa angka.
String kunciKet(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), ' ').trim().split(RegExp(r'\s+')).where((x) => x.length > 1).take(3).join(' ');
String kategoriUntuk(String ket, String? tipe, Doc hafal) { final h = hafal[kunciKet(ket)]; final daftar = tipe == 'masuk' ? kategoriMasuk : kategori.keys; return h is String && daftar.contains(h) ? h : tebakKategori(ket, tipe == 'masuk' ? 'masuk' : 'keluar') ?? 'Lainnya'; }
/// Nama pendek dari keterangan mutasi yang penuh kode.
String ringkasKet(String s) {
  var x = s.replaceAll(RegExp(r'\b(?:TRSF|TRF|TRANSFER) E-?BANKING (?:DB|CR)\b|\bTRANSAKSI (?:DEBIT|KREDIT)\b(?= .{4})|\bBI-?FAST (?:DB|CR)\b(?= .{4})|\b(?:KR|CR|DB|DR) OTOMATIS\b(?= .{4})|\bKARTU DEBIT\b(?= .{4})|\bSWITCHING (?:DB|CR)\b(?= .{4})|\bBIF TRANSFER (?:DR|CR|DB)\b|\bTGL ?:? ?\d\d/\d\d\b|\b0{4,}\.\d\d|\bTGL:? ?\d{2,4}\b|\bTANGGAL ?:?\s?\d\d/\d\d\b|\b\d{2,}/[A-Z]{3,}/[A-Z0-9]+\b|\bWS(?:ID)?:?\w*\d\w*\b|\bQRC?\d+\b|\b(?=\w*\d)\w{9,}\b|\b\d{4,}(?:[.,]\d+)*\b|\b00000\S*'), ' ');
  x = _rapiNama(x.replaceAll(RegExp(r'\s[-/:]+(?=\s)'), ' ')); return x.length < 3 ? _rapiKet(s).substring(0, min(48, _rapiKet(s).length)) : x;
}
