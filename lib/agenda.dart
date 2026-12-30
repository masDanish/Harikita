import 'dokumen.dart';
import 'gudang.dart';
import 'hitung.dart';

/// Satu kegiatan di agenda, dari mana pun asalnya. Waktu: "2026-12-28" untuk seharian, "2026-12-28T15:00" untuk yang berjam.
class Acara {
  const Acara({required this.asal, required this.judul, required this.mulai, String? akhir, this.lokasi = '', this.ket = '', this.id = '', this.ulang = '', this.warna, this.begin = 0, this.kal = 0, this.ubah = true, this.selesai = false}) : akhir = akhir ?? mulai;
  /// google, danish, tugas, tagihan, langganan, utang, liburan, rencana, atau dok.
  final String asal; final String judul, mulai, akhir, lokasi, ket, id, ulang; final int? warna; final int begin, kal; final bool ubah, selesai;
  bool get penuh => mulai.length == 10; String get tgl => mulai.substring(0, 10); String get jam => penuh ? '' : mulai.substring(11, 16);
  /// Hari terakhir yang masih terisi. Acara yang selesai tepat tengah malam tidak menempati hari berikutnya.
  String get tglAkhir { final z = akhir.substring(0, 10); return !penuh && z.compareTo(tgl) > 0 && akhir.endsWith('T00:00') ? _geser(z, -1) : z; }
}
String _geser(String s, int n) { final d = tg(s); return ymd(DateTime(d.year, d.month, d.day + n)); }

const pengulangan = {'': 'Tidak berulang', 'hari': 'Setiap hari', 'kerja': 'Setiap hari kerja', 'minggu': 'Setiap minggu', 'bulan': 'Setiap bulan', 'tahun': 'Setiap tahun'};
const pilihanIngat = {'': 'Tidak diingatkan', '0': 'Saat mulai', '10': '10 menit sebelumnya', '30': '30 menit sebelumnya', '60': '1 jam sebelumnya', '1440': 'Sehari sebelumnya'};
/// Tanggal berikutnya sesudah [tgl]. [hari] tanggal asal, supaya "tiap tanggal 31" kembali ke 31 setelah Februari.
String ulangBerikut(String tgl, String ulang, int hari) { switch (ulang) { case 'hari': return _geser(tgl, 1); case 'kerja': var t = _geser(tgl, 1); while (tg(t).weekday > 5) { t = _geser(t, 1); } return t; case 'minggu': return _geser(tgl, 7); case 'tahun': return tambahBulan(tgl, 12, hari); default: return tambahBulan(tgl, 1, hari); } }
/// Tanggal mulai semua kejadian yang menyentuh [dari] sampai [sampai].
List<String> kemunculan(Doc a, String dari, String sampai) {
  final t0 = a.s('tgl'), u = a.s('ulang'), lama = a.s('tglAkhir').isEmpty ? 0 : selisih(t0, a.s('tglAkhir')).clamp(0, 400), batal = a.l<String>('kecuali').toSet(), habis = a.s('ulangSampai'), r = <String>[]; bool kena(String t) => t.compareTo(sampai) <= 0 && _geser(t, lama).compareTo(dari) >= 0 && !batal.contains(t);
  if (t0.isEmpty) return r; if (u.isEmpty) return kena(t0) ? [t0] : r; var t = t0; final hari = int.parse(t0.substring(8, 10)), jauh = selisih(t0, dari) - lama;
  // lompat dulu mendekati [dari], supaya acara harian yang sudah lama tidak dihitung satu per satu
  if (jauh > 0) { t = switch (u) { 'hari' => _geser(t0, jauh), 'minggu' => _geser(t0, jauh ~/ 7 * 7), 'kerja' => _geser(t0, jauh - 1), 'tahun' => tambahBulan(t0, 12 * (jauh ~/ 367), hari), _ => tambahBulan(t0, jauh ~/ 32, hari) }; if (u == 'kerja') { t = ulangBerikut(t, u, hari); if (t.compareTo(t0) < 0) t = t0; } }
  for (var n = 0; n < 1000 && t.compareTo(sampai) <= 0 && (habis.isEmpty || t.compareTo(habis) <= 0); n++) { if (kena(t)) r.add(t); t = ulangBerikut(t, u, hari); } return r;
}
Acara acaraDari(Doc a, String tgl) { final jam = a.s('jam'), lama = a.s('tglAkhir').isEmpty ? 0 : selisih(a.s('tgl'), a.s('tglAkhir')), z = _geser(tgl, lama), s = a.s('sampai').isEmpty ? jam : a.s('sampai'); return Acara(asal: 'danish', id: a.s('id'), judul: a.s('judul'), mulai: jam.isEmpty ? tgl : '${tgl}T$jam', akhir: jam.isEmpty ? z : '${s.compareTo(jam) < 0 && lama == 0 ? _geser(z, 1) : z}T$s', lokasi: a.s('lokasi'), ket: a.s('ket'), ulang: a.s('ulang')); }

