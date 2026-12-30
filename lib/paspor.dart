import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'cerita.dart' show Mosaik;
import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'liburan.dart';
import 'nama_tempat.dart';
import 'tema.dart';
import 'ukiran.dart';

const jumlahProvinsi = 38;
const kulitPaspor = [Color(0xFF2E0712), Color(0xFF6B1029)];
Paspor get pasporku => db.hitung('paspor$hariIni', () => paspor(db.foto(), db.all('trip'), db.kota, hariIni));
String jarakKm(double km) => km >= 1000 ? '${ribuan(km.round())} km' : '${km.round()} km';

/// Lambang mata angin di sampul paspor.
class Lambang extends CustomPainter {
  const Lambang(this.warna); final Color warna;
  @override
  void paint(Canvas c, Size z) {
    final o = z.center(Offset.zero), r = z.shortestSide / 2; roset(c, o, r, Paint()..color = warna.withValues(alpha: .7)..style = PaintingStyle.stroke..strokeWidth = .7, n: 16, k: 6, dalam: .62);
    for (var i = 0; i < 8; i++) { final a = i * pi / 4, p = i.isEven ? r * .56 : r * .36; for (final s in [-1, 1]) { c.drawPath(Path()..moveTo(o.dx, o.dy)..lineTo(o.dx + cos(a - pi / 2) * p, o.dy + sin(a - pi / 2) * p)..lineTo(o.dx + cos(a - pi / 2 + s * .4) * r * .15, o.dy + sin(a - pi / 2 + s * .4) * r * .15)..close(), Paint()..color = warna.withValues(alpha: s > 0 ? 1 : .55)); } }
  }
  @override
  bool shouldRepaint(Lambang o) => o.warna != warna;
}
/// Sampul paspor di halaman Liburan.
class KartuPaspor extends StatelessWidget {
  const KartuPaspor({super.key});
  @override
  Widget build(BuildContext context) {
    final p = pasporku, k = p.cap.length; return Tekan(label: 'Buka paspor perjalanan', onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HalamanPaspor())), child: LatarUkir(warna: kulitPaspor, garis: emas, kuat: .34, child: Row(children: [
      const SizedBox(width: 76, height: 76, child: CustomPaint(painter: Lambang(emas))), const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Paspor perjalanan', style: judul(22, emas)), const SizedBox(height: 6), Text(k == 0 ? 'Setiap kota yang Anda kunjungi mendapat cap.' : '$k cap kota, ${p.provinsi.length} dari $jumlahProvinsi provinsi${p.negara.length > 1 ? ', ${p.negara.length} negara' : ''}', style: const TextStyle(color: Color(0xFFF7E7D2), height: 1.4))])), const SizedBox(width: 8), const Icon(Icons.chevron_right_rounded, color: emas),
    ])));
  }
}
class HalamanPaspor extends StatelessWidget {
  const HalamanPaspor({super.key});
  void _buka(BuildContext c, CapPaspor k) { final F = [for (final f in db.foto()) if (f['kota'] == k.kota) f]; lembar<void>(c, k.kota, ket: [if (k.wilayah.isNotEmpty) k.wilayah, if (k.negara.isNotEmpty && k.negara != k.wilayah) k.negara, k.pertama == k.akhir ? tglP(k.pertama) : '${tglP(k.pertama)} sampai ${tglP(k.akhir)}'].join(', '), (c) => [Center(child: CapKota(k.kota, k.negara.toUpperCase(), bulanCap(k.pertama), sisi: 200)), const SizedBox(height: 16), Mosaik(F, tinggi: 220), const SizedBox(height: 12), Text('${ribuan(F.length)} foto${k.kali > 1 ? ' dari ${k.kali} kunjungan' : ''}', style: TextStyle(color: c.w.redup)), const SizedBox(height: 16), Tombol('Ganti nama di cap ini', () async { if (await gantiNamaKota(c, k.kota) && c.mounted) Navigator.pop(c); }, gaya: Gaya.lembut, ikon: Icons.edit_location_alt_outlined, penuh: true)]); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final p = pasporku, w = context.w, semua = {for (final k in db.kota) if (k.negara == 'Indonesia') k.wilayah}.toList()..sort(), belum = [for (final x in semua) if (!p.provinsi.contains(x)) x], F = db.foto().where(adaTitik).toList();
    return Scaffold(appBar: AppBar(title: const Text('Paspor perjalanan'), actions: [IconButton(tooltip: 'Ganti nama tempat', onPressed: () => bukaNamaTempat(context), icon: const Icon(Icons.edit_location_alt_outlined)), const SizedBox(width: 8)]), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Muncul(LatarUkir(warna: kulitPaspor, garis: emas, kuat: .4, padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20), child: Column(children: [const SizedBox(width: 128, height: 128, child: CustomPaint(painter: Lambang(emas))), const SizedBox(height: 16), Text('Paspor perjalanan', textAlign: TextAlign.center, style: judul(28, emas)), const SizedBox(height: 4), Text(p.trip == 0 ? 'Belum ada liburan' : '${p.trip} liburan sejak ${(db.all('trip').map((t) => t.s('mulai')).toList()..sort()).first.substring(0, 4)}', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF7E7D2)))]))),
      const SizedBox(height: 24), DeretAngka(besar: true, [('${p.cap.length}', 'kota'), ('${p.hari}', 'hari liburan'), (p.km < 1 ? '0' : ribuan(p.km.round()), 'km antar foto')]),
      const SizedBox(height: 20), DeretAngka(besar: true, [('${p.provinsi.length}', 'provinsi'), ('${p.negara.length}', 'negara'), (ribuan(p.foto), 'foto')]),
      const Kepala('Cap kota', kecil: true),
      if (p.cap.isEmpty) Kosong('Belum ada cap', 'Tambahkan foto liburan yang menyimpan lokasi. Harikita membuatkan cap untuk setiap kotanya.', ikon: Icons.approval_outlined)
      else Container(width: double.infinity, clipBehavior: Clip.antiAlias, decoration: hiasKartu(context, warna: w.g ? const Color(0xFF1F1A1B) : const Color(0xFFFFFDF8)), child: CustomPaint(painter: Guilloche(warna: w.g ? emas : const Color(0xFF9A6B1E), kuat: .1), child: Padding(padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8), child: LayoutBuilder(builder: (_, b) { final n = max(2, (b.maxWidth / 150).floor()), s = b.maxWidth / n; return Wrap(children: [for (final (i, k) in p.cap.indexed) Hentak(ke: i, Transform.translate(offset: Offset(((acakTetap(k.kota) ~/ 3) % 11 - 5).toDouble(), ((acakTetap(k.kota) ~/ 5) % 13 - 6).toDouble()), child: GestureDetector(onTap: () => _buka(context, k), child: SizedBox(width: s, height: s * .94, child: Center(child: CapKota(k.kota, (k.negara.isEmpty ? 'Harikita' : k.negara).toUpperCase(), bulanCap(k.pertama), sisi: s * .94)))))) ]); })))),
      Kepala('Provinsi', kecil: true, aksi: Text('${p.provinsi.length} dari $jumlahProvinsi', style: TextStyle(color: w.redup))), Batang(p.provinsi.length / jumlahProvinsi), const SizedBox(height: 16),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final x in p.provinsi) Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: w.lembut, borderRadius: BorderRadius.circular(10)), child: Text(x, style: tebal.copyWith(fontSize: 14, color: w.aksen)))]),
      Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(tilePadding: EdgeInsets.zero, childrenPadding: EdgeInsets.zero, iconColor: w.redup, collapsedIconColor: w.redup, title: Text('${belum.length} provinsi menunggu', style: tebal.copyWith(color: w.ink)), children: [Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(belum.join(', '), style: TextStyle(height: 1.6, color: w.redup))))])),
      if (F.isNotEmpty) ...[const Kepala('Jejak di peta', kecil: true), PetaMini(F, 'Jejak perjalanan')],
    ]));
  });
}
