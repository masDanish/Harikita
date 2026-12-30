import 'package:danish/agenda.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/jadwal.dart' show adaJadwal, polos;
import 'package:danish/kalender.dart';
import 'package:danish/notif.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alat.dart';

Doc _a(String tgl, {String ulang = '', String jam = '', String sampai = '', String akhir = '', List<String> kecuali = const [], String ingat = '', String judul = 'Rapat'}) => {'k': 'acara', 'judul': judul, 'tgl': tgl, 'jam': jam, 'sampai': sampai, 'tglAkhir': akhir, 'ulang': ulang, 'kecuali': kecuali, 'ingat': ingat, 'lokasi': '', 'ket': ''};
String _hari(int n) => ymd(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + n));

void main() {
  siapkan('danish_agenda');

  test('acara berulang dijabarkan pada tanggal yang benar', () {
    expect(kemunculan(_a('2026-12-28'), '2026-12-01', '2026-12-31'), ['2026-12-28']); expect(kemunculan(_a('2026-12-28'), '2027-01-01', '2027-01-31'), isEmpty);
    expect(kemunculan(_a('2020-01-01', ulang: 'hari'), '2026-12-30', '2027-01-02'), ['2026-12-30', '2026-12-31', '2027-01-01', '2027-01-02']);
    expect(kemunculan(_a('2020-01-06', ulang: 'minggu'), '2026-12-01', '2026-12-31'), ['2026-12-07', '2026-12-14', '2026-12-21', '2026-12-28']); // Senin
    expect(kemunculan(_a('2026-01-31', ulang: 'bulan'), '2026-01-01', '2026-05-31'), ['2026-01-31', '2026-02-28', '2026-03-31', '2026-04-30', '2026-05-31']);
    expect(kemunculan(_a('2016-01-31', ulang: 'bulan'), '2027-02-01', '2027-03-31'), ['2027-02-28', '2027-03-31']);
    expect(kemunculan(_a('2024-02-29', ulang: 'tahun'), '2025-01-01', '2028-12-31'), ['2025-02-28', '2026-02-28', '2027-02-28', '2028-02-29']);
    expect(kemunculan(_a('1990-05-17', ulang: 'tahun'), '2026-05-01', '2026-05-31'), ['2026-05-17']);
    expect(kemunculan(_a('2026-12-24', ulang: 'kerja'), '2026-12-01', '2026-12-31'), ['2026-12-24', '2026-12-25', '2026-12-28', '2026-12-29', '2026-12-30', '2026-12-31']);
    expect(kemunculan(_a('2020-12-24', ulang: 'kerja'), '2026-12-26', '2026-12-29'), ['2026-12-28', '2026-12-29']); // mulai dilihat dari hari Sabtu
    expect(kemunculan(_a('2026-12-21', ulang: 'minggu', kecuali: ['2026-12-28']), '2026-12-01', '2027-01-04'), ['2026-12-21', '2027-01-04']);
    expect(kemunculan(_a('2026-12-26', akhir: '2026-12-29'), '2026-12-28', '2026-12-28'), ['2026-12-26']); expect(kemunculan(_a('2026-12-26', akhir: '2026-12-29'), '2026-12-30', '2026-12-31'), isEmpty);
  });
  test('jam acara, termasuk yang melewati tengah malam', () {
    var x = acaraDari(_a('2026-12-28', jam: '15:00', sampai: '16:30'), '2026-12-28'); expect((x.mulai, x.akhir, x.penuh, x.tglAkhir), ('2026-12-28T15:00', '2026-12-28T16:30', false, '2026-12-28')); expect(kataJam(x, '2026-12-28'), '15:00 sampai 16:30');
    x = acaraDari(_a('2026-12-31', jam: '21:00', sampai: '01:00'), '2026-12-31'); expect((x.akhir, x.tglAkhir), ('2027-01-01T01:00', '2027-01-01')); expect(kataJam(x, '2026-12-31'), 'Mulai 21:00'); expect(kataJam(x, '2027-01-01'), 'Sampai 01:00');
    x = acaraDari(_a('2026-12-31', jam: '22:00', sampai: '00:00'), '2026-12-31'); expect(x.tglAkhir, '2026-12-31'); expect(kataJam(x, '2026-12-31'), '22:00 sampai 00:00');
    x = acaraDari(_a('2026-12-26', akhir: '2026-12-28'), '2026-12-26'); expect(kataJam(x, '2026-12-27'), 'Hari ke-2 dari 3'); expect(kataJam(acaraDari(_a('2026-12-28', jam: '15:00'), '2026-12-28'), '2026-12-28'), '15:00'); expect(kataJam(acaraDari(_a('2026-12-28'), '2026-12-28'), '2026-12-28'), '');
  });
  test('agenda menggabungkan semua catatan dan mengurutkannya', () async {
    await db.putBanyak({
      'b': {'k': 'bill', 'nama': 'Listrik', 'jml': 250000, 'hari': 31, 'lunas': {'2099-01': '2099-01-20'}}, 's': {'k': 'sub', 'nama': 'Musik', 'jml': 55000, 'siklus': 'bulan', 'tgl': '2099-01-10'}, 'u': {'k': 'debt', 'arah': 'saya', 'orang': 'Budi', 'jml': 100000, 'bayar': 25000, 'tempo': '2099-02-05'},
      't': {'k': 'trip', 'nama': 'Bali', 'tujuan': 'Ubud', 'mulai': '2099-02-04', 'akhir': '2099-02-06', 'rencana': [{'tgl': '2099-02-05', 'jam': '08:00', 'teks': 'Snorkeling'}]}, 'd': {'k': 'dok', 'nama': 'SIM A', 'jenis': 'sim', 'habis': '2099-02-05', 'berkas': <Doc>[]},
      'a': _a('2099-02-05', jam: '13:00', sampai: '14:00'), 'g': {'k': 'tugas', 'judul': 'Beli oleh-oleh', 'tgl': '2099-02-05', 'jam': '', 'ulang': '', 'selesai': false}, 'g2': {'k': 'tugas', 'judul': 'Tanpa tanggal', 'tgl': '', 'jam': '', 'ulang': '', 'selesai': false},
    });
    final r = agenda('2099-01-01', '2099-02-28', luar: const [Acara(asal: 'google', judul: 'Dokter gigi', mulai: '2099-02-05T09:30', akhir: '2099-02-05T10:00', id: '7')]);
    expect([for (final a in r['2099-02-05']!) '${a.asal}:${a.judul}'], ['liburan:Bali', 'tugas:Beli oleh-oleh', 'dok:SIM A habis masa berlakunya', 'utang:Utang ke Budi', 'rencana:Snorkeling', 'google:Dokter gigi', 'danish:Rapat']);
    expect(r['2099-02-04']!.single.judul, 'Bali'); expect(r['2099-01-31']!.single.selesai, isTrue); expect(r['2099-02-28']!.single.judul, 'Listrik'); expect(r['2099-01-10']!.single.ket, 'Rp55.000'); expect(r['2099-02-10']!.single.asal, 'langganan'); expect(r.containsKey('2099-03-10'), isFalse);
  });
  test('acara dari bulan lain tidak terbawa, yang melewati pergantian bulan tetap terlihat', () {
    const luar = [Acara(asal: 'google', judul: 'Rapat Desember', mulai: '2098-12-28T15:00', akhir: '2098-12-28T16:00'), Acara(asal: 'google', judul: 'Seharian Desember', mulai: '2098-12-29'), Acara(asal: 'google', judul: 'Februari', mulai: '2099-02-01'), Acara(asal: 'google', judul: 'Tahun baruan', mulai: '2098-12-30', akhir: '2099-01-02'), Acara(asal: 'google', judul: 'Begadang', mulai: '2098-12-31T22:00', akhir: '2099-01-01T00:00')];
    final r = agenda('2099-01-01', '2099-01-31', luar: luar); expect({for (final e in r.entries) e.key: [for (final a in e.value) if (a.asal == 'google') a.judul]}..removeWhere((_, x) => x.isEmpty), {'2099-01-01': ['Tahun baruan'], '2099-01-02': ['Tahun baruan']});
    expect([for (final a in agenda('2098-12-31', '2098-12-31', luar: luar)['2098-12-31']!) a.judul], ['Tahun baruan', 'Begadang']);
  });
  test('tugas selesai, berulang maju, dan bisa diurungkan', () async {
    await db.putBanyak({'x': {'k': 'tugas', 'judul': 'Bayar pajak', 'tgl': _hari(0), 'jam': '', 'ulang': '', 'selesai': false, 'beres': ''}, 'y': {'k': 'tugas', 'judul': 'Siram tanaman', 'tgl': _hari(-3), 'jam': '07:00', 'ulang': 'hari', 'selesai': false, 'beres': '', 'hari': 0}, 'z': {'k': 'tugas', 'judul': 'Baca buku', 'tgl': '', 'jam': '', 'ulang': '', 'selesai': false, 'beres': ''}});
    var n = kelompokTugas(); expect([n.lewat.length, n.kini.length, n.nanti.length, n.bebas.length, n.selesai.length], [1, 1, 0, 1, 0]);
    final u = await selesaikanTugas(db.get('x')!); expect(db.get('x')!['selesai'], isTrue); await u(); expect(db.get('x')!['selesai'], isFalse);
    final v = await selesaikanTugas(db.get('y')!); n = kelompokTugas(); expect(db.get('y')!['tgl'], hariIni); expect(n.selesai.single['judul'], 'Siram tanaman'); expect(n.lewat, isEmpty); await v(); expect(db.get('y')!['tgl'], _hari(-3)); expect(kelompokTugas().selesai, isEmpty);
  });
  test('pengingat acara dan tugas pada jam yang tepat', () async {
    await db.putBanyak({'a': _a('2026-12-29', jam: '15:00', ingat: '30'), 'b': _a('2026-12-30', ingat: '30', judul: 'Libur bersama'), 'c': _a('2026-12-30', ingat: '1440', jam: '10:00', judul: 'Dokter'), 'd': _a('2026-12-29', judul: 'Diam'), 'e': _a('2026-12-29', jam: '00:15', ingat: '60', judul: 'Bola'), 'g': {'k': 'tugas', 'judul': 'Beli obat', 'tgl': '2026-12-29', 'jam': '', 'ulang': '', 'selesai': false}, 'h': {'k': 'tugas', 'judul': 'Selesai', 'tgl': '2026-12-29', 'jam': '', 'ulang': '', 'selesai': true}});
    final r = [for (final x in ingatAcara(DateTime(2026, 12, 28, 9))) '${iso(x.w).substring(5, 16)} ${x.j}: ${x.i}']..sort();
    expect(r, ['12-28T23:15 Bola: Pukul 00:15, 1 jam lagi', '12-29T08:00 Beli obat: Tugas hari ini', '12-29T10:00 Dokter: Besok pukul 10:00', '12-29T14:30 Rapat: Pukul 15:00, 30 menit lagi', '12-29T18:00 Libur bersama: Besok, seharian']);
    expect(Notif.susun(DateTime(2026, 12, 28, 9)).where((x) => x.j == 'Rapat'), hasLength(1));
  });
  test('aturan pengulangan dan pengingat Google', () {
    const t = '2026-12-28'; // Senin
    expect({for (final x in ['', 'FREQ=DAILY', 'FREQ=WEEKLY;BYDAY=MO', 'FREQ=WEEKLY;WKST=SU;BYDAY=MO', 'FREQ=WEEKLY;BYDAY=FR,MO,TU,TH,WE', 'FREQ=WEEKLY;BYDAY=MO,WE', 'FREQ=WEEKLY;INTERVAL=2', 'FREQ=MONTHLY;BYMONTHDAY=28', 'FREQ=MONTHLY;BYDAY=4MO', 'FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=28', 'FREQ=DAILY;UNTIL=20270101T000000Z', 'FREQ=DAILY;COUNT=5']) x: ulangDari(x, t)}, {
      '': '', 'FREQ=DAILY': 'hari', 'FREQ=WEEKLY;BYDAY=MO': 'minggu', 'FREQ=WEEKLY;WKST=SU;BYDAY=MO': 'minggu', 'FREQ=WEEKLY;BYDAY=FR,MO,TU,TH,WE': 'kerja', 'FREQ=WEEKLY;BYDAY=MO,WE': 'lain', 'FREQ=WEEKLY;INTERVAL=2': 'lain', 'FREQ=MONTHLY;BYMONTHDAY=28': 'bulan', 'FREQ=MONTHLY;BYDAY=4MO': 'lain', 'FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=28': 'tahun', 'FREQ=DAILY;UNTIL=20270101T000000Z': 'lain', 'FREQ=DAILY;COUNT=5': 'lain'});
    for (final x in ['', '0', '10', '60', '1440']) { expect(ingatDari(menitIngat(x, false), false), x); } expect(menitIngat('30', true), 360); expect(menitIngat('1440', true), 360); expect(menitIngat('', true), -1); expect(ingatDari(360, true), '1440'); expect(ingatDari(null, true), ''); expect(ingatDari(null, false), '');
  });
  test('mengenali kalimat yang berisi jadwal dan membersihkan keterangan', () {
    for (final x in ['rapat besok jam 2 siang', 'hari ini beli beras', 'arisan setiap minggu', 'servis motor 5 januari', 'nanti malam nonton']) { expect(adaJadwal(x), isTrue, reason: x); } for (final x in ['beli beras', 'telepon ibu']) { expect(adaJadwal(x), isFalse, reason: x); }
    expect(polos('<p>Halo&nbsp;<b>semua</b></p><br>Bawa laptop &amp; charger'), 'Halo semua\n\nBawa laptop & charger'); expect(polos('5 < 6 dan 7 > 2'), '5 < 6 dan 7 > 2');
  });

  // ---------- Kiriman ke Google Calendar ----------
  test('mengirim tagihan dan liburan tanpa jumlah uang, tanpa dobel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android; addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final isi = <int, Map<Object?, Object?>>{}; var no = 100, tulis = 0;
    asli.addAll({'izinKalender': (_) => true, 'kalender': (_) => [{'id': 5, 'nama': 'Kerja', 'akun': 'a@contoh.id', 'google': true, 'warna': 0xFF0000, 'tulis': true, 'utama': false, 'sinkron': true}, {'id': 3, 'nama': 'Saya', 'akun': 'a@contoh.id', 'google': true, 'warna': 0x00FF00, 'tulis': true, 'utama': true, 'sinkron': true}], 'acara': (_) => <Object?>[], 'acaraBertanda': (_) => [...isi.values], 'simpanAcara': (a) { tulis++; final m = Map<Object?, Object?>.of(a as Map), id = m['id'] as int? ?? no++; isi[id] = {...m, 'id': id}; return id; }, 'hapusAcara': (a) { isi.remove((a as Map)['id']); return null; }});
    await db.putBanyak({'b1': {'k': 'bill', 'nama': 'Listrik', 'jml': 250000, 'hari': 28, 'lunas': <String, dynamic>{}}, 't1': {'k': 'trip', 'nama': 'Bali', 'tujuan': 'Ubud', 'mulai': _hari(20), 'akhir': _hari(24), 'rencana': <Doc>[]}});
    await Kalender.hubungkan(); expect(Kalender.utama!.id, 3); await Kalender.setel({'kirim': true}); await Kalender.kirimkan();
    final n = isi.length; expect(n, greaterThanOrEqualTo(4)); expect({for (final x in isi.values) x['kal']}, {3}); expect(isi.values.every((x) => x['penuh'] == true && !'$x'.contains('250')), isTrue); expect(isi.values.where((x) => x['judul'] == 'Bali').single['akhir'], _hari(24)); expect(isi.values.where((x) => x['judul'] == 'Bayar Listrik').length, n - 1);
    tulis = 0; await db.setel({'apa': 1}); await Kalender.kirimkan(); expect(tulis, 0, reason: 'tidak ada yang berubah'); isi.removeWhere((_, x) => x['judul'] == 'Bali'); // dihapus sendiri di Google Calendar
    await db.put({...db.get('b1')!, 'nama': 'Listrik rumah'}); await Kalender.kirimkan(); expect(isi.length, n - 1, reason: 'yang dihapus pengguna tidak dibuat lagi'); expect({for (final x in isi.values) x['judul']}, {'Bayar Listrik rumah'});
    await db.buang(['b1']); await Kalender.kirimkan(); expect(isi, isEmpty); await Kalender.berhentiKirim(); expect(Kalender.kirim, isFalse); await Kalender.putuskan(); expect(Kalender.aktif, isFalse);
  });
}