/// Semua kegiatan dari [dari] sampai [sampai] per tanggal: [luar] dari Google Calendar, sisanya dari catatan Harikita.
Map<String, List<Acara>> agenda(String dari, String sampai, {Iterable<Acara> luar = const []}) {
  final A = <Acara>[...luar], kini = hariIni; bool dalam(String t) => t.compareTo(dari) >= 0 && t.compareTo(sampai) <= 0;
  for (final a in db.all('acara')) { for (final t in kemunculan(a, dari, sampai)) { A.add(acaraDari(a, t)); } }
  for (final t in db.all('tugas')) { final d = t.b('selesai') && t.s('beres').isNotEmpty ? t.s('beres') : t.s('tgl'); if (d.isNotEmpty && dalam(d)) A.add(Acara(asal: 'tugas', id: t.s('id'), judul: t.s('judul'), mulai: t.s('jam').isEmpty || t.b('selesai') ? d : '${d}T${t['jam']}', ket: t.s('cat'), selesai: t.b('selesai'), ulang: t.s('ulang'))); }
  for (final b in db.all('bill')) { for (var ym = dari.substring(0, 7); ym.compareTo(sampai.substring(0, 7)) <= 0; ym = geserBulan(ym, 1)) { final d = tglDiBulan(ym, b.i('hari')), lunas = b.m('lunas')[ym] != null; if (dalam(d) && (lunas || ym.compareTo(kini.substring(0, 7)) >= 0)) A.add(Acara(asal: 'tagihan', id: b.s('id'), judul: b.s('nama'), mulai: d, ket: rp(b.n('jml')), selesai: lunas)); } }
  for (final s in db.all('sub')) { var x = s; for (var n = 0; n < 400 && x.s('tgl').compareTo(sampai) <= 0; n++) { if (dalam(x.s('tgl'))) A.add(Acara(asal: 'langganan', id: s.s('id'), judul: s.s('nama'), mulai: x.s('tgl'), ket: rp(s.n('jml')))); x = {...x, 'tgl': subBerikut(x)}; } }
  for (final u in db.all('debt')) { if (u.s('tempo').isNotEmpty && dalam(u.s('tempo')) && u.n('jml') > u.n('bayar')) A.add(Acara(asal: 'utang', id: u.s('id'), judul: u['arah'] == 'saya' ? 'Utang ke ${u['orang']}' : 'Piutang dari ${u['orang']}', mulai: u.s('tempo'), ket: rp(u.n('jml') - u.n('bayar')))); }
  for (final t in db.all('trip')) { if (t.s('mulai').compareTo(sampai) <= 0 && t.s('akhir').compareTo(dari) >= 0) A.add(Acara(asal: 'liburan', id: t.s('id'), judul: t.s('nama'), mulai: t.s('mulai'), akhir: t.s('akhir'), ket: t.s('tujuan'))); for (final r in t.ld('rencana')) { if (dalam(r.s('tgl'))) A.add(Acara(asal: 'rencana', id: t.s('id'), judul: r.s('teks'), mulai: r.s('jam').isEmpty ? r.s('tgl') : '${r['tgl']}T${r['jam']}', ket: t.s('nama'))); } }
  for (final d in db.all('dok')) { if (d.s('habis').isNotEmpty && dalam(d.s('habis'))) A.add(Acara(asal: 'dok', id: d.s('id'), judul: jenisnya(d).sekali ? d.s('nama') : '${d['nama']} habis masa berlakunya', mulai: d.s('habis'))); }
  final r = <String, List<Acara>>{}; for (final a in A) { final akhir = a.tglAkhir.compareTo(a.tgl) < 0 ? a.tgl : a.tglAkhir, z = akhir.compareTo(sampai) > 0 ? sampai : akhir; for (var t = a.tgl.compareTo(dari) < 0 ? dari : a.tgl; t.compareTo(z) <= 0; t = _geser(t, 1)) { (r[t] ??= []).add(a); } }
  for (final e in r.entries) { e.value.sort((a, b) { if (a.selesai != b.selesai) return a.selesai ? 1 : -1; final x = a.penuh || a.tgl != e.key ? '' : a.jam, y = b.penuh || b.tgl != e.key ? '' : b.jam; if (x.isEmpty != y.isEmpty) return x.isEmpty ? -1 : 1; final c = x.compareTo(y); return c != 0 ? c : _urut(a) != _urut(b) ? _urut(a) - _urut(b) : a.judul.compareTo(b.judul); }); } return r;
}
int _urut(Acara a) => const {'liburan': 0, 'google': 1, 'danish': 1, 'rencana': 2, 'tugas': 3, 'dok': 4}[a.asal] ?? 5;
/// Keterangan jam satu acara pada tanggal [tgl], termasuk yang melewati tengah malam atau berhari-hari.
String kataJam(Acara a, String tgl) {
  if (a.penuh) return a.tglAkhir == a.tgl ? '' : 'Hari ke-${selisih(a.tgl, tgl) + 1} dari ${selisih(a.tgl, a.tglAkhir) + 1}'; final z = a.akhir.substring(11, 16);
  if (a.tglAkhir == a.tgl) return z == a.jam ? a.jam : '${a.jam} sampai $z'; return tgl == a.tgl ? 'Mulai ${a.jam}' : tgl == a.tglAkhir ? 'Sampai $z' : 'Seharian';
}

