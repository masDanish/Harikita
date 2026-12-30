import 'package:danish/bahasa.dart';
import 'package:flutter_test/flutter_test.dart';

const kini = '2026-12-28'; // Senin
num? n(String s) => bacaAngka(pecahKata(s), 0)?.n;
void main() {
  test('bilangan', () {
    const x = {'dua puluh lima ribu': 25000, 'sebelas ribu': 11000, 'dua belas ribu lima ratus': 12500, 'seratus dua puluh ribu': 120000, 'satu setengah juta': 1500000, 'setengah juta': 500000, 'dua juta lima ratus ribu': 2500000, 'dua juta lima ratus': 2500000, 'satu koma lima juta': 1500000, '1,5 juta': 1500000, '1.5jt': 1500000, '25rb': 25000, '25 ribu': 25000, 'Rp25.000': 25000, 'rp 25.000': 25000, 'Rp. 25.000,00': 25000, '25,000': 25000, '1.250.000': 1250000, '50k': 50000, 'sejuta': 1000000, 'seribu': 1000, 'goceng': 5000, 'tiga ratus lima puluh ribu': 350000, '2 juta 500 ribu': 2500000, 'sepuluh juta': 10000000, '25 ribu 2 orang': 25000, '25 ribu 500': 25500};
    for (final e in x.entries) { expect(n(e.key), e.value, reason: e.key); } expect(n('makan'), null); expect(n('setengah tiga'), null);
  });
  test('ucapan transaksi', () {
    List<Ucapan> u(String s) => bacaUcapan(s, kini, dompet: const {'GoPay': 'g', 'BCA': 'b', 'Tunai': 't'});
    for (final (s, tipe, j, cat, kat, tgl, d) in [
      ('makan siang dua puluh lima ribu', 'keluar', 25000, 'Makan siang', 'Makan & minum', kini, ''), ('Makan siang Rp25.000', 'keluar', 25000, 'Makan siang', 'Makan & minum', kini, ''),
      ('beli bensin 50 ribu kemarin pakai GoPay', 'keluar', 50000, 'Beli bensin', 'Transportasi', '2026-12-27', 'g'), ('gajian lima juta masuk ke BCA', 'masuk', 5000000, 'Gajian lima juta masuk', 'Gaji', kini, 'b'),
      ('beli 2 kopi 36 ribu', 'keluar', 36000, 'Beli 2 kopi', 'Makan & minum', kini, ''), ('parkir 2', 'keluar', 2000, 'Parkir', 'Transportasi', kini, ''), ('25 ribu buat makan siang', 'keluar', 25000, 'Makan siang', 'Makan & minum', kini, ''),
      ('dapat bonus satu setengah juta', 'masuk', 1500000, 'Dapat bonus', 'Bonus & THR', kini, ''), ('bayar gaji mbak 1,2 juta tunai', 'keluar', 1200000, 'Bayar gaji mbak', 'Lainnya', kini, 't'), ('token listrik 102.500 dua hari lalu', 'keluar', 102500, 'Token listrik', 'Tagihan', '2026-12-26', ''),
      ('jual baju bekas 75 ribu', 'masuk', 75000, 'Jual baju bekas', 'Usaha', kini, ''), ('belanja di Indomaret tanggal 20 seharga 87.500', 'keluar', 87500, 'Belanja di Indomaret', 'Belanja rumah', '2026-12-20', ''),
    ]) { final r = u(s); expect(r.length, 1, reason: s); final x = r.single; expect((x.tipe, x.jml, x.kat, x.tgl, x.dompet), (tipe, j, kat, tgl, d), reason: s); if (!s.startsWith('gajian')) expect(x.cat, cat, reason: s); }
    final b = u('makan 25 ribu terus parkir dua ribu dan beli pulsa 50 ribu'); expect([for (final x in b) (x.cat, x.jml, x.kat)], [('Makan', 25000, 'Makan & minum'), ('Parkir', 2000, 'Transportasi'), ('Beli pulsa', 50000, 'Tagihan')]);
    expect([for (final x in u('25 ribu makan, 5 ribu parkir')) (x.cat, x.jml)], [('Makan', 25000), ('Parkir', 5000)]); expect(u('halo apa kabar'), isEmpty);
    for (final (s, j) in [('makan siang 25', 25000), ('kopi jam 3 sore 25 ribu', 25000), ('makan jam 12.30 habis 40 ribu', 40000), ('parkir 5', 5000), ('sarapan 15 ribu jam 7 pagi', 15000)]) { expect(u(s).single.jml, j, reason: s); }
    for (final s in ['rapat besok jam 2 siang', 'rapat jam 9', 'olahraga 6 pagi', 'bayar listrik 350 ribu besok', 'transfer Budi 100 ribu 3 hari lagi', 'servis motor 200 ribu minggu depan']) { expect(u(s), isEmpty, reason: '$s adalah jadwal'); }
  });
  test('kategori', () {
    for (final (s, k) in [('GOFOOD Ayam Geprek', 'Makan & minum'), ('GOJEK GoRide', 'Transportasi'), ('SHOPEEPAY LATER', 'Cicilan'), ('Shopee Indonesia', 'Belanja pribadi'), ('INDOMARET PLUS', 'Belanja rumah'), ('PLN PREPAID', 'Tagihan'), ('BPJS KESEHATAN', 'Kesehatan'), ('Netflix.com', 'Langganan'), ('fotokopi ktp', 'Pendidikan'), ('KAI Access', 'Transportasi'), ('Tiket pesawat', 'Liburan'), ('BAZNAS', 'Zakat & sedekah')]) { expect(tebakKategori(s), k, reason: s); }
    expect(tebakKategori('Budi Santoso'), null); expect(tebakKategori('PAYROLL PT MAJU', 'masuk'), 'Gaji');
  });
  test('jadwal', () {
    for (final (s, j, t, m, z, l, u) in [
      ('Rapat sama Andi besok jam 3 sore di kantor', 'Rapat sama Andi', '2026-12-29', '15:00', '', 'Kantor', ''), ('besok jam 9 sampai 11 rapat tim', 'Rapat tim', '2026-12-29', '09:00', '11:00', '', ''), ('Dokter gigi tanggal 5 januari pukul 14.30', 'Dokter gigi', '2027-01-05', '14:30', '', '', ''),
      ('arisan hari minggu jam 10 di rumah Bu Sri', 'Arisan', '2027-01-03', '10:00', '', 'Rumah Bu Sri', ''), ('olahraga setiap hari jam setengah 6 pagi', 'Olahraga', kini, '05:30', '', '', 'hari'), ('ngaji tiap kamis malam', 'Ngaji', '2026-12-31', '19:00', '', '', 'minggu'), ('nanti malam makan sama keluarga', 'Makan sama keluarga', kini, '19:00', '', '', ''),
      ('Bayar kos tanggal 1', 'Bayar kos', '2027-01-01', '', '', '', ''), ('ulang tahun Rina 14/2', 'Ulang tahun Rina', '2027-02-14', '', '', '', 'tahun'), ('ulang tahun Rina besok jam 7 malam di Kemang', 'Ulang tahun Rina', '2026-12-29', '19:00', '', 'Kemang', ''), ('beli kado ulang tahun Ibu besok', 'Beli kado ulang tahun Ibu', '2026-12-29', '', '', '', ''), ('Meeting jam 1-3 siang lusa', 'Meeting', '2026-12-30', '13:00', '15:00', '', ''), ('makan malam jam 7 besok', 'Makan malam', '2026-12-29', '19:00', '', '', ''),
      ('servis mobil minggu depan jam 8', 'Servis mobil', '2027-01-04', '08:00', '', '', ''), ('kontrol 3 hari lagi jam 10.15', 'Kontrol', '2026-12-31', '10:15', '', '', ''), ('kelas online senin depan jam 7 malam selama 2 jam', 'Kelas online', '2027-01-04', '19:00', '21:00', '', ''), ('beli kado', 'Beli kado', kini, '', '', '', ''), ('bayar arisan setiap tanggal 10', 'Bayar arisan', '2027-01-10', '', '', '', 'bulan'),
    ]) { final r = bacaJadwal(s, kini); expect((r.judul, r.tgl, r.jam, r.sampai, r.lokasi, r.ulang), (j, t, m, z, l, u), reason: s); }
  });
  test('kalimat acak tidak membuat gagal', () { for (final s in ['', ' ', '!!!', 'jam', 'tanggal', 'setiap', 'rp', 'di', 'jam 99', 'tanggal 45', '32/13', 'setengah', 'koma', 'ribu', 'setiap tanggal', '7', '1/0', 'sampai jam', 'selama', 'jam 25.99', 'senin,', 'hari']) { bacaUcapan(s, kini); bacaJadwal(s, kini); } });
}
