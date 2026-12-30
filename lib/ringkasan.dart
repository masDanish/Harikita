import 'package:material_ui/material_ui.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'saldo.dart';
import 'tema.dart';
import 'uang.dart';
import 'ukiran.dart';

/// Bulan yang dibuka di tab Ringkasan, null berarti bulan ini.
final bulanRingkas = ValueNotifier<String?>(null);
Ringkasan ringkasan(String ym) => db.hitung('ringkas$ym$hariIni', () => ringkas(ym, db.all('tx'), hariIni));
void lihatRingkasan(void Function(int, [String?]) pindah, String ym) { bulanRingkas.value = ym; db.setelLokal({'ringkasLihat': ym}); pindah(1, 'ringkasan'); }
/// Ajakan di beranda selama minggu pertama, sampai ringkasannya dibuka.
Widget? panelRingkasan(BuildContext c, void Function(int, [String?]) pindah) {
  final ym = geserBulan(hariIni.substring(0, 7), -1); if (int.parse(hariIni.substring(8, 10)) > 7 || db.lokal['ringkasLihat'] == ym) return null; final r = ringkasan(ym); if (r.jumlahTx < 3) return null;
  return Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Ringkasan ${namaBulan(ym)}', style: judul(20, c.w.ink)), const SizedBox(height: 6), Text(kesimpulan(r)), const SizedBox(height: 12), Wrap(spacing: 10, runSpacing: 10, children: [Tombol('Lihat', () => lihatRingkasan(pindah, ym)), Tombol('Nanti saja', () => db.setelLokal({'ringkasLihat': ym}), gaya: Gaya.lembut)])]));
}
String _persen(num kini, num lalu) { if (lalu <= 0) return ''; final p = ((kini - lalu) / lalu * 100).round(); return p == 0 ? 'sama' : p > 0 ? 'naik $p%' : 'turun ${-p}%'; }

