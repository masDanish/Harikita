import 'package:material_ui/material_ui.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'liburan.dart';
import 'lukisan.dart';
import 'tema.dart';
import 'uang.dart' show nabung;
import 'ukiran.dart' show acakTetap;

const _saranImpian = ['Labuan Bajo', 'Raja Ampat', 'Yogyakarta', 'Danau Toba', 'Bromo', 'Tokyo', 'Istanbul', 'Seoul'];
List<Doc> get semuaImpian => db.hitung('impian', () => [...db.all('impian')]..sort((a, b) => a.s('tgl').isEmpty != b.s('tgl').isEmpty ? (a.s('tgl').isEmpty ? 1 : -1) : a.s('tgl').compareTo(b.s('tgl'))));
Suasana suasanaUntuk(String s) => Suasana.values[acakTetap(s) ~/ 3 % 4];

Future<void> ubahImpian(BuildContext c, {Doc? lama, String tujuan = ''}) async {
  final g = db.get(lama?.s('goal')), o = await isian(c, lama == null ? 'Tujuan impian' : 'Ubah impian', [F('tujuan', 'Mau ke mana?', wajib: true, saran: [for (final k in db.kota) k.nama]), const F('biaya', 'Perkiraan biaya', t: T.uang), const F('tgl', 'Ingin berangkat (opsional)', t: T.tanggal), if (g == null) const F('tabung', 'Buat target tabungan?', t: T.pilih, o: {'ya': 'Ya, sebesar perkiraan biaya', 'tidak': 'Tidak'}), const F('ket', 'Yang ingin dilakukan di sana', t: T.area)], nilai: lama ?? (tujuan.isEmpty ? null : {'tujuan': tujuan}), hapus: lama != null);
  if (o == null) return; if (o['__hapus'] == true) { await db.buang([lama!.s('id')]); pesan('${lama['tujuan']} dihapus', urung: () => db.put(lama)); return; }
  final tabung = o.remove('tabung') == 'ya', id = lama?.s('id') ?? db.baru(); var goal = lama?.s('goal') ?? '';
  if (g != null) { await db.put({...g, 'target': o.n('biaya') > 0 ? o['biaya'] : g['target'], 'tenggat': o['tgl']}); } else if (tabung && o.n('biaya') > 0) { goal = await db.put({'k': 'goal', 'nama': 'Liburan ${o['tujuan']}', 'target': o['biaya'], 'kini': 0, 'tenggat': o['tgl']}); }
  await db.put({...?lama, ...o, 'goal': goal, 'k': 'impian'}, id); if (lama == null) pesan('${o['tujuan']} masuk daftar impian');
}
/// Impian yang jadi berangkat: menjadi liburan sungguhan, tabungannya tetap ada.
Future<void> jadikanLiburan(BuildContext c, Doc d) async {
  final m = d.s('tgl').isEmpty || d.s('tgl').compareTo(hariIni) < 0 ? hariIni : d.s('tgl'), id = await ubahTrip(c, null, const [], {'nama': 'Liburan ${d['tujuan']}', 'tujuan': d['tujuan'], 'mulai': m, 'akhir': m, 'anggaran': d['biaya'], if (d.s('goal').isNotEmpty) 'goal': d['goal']}); if (id != null) await db.buang([d.s('id')]);
}
void bukaImpian(BuildContext c, String id) => showModalBottomSheet<void>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (s) => ListenableBuilder(listenable: db, builder: (s, _) {
  final d = db.get(id), w = s.w; if (d == null) return const SizedBox(height: 40); final g = db.get(d.s('goal')), f = g == null ? 0.0 : bagian(g.n('kini'), g.n('target')), sisa = g == null ? 0 : g.n('target') - g.n('kini');
  return SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(d.s('tujuan'), style: judul(28, w.ink))), IconButton(tooltip: 'Ubah impian', onPressed: () { Navigator.pop(s); ubahImpian(c, lama: d); }, icon: const Icon(Icons.edit_outlined, size: 22))]),
    if (d.s('tgl').isNotEmpty) Text(hariKe(d.s('tgl')) >= 0 ? '${tglP(d.s('tgl'))}, ${kapan(d.s('tgl'))}' : tglP(d.s('tgl')), style: TextStyle(color: w.redup)), if (d.s('ket').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(d.s('ket'), style: const TextStyle(height: 1.5))),
    const SizedBox(height: 16), if (g != null) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Tabungan'), AngkaNaik(g.n('kini'), judul(32, w.ink)), const SizedBox(height: 8), Batang(f, biru: true), const SizedBox(height: 8), Text(sisa <= 0 ? 'Sudah cukup untuk berangkat' : 'Kurang ${rp(sisa)} dari ${rp(g.n('target'))}', style: TextStyle(fontSize: 14, color: w.redup)), const SizedBox(height: 12), Tombol('Isi tabungan', () => nabung(s, g), gaya: Gaya.lembut)])) else if (d.n('biaya') > 0) Text('Perkiraan biaya ${rp(d.n('biaya'))}', style: tebal),
    const SizedBox(height: 16), Tombol('Jadikan liburan', () { Navigator.pop(s); jadikanLiburan(c, d); }, ikon: Icons.luggage_outlined, penuh: true),
  ])));
}));
class KartuImpian extends StatelessWidget {
  const KartuImpian(this.d, {super.key}); final Doc d;
  @override
  Widget build(BuildContext context) {
    final g = db.docs[d['goal']], f = g == null ? 0.0 : bagian(g.n('kini'), g.n('target')); return Tekan(label: 'Impian ${d['tujuan']}', onTap: () => bukaImpian(context, d.s('id')), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(width: 216, child: Stack(fit: StackFit.expand, children: [Lukisan(gerak: false, suasana: suasanaUntuk(d.s('tujuan'))), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x332A0713), Color(0xB32A0713)]))), Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Spacer(), Text(d.s('tujuan'), maxLines: 2, overflow: TextOverflow.ellipsis, style: judul(22, Colors.white)), const SizedBox(height: 8), if (g != null) ...[Batang(f, warna: emas, jalur: const Color(0x40FFFFFF), tebalnya: 6), const SizedBox(height: 6)], Text(g != null ? 'Terkumpul ${(f * 100).floor()}%' : d.n('biaya') > 0 ? 'Sekitar ${rp(d.n('biaya'))}' : d.s('tgl').isEmpty ? 'Suatu hari nanti' : tglP(d.s('tgl')), maxLines: 1, style: const TextStyle(fontSize: 14, color: Colors.white))]))]))));
  }
}
/// Bagian Impian di halaman Liburan.
List<Widget> bagianImpian(BuildContext c) {
  final L = semuaImpian, skala = MediaQuery.textScalerOf(c).scale(1).clamp(1.0, 1.6), ada = {for (final d in L) d.s('tujuan').toLowerCase()};
  return [Kepala('Tujuan impian', kecil: true, aksi: L.isEmpty ? null : Tautan('Tambah', () => ubahImpian(c))),
    if (L.isEmpty) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Ke mana Anda ingin pergi?', style: judul(20, c.w.ink)), const SizedBox(height: 6), Text('Simpan tujuannya, tabung sedikit demi sedikit, lalu jadikan liburan sungguhan.', style: TextStyle(height: 1.45, color: c.w.redup)), const SizedBox(height: 16), Wrap(spacing: 8, runSpacing: 8, children: [for (final s in _saranImpian.take(5)) Cip(s, () => ubahImpian(c, tujuan: s)), Cip('Tempat lain', () => ubahImpian(c), ikon: Icons.add)])]))
    else SizedBox(height: 148 * skala, child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: L.length, separatorBuilder: (_, _) => const SizedBox(width: 12), itemBuilder: (_, i) => Muncul(ke: i, KartuImpian(L[i])))),
    if (L.length == 1) Padding(padding: const EdgeInsets.only(top: 12), child: SizedBox(height: 40, child: ListView(scrollDirection: Axis.horizontal, children: [for (final s in _saranImpian) if (!ada.contains(s.toLowerCase())) Padding(padding: const EdgeInsets.only(right: 8), child: Cip(s, () => ubahImpian(c, tujuan: s), ikon: Icons.add))])))];
}
