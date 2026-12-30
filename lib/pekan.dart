import 'package:material_ui/material_ui.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart' show hariMaju;
import 'liburan.dart' show BiayaHarian;
import 'tema.dart';

/// Pengeluaran dari Senin sampai hari ini, dan pada hari yang sama pekan lalu.
class Pekan {
  const Pekan(this.senin, this.per, this.lalu, this.kat, this.jumlah); final String senin; final Map<String, num> per; final num lalu; final List<(String, num)> kat; final int jumlah;
  num get keluar => per.values.fold(0, (a, b) => a + b); String get minggu => hariMaju(senin, 6);
}
Pekan hitungPekan(Iterable<Doc> tx, String kini) {
  final senin = hariMaju(kini, 1 - tg(kini).weekday), laluA = hariMaju(senin, -7), laluB = hariMaju(kini, -7), per = <String, num>{for (var i = 0; i < 7; i++) hariMaju(senin, i): 0}, kat = <String, num>{}; num lalu = 0; var n = 0;
  for (final t in tx) { if (t['tipe'] == 'masuk') continue; final d = t.s('tgl'); if (d.compareTo(senin) >= 0 && d.compareTo(kini) <= 0) { per[d] = (per[d] ?? 0) + t.n('jml'); kat[t.s('kat')] = (kat[t.s('kat')] ?? 0) + t.n('jml'); n++; } else if (d.compareTo(laluA) >= 0 && d.compareTo(laluB) <= 0) { lalu += t.n('jml'); } }
  return Pekan(senin, per, lalu, [for (final e in kat.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2)), n);
}
Pekan get pekanIni => db.hitung('pekan$hariIni', () => hitungPekan(db.all('tx'), hariIni));
String bandingPekan(Pekan p) { if (p.lalu <= 0) return ''; final s = p.keluar - p.lalu; return s == 0 ? 'Sama dengan pekan lalu' : s > 0 ? '${rp(s)} lebih banyak dari pekan lalu' : '${rp(-s)} lebih hemat dari pekan lalu'; }
/// Tagihan dan langganan yang jatuh tempo dalam tujuh hari setelah [kini].
List<({String nama, String tgl, num jml})> tempoSepekan(String kini) {
  final z = hariMaju(kini, 7), r = <({String nama, String tgl, num jml})>[]; bool masuk(String d) => d.compareTo(kini) >= 0 && d.compareTo(z) <= 0;
  for (final b in db.all('bill')) { final d = infoTagihan(b, kini).due; if (masuk(d)) r.add((nama: b.s('nama'), tgl: d, jml: b.n('jml'))); }
  for (final s in db.all('sub')) { if (masuk(s.s('tgl'))) r.add((nama: s.s('nama'), tgl: s.s('tgl'), jml: s.n('jml'))); } return r..sort((a, b) => a.tgl.compareTo(b.tgl));
}

const judulKabar = 'Kabar uang pekan ini';
/// Isi pemberitahuan Minggu sore, atau null bila belum ada yang bisa dikabarkan. Saat aplikasi dikunci PIN, jumlahnya tidak ikut supaya tidak terbaca di layar kunci.
({DateTime w, String i})? kabarPekan(DateTime kini) {
  final h = ymd(kini), p = hitungPekan(db.all('tx'), h), d = tg(p.minggu), w = DateTime(d.year, d.month, d.day, 18); if (p.jumlah == 0 || !w.isAfter(kini)) return null; final T = tempoSepekan(p.minggu);
  if (db.lokal.s('pin').isNotEmpty) return (w: w, i: 'Buka Harikita untuk melihat pengeluaran dan tagihan yang segera jatuh tempo.');
  return (w: w, i: 'Keluar ${rp(p.keluar)}, paling banyak untuk ${p.kat.first.$1}.${T.isEmpty ? '' : ' Segera jatuh tempo: ${T.take(2).map((x) => x.nama).join(' dan ')}${T.length > 2 ? ', dan ${T.length - 2} lainnya' : ''}.'}');
}
/// Panel kecil di beranda. Rinciannya dibuka dengan ketukan.
Widget? panelPekan(BuildContext c) {
  final p = pekanIni, w = c.w; if (p.jumlah == 0 && p.lalu == 0) return null;
  return Tekan(label: 'Lihat rincian uang pekan ini', onTap: () => lihatPekan(c), child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text('Keluar pekan ini', style: TextStyle(color: w.redup))), Icon(Icons.chevron_right_rounded, color: w.redup)]), AngkaNaik(p.keluar, judul(30, w.ink)), if (bandingPekan(p).isNotEmpty) ...[const SizedBox(height: 4), Text(bandingPekan(p), style: TextStyle(fontSize: 14, color: w.redup))]])));
}
Future<void> lihatPekan(BuildContext c) => lembar<void>(c, 'Uang pekan ini', ket: '${tglPendek(pekanIni.senin)} sampai ${tglPendek(pekanIni.minggu)}', (c) {
  final p = pekanIni, w = c.w, T = tempoSepekan(hariIni);
  return [
    const SizedBox(height: 16), if (p.jumlah == 0) Text('Belum ada pengeluaran yang dicatat pekan ini.', style: TextStyle(color: w.redup)) else ...[Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Keluar', style: TextStyle(color: w.redup)), AngkaNaik(p.keluar, judul(36, w.ink)), if (bandingPekan(p).isNotEmpty) Text(bandingPekan(p), style: TextStyle(fontSize: 14, color: w.redup)), const SizedBox(height: 20), BiayaHarian(p.per)])),
      const Kepala('Paling banyak untuk', kecil: true), Panel(child: Column(children: [for (final x in p.kat.take(4)) Kv(x.$1, rp(x.$2))]))],
    if (T.isNotEmpty) ...[const Kepala('Jatuh tempo tujuh hari ke depan', kecil: true), Panel(child: Column(children: [for (final x in T) Kv('${x.nama}, ${tglPendek(x.tgl)}', rp(x.jml))]))],
    const SizedBox(height: 8),
  ];
});
