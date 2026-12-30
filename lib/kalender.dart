import 'dart:async';

import 'package:flutter/foundation.dart';

import 'agenda.dart';
import 'asli.dart';
import 'dokumen.dart';
import 'gudang.dart';
import 'hitung.dart';

typedef Kal = ({int id, String nama, String akun, bool google, int warna, bool tulis, bool utama, bool sinkron});
const _harian = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
const aturanUlang = {'hari': 'FREQ=DAILY', 'kerja': 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR', 'minggu': 'FREQ=WEEKLY', 'bulan': 'FREQ=MONTHLY', 'tahun': 'FREQ=YEARLY'};
/// Aturan pengulangan Google ke pilihan di formulir, 'lain' bila lebih rumit dari pilihan yang ada.
String ulangDari(String rrule, String tgl) {
  if (rrule.isEmpty) return ''; final m = {for (final x in rrule.toUpperCase().replaceFirst('RRULE:', '').split(';')) if (x.contains('=')) x.split('=')[0]: x.split('=')[1]};
  if ((m['INTERVAL'] ?? '1') != '1' || m.keys.any(const {'COUNT', 'UNTIL', 'BYSETPOS', 'BYWEEKNO', 'BYYEARDAY'}.contains)) return 'lain'; final d = tg(tgl), b = {...(m['BYDAY'] ?? '').split(',').where((x) => x.isNotEmpty)}, h = m['BYMONTHDAY'];
  return switch (m['FREQ']) { 'DAILY' => b.isEmpty ? 'hari' : 'lain', 'WEEKLY' => b.isEmpty || setEquals(b, {_harian[d.weekday - 1]}) ? 'minggu' : setEquals(b, {..._harian.take(5)}) ? 'kerja' : 'lain', 'MONTHLY' => b.isEmpty && (h == null || h == '${d.day}') ? 'bulan' : 'lain', 'YEARLY' => b.isEmpty && (h == null || h == '${d.day}') ? 'tahun' : 'lain', _ => 'lain' };
}
/// Menit pengingat untuk kalender HP. Acara seharian dihitung dari tengah malam, jadi diingatkan pukul 18.00 sehari sebelumnya.
int menitIngat(String ingat, bool penuh) => ingat.isEmpty ? -1 : penuh ? 360 : int.parse(ingat);
String ingatDari(int? menit, bool penuh) => menit == null || menit < 0 ? '' : penuh ? '1440' : '$menit';

/// Google Calendar lewat kalender di HP. Yang menyamakannya dengan Google adalah akun Google di HP, bukan Harikita.
class Kalender {
  static final keadaan = ValueNotifier<int>(0); static bool izin = false, galat = false, _siap = false; static List<Kal> daftar = const []; static List<Acara> isi = const []; static String _dari = '', _sampai = ''; static Timer? _t;
  static Doc get _d => db.lokal.m('kalender');
  static bool get aktif => izin && _d['aktif'] == true;
  static Future<void> setel(Doc x) async { await db.setelLokal({'kalender': {..._d, ...x}}); keadaan.value++; }
  static Set<int> get sembunyi => {for (final x in _d.l<num>('sembunyi')) x.toInt()};
  static List<Kal> get tampil => [for (final k in daftar) if (!sembunyi.contains(k.id)) k];
  static List<Kal> get bisaTulis => [for (final k in daftar) if (k.tulis) k];
  static Kal? dari(int id) => daftar.where((k) => k.id == id).firstOrNull;
  /// Kalender untuk acara baru: pilihan pengguna, atau kalender utama akun Google.
  static Kal? get utama { final b = bisaTulis; return b.where((k) => k.id == _d.i('utama')).firstOrNull ?? b.where((k) => k.google && k.utama).firstOrNull ?? b.where((k) => k.google).firstOrNull ?? b.firstOrNull; }
  static bool get kirim => aktif && _d['kirim'] == true;

  static Future<void> mulai() async { if (!_siap) { _siap = true; Asli.kabar['kalender']!.addListener(segarkan); db.addListener(_nanti); } izin = await Asli.izinKalender(); if (aktif) { await segarkan(); _nanti(); unawaited(Asli.sinkronKalender()); } }
  /// Meminta izin lalu membaca kalender. False bila tidak diizinkan.
  static Future<bool> hubungkan() async { izin = await Asli.izinKalender(minta: true); if (!izin) return false; await setel({'aktif': true}); await segarkan(); unawaited(Asli.sinkronKalender()); return true; }
  static Future<void> putuskan() async { await setel({'aktif': false}); isi = const []; keadaan.value++; }

  static Future<void> segarkan() async {
    if (!aktif) return; try { daftar = [for (final x in await Asli.kalender()) (id: (x['id']! as num).toInt(), nama: '${x['nama']}', akun: '${x['akun']}', google: x['google'] == true, warna: (x['warna'] as num? ?? 0).toInt() | 0xFF000000, tulis: x['tulis'] == true, utama: x['utama'] == true, sinkron: x['sinkron'] != false)]; galat = false; } catch (e) { debugPrint('kalender: $e'); galat = true; }
    final b = hariIni.substring(0, 7); await _ambil(_dari.isEmpty ? '${geserBulan(b, -1)}-01' : _dari, _sampai.isEmpty ? tglDiBulan(geserBulan(b, 3), 31) : _sampai);
  }
  /// Memastikan rentang ini sudah terbaca. Rentangnya melebar sambil bulan digeser.
  static Future<void> muat(String dari, String sampai) async { if (!aktif || _dari.isNotEmpty && _dari.compareTo(dari) <= 0 && _sampai.compareTo(sampai) >= 0) return; final jauh = _dari.isEmpty || selisih(_dari, dari).abs() > 500 || selisih(_sampai, sampai).abs() > 500; await _ambil(jauh || dari.compareTo(_dari) < 0 ? dari : _dari, jauh || sampai.compareTo(_sampai) > 0 ? sampai : _sampai); }
  static Future<void> _ambil(String dari, String sampai) async {
    _dari = dari; _sampai = sampai; try { final r = await Asli.acara(dari, sampai, [for (final k in tampil) k.id]); if (_dari != dari || _sampai != sampai) return; isi = [for (final x in r) if (_kunci('${x['ket']}').isEmpty) Acara(asal: 'google', id: '${x['id']}', begin: (x['begin']! as num).toInt(), kal: (x['kal']! as num).toInt(), judul: '${x['judul']}'.isEmpty ? 'Tanpa judul' : '${x['judul']}', mulai: '${x['mulai']}', akhir: '${x['akhir']}', lokasi: '${x['lokasi']}', ket: '${x['ket']}', warna: (x['warna'] as num? ?? 0).toInt() | 0xFF000000, ulang: '${x['ulang']}', ubah: x['ubah'] == true)]; galat = false; } catch (e) { debugPrint('acara: $e'); galat = true; } keadaan.value++;
  }

  static Map<String, Object?> _untukHp(Doc o, String ulang) { final penuh = o.s('jam').isEmpty, x = acaraDari({...o, if (!penuh && o.s('sampai').isEmpty) 'sampai': _sejam(o.s('jam'))}, o.s('tgl')); return {'judul': x.judul, 'lokasi': x.lokasi, 'ket': x.ket, 'penuh': penuh, 'mulai': x.mulai, 'akhir': x.akhir, 'ulang': ulang, 'ingat': menitIngat(o.s('ingat'), penuh)}; }
  static String _sejam(String j) { final m = int.parse(j.substring(0, 2)) * 60 + int.parse(j.substring(3, 5)) + 60; return '${p2(m ~/ 60 % 24)}:${p2(m % 60)}'; }
  /// Menyimpan isian formulir acara. [lama] acara Google yang diubah, [satu] hanya pada tanggal itu, [ingatTetap] pengingatnya tidak disentuh.
  static Future<void> simpan(Doc o, {Acara? lama, bool satu = false, int? kal, bool ingatTetap = false}) async {
    await Asli.simpanAcara({..._untukHp(o, aturanUlang[o['ulang']] ?? ''), if (o['ulang'] == 'lain' || satu) 'ulang': null, if (ingatTetap) 'ingat': null, 'kal': kal ?? lama?.kal, if (lama != null) ...{'id': int.parse(lama.id), 'begin': lama.begin, 'satu': satu}}); await segarkan(); unawaited(Asli.sinkronKalender());
  }
  static Future<void> hapus(Acara a, {bool satu = false}) async { await Asli.hapusAcara(int.parse(a.id), a.begin, satu); await segarkan(); unawaited(Asli.sinkronKalender()); }
  /// Memindahkan acara yang selama ini hanya ada di Harikita ke kalender [kal].
  static Future<int> pindahkan(int kal) async {
    var n = 0; for (final a in db.all('acara').toList()) {
      final id = await Asli.simpanAcara({..._untukHp(a, aturanUlang[a['ulang']] ?? ''), 'kal': kal});
      for (final t in a.l<String>('kecuali')) { final d = tg(t), j = a.s('jam'); try { await Asli.hapusAcara(id, (j.isEmpty ? DateTime.utc(d.year, d.month, d.day) : DateTime(d.year, d.month, d.day, int.parse(j.substring(0, 2)), int.parse(j.substring(3, 5)))).millisecondsSinceEpoch, true); } catch (e) { debugPrint('kecuali: $e'); } }
      await db.buang([a.s('id')]); n++;
    } await segarkan(); unawaited(Asli.sinkronKalender()); return n;
  }

  // ---------- Mengirim tagihan dan liburan ke Google Calendar ----------
  static const tandaKirim = 'Dibuat oleh Harikita #', tandaLama = 'Dibuat oleh Danish #'; static String _cap = ''; static bool _jalan = false;
  static String _kunci(String ket) => RegExp('(?:$tandaKirim|$tandaLama)([\\w-]+)').firstMatch(ket)?.group(1) ?? '';
  static Future<List<Map<Object?, Object?>>> _kiriman(int kal) async => [...await Asli.acaraBertanda(kal, tandaLama), ...await Asli.acaraBertanda(kal, tandaKirim)];
  static void _nanti() { if (!kirim) return; _t?.cancel(); _t = Timer(const Duration(seconds: 3), () => kirimkan()); }
  /// Yang semestinya ada di kalender: tanpa jumlah uang, karena kalender sering dibagi dengan orang lain.
  static Map<String, ({String judul, String mulai, String akhir, String lokasi})> semestinya([String? h]) {
    final kini = h ?? hariIni, z = tambahBulan(kini, 3), m = <String, ({String judul, String mulai, String akhir, String lokasi})>{}; void isi(String k, String j, String a, [String? b, String l = '']) => m[k] = (judul: j, mulai: a, akhir: b ?? a, lokasi: l);
    for (final b in db.all('bill')) { for (var ym = kini.substring(0, 7); ym.compareTo(z.substring(0, 7)) <= 0; ym = geserBulan(ym, 1)) { final d = tglDiBulan(ym, b.i('hari')); if (b.m('lunas')[ym] == null && d.compareTo(kini) >= 0 && d.compareTo(z) <= 0) isi('tagihan-${b['id']}-$ym', 'Bayar ${b['nama']}', d); } }
    for (final s in db.all('sub')) { var x = s; for (var n = 0; n < 40 && x.s('tgl').compareTo(z) <= 0; n++) { if (x.s('tgl').compareTo(kini) >= 0) isi('langganan-${s['id']}-${x['tgl']}', 'Bayar ${s['nama']}', x.s('tgl')); x = {...x, 'tgl': subBerikut(x)}; } }
    for (final t in db.all('trip')) { if (t.s('akhir').compareTo(kini) >= 0) isi('liburan-${t['id']}', t.s('nama'), t.s('mulai'), t.s('akhir'), t.s('tujuan')); }
    for (final d in db.all('dok')) { if (d.s('habis').compareTo(kini) >= 0) isi('dok-${d['id']}', jenisnya(d).sekali ? d.s('nama') : '${d['nama']} habis masa berlakunya', d.s('habis')); } return m;
  }
  static Future<void> kirimkan() async {
    final k = utama; if (!kirim || k == null || _jalan) return; final ingin = semestinya(), cap = '${k.id}$ingin'; if (cap == _cap) return; _jalan = true;
    try {
      final ada = <String, Map<Object?, Object?>>{for (final x in await _kiriman(k.id)) _kunci('${x['ket']}'): x}, sudah = {..._d.l<String>('sudah')}; var ubah = false;
      for (final MapEntry(key: n, value: v) in ingin.entries) {
        final x = ada[n]; if (x != null && x['judul'] == v.judul && x['mulai'] == v.mulai && x['akhir'] == v.akhir && '${x['lokasi']}' == v.lokasi) { sudah.add(n); continue; } if (x == null && sudah.contains(n)) continue; // dihapus sendiri di Google Calendar
        await Asli.simpanAcara({'judul': v.judul, 'lokasi': v.lokasi, 'ket': '$tandaKirim$n', 'penuh': true, 'mulai': v.mulai, 'akhir': v.akhir, 'kal': k.id, 'ulang': '', if (x == null) 'ingat': -1, if (x != null) ...{'id': x['id'], 'begin': 0}}); sudah.add(n); ubah = true;
      }
      for (final e in ada.entries) { if (!ingin.containsKey(e.key) && '${e.value['akhir']}'.compareTo(hariIni) >= 0) { await Asli.hapusAcara((e.value['id']! as num).toInt(), 0, false); sudah.remove(e.key); ubah = true; } }
      _cap = cap; await setel({'sudah': sudah.toList().reversed.take(600).toList().reversed.toList()}); if (ubah) unawaited(Asli.sinkronKalender());
    } catch (e) { debugPrint('kirim kalender: $e'); } finally { _jalan = false; }
  }
  /// Berhenti mengirim dan membersihkan kiriman yang belum lewat.
  static Future<void> berhentiKirim() async { final k = utama; await setel({'kirim': false, 'sudah': <String>[]}); _cap = ''; if (k == null) return; try { for (final x in await _kiriman(k.id)) { if ('${x['akhir']}'.compareTo(hariIni) >= 0) await Asli.hapusAcara((x['id']! as num).toInt(), 0, false); } unawaited(Asli.sinkronKalender()); } catch (e) { debugPrint('berhenti kirim: $e'); } }
}
