import 'dart:math';

import 'package:danish/hitung.dart';
import 'package:danish/ide.dart';
import 'package:danish/jelajah.dart';
import 'package:flutter_test/flutter_test.dart';

const kota = <Kota>[
  Kota('Kuta', 'Bali', -8.72, 115.17, 'Indonesia'), Kota('Ubud', 'Bali', -8.5, 115.26, 'Indonesia'), Kota('Yogyakarta', 'DI Yogyakarta', -7.8, 110.37, 'Indonesia'),
  Kota('Bandung', 'Jawa Barat', -6.91, 107.61, 'Indonesia'), Kota('Singapura', '', 1.29, 103.85, 'Singapura'),
];
Doc f(String w, String trip, double lat, double lon, String k, {String negara = 'Indonesia', bool suka = false}) => {'id': '$w$trip', 'k': 'photo', 'waktu': '${w}T10:00:00', 'trip': trip, 'gps': true, 'lat': lat, 'lon': lon, 'kota': k, 'tempat': '', 'negara': negara, 'suka': suka};
Doc trip(String id, String a, String z, [Doc lain = const {}]) => {'id': id, 'k': 'trip', 'nama': 'Trip $id', 'tujuan': 'Bali', 'mulai': a, 'akhir': z, 'anggaran': 0, 'bawa': <Doc>[], 'rencana': <Doc>[], ...lain};

