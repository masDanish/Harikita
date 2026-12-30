import 'package:danish/hitung.dart';
import 'package:danish/saldo.dart';
import 'package:flutter_test/flutter_test.dart';

const kini = '2026-12-28';
Doc tx(num j, String tgl, {String tipe = 'keluar', String kat = 'Lainnya', String d = 'b', String w = '', bool wajib = false}) => {'k': 'tx', 'tipe': tipe, 'jml': j, 'tgl': tgl, 'kat': kat, 'dompet': d, 'w': w, if (wajib) 'wajib': true};
void main() {
  final bca = {'id': 'b', 'jenis': 'bank', 'awal': 1000000, 'sejak': '2026-12-20T10:00:00'}, dana = {'id': 'g', 'jenis': 'ewallet', 'awal': 50000, 'sejak': '2026-12-20T10:00:00'}, tab = {'id': 't', 'jenis': 'tabungan', 'awal': 9000000, 'sejak': '2026-12-01T00:00:00'};
  test('saldo hanya menghitung yang terjadi setelah saldo disamakan', () {
    final s = hitungSaldo([bca, dana], [tx(100000, '2026-12-19'), tx(10000, '2026-12-20'), tx(20000, '2026-12-20', w: '2026-12-20T09:00:00'), tx(30000, '2026-12-20', w: '2026-12-20T11:00:00'), tx(500000, '2026-12-25', tipe: 'masuk'), tx(40000, '2026-12-26', w: '2026-12-27T08:00:00'), tx(99, '2026-12-30'), tx(7, '2026-12-27', d: 'hilang'), tx(5000, '2026-12-27', d: 'g')], [{'dari': 'b', 'ke': 'g', 'jml': 200000, 'tgl': '2026-12-26'}, {'dari': 'b', 'ke': 'g', 'jml': 1, 'tgl': '2026-12-01'}], kini);
    expect(s, {'b': 1000000 - 30000 + 500000 - 40000 - 200000, 'g': 50000 - 5000 + 200000});
  });
  test('gajian berikutnya', () {
    expect(gajianBerikut(kini, hari: 25), '2027-01-25'); expect(gajianBerikut('2026-12-10', hari: 25), '2026-12-25'); expect(gajianBerikut('2026-12-25', hari: 25), '2027-01-25'); expect(gajianBerikut('2027-02-03', hari: 31), '2027-02-28'); expect(gajianBerikut(kini), '2027-01-01');
    expect(gajianBerikut(kini, tx: [tx(1, '2026-12-27', tipe: 'masuk', kat: 'Gaji')]), '2027-01-27'); expect(gajianBerikut(kini, rutin: [{'tipe': 'masuk', 'kat': 'Gaji', 'tgl': '2027-01-02'}]), '2027-01-02'); expect(gajianLalu(kini, hari: 25), '2026-12-25'); expect(gajianLalu('2026-12-10', hari: 25), '2026-11-25'); expect(gajianLalu('2027-03-10', hari: 31), '2027-02-28');
  });
  test('kewajiban sampai gajian', () {
    final w = kewajiban(kini, '2027-01-25', bill: [{'nama': 'Listrik', 'jml': 300000, 'hari': 20, 'lunas': {'2026-12': 'x'}}, {'nama': 'Kos', 'jml': 1000000, 'hari': 5, 'lunas': {}}], sub: [{'nama': 'Netflix', 'jml': 54000, 'siklus': 'bulan', 'tgl': '2027-01-24', 'hari': 24}, {'nama': 'Koran', 'jml': 10000, 'siklus': 'minggu', 'tgl': '2027-01-10'}, {'nama': 'Nanti', 'jml': 1, 'siklus': 'bulan', 'tgl': '2027-01-25', 'hari': 25}], debt: [{'arah': 'saya', 'orang': 'Andi', 'jml': 100, 'bayar': 40, 'tempo': '2027-01-02'}, {'arah': 'dia', 'orang': 'B', 'jml': 100, 'tempo': '2027-01-02'}, {'arah': 'saya', 'orang': 'C', 'jml': 5, 'tempo': ''}], rutin: [{'nama': 'Arisan', 'tipe': 'keluar', 'jml': 50000, 'siklus': 'bulan', 'tgl': '2027-01-01'}, {'nama': 'Gaji', 'tipe': 'masuk', 'jml': 9, 'siklus': 'bulan', 'tgl': '2027-01-01'}]);
    expect([for (final x in w) (x.nama, x.jml, x.tgl)], [('Kos', 1000000, '2026-12-05'), ('Arisan', 50000, '2027-01-01'), ('Utang ke Andi', 60, '2027-01-02'), ('Kos', 1000000, '2027-01-05'), ('Koran', 10000, '2027-01-10'), ('Koran', 10000, '2027-01-17'), ('Listrik', 300000, '2027-01-20'), ('Koran', 10000, '2027-01-24'), ('Netflix', 54000, '2027-01-24')]);
  });
  test('aman dibelanjakan hari ini', () {
    Aman a(List<Doc> t, {List<Doc> p = const [], Doc s = const {'gajian': 1}, List<Doc> bill = const []}) => hitungAman(kini, dompet: [bca, dana, tab], tx: t, pindah: p, setelan: s, bill: bill)!;
    final x = a([]); expect((x.tersedia, x.hari, x.jatah, x.aman, x.sampai), (1050000, 4, 262500, 262500, '2027-01-01'), reason: 'tabungan tidak ikut dibelanjakan');
    final y = a([tx(62500, kini)]); expect((y.belanja, y.jatah, y.aman), (62500, 262500, 200000), reason: 'jatah tetap, sisanya berkurang'); final z = a([tx(300000, kini)]); expect(z.aman, -37500);
    const kos = {'id': 'k', 'nama': 'Kos', 'jml': 450000, 'hari': 30, 'lunas': <String, dynamic>{}}; expect(a([], bill: [kos]).jatah, 150000); final lunas = a([tx(450000, kini, wajib: true)], bill: [{...kos, 'lunas': {'2026-12': 'x'}}]); expect((lunas.jatah, lunas.belanja), (150000, 0), reason: 'membayar tagihan tidak mengubah jatah');
    final g = a([], s: const {'gajian': 1, 'gaji': 2000000, 'bagi': {'tabung': 20}}); expect((g.sisih, g.jatah), (400000, 162500)); final h = a([], p: [{'dari': 'b', 'ke': 't', 'jml': 400000, 'tgl': '2026-12-27'}], s: const {'gajian': 1, 'gaji': 2000000, 'bagi': {'tabung': 20}}); expect((h.sisih, h.jatah), (0, 162500), reason: 'sudah ditabung, jatah tetap sama');
    expect(a([], bill: [{...kos, 'jml': 5000000}]).jatah, 0); expect(a([], bill: [{...kos, 'jml': 5000000}]).bebas, lessThan(0));
  });
  test('aman tanpa dompet memakai pemasukan sejak gajian', () {
    expect(hitungAman(kini, tx: [tx(10000, kini, d: '')]), null); final x = hitungAman(kini, tx: [tx(5000000, '2026-12-25', tipe: 'masuk', kat: 'Gaji', d: ''), tx(9000000, '2026-12-01', tipe: 'masuk', d: ''), tx(1000000, '2026-12-26', d: ''), tx(50000, kini, d: '')])!; expect((x.tersedia, x.sampai, x.hari, x.dompet), (3950000, '2027-01-25', 28, false)); expect(x.jatah, closeTo(4000000 / 28, .01));
  });
  test('ringkasan membandingkan rentang yang sama', () {
    final t = [tx(100000, '2026-12-10', kat: 'Makan & minum'), tx(300000, '2026-12-12', kat: 'Liburan'), tx(1000000, '2026-12-01', tipe: 'masuk'), tx(5, '2026-12-30'), tx(200000, '2026-11-10', kat: 'Makan & minum'), tx(777, '2026-11-29'), tx(900000, '2026-11-01', tipe: 'masuk')];
    final r = ringkas('2026-12', t, kini); expect((r.masuk, r.keluar, r.keluarLalu, r.masukLalu, r.jumlahTx), (1000000, 400000, 200000, 900000, 3)); expect(r.perHari, closeTo(400000 / 28, .01)); expect(r.kat.first, (kat: 'Liburan', kini: 300000, lalu: 0)); expect(kesimpulan(r), 'Pengeluaran naik 100%, terutama karena Liburan.');
    final l = ringkas('2026-11', t, kini); expect((l.keluar, l.berjalan, l.adaLalu), (200777, false, false)); expect(kesimpulan(l), 'Pengeluaran terbesar untuk Makan & minum, 100% dari total'); expect(kesimpulan(ringkas('2025-01', t, kini)), 'Belum ada catatan di bulan ini.');
  });
}
