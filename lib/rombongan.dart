import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'dompet.dart' show txBaru;
import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'tema.dart';

/// Daftar nama dari satu baris berkoma, tanpa nama kembar.
List<String> pecahNama(String s) { final ada = <String>{}; return [for (final x in s.split(RegExp('[,;\n]'))) if (x.trim().isNotEmpty && ada.add(x.trim().toLowerCase())) x.trim()]; }
Future<void> aturRombongan(BuildContext c, Doc t) async {
  final lama = t.l<String>('orang'), o = await isian(c, 'Siapa saja yang ikut?', [const F('org', 'Nama', wajib: true, h: 'Pisahkan dengan koma. Tulis nama Anda paling depan.')], nilai: {'org': lama.isEmpty ? 'Saya, ' : lama.join(', ')}, hapus: lama.isNotEmpty, cek: (o) { final b = pecahNama(o.s('org')); if (b.length < 2) return 'Tulis minimal dua orang.'; final hilang = [for (final (i, x) in lama.indexed) if (!b.any((y) => y.toLowerCase() == x.toLowerCase()) && t.ld('urunan').any((u) => u.i('bayar') == i || u.l<int>('oleh').contains(i))) x]; return hilang.isEmpty || b.length == lama.length ? null : '${hilang.join(' dan ')} masih ada di catatan. Hapus catatannya dulu.'; });
  if (o == null) return; if (o['__hapus'] == true) { await db.put({...t}..remove('orang')..remove('urunan')); pesan('Patungan rombongan dihapus', urung: () => db.put(t)); return; }
  final b = pecahNama(o.s('org')); // nama yang hanya diperbaiki ejaannya tetap memakai urutan lama
  int ke(int i) { final n = b.indexWhere((y) => y.toLowerCase() == lama[i].toLowerCase()); return n >= 0 ? n : b.length == lama.length ? i : 0; } final d = db.get(t.s('id')); if (d == null) return;
  await db.put({...d, 'orang': b, 'urunan': [for (final u in d.ld('urunan')) {...u, 'bayar': ke(u.i('bayar')), 'oleh': u.l<int>('oleh').isEmpty ? <int>[] : ({for (final i in u.l<int>('oleh')) ke(i)}.toList()..sort())}]});
}
Future<void> ubahUrunan(BuildContext c, Doc t, [Doc? u]) async {
  final org = t.l<String>('orang'); var oleh = u == null || u.l<int>('oleh').isEmpty ? {for (var i = 0; i < org.length; i++) i} : u.l<int>('oleh').toSet();
  final o = await isian(c, u == null ? 'Pengeluaran bersama' : 'Ubah pengeluaran', [const F('nama', 'Untuk apa', wajib: true, saran: ['Hotel', 'Sewa mobil', 'Bensin', 'Makan bersama', 'Tiket masuk', 'Kapal']), const F('jml', 'Jumlah', t: T.uang, wajib: true), F('siapa', 'Dibayar dulu oleh', t: T.pilih, o: {for (final (i, x) in org.indexed) '$i': x}), F('tgl', 'Tanggal', t: T.tanggal, wajib: true, def: hariIni.compareTo(t.s('mulai')) < 0 || hariIni.compareTo(t.s('akhir')) > 0 ? t['mulai'] : hariIni), if (u == null) const F('catat', 'Catat juga di transaksi saya?', t: T.pilih, o: {'': 'Tidak', 'bagian': 'Ya, bagian saya saja', 'semua': 'Ya, seluruhnya'})], nilai: u == null ? null : {...u, 'siapa': '${u.i('bayar')}'}, hapus: u != null, cek: (_) => oleh.isEmpty ? 'Pilih minimal satu orang.' : null,
    atas: (_) => StatefulBuilder(builder: (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Dibagi untuk', style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final (i, x) in org.indexed) Cip(x, () => set(() => oleh.contains(i) ? oleh.remove(i) : oleh.add(i)), aktif: oleh.contains(i))])])));
  if (o == null) return; final d = db.get(t.s('id')); if (d == null) return; final lain = [for (final x in d.ld('urunan')) if (x['id'] != u?['id']) x];
  if (o['__hapus'] == true) { await db.put({...d, 'urunan': lain}); pesan('${u!['nama']} dihapus', urung: () => db.put(d)); return; }
  final baru = {'id': u?['id'] ?? db.baru(), 'nama': o['nama'], 'jml': o['jml'], 'bayar': int.parse(o.s('siapa')), 'oleh': oleh.length == org.length ? <int>[] : (oleh.toList()..sort()), 'tgl': o['tgl']};
  await db.put({...d, 'urunan': [...lain, baru]..sort((a, b) => a.s('tgl').compareTo(b.s('tgl')))});
  final bagianku = -saldoRombongan(org.length, [{...baru, 'bayar': 0}])[0] + o.n('jml'), n = o['catat'] == 'semua' ? o.n('jml') : o['catat'] == 'bagian' ? bagianku : 0; if (n > 0) await db.put({...txBaru('keluar', n, 'Liburan', o.s('nama')), 'trip': t['id'], 'tgl': o['tgl'], if (o['tgl'] != hariIni) 'w': ''});
}
/// Mencatat hasil patungan ke daftar utang-piutang. Catatan lama dari liburan ini yang belum dicicil diganti.
Future<void> catatUtang(Doc t) async {
  final org = t.l<String>('orang'), P = penyelesaian(saldoRombongan(org.length, t.ld('urunan'))), lama = [for (final u in db.all('debt')) if (u['trip'] == t['id'] && u.n('bayar') == 0) u], baru = {for (final (i, x) in P.indexed) if (x.dari == 0 || x.ke == 0) '${db.baru()}$i': <String, dynamic>{'k': 'debt', 'arah': x.ke == 0 ? 'dia' : 'saya', 'orang': org[x.ke == 0 ? x.dari : x.ke], 'jml': x.jml, 'bayar': 0, 'tgl': hariIni, 'tempo': '', 'cat': t['nama'], 'trip': t['id']}};
  if (baru.isEmpty) return pesan('Anda sudah impas, tidak ada yang perlu dicatat.'); await db.buang([for (final u in lama) u.s('id')]); await db.putBanyak(baru); pesan('Masuk ke daftar utang-piutang', urung: () async { await db.buang(baru.keys); await db.putBanyak({for (final u in lama) u.s('id'): u}); });
}
String teksPatungan(Doc t) { final org = t.l<String>('orang'), U = t.ld('urunan'), P = penyelesaian(saldoRombongan(org.length, U)); return '*Patungan ${t['nama']}*\nTotal ${rp(U.fold<num>(0, (a, u) => a + u.n('jml')))}\n\n${P.isEmpty ? 'Semua sudah impas.' : [for (final x in P) '- ${org[x.dari]} bayar ke ${org[x.ke]} ${rp(x.jml)}'].join('\n')}\n\nRinciannya:\n${[for (final u in U) '- ${u['nama']} ${rp(u.n('jml'))}, dibayar ${org[u.i('bayar').clamp(0, org.length - 1)]}${u.l<int>('oleh').isEmpty ? '' : ', untuk ${u.l<int>('oleh').map((i) => org[i]).join(', ')}'}'].join('\n')}'; }

/// Patungan selama liburan: siapa membayar apa, dan siapa harus membayar ke siapa.
List<Widget> bagianRombongan(BuildContext c, Doc t) {
  final org = t.l<String>('orang'), U = t.ld('urunan'), w = c.w;
  if (org.length < 2) return [const Kepala('Patungan rombongan', kecil: true), Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Pergi bareng teman atau keluarga?', style: judul(18, w.ink)), const SizedBox(height: 6), Text('Catat siapa membayar apa selama liburan. Harikita menghitung siapa harus membayar ke siapa.', style: TextStyle(height: 1.45, color: w.redup)), const SizedBox(height: 16), Tombol('Atur rombongan', () => aturRombongan(c, t), gaya: Gaya.lembut, ikon: Icons.group_add_outlined)]))];
  final P = penyelesaian(saldoRombongan(org.length, U));
  return [Kepala('Patungan rombongan', kecil: true, aksi: Tautan('${org.length} orang', () => aturRombongan(c, t))),
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (U.isEmpty) Text('Belum ada pengeluaran bersama. Catat setiap kali ada yang membayar untuk rombongan.', style: TextStyle(height: 1.45, color: w.redup)) else if (P.isEmpty) Row(children: [Icon(Icons.check_circle_outline, color: w.biru), const SizedBox(width: 10), const Expanded(child: Text('Semua sudah impas', style: tebal))]) else for (final x in P) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: org[x.dari], style: tebal), const TextSpan(text: ' bayar ke '), TextSpan(text: org[x.ke], style: tebal)]), style: const TextStyle(height: 1.35))), const SizedBox(width: 12), Text(rp(x.jml), style: judul(17, x.ke == 0 ? w.biru : x.dari == 0 ? w.aksen : w.ink))])),
      const SizedBox(height: 16), Wrap(spacing: 8, runSpacing: 8, children: [Tombol('Tambah', () => ubahUrunan(c, t), ikon: Icons.add), if (U.isNotEmpty) Tombol('Kirim', () => SharePlus.instance.share(ShareParams(text: teksPatungan(t))), gaya: Gaya.lembut, ikon: Icons.ios_share), if (P.any((x) => x.dari == 0 || x.ke == 0)) Tombol('Catat utang', () => catatUtang(t), gaya: Gaya.lembut)]),
    ])),
    if (U.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Grup([for (final u in U.reversed) Baris(judulnya: u.s('nama'), ket: '${org[u.i('bayar').clamp(0, org.length - 1)]} membayar, ${u.l<int>('oleh').isEmpty ? 'untuk semua' : 'untuk ${u.l<int>('oleh').map((i) => org[i]).join(', ')}'}', jumlah: rp(u.n('jml')), onTap: () => ubahUrunan(c, t, u))])),
  ];
}