void main() {
  test('hari di liburan lengkap, termasuk foto di luar tanggalnya', () {
    final t = trip('a', '2026-12-26', '2026-12-28', {'rencana': [{'tgl': '2026-12-27', 'jam': '15:00', 'teks': 'Uluwatu'}, {'tgl': '2026-12-27', 'jam': '08:00', 'teks': 'Snorkeling'}], 'cerita': [{'tgl': '2026-12-26', 'rasa': 5, 'teks': 'Sampai'}]});
    final H = hariTrip(t, [f('2026-12-26', 'a', -8.72, 115.17, 'Kuta'), f('2026-12-28', 'a', -8.5, 115.26, 'Ubud'), f('2026-12-30', 'a', -8.5, 115.26, 'Ubud')], [{'trip': 'a', 'tipe': 'keluar', 'jml': 100000, 'tgl': '2026-12-26'}, {'trip': 'a', 'tipe': 'keluar', 'jml': 50000, 'tgl': '2026-12-26'}, {'trip': 'a', 'tipe': 'masuk', 'jml': 9000, 'tgl': '2026-12-26'}, {'trip': 'b', 'tipe': 'keluar', 'jml': 7000, 'tgl': '2026-12-26'}]);
    expect([for (final h in H) (h.tgl, h.ke)], [('2026-12-26', 1), ('2026-12-27', 2), ('2026-12-28', 3), ('2026-12-30', 0)]);
    expect(H[0].biaya, 150000); expect(H[0].cerita!['teks'], 'Sampai'); expect(H[0].kota, ['Kuta']); expect([for (final r in H[1].rencana) r['teks']], ['Snorkeling', 'Uluwatu']); expect(H[2].foto, hasLength(1));
    expect(drafCerita(H[0]), 'Hari ini di Kuta. Ada 1 foto dari hari ini. Pengeluarannya Rp150.000.'); expect(drafCerita(H[1]), 'Kegiatannya: Snorkeling dan Uluwatu.');
    expect(drafCerita((tgl: '2026-12-27', ke: 2, cerita: null, foto: const [], rencana: const [{'teks': ''}], biaya: 0, kota: const [])), '');
  });
  test('paspor: cap, provinsi, negara, dan jarak', () {
    final F = [f('2025-05-01', 'y', -7.8, 110.37, 'Yogyakarta'), f('2025-05-02', 'y', -6.91, 107.61, 'Bandung'), f('2026-01-01', 's', 1.29, 103.85, 'Singapura', negara: 'Singapura'), f('2026-03-01', 'b1', -8.72, 115.17, 'Kuta'), f('2026-12-26', 'b2', -8.72, 115.17, 'Kuta'), f('2026-12-27', '', -8.6, 115.2, 'Badung')];
    final T = [trip('y', '2025-05-01', '2025-05-03'), trip('s', '2025-12-31', '2026-01-01'), trip('b1', '2026-03-01', '2026-03-01'), trip('b2', '2026-12-26', '2026-12-31'), trip('nanti', '2027-02-01', '2027-02-03')], p = paspor(F, T, kota, '2026-12-28');
    expect([for (final c in p.cap) c.kota], ['Badung', 'Kuta', 'Singapura', 'Bandung', 'Yogyakarta']); final k = p.cap.firstWhere((c) => c.kota == 'Kuta'); expect((k.kali, k.foto, k.pertama, k.akhir), (2, 2, '2026-03-01', '2026-12-26'));
    expect(p.provinsi, ['Bali', 'DI Yogyakarta', 'Jawa Barat']); expect(p.negara, ['Indonesia', 'Singapura']); expect(p.trip, 4); expect(p.hari, 3 + 2 + 1 + 3); expect(p.km, inInclusiveRange(310, 340));
    expect(paspor(const [], const [], kota, '2026-12-28').cap, isEmpty);
  });
  test('kilas balik setahun hanya memakai tahun itu', () {
    final F = [for (var i = 1; i <= 20; i++) f('2026-12-${p2(i)}', 't', -8.72, 115.17, i < 15 ? 'Kuta' : 'Ubud', suka: i == 18), f('2025-01-01', 'l', -7.8, 110.37, 'Yogyakarta')], T = [trip('t', '2026-12-01', '2026-12-20', {'cerita': [for (var i = 1; i < 5; i++) {'tgl': '2026-12-0$i', 'rasa': i == 1 ? 3 : 5, 'teks': ''}]}), trip('l', '2025-01-01', '2025-01-02'), trip('n', '2027-01-01', '2027-01-02')];
    final k = kilasTahun('2026', F, T, kota, '2026-12-28'); expect((k.judul, k.hari, k.foto, k.rasa, k.trip.length), ('2026', 20, 20, 5, 1)); expect(k.kota.first, (nama: 'Kuta', n: 14)); expect(k.pilihan.length, 12); expect(k.pilihan.first['suka'], true); expect(k.paspor.provinsi, ['Bali']); expect(k.panjang!['id'], 't');
    final satu = kilasTrip(T[1], [F.last], kota, '2026-12-28'); expect((satu.judul, satu.hari, satu.foto), ('Trip l', 2, 1)); expect(tahunJalan(F, T, '2026-12-28'), ['2026', '2025']);
    final kosong = kilasTahun('2024', F, T, kota, '2026-12-28'); expect((kosong.foto, kosong.trip.length, kosong.ramai, kosong.panjang), (0, 0, null, null));
  });
  test('patungan: jumlahnya pas dan transfernya sedikit', () {
    final U = [{'jml': 1800000, 'bayar': 0, 'oleh': <int>[]}, {'jml': 600000, 'bayar': 1, 'oleh': <int>[]}, {'jml': 330000, 'bayar': 2, 'oleh': [0, 2]}]; expect(saldoRombongan(3, U), [835000, -200000, -635000]); expect(penyelesaian(saldoRombongan(3, U)), [(dari: 2, ke: 0, jml: 635000), (dari: 1, ke: 0, jml: 200000)]);
    expect(saldoRombongan(3, [{'jml': 100, 'bayar': 1, 'oleh': <int>[]}]), [-34, 67, -33]); expect(saldoRombongan(2, [{'jml': 100, 'bayar': 5, 'oleh': <int>[]}, {'jml': 0, 'bayar': 0}]), [0, 0]); expect(penyelesaian(const []), isEmpty); expect(penyelesaian(const [0, 0]), isEmpty);
    final r = Random(5); for (var x = 0; x < 300; x++) {
      final n = 2 + r.nextInt(9), s = saldoRombongan(n, [for (var i = 0; i < 1 + r.nextInt(12); i++) {'jml': 1 + r.nextInt(2000000), 'bayar': r.nextInt(n), 'oleh': r.nextBool() ? <int>[] : ({for (var j = 0; j < 1 + r.nextInt(n); j++) r.nextInt(n)}.toList()..sort())}]); expect(s.fold(0, (a, b) => a + b), 0);
      final P = penyelesaian(s), z = [...s]; for (final p in P) { expect(p.jml, greaterThan(0)); z[p.dari] += p.jml; z[p.ke] -= p.jml; } expect(z.every((v) => v == 0), true, reason: '$s $P'); expect(P.length, lessThan(n));
    }
  });
  test('kesiapan dan rencana sebagai pesan', () {
    final t = trip('a', '2026-12-26', '2026-12-28', {'nama': 'Bali', 'anggaran': 5000000, 'bawa': [{'t': 'KTP', 'ok': true}, {'t': 'Baju', 'ok': false}], 'rencana': [{'tgl': '2026-12-27', 'jam': '', 'teks': 'Ubud', 'cat': ''}, {'tgl': '2026-12-26', 'jam': '16:00', 'teks': 'Uluwatu', 'cat': 'Bawa kain'}]});
    expect([for (final s in kesiapan(t, const [{'trip': 'a'}])) (s.tab, s.f, s.ket)], [('rencana', 1, '2 kegiatan'), ('bawa', .5, '1 dari 2 siap'), ('berkas', 1, '1 berkas'), ('biaya', 1, 'Rp5.000.000')]); expect(kesiapan(trip('b', '2026-12-26', '2026-12-28'), const []).every((s) => s.f == 0), true);
    expect(teksRencana(t), '*Bali*\n26 sampai 28 Desember 2026\nTujuan: Bali\n\n*Hari ke-1, Sabtu, 26 Desember*\n- 16:00 Uluwatu (Bawa kain)\n\n*Hari ke-2, Minggu, 27 Desember*\n- Ubud');
  });
  test('ramalan cuaca dibaca walau datanya bolong', () {
    final c = bacaCuaca({'daily': {'time': ['2026-12-28', '2026-12-29', '2026-12-30'], 'weather_code': [61, null, 0], 'temperature_2m_max': [31.2, 30, null], 'temperature_2m_min': [24.1, 24, 23], 'precipitation_probability_max': [80, 20]}}); expect(c.keys, ['2026-12-28', '2026-12-30']); expect(c['2026-12-28'], (kode: 61, maks: 31.2, min: 24.1, hujan: 80)); expect(c['2026-12-30'], (kode: 0, maks: 0, min: 23, hujan: 0)); expect(bacaCuaca(const {'error': true}), isEmpty);
    expect([for (final k in [0, 3, 45, 55, 61, 65, 75, 95]) kataCuaca(k)], ['Cerah', 'Mendung', 'Berkabut', 'Gerimis', 'Hujan', 'Hujan lebat', 'Salju', 'Hujan petir']); expect((gabung(const []), gabung(const ['a']), gabung(const ['a', 'b']), gabung(const ['a', 'b', 'c'])), ('', 'a', 'a dan b', 'a, b dan c'));
  });
  test('ide tempat sesuai tujuan dan tidak mengulang yang sudah ada', () {
    final a = ideTempat('Bali', kota); expect(a, isNotEmpty); expect(ideTempat('Bali', kota, sudah: {a.first}), isNot(contains(a.first))); expect(ideTempat('Liburan ke YOGYAKARTA', kota), isNotEmpty); expect(ideTempat('', kota), isEmpty); expect(ideTempat('Kota Antah Berantah', kota), isEmpty);
  });
}
