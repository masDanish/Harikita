import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'bahasa.dart';
import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jadwal.dart';
import 'mutasi.dart';
import 'periksa.dart';
import 'tema.dart';
import 'uang.dart';

/// Membuka pendengar suara HP. Suaranya diolah aplikasi suara bawaan HP, Harikita hanya menerima tulisannya.
Future<List<String>> dengar(String ajakan) async { try { return [for (final x in await Asli.ucapkan(ajakan) ?? const <String>[]) if (x.trim().isNotEmpty) x.trim()]; } on PlatformException catch (e) { debugPrint('suara: $e'); pesan('HP ini belum punya pendengar suara. Pasang atau aktifkan aplikasi Google, lalu coba lagi.'); return const []; } on MissingPluginException { return const []; } }
Map<String, String> namaKeDompet() { final t = semuaDompet.where((d) => d['jenis'] == 'tunai').firstOrNull; return {if (t != null) ...{'Tunai': t.s('id'), 'Cash': t.s('id')}, for (final d in semuaDompet) d.s('nama'): d.s('id')}; }
Future<void> ucapkan(BuildContext c) async { final s = await dengar('Misalnya: makan siang 25 ribu pakai GoPay'); if (s.isNotEmpty && c.mounted) await dariUcapan(c, s); }

/// Kalimat dengan jumlah uang menjadi transaksi. [s] beberapa kemungkinan bacaan, yang paling mungkin lebih dulu. [ketik] kalimatnya diketik, jadi yang tanpa uang dan waktu menjadi tugas.
Future<void> dariUcapan(BuildContext c, List<String> s, {bool ketik = false}) async {
  var u = const <Ucapan>[], teks = s.first; for (final x in s) { final r = bacaUcapan(x, hariIni, dompet: namaKeDompet()); if (r.isNotEmpty) { u = r; teks = x; break; } }
  if (u.isEmpty && s.any(adaJadwal)) return isiAcara(c, kalimat: s.firstWhere(adaJadwal));
  if (u.isEmpty && ketik) return isiTugas(c, kalimat: teks);
  if (u.isEmpty) return pesan('Terdengar "$teks", tetapi tidak ada jumlah uangnya. Coba lagi, misalnya "bensin 50 ribu".');
  final hafal = db.docs['hafal']?.m('isi') ?? {}; String kat(Ucapan x) { final h = hafal[kunciKet(x.cat)]; return h is String && (x.tipe == 'masuk' ? kategoriMasuk : kategori.keys).contains(h) ? h : x.kat; }
  if (u.length == 1) { final x = u.first; return catat(c, awal: {'tipe': x.tipe, 'jml': x.jml, 'cat': x.cat, 'kat': kat(x), 'tgl': x.tgl, if (x.dompet.isNotEmpty) 'dompet': x.dompet}, terdengar: ketik ? null : teks); }
  await Navigator.push(c, MaterialPageRoute<int>(builder: (_) => HalamanPeriksa((_) => [for (final x in u) Calon(tgl: x.tgl, jam: x.tgl == hariIni ? iso(DateTime.now()).substring(11, 16) : '', tipe: x.tipe, jml: x.jml, ket: x.cat, kat: kat(x), dompet: x.dompet.isEmpty ? dompetBawaan : x.dompet, asal: 'suara')], judulnya: 'Periksa catatan', ket: '${ketik ? 'Dari' : 'Terdengar:'} "$teks"', hari: -1)));
}