// ---------- Tugas ----------
/// Menandai selesai. Tugas yang berulang maju ke tanggal berikutnya dan meninggalkan satu jejak selesai.
Future<Future<void> Function()> selesaikanTugas(Doc t) async {
  if (t.b('selesai')) { await db.put({...t, 'selesai': false, 'beres': ''}); return () => db.put(t); }
  if (t.s('ulang').isEmpty || t.s('tgl').isEmpty) { await db.put({...t, 'selesai': true, 'beres': hariIni}); return () => db.put(t); }
  final hari = t.i('hari') > 0 ? t.i('hari') : int.parse(t.s('tgl').substring(8, 10)); var n = ulangBerikut(t.s('tgl'), t.s('ulang'), hari); while (n.compareTo(hariIni) < 0) { n = ulangBerikut(n, t.s('ulang'), hari); }
  final j = db.baru(); await db.putBanyak({t.s('id'): {...t, 'tgl': n, 'hari': hari}, j: {'k': 'tugas', 'judul': t['judul'], 'tgl': t['tgl'], 'jam': '', 'ulang': '', 'cat': t['cat'], 'selesai': true, 'beres': hariIni}}); return () async { await db.buang([j]); await db.put(t); };
}
({List<Doc> lewat, List<Doc> kini, List<Doc> nanti, List<Doc> bebas, List<Doc> selesai}) kelompokTugas([String? h]) {
  final k = h ?? hariIni, S = db.all('tugas'), B = [for (final t in S) if (!t.b('selesai')) t]..sort((a, b) { final c = (a.s('tgl') + a.s('jam')).compareTo(b.s('tgl') + b.s('jam')); return c != 0 ? c : a.s('id').compareTo(b.s('id')); });
  return (lewat: [for (final t in B) if (t.s('tgl').isNotEmpty && t.s('tgl').compareTo(k) < 0) t], kini: [for (final t in B) if (t['tgl'] == k) t], nanti: [for (final t in B) if (t.s('tgl').compareTo(k) > 0) t], bebas: [for (final t in B) if (t.s('tgl').isEmpty) t], selesai: [for (final t in S) if (t.b('selesai')) t]..sort((a, b) { final c = b.s('beres').compareTo(a.s('beres')); return c != 0 ? c : b.s('id').compareTo(a.s('id')); }));
}

// ---------- Pengingat ----------
/// Acara dan tugas yang tersimpan di Harikita. Acara di Google Calendar diingatkan aplikasi kalendernya sendiri, jadi tidak dobel.
Iterable<({DateTime w, String j, String i})> ingatAcara(DateTime kini) sync* {
  final h = ymd(kini), z = _geser(h, 60); DateTime pada(String t, String jam, [int kurang = 0]) { final d = tg(t); return DateTime(d.year, d.month, d.day, int.parse(jam.substring(0, 2)), int.parse(jam.substring(3, 5)) - kurang); }
  for (final a in db.all('acara')) { if (a.s('ingat').isEmpty) continue; final n = int.tryParse(a.s('ingat')) ?? 0, jam = a.s('jam'); for (final t in kemunculan(a, h, z).take(20)) { if (t.compareTo(h) < 0) continue; final w = jam.isEmpty ? pada(_geser(t, -1), '18:00') : pada(t, jam, n); if (w.isAfter(kini)) yield (w: w, j: a.s('judul'), i: [jam.isEmpty ? 'Besok, seharian' : n >= 1440 ? 'Besok pukul $jam' : n == 0 ? 'Sekarang, $jam' : 'Pukul $jam, $n menit lagi'.replaceAll('60 menit', '1 jam'), if (a.s('lokasi').isNotEmpty) a.s('lokasi')].join('. ')); } }
  for (final t in db.all('tugas')) { if (t.b('selesai') || t.s('tgl').isEmpty) continue; final w = pada(t.s('tgl'), t.s('jam').isEmpty ? '08:00' : t.s('jam')); if (w.isAfter(kini)) yield (w: w, j: t.s('judul'), i: t.s('jam').isEmpty ? 'Tugas hari ini' : 'Tugas pukul ${t['jam']}'); }
}
