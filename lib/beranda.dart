import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'atur_beranda.dart';
import 'bank.dart';
import 'cadangan.dart';
import 'cari.dart';
import 'dokumen.dart';
import 'drive.dart' show PanelDrive, PindahHp;
import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jadwal.dart';
import 'kalender.dart';
import 'kenangan.dart';
import 'liburan.dart';
import 'lukisan.dart';
import 'notif.dart';
import 'pekan.dart';
import 'ringkasan.dart';
import 'saldo.dart';
import 'tema.dart';
import 'uang.dart';

class HalamanBeranda extends StatelessWidget {
  const HalamanBeranda(this.pindah, {super.key}); final Pindah pindah;
  void _setelan(BuildContext c) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const HalamanSetelan()));
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Kalender.keadaan]), builder: (context, _) {
    final ym = hariIni.substring(0, 7), w = context.w, a = amanHariIni(), utama = tripUtama, dekat = utama != null && hariKe(utama.s('mulai')) <= 30;
    final tempo = <({String d, String n, num j, VoidCallback f})>[for (final b in db.all('bill')) if (!infoTagihan(b).lunas) (d: infoTagihan(b).due, n: b.s('nama'), j: b.n('jml'), f: () => bayarTagihan(b)), for (final s in db.all('sub')) (d: s.s('tgl'), n: s.s('nama'), j: s.n('jml'), f: () => bayarSub(s)), for (final u in db.all('debt')) if (u['arah'] == 'saya' && u.s('tempo').isNotEmpty && sisaUtang(u) > 0) (d: u.s('tempo'), n: 'Utang ke ${u['orang']}', j: sisaUtang(u), f: () => cicil(context, u))].where((x) => hariKe(x.d) <= 14).toList()..sort((a, b) => a.d.compareTo(b.d));
    final lama = [for (final f in db.foto()) if (f.s('waktu').substring(5, 10) == hariIni.substring(5) && f.s('waktu').substring(0, 4) != hariIni.substring(0, 4)) f], G = db.all('goal').where((g) => g.n('kini') < g.n('target')).take(3).toList(), batas = cekBatas(db.docs['batas']?.m('isi') ?? {}, db.tx, ym).where((b) => b.f >= .8).toList(), dok = dokPerlu().take(3).toList();
    final mati = matiBeranda, isinya = <String, List<Widget> Function()>{
      'pintas': () => [Padding(padding: const EdgeInsets.only(top: 4), child: DeretPintas(tombolCepat(context)))],
      'liburan': () => [if (dekat && !kepalaLiburan) _jarak(Muncul(KartuUtama(utama, ringkas: true))) else ...[Kepala('Liburan', kecil: true, aksi: Tautan('Semua', () => pindah(2))), if (utama ?? _terakhir case final t?) KartuTrip(t) else Tekan(onTap: () => ubahTrip(context), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 190, child: Stack(fit: StackFit.expand, children: [const Lukisan(gerak: false), const ColoredBox(color: Color(0x332A0713)), Padding(padding: const EdgeInsets.all(20), child: Align(alignment: Alignment.bottomLeft, child: Text('Mau ke mana\nberikutnya?', style: judul(28, Colors.white))))])))),]],
      'hariini': () => [?panelHariIni(context, pindah)],
      'dompet': () => [if (semuaDompet.isNotEmpty) ...[Kepala('Dompet', kecil: true, aksi: Tautan('Semua', () => pindah(1, 'dompet'))), const DeretDompet()] else if (db.lokal['tanpaDompet'] != true) _jarak(Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Berapa yang aman dibelanjakan?', style: judul(20, w.ink)), const SizedBox(height: 8), const Text('Masukkan isi rekening, e-wallet, dan uang tunai. Harikita menghitung jatah belanja harian sampai gajian.', style: TextStyle(height: 1.45)), const SizedBox(height: 16), Wrap(spacing: 12, runSpacing: 12, children: [Tombol('Buat dompet', () => tambahDompet(context)), Tombol('Nanti saja', () => db.setelLokal({'tanpaDompet': true}), gaya: Gaya.lembut)])]))),],
      'kenangan': () => [if (lama.isNotEmpty) _jarak(Muncul(_dulu(context, lama)))],
      'pekan': () => [if (panelPekan(context) case final p?) _jarak(p)],
      'ringkasan': () => [if (panelRingkasan(context, pindah) case final p?) _jarak(p)],
      'batas': () => [if (batas.isNotEmpty) ...[Kepala('Batas belanja', kecil: true, aksi: Tautan('Atur', () => aturBatas(context))), Panel(child: Column(children: [for (final (n, b) in batas.indexed) Padding(padding: EdgeInsets.only(top: n > 0 ? 16 : 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(b.kat, style: tebal)), Text('${(b.f * 100).floor()}%', style: judul(16, w.ink))]), const SizedBox(height: 8), Batang(b.f.clamp(0, 1).toDouble()), const SizedBox(height: 6), Text(kataBatas(b.pakai, b.batas), style: TextStyle(fontSize: 14, color: w.aksen))]))]))],],
      'tempo': () => [
        Kepala('Segera jatuh tempo', kecil: true, aksi: Tautan('Tagihan', () => pindah(1, 'tagihan'))),
        if (tempo.isEmpty && dok.isEmpty) Text(db.all('bill').length + db.all('sub').length > 0 ? 'Aman, tidak ada yang jatuh tempo dalam dua minggu.' : 'Tambahkan tagihan dan langganan supaya muncul di sini sebelum jatuh tempo.', style: TextStyle(color: w.redup, height: 1.45))
        else Grup([for (final x in tempo) Baris(ikon: Icons.event_outlined, judulnya: x.n, ket: '${rp(x.j)}\n${jatuh(x.d)}', telat: hariKe(x.d) < 0, aksi: Tombol('Bayar', x.f, gaya: Gaya.lembut)), for (final d in dok) barisDok(context, d)]),],
      'tabungan': () => [if (G.isNotEmpty) ...[Kepala('Tabungan', kecil: true, aksi: Tautan('Semua', () => pindah(1, 'tabungan'))), Panel(child: Column(children: [for (final (n, g) in G.indexed) Padding(padding: EdgeInsets.only(top: n > 0 ? 16 : 0), child: Column(children: [Row(children: [Expanded(child: Text(g.s('nama'), style: tebal)), Text('${(bagian(g.n('kini'), g.n('target')) * 100).floor()}%', style: judul(16, w.ink))]), const SizedBox(height: 8), Batang(bagian(g.n('kini'), g.n('target')), biru: true)]))]))],],
      'tx': () => [Kepala('Transaksi terakhir', kecil: true, aksi: Tautan('Semua', () => pindah(1, 'transaksi'))), if (db.tx.isEmpty) Text('Belum ada catatan.', style: TextStyle(color: w.redup)) else Grup([for (final t in db.tx.take(5)) barisTx(context, t)]),],
    };
    return GulirKepala(
      kepala: Hero2(tinggi: 300, anak: [
        Row(children: [Expanded(child: Text(tglHari(hariIni), style: tebal.copyWith(fontSize: 16))), _bulat(Icons.search_rounded, 'Cari', () => bukaCari(context, pindah)), const SizedBox(width: 8), _bulat(Icons.settings_outlined, 'Pengaturan', () => _setelan(context))]),
        const SizedBox(height: 32), if (kepalaLiburan) _tujuan(context, utama) else if (a == null) _sisa(ym) else _aman(context, a),
      ]),
      isi: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 4), if (Asli.ada) ...const [PindahHp(), PanelDrive(pulih: true)],
        if (panelKotak(context) case final p?) _jarak(Muncul(p)),
        const PanelDrive(), if (perluCadangan) _jarak(Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Waktunya mencadangkan', style: judul(20, w.ink)), const SizedBox(height: 8), Text('Sudah ${-hariKe(dasarCadangan())} hari tidak ada salinan baru di luar HP ini.', style: const TextStyle(height: 1.45)), const SizedBox(height: 16), Wrap(spacing: 12, runSpacing: 12, children: [Tombol('Cadangkan', () => _setelan(context)), Tombol('Nanti', () => db.setelLokal({'tundaCadang': ymd(DateTime.now().add(const Duration(days: 7)))}), gaya: Gaya.lembut)])]))),
        for (final k in urutBeranda(dekat: dekat)) if (!mati.contains(k)) ...?isinya[k]?.call(),
        const SizedBox(height: 28), Center(child: Tombol('Atur beranda', () => aturBeranda(context), gaya: Gaya.lembut, ikon: Icons.tune_rounded)),
      ])),
    );
  });
  static Widget _jarak(Widget x) => Padding(padding: const EdgeInsets.only(top: 24), child: x);
  static Widget _bulat(IconData i, String t, VoidCallback f) => IconButton(tooltip: t, style: IconButton.styleFrom(backgroundColor: const Color(0x4D2A0713), minimumSize: const Size(44, 44)), onPressed: f, icon: Icon(i, color: Colors.white, size: 22));
  Doc? get _terakhir => ([...db.all('trip')]..sort((a, b) => b.s('mulai').compareTo(a.s('mulai')))).firstOrNull;
  /// Sisa uang bulan ini, selama belum ada dompet atau gaji untuk menghitung jatah harian.
  Widget _sisa(String ym) { num m = 0, k = 0; for (final t in db.tx) { if (!t.s('tgl').startsWith(ym)) continue; if (t['tipe'] == 'masuk') { m += t.n('jml'); } else { k += t.n('jml'); } } return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Sisa uang ${namaBulan(ym)}'), AngkaNaik(m - k, judul(52, Colors.white)), const SizedBox(height: 8), Text('${rp(m)} masuk, ${rp(k)} keluar')]); }
  Widget _aman(BuildContext c, Aman a) => Tekan(label: 'Lihat rincian jatah belanja', onTap: () => rincianAman(c), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Row(children: [Flexible(child: Text('Aman dibelanjakan hari ini')), SizedBox(width: 6), Icon(Icons.info_outline, color: Colors.white, size: 18)]), AngkaNaik(bulatAman(a.aman), judul(52, Colors.white)), const SizedBox(height: 12),
    if (a.belanja > 0 && a.jatah > 0) ...[Batang(bagian(a.belanja, a.jatah), warna: emas, jalur: const Color(0x4DFFFFFF), tebalnya: 6), const SizedBox(height: 8), Text('Terpakai ${rp(a.belanja)} hari ini')], Text(kataAman(a)),
  ]));
  /// Kepala untuk yang lebih banyak memakai Liburan: hitung mundur atau hari ke berapa sekarang.
  Widget _tujuan(BuildContext c, Doc? t) { final n = t == null ? 0 : hariKe(t.s('mulai')); return Tekan(label: t == null ? 'Rencanakan liburan' : 'Buka ${t['nama']}', onTap: () => t == null ? ubahTrip(c) : bukaTrip(c, t.s('id')), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: t == null ? [const Text('Belum ada liburan berikutnya'), Text('Mau ke mana?', style: judul(44, Colors.white)), const SizedBox(height: 8), const Text('Ketuk untuk merencanakan')] : [Text(t.s('nama'), maxLines: 1, overflow: TextOverflow.ellipsis), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(n > 1 ? '$n hari lagi' : n == 1 ? 'Besok berangkat' : 'Hari ke-${1 - n}', style: judul(52, Colors.white))), const SizedBox(height: 8), Text(rentang(t))])); }
  /// Foto pada tanggal yang sama di tahun lalu.
  Widget _dulu(BuildContext c, List<Doc> lama) => Tekan(label: 'Putar kenangan hari ini, dulu', onTap: () => putar(c, lama, 'Hari ini, dulu'), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 176, child: Stack(fit: StackFit.expand, children: [gambarSampul(lama.first), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xE62A0713)]))), Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: Text('Hari ini, ${tg(hariIni).year - tg(lama.first.s('waktu')).year} tahun lalu\n${namaKota(lama.first)}', style: judul(22, Colors.white))), const Icon(Icons.play_circle_fill, color: Colors.white, size: 44)]))]))));
}
