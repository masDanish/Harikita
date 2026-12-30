import 'package:danish/hitung.dart';
import 'package:danish/mutasi.dart';
import 'package:flutter_test/flutter_test.dart';

const kini = '2026-12-28';
/// Tiruan halaman PDF: tiap baris berisi (x, teks). Kata dipisah seperti hasil pembaca PDF, lebar huruf 4,6.
List<Sel> hal(List<List<(double, String)>> baris, {double mulai = 40}) => [for (final (i, b) in baris.indexed) for (final (x, t) in b) ...kata(x, t, mulai + i * 12)];
List<Sel> kata(double x, String t, double y) { final out = <Sel>[]; var p = 0; for (final k in t.split(' ')) { if (k.isNotEmpty) out.add((t: k, x: x + p * 4.6, z: x + (p + k.length) * 4.6, y: y, h: 8)); p += k.length + 1; } return out; }
/// Rata kanan di [z].
(double, String) kn(double z, String t) => (z - t.length * 4.6, t);
List<(String, String, String?, int)> isi(HasilMutasi h) => [for (final m in h.isi) (m.tgl, m.jam, m.tipe, m.jml)];

void main() {
  test('jumlah uang berbagai gaya', () { const x = {'1,234,567.89': 1234567.89, '1.234.567,89': 1234567.89, '50000.00': 50000, '25.000': 25000, '25,000': 25000, 'Rp 25.000,00': 25000, '1.500': 1500, '12.5': 12.5, '0.00': 0, 'Rp25.000.': 25000}; for (final e in x.entries) { expect(uangTeks(e.key), closeTo(e.value, .001), reason: e.key); } expect(uangTeks('abc'), null); });

  test('notifikasi transaksi', () {
    for (final (jenis, judul, teks, tipe, jml, ket) in [
      ('ewallet', 'Pembayaran berhasil', 'Pembayaran Rp25.000 ke Warung Bu Sri berhasil.', 'keluar', 25000, 'Warung Bu Sri'), ('ewallet', 'Kamu terima uang!', 'BUDI SANTOSO mengirim kamu Rp50.000. Cek saldo GoPay kamu.', 'masuk', 50000, 'Budi Santoso'),
      ('ewallet', 'Top up berhasil', 'Saldo GoPay kamu bertambah Rp100.000 dari BCA', 'masuk', 100000, 'BCA'),
      ('ewallet', 'DANA', 'Kamu menerima saldo Rp50.000 dari SARI DEWI', 'masuk', 50000, 'Sari Dewi'), ('ewallet', 'DANA', 'Kirim saldo DANA Rp25.000 ke BUDI berhasil', 'keluar', 25000, 'Budi'), ('ewallet', 'Info saldo', 'Saldo kamu bertambah Rp75.000 dari ANI', 'masuk', 75000, 'Ani'), ('ewallet', 'OVO', 'Saldo OVO kamu berkurang sebesar Rp18.000 untuk pembayaran di ALFAMART', 'keluar', 18000, 'Alfamart'),
      ('ewallet', 'Top up', 'Top up saldo Rp200.000 berhasil. Saldo kamu sekarang Rp350.000', 'masuk', 200000, 'Isi saldo'), ('ewallet', 'Uang masuk', 'Saldo kamu bertambah menjadi Rp150.000 setelah menerima Rp60.000 dari ANI', 'masuk', 60000, 'Ani'), ('bank', 'Transaksi Berhasil', 'Transfer Rp1.500.000,00 ke SITI AMINAH berhasil pada 28/12/2026 10:11', 'keluar', 1500000, 'Siti Aminah'),
      ('bank', 'Dana Masuk', 'Anda menerima transfer sebesar Rp 2.000.000,00 dari PT MAJU JAYA pada 25 Des 2026', 'masuk', 2000000, 'PT Maju Jaya'), ('bank', 'Info Transaksi', 'Transaksi QRIS sebesar IDR 32,500.00 di KOPI KENANGAN BLOK M telah berhasil. Saldo Anda Rp1.200.000', 'keluar', 32500, 'Kopi Kenangan Blok M'),
      ('bank', 'Notifikasi', 'Transaksi debit Rp75.000,00 pada rekening ****1234 telah berhasil', 'keluar', 75000, 'Pembayaran'), ('bank', 'BRImo', 'Transaksi kredit sebesar Rp500.000 masuk ke rekening Anda dari ANDI', 'masuk', 500000, 'Andi'),
      ('bank', 'Tarik tunai', 'Penarikan tunai Rp300.000 di ATM MANDIRI berhasil', 'keluar', 300000, 'ATM Mandiri'), ('ewallet', 'Refund', 'Dana Rp45.000 dari Tokopedia telah dikembalikan. Transaksi dibatalkan.', 'masuk', 45000, 'Tokopedia'), ('bank', 'Transfer berhasil', 'Transfer ke BUDI Rp50.000, biaya admin Rp2.500, total Rp52.500 berhasil', 'keluar', 52500, 'Budi'),
      ('bank', 'Transaksi Kartu Debit', 'Pembelian di INDOMARET SUDIRMAN Rp67.500 dengan kartu debit berhasil', 'keluar', 67500, 'Indomaret Sudirman'), ('bank', 'BCA', 'Pembelian Pulsa Telkomsel Rp52.000 berhasil', 'keluar', 52000, 'Pulsa Telkomsel'), ('bank', 'BCA', 'Pembelian di merchant KOPI TUKU sebesar Rp27.000 berhasil', 'keluar', 27000, 'Kopi Tuku'),
      ('ewallet', 'OVO', 'Pembayaran di INDOMARET sebesar Rp18.900 berhasil! Dapatkan cashback hingga Rp10.000', 'keluar', 18900, 'Indomaret'), ('bank', 'Payment successful', 'You paid IDR 54,000 to NETFLIX using your card', 'keluar', 54000, 'Netflix'), ('bank', 'myBCA', 'Transfer ke SITI AMINAH sebesar Rp150.000 berhasil', 'keluar', 150000, 'Siti Aminah'), ('bank', 'Livin', 'Transfer ke MINARTI Rp75.000 berhasil', 'keluar', 75000, 'Minarti'), ('bank', 'BRImo', 'Transfer ke MAKSUM senilai Rp20.000 berhasil', 'keluar', 20000, 'Maksum'), ('ewallet', 'Pembayaran berhasil', 'Rp38.000 ke Janji Jiwa Coffee', 'keluar', 38000, 'Janji Jiwa Coffee'),
    ]) { final r = bacaNotif(jenis, judul, teks); expect(r, isNotNull, reason: teks); expect((r!.tipe, r.jml, r.ket), (tipe, jml, ket), reason: teks); }
    expect(bacaNotif('bank', 'Top Up GoPay berhasil', 'Top up GoPay 0812xxxx sebesar Rp100.000 berhasil')!.ke, 'GoPay'); expect(bacaNotif('bank', 'Tarik Tunai Berhasil', 'Tarik tunai Rp200.000 berhasil')!.ke, 'Tunai'); expect(bacaNotif('bank', 'Transaksi', 'Transaksi Rp10.000 telah diproses')!.tipe, null);
  });
  test('bukan transaksi diabaikan', () { for (final (a, b) in [('Promo!', 'Diskon hingga Rp50.000 untuk kamu, yuk klaim sekarang'), ('Kode OTP', 'Kode OTP Anda 123456 untuk transaksi Rp50.000. JANGAN BERIKAN ke siapa pun'), ('Transaksi gagal', 'Transfer Rp50.000 ke BUDI gagal'), ('Tagihan', 'Tagihan kamu Rp150.000 jatuh tempo besok, segera bayar'), ('Menunggu pembayaran', 'Selesaikan pembayaran Rp90.000 sebelum pukul 21.00, status pending'), ('Halo', 'Selamat pagi'), ('Limit naik', 'Ajukan pinjaman mulai dari Rp1.000.000'), ('Cashback', 'Min. transaksi Rp20.000 dapat cashback 50%'), ('Login', 'Perangkat baru masuk ke akun Anda'), ('Info saldo', 'Saldo OVO kamu sekarang Rp123.456'), ('Ajak teman', 'Ajak teman, dapat saldo Rp50.000'), ('Info', 'Isi saldo minimum Rp10.000 untuk mulai')]) { expect(bacaNotif('ewallet', a, b), null, reason: '$a $b'); } });

  test('mutasi BCA: tanpa tahun, DB di belakang, saldo sekali sehari', () {
    final h = hal([
      [(40, 'REKENING TAHAPAN')], [(40, 'BUDI SANTOSO'), (330, 'NO. REKENING : 1234567890')], [(330, 'HALAMAN : 1 / 1')], [(330, 'PERIODE : NOVEMBER 2026')], [(330, 'MATA UANG : IDR')], [(40, 'CATATAN: Apabila nasabah tidak melakukan sanggahan atas Laporan Mutasi Rekening ini sampai dengan akhir bulan')], [],
      [(40, 'TANGGAL'), (90, 'KETERANGAN'), (300, 'CBG'), (400, 'MUTASI'), (510, 'SALDO')], [(40, '01/11'), (90, 'SALDO AWAL'), kn(545, '1,000,000.00')],
      [(40, '02/11'), (90, 'TRSF E-BANKING DB'), (190, '0211/FTSCY/WS95051'), kn(430, '50,000.00'), (440, 'DB')], [(190, '50000.00')], [(190, 'SITI AMINAH')],
      [(40, '02/11'), (90, 'KARTU DEBIT'), (190, 'INDOMARET PLUS'), (300, '0998'), kn(430, '25,500.00'), (440, 'DB'), kn(545, '924,500.00')], [(40, '25/11'), (90, 'TRSF E-BANKING CR'), (190, '2511/FTSCY/WS95031'), kn(430, '5,000,000.00'), kn(545, '5,924,500.00')], [(190, 'GAJI NOVEMBER')], [(190, 'PT MAJU JAYA')],
      [(40, '30/11'), (90, 'BIAYA ADM'), kn(430, '15,000.00'), (440, 'DB'), kn(545, '5,909,500.00')], [], [(40, 'SALDO AWAL : 1,000,000.00')], [(40, 'MUTASI CR : 5,000,000.00 1')], [(40, 'MUTASI DB : 90,500.00 3')], [(40, 'SALDO AKHIR : 5,909,500.00')],
    ]);
    final r = bacaHalaman([h], kini); expect(isi(r), [('2026-11-02', '', 'keluar', 50000), ('2026-11-02', '', 'keluar', 25500), ('2026-11-25', '', 'masuk', 5000000), ('2026-11-30', '', 'keluar', 15000)]); expect(r.bank, 'BCA'); expect((r.cocok, r.cek), (3, 3)); expect(r.saldoAkhir, 5909500);
    expect(ringkasKet(r.isi.first.ket), 'Siti Aminah'); expect(ringkasKet(r.isi[1].ket), 'Indomaret Plus'); expect(ringkasKet('KR OTOMATIS PAYROLL PT MAJU JAYA'), 'Payroll PT Maju Jaya'); expect(ringkasKet('KARTU DEBIT'), 'Kartu Debit'); expect(ringkasKet(r.isi[2].ket), 'Gaji November PT Maju Jaya'); expect(kategoriUntuk(ringkasKet(r.isi[2].ket), 'masuk', {}), 'Gaji');
  });
  test('mutasi Mandiri: nomor urut, tanda tambah kurang, dua bahasa', () {
    final h = hal([
      [(40, 'e-Statement')], [(40, 'Periode/Period : 01 Des 2026 - 27 Des 2026')], [(40, 'Tabungan Mandiri')], [], [(40, 'No'), (70, 'Tanggal'), (160, 'Keterangan'), (360, 'Nominal (IDR)'), (470, 'Saldo (IDR)')], [(40, 'No'), (70, 'Date'), (160, 'Remarks'), (360, 'Amount (IDR)'), (470, 'Balance (IDR)')],
      [(40, '1'), (70, '01 Des 2026'), (160, 'Transfer BI Fast'), kn(420, '+1.000.000,00'), kn(530, '2.000.000,00')], [(70, '08:13:45 WIB'), (160, 'Dari BCA ANDI WIJAYA 1234567890')], [(40, '2'), (70, '03 Des 2026'), (160, 'Pembayaran QR'), kn(420, '-25.000,00'), kn(530, '1.975.000,00')], [(70, '19:02:11 WIB'), (160, 'Ke KOPI KENANGAN Rp25.000')], [(40, '3'), (70, '05 Des 2026'), (160, 'Biaya administrasi'), kn(420, '-12.500,00'), kn(530, '1.962.500,00')], [], [(40, 'Halaman 1 dari 1')],
    ]);
    final r = bacaHalaman([h], kini); expect(isi(r), [('2026-12-01', '08:13', 'masuk', 1000000), ('2026-12-03', '19:02', 'keluar', 25000), ('2026-12-05', '', 'keluar', 12500)]); expect(r.bank, 'Mandiri'); expect((r.cocok, r.cek), (2, 2)); expect(r.isi[1].ket, contains('KOPI KENANGAN'));
  });
  test('mutasi BRI: kolom debet kredit dengan nol, terbagi dua halaman', () {
    final kepala = [(40.0, 'Tanggal Transaksi'), (140.0, 'Uraian Transaksi'), (300.0, 'Teller'), (360.0, 'Debet'), (430.0, 'Kredit'), (510.0, 'Saldo')];
    final a = hal([[(40, 'LAPORAN TRANSAKSI FINANSIAL BRI')], [(40, 'Periode Transaksi 01/12/26 - 27/12/26')], kepala, [(40, '01/12/26 08:11:22'), (140, 'BRIVA88810 0812 GOPAY TOPUP'), (300, '8888080'), kn(385, '100,000.00'), kn(455, '0.00'), kn(540, '900,000.00')], [(40, '02/12/26 09:00:00'), (140, 'TRANSFER DARI BUDI'), (300, '8888050'), kn(385, '0.00'), kn(455, '250,000.00'), kn(540, '1,150,000.00')]]), b = hal([kepala, [(40, '05/12/26 10:20:30'), (140, 'PLN PREPAID 1234'), (300, '8888101'), kn(385, '52,500.00'), kn(455, '0.00'), kn(540, '1,097,500.00')], [], [(40, 'Total Transaksi Debet'), kn(385, '152,500.00')]]);
    final r = bacaHalaman([a, b], kini); expect(isi(r), [('2026-12-01', '08:11', 'keluar', 100000), ('2026-12-02', '09:00', 'masuk', 250000), ('2026-12-05', '10:20', 'keluar', 52500)]); expect(r.bank, 'BRI'); expect((r.cocok, r.cek), (2, 2)); expect(tujuanSendiri(r.isi[0].ket), 'GoPay');
  });
  test('mutasi SeaBank: tanpa tahun, dua kolom, dan Jago: terbaru di atas', () {
    final s = hal([[(40, 'SeaBank')], [(40, 'REKENING KORAN PERIODE 01 NOV 2026 - 30 NOV 2026')], [(40, 'TANGGAL'), (110, 'TRANSAKSI'), (330, 'KELUAR (IDR)'), (420, 'MASUK (IDR)'), (510, 'SALDO AKHIR (IDR)')], [(40, '01 NOV'), (110, 'Bunga Tabungan'), (420, '12'), (510, '100.012')], [(40, '03 NOV'), (110, 'Pembayaran Shopee'), (330, '50.000'), (510, '50.012')]]);
    final r = bacaHalaman([s], kini); expect(isi(r), [('2026-11-01', '', 'masuk', 12), ('2026-11-03', '', 'keluar', 50000)]); expect(r.bank, 'SeaBank');
    final j = hal([[(40, 'Bank Jago')], [(40, 'Tanggal & Waktu'), (120, 'Sumber/Tujuan'), (230, 'Rincian Transaksi'), (340, 'Catatan'), (420, 'Jumlah'), (510, 'Saldo')], [(40, '20 Des 2026'), (120, 'WARTEG BAHARI'), (230, 'Pembayaran QRIS'), (420, '-15.000'), (510, '85.000')], [(40, '19:38')], [(40, '19 Des 2026'), (120, 'ANDI'), (230, 'Transfer Masuk'), (420, '+100.000'), (510, '100.000')], [(40, '08:00')]]);
    final q = bacaHalaman([j], kini); expect(isi(q), [('2026-12-20', '19:38', 'keluar', 15000), ('2026-12-19', '08:00', 'masuk', 100000)]); expect((q.cocok, q.cek), (1, 1)); expect(q.saldoAkhir, 85000);
  });
  test('arah dihitung dari saldo bila tidak tertulis', () {
    final r = bacaTabel(bacaCsv('Tanggal;Keterangan;Jumlah;Saldo\n01/12/2026;SETORAN TUNAI;100.000;600.000\n02/12/2026;ABC;40.000;560.000\n03/12/2026;XYZ;10.000;570.000'), kini); expect(isi(r).map((x) => x.$3), ['masuk', 'keluar', 'masuk']); expect((r.cocok, r.cek), (2, 2));
    final m = [Mutasi('2026-12-01', 10, 'a', tipe: 'keluar', saldo: 100), Mutasi('2026-12-02', 30, 'b', tipe: 'keluar', saldo: 130)]; cocokkanSaldo(m, null); expect(m.last.tipe, 'masuk', reason: 'arah terbalik dibetulkan saldo');
  });
  test('CSV KlikBCA, dan tabel Excel', () {
    final r = bacaTabel(bacaCsv('Informasi Rekening - Mutasi Rekening\n\nNomor Rekening : ,\'1234567890\nNama : ,BUDI\nPeriode : ,01/12/2026 - 27/12/2026\nKode Mata Uang : ,Rp  \n\nTanggal Transaksi,Keterangan,Cabang,Jumlah,,Saldo\n\'02/12,"TRSF E-BANKING DB 0212/FTSCY/WS95271 50000.00 SITI, AMINAH",\'0000,50000.00,DB,950000.00\n\'25/12,GAJI PT MAJU,\'0000,"5,000,000.00",CR,5950000.00\n\nSaldo Awal,=,1000000.00\n'), kini); expect(isi(r), [('2026-12-02', '', 'keluar', 50000), ('2026-12-25', '', 'masuk', 5000000)]); expect(r.isi.first.ket, contains('SITI, AMINAH'));
    final x = bacaTabel([['Riwayat Transaksi'], ['Waktu Transaksi', 'Nama Transaksi', 'Tipe', 'Nominal'], ['46374.5', 'Kopi', 'Uang Keluar', '18000'], ['2026-12-19 08:00', 'Budi', 'Uang Masuk', '20000']], kini); expect(isi(x), [('2026-12-18', '12:00', 'keluar', 18000), ('2026-12-19', '08:00', 'masuk', 20000)]);
    expect(bacaTabel(bacaCsv('a,b\n1,2'), kini).isi, isEmpty); expect(bacaCsv('a;"b;""c"""\r\nd;e'), [['a', 'b;"c"'], ['d', 'e']]);
  });
  test('tangkapan layar riwayat e-wallet', () {
    Sel l(double x, double y, String t, {double h = 30}) => (t: t, x: x, z: x + t.length * 16, y: y, h: h); Sel k(double y, String t) => l(1000 - t.length * 16, y, t);
    final r = bacaRiwayat([l(60, 100, 'Riwayat'), l(60, 160, 'Saldo GoPay'), k(160, 'Rp1.250.000'), l(60, 240, 'Hari ini'), l(120, 320, 'Warung Bu Sri'), k(320, '-Rp25.000'), l(120, 365, '13:20 • GoPay'), l(120, 460, 'Top Up dari BCA'), k(460, '+Rp100.000'), l(120, 505, '09.05 • GoPay'), l(60, 600, '26 Desember 2026'), l(120, 680, 'GoFood - Ayam Geprek'), k(680, '-Rp42.500'), l(120, 725, '19:10 • GoPay')], kini);
    expect(isi(r), [('2026-12-28', '13:20', 'keluar', 25000), ('2026-12-28', '09:05', 'masuk', 100000), ('2026-12-26', '19:10', 'keluar', 42500)]); expect(r.isi.first.ket, 'Warung Bu Sri'); expect(r.bank, 'GoPay');
    final b = bacaRiwayat([l(60, 100, 'Pembayaran ke INDOMARET'), k(100, 'Rp18.900'), l(60, 145, '27 Des 2026, 10:15'), l(60, 260, 'Terima uang dari ANDI'), k(260, 'Rp50.000'), l(60, 305, '25 Des 2026, 08:00')], kini); expect(isi(b), [('2026-12-27', '10:15', 'keluar', 18900), ('2026-12-25', '08:00', 'masuk', 50000)]); expect(bacaRiwayat([], kini).isi, isEmpty);
  });
  test('yang sudah tercatat tidak dobel', () {
    Doc t(String id, int j, String d, {String tipe = 'keluar', String dompet = ''}) => {'id': id, 'k': 'tx', 'tipe': tipe, 'jml': j, 'tgl': d, 'dompet': dompet}; Calon c(int j, String d, {String tipe = 'keluar'}) => Calon(tgl: d, tipe: tipe, jml: j, dompet: 'b');
    final x = [c(25000, '2026-12-20'), c(25000, '2026-12-20'), c(25000, '2026-12-10'), c(70000, '2026-12-20', tipe: 'masuk'), c(100000, '2026-12-21')]; tandaiGanda(x, [t('1', 25000, '2026-12-19'), t('2', 70000, '2026-12-20'), t('3', 25000, '2026-12-20', dompet: 'lain')], [{'k': 'pindah', 'dari': 'b', 'ke': 'g', 'jml': 100000, 'tgl': '2026-12-21'}]);
    expect([for (final a in x) a.ganda], [true, false, false, false, true]); expect(x.first.pilih, false);
    // jamnya jelas dan berjauhan: dua transfer yang berbeda. Selisih zona waktu tetap dianggap sama.
    Doc n(String w) => {'id': w, 'k': 'tx', 'tipe': 'keluar', 'jml': 150000, 'tgl': w.substring(0, 10), 'w': w, 'dompet': 'b', 'asal': 'notif'}; Calon j(String d, String jam) => Calon(tgl: d, jam: jam, tipe: 'keluar', jml: 150000, dompet: 'b'); bool ganda(Calon c, Doc a) { tandaiGanda([c], [a], []); return c.ganda; }
    expect(ganda(j('2026-12-27', '13:20'), n('2026-12-28T12:59:00')), false); expect(ganda(j('2026-12-28', '11:01'), n('2026-12-28T12:59:00')), true); expect(ganda(j('2026-12-27', ''), n('2026-12-28T12:59:00')), true); expect(ganda(j('2026-12-27', '13:20'), n('2026-12-28T00:00:00')), true); expect(ganda(j('2026-12-27', '13:20'), {...n('2026-12-28T12:59:00'), 'asal': null}), true);
  });
  test('isi e-wallet dari bank menjadi pindah dana', () {
    final r = pasangkan([Calon(id: '1', tgl: '2026-12-20', jam: '10:00', tipe: 'keluar', jml: 100000, dompet: 'b', ket: 'Isi GoPay'), Calon(id: '2', tgl: '2026-12-20', jam: '10:01', tipe: 'masuk', jml: 100000, dompet: 'g', ket: 'BCA'), Calon(id: '3', tgl: '2026-12-20', jam: '18:00', tipe: 'masuk', jml: 100000, dompet: 'g')]);
    expect(r.length, 2); expect((r.first.tipe, r.first.dompet, r.first.ke), ('pindah', 'b', 'g')); expect(r.first.ikut, ['2']); expect(r.first.jadi()['k'], 'pindah'); expect(r.last.id, '3');
  });
  test('kategori yang diajarkan diingat', () { expect(kunciKet('WARUNG BU SRI 0812'), 'warung bu sri'); expect(kategoriUntuk('Budi Santoso', 'keluar', {'budi santoso': 'Tagihan'}), 'Tagihan'); expect(kategoriUntuk('Budi Santoso', 'masuk', {'budi santoso': 'Tagihan'}), 'Lainnya'); });
  test('isi e-wallet dengan biaya admin tetap berpasangan', () {
    final r = pasangkan([Calon(id: '1', tgl: '2026-12-20', jam: '10:00', tipe: 'keluar', jml: 101000, dompet: 'b', keNama: 'GoPay'), Calon(id: '2', tgl: '2026-12-20', jam: '10:01', tipe: 'masuk', jml: 100000, dompet: 'g')], dompet: (n) => n == 'GoPay' ? 'g' : null); expect((r.single.tipe, r.single.jml, r.single.biaya), ('pindah', 100000, 1000));
    expect(pasangkan([Calon(tgl: '2026-12-20', tipe: 'keluar', jml: 101000, dompet: 'b'), Calon(tgl: '2026-12-20', tipe: 'masuk', jml: 100000, dompet: 'g')]).length, 2);
  });
  test('bukti transfer dari gambar', () {
    final a = bacaBukti(['10:15', 'Transfer Berhasil', '28 Des 2026 10:14:33', 'Penerima', 'SITI AMINAH', 'BCA - 1234567890', 'Nominal Rp150.000', 'Biaya Admin Rp2.500', 'Total Rp152.500', 'Sumber Dana', 'BUDI SANTOSO'], kini)!; expect((a.tipe, a.jml, a.ket, a.tgl, a.jam), ('keluar', 152500, 'Siti Aminah', '2026-12-28', '10:15'));
    final b = bacaBukti(['Pembayaran Berhasil!', 'Rp32.000', 'Merchant KOPI KENANGAN BLOK M', '27 Desember 2026, 19:02', 'Cashback Rp50.000'], kini)!; expect((b.jml, b.ket, b.tgl), (32000, 'Kopi Kenangan Blok M', '2026-12-27')); expect(bacaBukti(['Top Up Berhasil', 'GoPay', 'Rp 100.000'], kini)!.ke, 'GoPay'); expect(bacaBukti(['INDOMARET', 'TOTAL 45.000', 'TUNAI 50.000'], kini), null);
  });
  test('tagihan dan langganan dikenali dari mutasi', () {
    final bill = [{'id': 'l', 'nama': 'Listrik PLN', 'jml': 350000, 'lunas': <String, dynamic>{}}, {'id': 'k', 'nama': 'Kos', 'jml': 900000, 'lunas': {'2026-12': 'x'}}], sub = [{'id': 'n', 'nama': 'Netflix', 'jml': 54000, 'tgl': '2026-12-22'}]; Calon c(int j, String ket, {String kat = 'Lainnya'}) => Calon(tgl: '2026-12-20', tipe: 'keluar', jml: j, ket: ket, kat: kat);
    expect([cocokTagihan(c(350000, 'PLN Prepaid'), bill, sub), cocokTagihan(c(350000, 'Virtual account', kat: 'Tagihan'), bill, sub), cocokTagihan(c(350000, 'Sepatu', kat: 'Belanja pribadi'), bill, sub), cocokTagihan(c(900000, 'Kos'), bill, sub), cocokTagihan(c(54000, 'NETFLIX.COM'), bill, sub)], ['l', 'l', '', '', 'n']);
  });
  test('tangkapan layar yang menumpuk tidak dihitung dua kali', () { Mutasi m(String j, int n) => Mutasi('2026-12-20', n, 'Kopi', jam: j, tipe: 'keluar'); expect(gabungLayar([[m('10:00', 5000), m('10:00', 5000), m('11:00', 7000)], [m('11:00', 7000), m('12:00', 9000)]]).map((x) => x.jml), [5000, 5000, 7000, 9000]); });
}