class TabRingkasan extends StatefulWidget { const TabRingkasan({super.key}); @override State<TabRingkasan> createState() => _TabRingkasanState(); }
class _TabRingkasanState extends State<TabRingkasan> {
  bool semua = false;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: bulanRingkas, builder: (context, b, _) {
    final kini = hariIni.substring(0, 7), ym = b ?? kini, r = ringkasan(ym), lalu = geserBulan(ym, -1), w = context.w, nl = namaBulan(lalu).split(' ').first, n = namaBulan(ym).split(' ').first, limit = cekBatas(db.docs['batas']?.m('isi') ?? {}, [for (final t in db.tx) if (t.s('tgl').startsWith(ym)) t], ym);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GantiBulan(ym, (x) => bulanRingkas.value = x, maks: kini),
      Muncul(key: ValueKey(ym), LatarUkir(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(kesimpulan(r), style: judul(26, Colors.white)), if (r.jumlahTx > 0) ...[const SizedBox(height: 10), Text(r.berjalan && r.adaLalu ? 'Sampai tanggal ${r.sampaiHari}, dibanding tanggal yang sama di $nl' : '${r.jumlahTx} catatan', style: const TextStyle(color: Colors.white, height: 1.35))]]))),
      if (r.jumlahTx > 0) ...[
        const SizedBox(height: 16), Panel(child: Column(children: [Kv('Masuk', rp(r.masuk), warna: w.biru), Kv('Keluar', rp(r.keluar)), Divider(color: w.garis), Kv(r.sisa < 0 ? 'Kurang' : 'Sisa', rp(r.sisa.abs()), besar: true, warna: r.sisa < 0 ? w.aksen : null), Kv('Rata-rata keluar per hari', rp(r.perHari.round()))])),
        if (r.kat.isNotEmpty) ...[Kepala('Ke mana uangnya', kecil: true, aksi: limit.isEmpty ? Tautan('Atur batas', () => aturBatas(context)) : null), BatangBanding(r.kat, n, nl, adaLalu: r.adaLalu, semua: semua), if (r.kat.length > BatangBanding.banyak) TextButton(onPressed: () => setState(() => semua = !semua), child: Text(semua ? 'Tampilkan yang terbesar saja' : 'Tampilkan ${r.kat.length - BatangBanding.banyak} lainnya', style: tebal.copyWith(color: w.aksen)))],
        if (limit.isNotEmpty) ...[Kepala('Batas belanja', kecil: true, aksi: Tautan('Atur', () => aturBatas(context))), Panel(child: Column(children: [for (final (n, b) in limit.indexed) Tekan(onTap: () => aturBatas(context, b.kat), child: Padding(padding: EdgeInsets.only(top: n > 0 ? 16 : 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(b.kat, style: tebal)), Text(rp(b.pakai), style: judul(16, w.ink))]), const SizedBox(height: 8), Batang(b.f.clamp(0, 1).toDouble(), biru: b.f < .8), const SizedBox(height: 6), Text(kataBatas(b.pakai, b.batas), style: TextStyle(fontSize: 14, color: b.f >= .8 ? w.aksen : w.redup, fontWeight: b.f > 1 ? FontWeight.w600 : null))])))]))],
        if (r.besar.isNotEmpty) ...[const Kepala('Pengeluaran terbesar', kecil: true), Grup([for (final t in r.besar) barisTx(context, t)])],
        const Kepala('Enam bulan', kecil: true), Panel(child: EnamBulan(db.tx, ym)),
      ] else Padding(padding: const EdgeInsets.only(top: 18), child: Text('Catat pengeluaran atau impor mutasi bank, lalu lihat ringkasannya di sini.', style: TextStyle(color: w.redup))),
    ]);
  });
}
/// Batang mendatar: bulan ini di atas, bulan sebelumnya di bawahnya sebagai pembanding.
class BatangBanding extends StatelessWidget {
  const BatangBanding(this.kat, this.kini, this.lalu, {super.key, this.adaLalu = true, this.semua = false}); final List<Banding> kat; final String kini, lalu; final bool adaLalu, semua; static const banyak = 6;
  static Color warnaLalu(Warna w) => w.g ? const Color(0xFF7C5864) : const Color(0xFFD3A9B6);
  @override
  Widget build(BuildContext context) {
    final w = context.w, L = [...kat]..sort((a, b) => b.kini != a.kini ? b.kini.compareTo(a.kini) : b.lalu.compareTo(a.lalu)), maks = L.fold<num>(1, (a, x) => [a, x.kini, x.lalu].reduce((p, q) => p > q ? p : q)), utama = w.g ? const Color(0xFFE8557A) : merah;
    Widget kunci(String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 7), Text(t, style: const TextStyle(fontSize: 14))]);
    Widget batang(num n, Color c, double t) => LayoutBuilder(builder: (_, b) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: n <= 0 ? 0 : (n / maks * b.maxWidth).clamp(3, b.maxWidth).toDouble()), duration: Duration(milliseconds: context.tenang ? 0 : 700), curve: Curves.easeOutQuart, builder: (_, x, _) => Container(width: x, height: t, decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.horizontal(right: Radius.circular(4))))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (adaLalu) Padding(padding: const EdgeInsets.only(bottom: 10), child: Wrap(spacing: 18, runSpacing: 6, children: [kunci(kini, utama), kunci(lalu, warnaLalu(w))])),
      for (final x in semua ? L : L.take(banyak)) MergeSemantics(child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Text(x.kat)), const SizedBox(width: 10), Text(rp(x.kini), style: judul(16, w.ink))]), const SizedBox(height: 6), batang(x.kini, utama, 12), if (adaLalu) ...[const SizedBox(height: 2), batang(x.lalu, warnaLalu(w), 7), const SizedBox(height: 4), Text(x.lalu <= 0 ? 'Tidak ada di $lalu' : [_persen(x.kini, x.lalu), '$lalu ${rp(x.lalu)}'].join(', '), style: TextStyle(fontSize: 13, color: w.redup))],
      ]))),
    ]);
  }
}
/// Uang masuk dan keluar selama enam bulan, bersebelahan.
class EnamBulan extends StatelessWidget {
  const EnamBulan(this.tx, this.ym, {super.key}); final List<Doc> tx; final String ym;
  @override
  Widget build(BuildContext context) {
    final d = [for (var i = -5; i <= 0; i++) () { final b = geserBulan(ym, i); num m = 0, k = 0; for (final t in tx) { if (!t.s('tgl').startsWith(b)) continue; if (t['tipe'] == 'masuk') { m += t.n('jml'); } else { k += t.n('jml'); } } return (b, m, k); }()], mx = d.fold<num>(1, (a, x) => [a, x.$2, x.$3].reduce((p, q) => p > q ? p : q));
    Widget bar(num v, Color c) => Expanded(child: Align(alignment: Alignment.bottomCenter, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: v / mx), duration: Duration(milliseconds: context.tenang ? 0 : 900), curve: kurva, builder: (_, x, _) => FractionallySizedBox(heightFactor: x.clamp(.012, 1), child: Container(margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))))))));
    Widget kunci(String t, Color c) => Row(children: [Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 6), Text(t, style: const TextStyle(fontSize: 14))]);
    return Column(children: [SizedBox(height: 170, child: Row(children: [for (final x in d) Expanded(child: Semantics(label: '${namaBulan(x.$1)}, masuk ${rp(x.$2)}, keluar ${rp(x.$3)}', child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Column(children: [Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [bar(x.$2, context.w.batangBiru), bar(x.$3, context.w.utama)])), const SizedBox(height: 6), Text(blnPendek(x.$1), style: const TextStyle(fontSize: 13))]))))])), const SizedBox(height: 8), Row(children: [kunci('Masuk', context.w.batangBiru), const SizedBox(width: 16), kunci('Keluar', context.w.utama)])]);
  }
}
