import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart' show hariMaju;
import 'kunci.dart';
import 'kurs.dart' show tripKini;
import 'tema.dart';

/// Isi semua widget layar utama. Android menghitung sendiri sisa hari dan foto hari itu, jadi tetap benar walau Harikita tidak dibuka.
Map<String, Object?> isiWidget() {
  final ym = hariIni.substring(0, 7), kunci = Kunci.aktif; num k = 0; for (final t in db.all('tx')) { if (t['tipe'] != 'masuk' && t.s('tgl').startsWith(ym)) k += t.n('jml'); }
  final T = [for (final t in db.all('trip')) if (t.s('akhir').compareTo(hariIni) >= 0) t]..sort((a, b) => a.s('mulai').compareTo(b.s('mulai')));
  return {'teks': kunci ? 'Catat uang Anda' : '${blnPendek(ym)}: keluar ${rp(k)}', 'liburan': jsonEncode([for (final t in T.take(10)) {'id': t['id'], 'nama': t['nama'], 'mulai': t['mulai'], 'akhir': t['akhir']}]), 'foto': jsonEncode(_foto()), 'anggaran': jsonEncode(kunci ? {'kunci': true} : _anggaran(ym))};
}
/// Anggaran liburan yang sedang berjalan, atau batas belanja bulan ini.
Doc _anggaran(String ym) {
  final t = tripKini(); if (t != null && t.n('anggaran') > 0) { final k = db.all('tx').where((x) => x['trip'] == t['id'] && x['tipe'] != 'masuk').fold<num>(0, (a, x) => a + x.n('jml')), a = t.n('anggaran'); return {'judul': t['nama'], 'sisa': rp((a - k).abs()), 'lewat': k > a, 'dari': 'dari ${rp(a)}', 'f': (k / a).clamp(0, 1), 'sampai': t['akhir'], 'aksi': 'biaya:${t['id']}'}; }
  final B = cekBatas(db.docs['batas']?.m('isi') ?? {}, db.all('tx'), ym); if (B.isEmpty) return {}; num a = 0, k = 0; for (final b in B) { a += b.batas; k += b.pakai; }
  return {'judul': 'Batas belanja ${blnPendek(ym)}', 'sisa': rp((a - k).abs()), 'lewat': k > a, 'dari': 'dari ${rp(a)}', 'f': (k / a).clamp(0, 1), 'sampai': hariMaju('${geserBulan(ym, 1)}-01', -1), 'aksi': 'batas'};
}
/// Paling banyak 60 foto: favorit lebih dulu, tersebar merata, ditambah foto pada tanggal yang sama untuk dua minggu ke depan.
List<Doc> _foto() {
  final F = db.foto(), S = [for (final f in F) if (f.b('suka')) f], X = S.length >= 7 ? S : F, dekat = {for (var i = 0; i < 14; i++) hariMaju(hariIni, i).substring(5)}, r = <String, Doc>{};
  for (var i = 0; i < 40 && i < X.length; i++) { final f = X[X.length <= 40 ? i : i * X.length ~/ 40]; r[f.s('id')] = f; } for (final f in F.where((f) => dekat.contains(f.s('waktu').substring(5, 10)) && f.s('waktu').substring(0, 4) != hariIni.substring(0, 4)).take(20)) { r[f.s('id')] = f; }
  return [for (final f in r.values) {'id': f['id'], 'p': db.kecil(f).path, 'tgl': f.s('waktu').substring(0, 10), 't': [if (namaKota(f).isNotEmpty) namaKota(f), '${tglPendek(f.s('waktu').substring(0, 10))} ${f.s('waktu').substring(0, 4)}'].join(', ')}];
}

const _pilihan = [('catat', Icons.edit_note_rounded, Warnanya.merah, 'Catat cepat', 'Keluar, masuk, struk, dan suara'), ('liburan', Icons.luggage_outlined, Warnanya.emas, 'Hitung mundur liburan', 'Berapa hari lagi sampai berangkat'), ('foto', Icons.photo_library_outlined, Warnanya.biru, 'Foto kenangan', 'Satu foto liburan, berganti setiap hari'), ('anggaran', Icons.speed_outlined, Warnanya.merah, 'Sisa anggaran', 'Anggaran liburan atau batas belanja bulan ini')];
Future<void> pilihWidget(BuildContext c) async {
  final x = await lembar<String>(c, 'Widget layar utama', ket: Kunci.aktif ? 'Karena Harikita dikunci PIN, widget tidak menampilkan jumlah uang. Foto tetap terlihat.' : 'Terlihat tanpa membuka Harikita.', (c) => [const SizedBox(height: 16), Grup([for (final (k, i, w, j, t) in _pilihan) Baris(ikon: i, warna: w, judulnya: j, ket: t, onTap: () => Navigator.pop(c, k))])]);
  if (x != null && !await Asli.pasangWidget(x)) pesan('Tahan layar utama HP, pilih Widget, lalu cari Harikita.');
}
