import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'bank.dart';
import 'cari.dart';
import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jadwal.dart';
import 'kurs.dart';
import 'notif.dart';
import 'ringkasan.dart';
import 'tema.dart';

Map<String, String> _p(Iterable<String> x) => {for (final a in x) a: a};
bool _hapus(Doc o) => o['__hapus'] == true;
void hapusDoc(String id, String nama) { final d = db.docs[id]; if (d == null) return; db.buang([id]); pesan('$nama dihapus', urung: () => db.put(d, id)); }

// ---------- Transaksi ----------
Widget barisTx(BuildContext c, Doc t) => Baris(ikon: t['tipe'] == 'masuk' ? Icons.south_rounded : Icons.north_rounded, biru: t['tipe'] == 'masuk', judulnya: t.s('cat').isEmpty ? t.s('kat') : t.s('cat'), ket: [t.s('kat'), if (teksAsing(t).isNotEmpty) teksAsing(t), if (namaDompet(t['dompet']).isNotEmpty) namaDompet(t['dompet']), if (db.docs[t['trip']] != null) db.docs[t['trip']]!.s('nama')].join(', '), jumlah: '${t['tipe'] == 'masuk' ? '+' : '−'}${rp(t.n('jml'))}', warnaJumlah: t['tipe'] == 'masuk' ? c.w.biru : null, onTap: () => catat(c, lama: t));

/// [terdengar] kalimat yang diucapkan, [asing] membuka isian mata uang asing.
Future<void> catat(BuildContext c, {Doc? lama, Doc? awal, String? terdengar, bool asing = false}) async {
  final tipe = (lama ?? awal)?['tipe'] ?? 'keluar';
  final trip = db.all('trip'), kini = tripKini(), mata = lama != null ? '' : mataKini(awal?['trip']); Doc? luar = (lama ?? awal)?.m('asing'); if (luar?.isEmpty ?? false) luar = null; asing = asing || luar != null || tipe != 'masuk' && mata.isNotEmpty && terdengar == null && awal?['jml'] == null;
  final o = await isian(c, '${lama != null ? 'Ubah' : 'Catat'} ${tipe == 'masuk' ? 'pemasukan' : 'pengeluaran'}', [
    const F('jml', 'Jumlah', t: T.uang, wajib: true), F('kat', 'Kategori', t: T.pilih, o: _p(tipe == 'masuk' ? kategoriMasuk : kategori.keys)), const F('cat', 'Catatan'), ...kolomDompet(tipe == 'masuk' ? 'Masuk ke' : 'Dibayar dari'), F('tgl', 'Tanggal', t: T.tanggal, wajib: true, def: hariIni),
    if (trip.isNotEmpty) F('trip', 'Bagian dari liburan', t: T.pilih, o: {'': 'Bukan', for (final t in trip) t.s('id'): t.s('nama')}),
  ], nilai: lama == null ? {if (asing && kini != null) 'trip': kini['id'], if (asing) 'kat': 'Liburan', ...?awal} : {...lama, 'dompet': lama.s('dompet').isEmpty ? '-' : lama['dompet']}, hapus: lama != null, atas: asing ? (isi) => IsianAsing(isi: isi, ubah: (x) => luar = x, awal: luar, mata: mata) : terdengar == null ? null : (_) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(children: [Icon(Icons.mic_none_rounded, size: 20, color: c.w.aksen), const SizedBox(width: 8), Expanded(child: Text('"$terdengar"', style: TextStyle(color: c.w.redup)))])));
  if (o == null) return;
  if (_hapus(o)) return hapusDoc(lama!.s('id'), 'Transaksi');
  HapticFeedback.lightImpact();
  // jumlah rupiah yang diubah sendiri menentukan kurs sebenarnya
  final id = await db.put({...?lama, ...o, 'k': 'tx', 'tipe': tipe, 'w': saatTx(lama, o.s('tgl')), if (luar != null) 'asing': {...luar!, 'kurs': (o.n('jml') - luar!.n('n') * luar!.n('kurs')).abs() < 1 ? luar!['kurs'] : o.n('jml') / luar!.n('n')}});
  final ym = o.s('tgl').substring(0, 7), x = tipe == 'masuk' ? null : cekBatas(db.docs['batas']?.m('isi') ?? {}, db.tx, ym).where((b) => b.kat == o['kat'] && b.f >= .8).firstOrNull;
  if (x != null) HapticFeedback.heavyImpact();
  if (lama == null || x != null) pesan('${lama == null ? '${rp(o.n('jml'))} tercatat' : 'Tersimpan'}${x == null ? '' : '. ${x.kat}: ${kataBatas(x.pakai, x.batas).toLowerCase().replaceAll('rp', 'Rp')}'}', urung: lama != null ? null : () => db.buang([id]));
}
/// Batas belanja per kategori, berlaku untuk setiap bulan.
Future<void> aturBatas(BuildContext c, [String? kat]) async {
  final isi = db.docs['batas']?.m('isi') ?? {};
  kat ??= await showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Batas belanja per bulan', style: judul(26, c.w.ink)), const SizedBox(height: 6), Text('Harikita memberi tahu saat pengeluaran mencapai 80% dari batas.', style: TextStyle(color: c.w.redup)), const SizedBox(height: 8), for (final k in kategori.keys) Baris(judulnya: k, jumlah: isi[k] is num ? rp(isi[k] as num) : 'Atur', warnaJumlah: isi[k] is num ? null : c.w.aksen, onTap: () => Navigator.pop(c, k))]))));
  if (kat == null || !c.mounted) return; final k = kat;
  final o = await isian(c, 'Batas $k', const [F('jml', 'Paling banyak per bulan', t: T.uang, wajib: true)], nilai: {'jml': isi[k]}, hapus: isi[k] is num);
  if (o == null) return; final baru = {...db.docs['batas']?.m('isi') ?? {}}..remove(k); if (!_hapus(o)) baru[k] = o['jml']; await db.put({'k': 'batas', 'isi': baru}, 'batas'); pesan(_hapus(o) ? 'Batas $k dihapus' : 'Batas $k ${rp(o.n('jml'))} per bulan');
}

// ---------- Transaksi rutin ----------
/// Mencatat semua yang sudah waktunya. Dipanggil saat aplikasi dibuka dan setelah ada perubahan.
Future<int> jalankanRutin([String? kini]) async {
  final m = <String, Doc>{}; var n = 0;
  for (final r in db.all('rutin')) { final x = prosesRutin(r, kini ?? hariIni); if (x.tx.isEmpty) continue; for (final e in x.tx.entries) { if (!db.docs.containsKey(e.key)) { m[e.key] = {...e.value, 'dompet': dompetUntuk(r['dompet'])}; n++; } } m[r.s('id')] = x.rutin; }
  await db.putBanyak(m); if (n > 0) pesan('$n transaksi rutin tercatat otomatis'); return n;
}
Future<void> ubahRutin(BuildContext c, [Doc? r]) async {
  var tipe = r?['tipe'];
  tipe ??= await showModalBottomSheet<String>(context: c, showDragHandle: true, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Rutin apa?', style: judul(26, c.w.ink)), const SizedBox(height: 8), Baris(ikon: Icons.south_rounded, biru: true, judulnya: 'Pemasukan rutin', ket: 'Misalnya gaji', onTap: () => Navigator.pop(c, 'masuk')), Baris(ikon: Icons.north_rounded, judulnya: 'Pengeluaran rutin', ket: 'Misalnya uang saku anak', onTap: () => Navigator.pop(c, 'keluar'))]))));
  if (tipe == null || !c.mounted) return;
  final o = await isian(c, '${r == null ? 'Tambah' : 'Ubah'} ${tipe == 'masuk' ? 'pemasukan' : 'pengeluaran'} rutin', [F('nama', 'Nama', wajib: true, saran: tipe == 'masuk' ? const ['Gaji', 'Uang kos masuk', 'Pensiun'] : const ['Uang saku', 'Kirim orang tua', 'Arisan', 'Iuran RT']), const F('jml', 'Jumlah', t: T.uang, wajib: true), F('kat', 'Kategori', t: T.pilih, o: _p(tipe == 'masuk' ? kategoriMasuk : kategori.keys)), const F('siklus', 'Diulang setiap', t: T.pilih, o: {'bulan': 'Bulan', 'minggu': 'Minggu', 'tahun': 'Tahun'}), ...kolomDompet(tipe == 'masuk' ? 'Masuk ke' : 'Dibayar dari', ringkas: true), F('tgl', 'Dicatat berikutnya', t: T.tanggal, wajib: true, def: hariIni)], nilai: r, hapus: r != null, cek: (o) => o.s('tgl').compareTo(hariIni) < 0 ? 'Pilih hari ini atau tanggal yang akan datang.' : null);
  if (o == null) return; if (_hapus(o)) return hapusDoc(r!.s('id'), r.s('nama'));
  await db.put({...?r, ...o, 'k': 'rutin', 'tipe': tipe, 'hari': o['tgl'] == r?['tgl'] ? r!['hari'] : int.parse(o.s('tgl').substring(8))}); if (await jalankanRutin() == 0) pesan('${o['nama']} akan dicatat ${tglP(o.s('tgl'))}');
}
List<Widget> rutin(BuildContext c) {
  final L = [...db.all('rutin')]..sort((a, b) => a.s('tgl').compareTo(b.s('tgl'))); num j(String t) => L.where((r) => r['tipe'] == t).fold<num>(0, (a, r) => a + perBulan(r));
  if (L.isEmpty) return [const Kepala('Transaksi rutin'), Kosong('Tidak perlu mencatat gaji setiap bulan', 'Masukkan sekali, lalu Harikita mencatatnya sendiri pada tanggalnya. Untuk tagihan yang harus Anda bayar, pakai Tagihan supaya diingatkan.', aksi: _btn('Tambah transaksi rutin', () => ubahRutin(c)))];
  return [Kepala('Transaksi rutin', aksi: _btn('Tambah', () => ubahRutin(c))), Panel(child: Column(children: [Kv('Masuk per bulan', rp(j('masuk')), warna: c.w.biru), Kv('Keluar per bulan', rp(j('keluar')))])), const SizedBox(height: 8),
    Grup([for (final r in L) Baris(ikon: Icons.event_repeat_outlined, biru: r['tipe'] == 'masuk', judulnya: r.s('nama'), ket: 'Setiap ${r['siklus']}, berikutnya ${tglP(r.s('tgl'))}', jumlah: '${r['tipe'] == 'masuk' ? '+' : '−'}${rp(r.n('jml'))}', warnaJumlah: r['tipe'] == 'masuk' ? c.w.biru : null, onTap: () => ubahRutin(c, r))])];
}

Future<void> struk(BuildContext c) async {
  final asal = await showModalBottomSheet<ImageSource>(context: c, showDragHandle: true, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, children: [Baris(ikon: Icons.photo_camera_outlined, judulnya: 'Potret struk', onTap: () => Navigator.pop(c, ImageSource.camera)), Baris(ikon: Icons.photo_outlined, judulnya: 'Pilih dari galeri', onTap: () => Navigator.pop(c, ImageSource.gallery))]))));
  if (asal == null) return;
  try { final f = await ImagePicker().pickImage(source: asal); if (f != null && c.mounted) await bacaStrukDari(c, f.path); } on PlatformException { pesan('Kamera atau galeri tidak bisa dibuka. Periksa izinnya di pengaturan HP.'); }
}

const tabUang = {'transaksi': 'Catatan', 'dompet': 'Dompet', 'ringkasan': 'Ringkasan', 'kelola': 'Kelola', 'rutin': 'Rutin', 'gaji': 'Bagi gaji', 'tagihan': 'Tagihan', 'langganan': 'Langganan', 'utang': 'Utang', 'patungan': 'Patungan', 'tabungan': 'Tabungan', 'cicilan': 'Cicilan', 'zakat': 'Zakat & THR'};
final tabAktif = ValueNotifier('transaksi');
/// Bagian yang selalu tampil di atas. Yang lain adalah alat, dibuka dari Kelola.
const _utama = ['transaksi', 'dompet', 'ringkasan', 'kelola'];
bool get alatTerbuka => !_utama.contains(tabAktif.value);

class HalamanUang extends StatelessWidget {
  const HalamanUang(this.pindah, {super.key}); final Pindah pindah;
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: ValueListenableBuilder(valueListenable: tabAktif, builder: (_, tab, _) => Column(children: [
    if (_utama.contains(tab)) ...[Padding(padding: const EdgeInsets.fromLTRB(20, 12, 12, 8), child: Row(children: [Expanded(child: Semantics(header: true, child: Text('Uang', style: judul(28, context.w.ink)))), IconButton(tooltip: 'Cari', onPressed: () => bukaCari(context, pindah), icon: Icon(Icons.search_rounded, color: context.w.ink))])), Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Segmen({for (final k in _utama) k: tabUang[k]!}, tab, (x) => tabAktif.value = x))]
    else Padding(padding: const EdgeInsets.fromLTRB(8, 8, 20, 0), child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => tabAktif.value = 'kelola', style: TextButton.styleFrom(foregroundColor: context.w.ink, minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 12)), icon: const Icon(Icons.arrow_back_rounded, size: 22), label: Text('Kelola', style: tebal.copyWith(fontFamily: 'Figtree', fontSize: 16))))),
    Expanded(child: AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 260), switchInCurve: kurva, child: KeyedSubtree(key: ValueKey(tab), child: ListenableBuilder(listenable: db, builder: (c, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: _isi(c, tab)))))),
  ])));
  List<Widget> _isi(BuildContext c, String t) => switch (t) { 'dompet' => dompet(c), 'ringkasan' => const [TabRingkasan()], 'kelola' => kelola(c), 'rutin' => rutin(c), 'gaji' => const [_Gaji()], 'tagihan' => tagihan(c), 'langganan' => langganan(c), 'utang' => utang(c), 'patungan' => patungan(c), 'tabungan' => tabungan(c), 'cicilan' => const [_Cicilan()], 'zakat' => const [_Zakat()], _ => const [_Transaksi()] };
}

// ---------- Kelola ----------
/// Semua alat keuangan sebagai kartu, masing-masing dengan keadaannya sekarang.
List<Widget> kelola(BuildContext c) {
  final B = [for (final b in db.all('bill')) if (!infoTagihan(b).lunas) b], S = db.all('sub'), G = db.all('goal'), U = db.all('debt').where((u) => sisaUtang(u) > 0), R = db.all('rutin').length, P = db.all('split').length, L = db.docs['batas']?.m('isi') ?? const {}, bagi = db.setelan.m('bagi'), w = c.w; num sisa(String arah) => U.where((u) => u['arah'] == arah).fold<num>(0, (a, u) => a + sisaUtang(u));
  final saya = sisa('saya'), dia = sisa('dia'), telat = B.any((b) => hariKe(infoTagihan(b).due) < 0), penuh = cekBatas(L, db.tx, hariIni.substring(0, 7)).where((b) => b.f >= .8).length;
  final A = <({String t, String ket, IconData i, Warnanya w, bool awas, VoidCallback f})>[
    (t: 'Tagihan', ket: B.isEmpty ? (db.all('bill').isEmpty ? 'Listrik, internet, cicilan' : 'Bulan ini lunas semua') : telat ? 'Ada yang terlewat' : '${rp(B.fold<num>(0, (a, b) => a + b.n('jml')))} belum dibayar', i: Icons.event_outlined, w: Warnanya.merah, awas: telat, f: () => tabAktif.value = 'tagihan'),
    (t: 'Langganan', ket: S.isEmpty ? 'Netflix, Spotify, dan lainnya' : '${rp(S.fold<num>(0, (a, s) => a + perBulan(s)))} per bulan', i: Icons.autorenew_rounded, w: Warnanya.merah, awas: false, f: () => tabAktif.value = 'langganan'),
    (t: 'Tabungan', ket: G.isEmpty ? 'Menabung dengan tujuan' : '${rp(G.fold<num>(0, (a, g) => a + g.n('kini')))} terkumpul', i: Icons.savings_outlined, w: Warnanya.biru, awas: false, f: () => tabAktif.value = 'tabungan'),
    (t: 'Utang-piutang', ket: saya == 0 && dia == 0 ? 'Siapa berutang ke siapa' : [if (saya > 0) 'Utang ${rp(saya)}', if (dia > 0) 'Piutang ${rp(dia)}'].join('\n'), i: Icons.handshake_outlined, w: Warnanya.merah, awas: false, f: () => tabAktif.value = 'utang'),
    (t: 'Transaksi rutin', ket: R == 0 ? 'Gaji tercatat sendiri' : '$R dicatat otomatis', i: Icons.event_repeat_outlined, w: Warnanya.biru, awas: false, f: () => tabAktif.value = 'rutin'),
    (t: 'Batas belanja', ket: L.isEmpty ? 'Supaya tidak kelewatan' : penuh > 0 ? '$penuh kategori hampir habis' : '${L.length} kategori, masih aman', i: Icons.speed_outlined, w: Warnanya.merah, awas: penuh > 0, f: () => aturBatas(c)),
    (t: 'Bagi gaji', ket: db.setelan.n('gaji') <= 0 ? 'Kebutuhan, tabungan, hiburan' : '${rp(db.setelan.n('gaji'))}, ${[for (final (k, d) in const [('butuh', 50), ('tabung', 20), ('senang', 30)]) (bagi[k] as num? ?? d).round()].join('/')}', i: Icons.pie_chart_outline_rounded, w: Warnanya.emas, awas: false, f: () => tabAktif.value = 'gaji'),
    (t: 'Patungan', ket: P == 0 ? 'Bagi tagihan makan bareng' : '$P acara', i: Icons.groups_2_outlined, w: Warnanya.emas, awas: false, f: () => tabAktif.value = 'patungan'),
    (t: 'Cicilan', ket: 'Simulasi rumah dan kendaraan', i: Icons.home_work_outlined, w: Warnanya.netral, awas: false, f: () => tabAktif.value = 'cicilan'), (t: 'Zakat & THR', ket: 'Hitung jumlahnya', i: Icons.volunteer_activism_outlined, w: Warnanya.netral, awas: false, f: () => tabAktif.value = 'zakat'),
  ];
  Widget kartu(int n) => Muncul(ke: n ~/ 2, Tekan(onTap: A[n].f, child: Container(padding: const EdgeInsets.all(16), decoration: hiasKartu(c), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [KotakIkon(A[n].i, warna: A[n].w, sisi: 40), const SizedBox(height: 12), Text(A[n].t, style: tebal.copyWith(fontSize: 16)), const SizedBox(height: 2), Text(A[n].ket, style: TextStyle(fontSize: 14, height: 1.35, color: A[n].awas ? w.aksen : w.redup, fontWeight: A[n].awas ? FontWeight.w600 : null))]))));
  return [const SizedBox(height: 8), for (var i = 0; i < A.length; i += 2) Padding(padding: const EdgeInsets.only(bottom: 12), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: kartu(i)), const SizedBox(width: 12), Expanded(child: i + 1 < A.length ? kartu(i + 1) : const SizedBox())])))];
}

/// Layar yang selalu mengikuti perubahan data.
mixin _Ikut<W extends StatefulWidget> on State<W> {
  void _ubah() { if (mounted) setState(() {}); }
  @override
  void initState() { super.initState(); db.addListener(_ubah); }
  @override
  void dispose() { db.removeListener(_ubah); super.dispose(); }
}
class _Transaksi extends StatefulWidget { const _Transaksi(); @override State<_Transaksi> createState() => _TransaksiState(); }
class _TransaksiState extends State<_Transaksi> with _Ikut {
  String ym = hariIni.substring(0, 7), q = '', kat = ''; int batas = 150;
  @override
  Widget build(BuildContext context) {
    final w = context.w, semua = db.tx;
    if (semua.isEmpty) return Padding(padding: const EdgeInsets.only(top: 12), child: Kosong('Mulai dari satu catatan', 'Catat pengeluaran atau pemasukan pertama, atau potret struknya. Ringkasan bulanan terisi sendiri.', ikon: Icons.receipt_long_outlined, aksi: Tombol('Catat transaksi', () => catat(context))));
    num jml(Iterable<Doc> x, String tipe) => x.where((t) => t['k'] != 'pindah' && (t['tipe'] == 'masuk') == (tipe == 'masuk')).fold<num>(0, (a, t) => a + t.n('jml')); final B = semua.where((t) => t.s('tgl').startsWith(ym)).toList(), m = jml(B, 'masuk'), k = jml(B, 'keluar');
    final L = semua.where((t) => (q.isEmpty ? t.s('tgl').startsWith(ym) : '${t['cat']} ${t['kat']}'.toLowerCase().contains(q)) && (kat.isEmpty || t['kat'] == kat)).toList();
    if (kat.isEmpty && db.all('pindah').isNotEmpty) L..addAll(db.all('pindah').where((p) => q.isEmpty ? p.s('tgl').startsWith(ym) : 'pindah dana ${p['cat']} ${namaDompet(p['dari'])} ${namaDompet(p['ke'])}'.toLowerCase().contains(q)))..sort(urutTx);
    final hari = <String, List<Doc>>{}; for (final t in L.take(batas)) { (hari[t.s('tgl')] ??= []).add(t); }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GantiBulan(ym, (x) => setState(() => ym = x)),
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m >= k ? 'Sisa bulan ini' : 'Lebih besar pengeluaran', style: TextStyle(color: w.redup)), AngkaNaik((m - k).abs(), judul(36, m >= k ? w.ink : w.aksen)), const SizedBox(height: 16), Row(children: [Expanded(child: _arus(context, 'Masuk', m, Icons.south_rounded, w.biru)), const SizedBox(width: 12), Expanded(child: _arus(context, 'Keluar', k, Icons.north_rounded, w.aksen))])])),
      const SizedBox(height: 20), TextField(decoration: InputDecoration(hintText: 'Cari di semua bulan', prefixIcon: Icon(Icons.search_rounded, color: w.redup), suffixIcon: IconButton(tooltip: 'Bagikan sebagai CSV', onPressed: _csv, icon: Icon(Icons.ios_share, size: 20, color: w.redup))), onChanged: (x) => setState(() => q = x.trim().toLowerCase())),
      const SizedBox(height: 12), SizedBox(height: 40, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (final k in ['', ...{for (final t in semua) t.s('kat')}]) Padding(padding: const EdgeInsets.only(right: 8), child: Cip(k.isEmpty ? 'Semua' : k, () => setState(() => kat = k), aktif: k == kat))])),
      if (hari.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text('Tidak ada catatan yang cocok.', style: TextStyle(color: w.redup))),
      for (final e in hari.entries) ...[Padding(padding: const EdgeInsets.only(top: 20, bottom: 8), child: Row(children: [Expanded(child: Text(q.isEmpty ? judulHari(e.key) : tglP(e.key), style: tebal.copyWith(fontSize: 14, color: w.redup))), if (jml(e.value, 'keluar') case final x when x > 0) Text('−${rp(x)}', style: tebal.copyWith(fontSize: 14, color: w.redup, fontFeatures: const [FontFeature.tabularFigures()]))])), Grup([for (final t in e.value) t['k'] == 'pindah' ? barisPindah(context, t) : barisTx(context, t)])],
      if (L.length > batas) Padding(padding: const EdgeInsets.only(top: 16), child: Tombol('Tampilkan lebih banyak', () => setState(() => batas += 200), gaya: Gaya.lembut, penuh: true)),
    ]);
  }
  Widget _arus(BuildContext c, String t, num n, IconData i, Color x) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(i, size: 16, color: x), const SizedBox(width: 4), Text(t, style: TextStyle(fontSize: 14, color: c.w.redup))]), const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(rp(n), style: judul(18, c.w.ink)))]);
  Future<void> _csv() async {
    String a(Object? s) { var t = '${s ?? ''}'; if (RegExp(r'^[=+\-@\t]').hasMatch(t)) t = "'$t"; return '"${t.replaceAll('"', '""')}"'; }
    final isi = '\ufeffTanggal,Jenis,Kategori,Jumlah,Catatan,Liburan\r\n${db.tx.map((t) => [t['tgl'], t['tipe'], a(t['kat']), t.i('jml'), a(t['cat']), a(db.docs[t['trip']]?['nama'])].join(',')).join('\r\n')}';
    await SharePlus.instance.share(ShareParams(files: [XFile.fromData(Uint8List.fromList(isi.codeUnits.any((c) => c > 127) ? _utf8(isi) : isi.codeUnits), mimeType: 'text/csv', name: 'danish-transaksi.csv')], fileNameOverrides: ['danish-transaksi.csv']));
  }
}
List<int> _utf8(String s) => [for (final r in s.runes) ...(r < 0x80 ? [r] : r < 0x800 ? [0xC0 | r >> 6, 0x80 | r & 63] : r < 0x10000 ? [0xE0 | r >> 12, 0x80 | r >> 6 & 63, 0x80 | r & 63] : [0xF0 | r >> 18, 0x80 | r >> 12 & 63, 0x80 | r >> 6 & 63, 0x80 | r & 63])];
/// Nama bulan dengan panah ke bulan sebelum dan sesudahnya.
class GantiBulan extends StatelessWidget {
  const GantiBulan(this.ym, this.ubah, {super.key, this.maks}); final String ym; final ValueChanged<String> ubah; final String? maks;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [IconButton(tooltip: 'Bulan sebelumnya', onPressed: () => ubah(geserBulan(ym, -1)), icon: const Icon(Icons.chevron_left_rounded)), Expanded(child: Text(namaBulan(ym), textAlign: TextAlign.center, style: judul(20, context.w.ink))), IconButton(tooltip: 'Bulan berikutnya', onPressed: maks != null && ym.compareTo(maks!) >= 0 ? null : () => ubah(geserBulan(ym, 1)), icon: const Icon(Icons.chevron_right_rounded))]));
}

// ---------- Bagi gaji ----------
class _Gaji extends StatefulWidget { const _Gaji(); @override State<_Gaji> createState() => _GajiState(); }
class _GajiState extends State<_Gaji> with _Ikut {
  late final c = TextEditingController(text: db.setelan.n('gaji') > 0 ? ribuan(db.setelan.n('gaji')) : '');
  late Map<String, int> b = {'butuh': 50, 'tabung': 20, 'senang': 30, for (final e in db.setelan.m('bagi').entries) e.key: (e.value as num).round()};
  @override
  void dispose() { c.dispose(); super.dispose(); }
  void simpan() => db.setel({'gaji': digits(c.text), 'bagi': b});
  @override
  Widget build(BuildContext context) {
    final w = context.w, g = digits(c.text), ym = hariIni.substring(0, 7), tot = b.values.fold(0, (a, x) => a + x); const nama = {'butuh': 'Kebutuhan', 'tabung': 'Tabungan', 'senang': 'Hiburan'};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Kepala('Bagi gaji'), const Text('Gaji bersih per bulan', style: tebal), const SizedBox(height: 6),
      TextField(controller: c, keyboardType: TextInputType.number, inputFormatters: [FormatUang()], style: judul(22, w.ink), decoration: const InputDecoration(prefixIcon: Rupiah(), prefixIconConstraints: BoxConstraints(), hintText: '0'), onChanged: (_) { setState(() {}); simpan(); }),
      const SizedBox(height: 14), Wrap(spacing: 8, runSpacing: 8, children: [for (final p in const [[50, 20, 30], [60, 20, 20], [70, 20, 10]]) Cip(p.join('/'), () { setState(() => b = {'butuh': p[0], 'tabung': p[1], 'senang': p[2]}); simpan(); }, aktif: b['butuh'] == p[0] && b['tabung'] == p[1] && b['senang'] == p[2])]),
      const SizedBox(height: 10),
      for (final e in nama.entries) ...[Row(children: [Expanded(child: Text(e.value, style: tebal)), Text('${b[e.key]}%', style: judul(17, w.ink))]), Slider(value: b[e.key]!.toDouble(), max: 100, divisions: 20, activeColor: merah, inactiveColor: w.garis, label: '${b[e.key]}%', onChanged: (x) => setState(() => b[e.key] = x.round()), onChangeEnd: (_) => simpan())],
      if (tot != 100) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('Total pembagian $tot%. Sesuaikan sampai 100%.', style: tebal.copyWith(color: w.aksen))),
      if (g > 0) Panel(child: Column(children: [for (final e in nama.entries) () { final j = g * b[e.key]! / 100, p = db.tx.where((t) => t['tipe'] != 'masuk' && t.s('tgl').startsWith(ym) && (kategori[t['kat']] ?? 'butuh') == e.key).fold<num>(0, (a, t) => a + t.n('jml')), s = j - p; return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(e.value, style: tebal)), Text(rp(j), style: judul(22, w.ink))]), const SizedBox(height: 6), Batang(bagian(p, j), biru: e.key == 'tabung'), const SizedBox(height: 4), Text('${e.key == 'tabung' ? 'Sudah disisihkan' : 'Terpakai'} ${rp(p)}. ${s >= 0 ? '${e.key == 'tabung' ? 'Kurang' : 'Sisa'} ${rp(s)}' : 'Lebih ${rp(-s)}'}', style: TextStyle(fontSize: 14, color: s < 0 && e.key != 'tabung' ? w.aksen : w.redup))])); }()])),
    ]);
  }
}

// ---------- Tagihan ----------
String jatuh(String d) => '${tglPendek(d)}, ${kapan(d)}';
Widget _btn(String t, VoidCallback f, {Gaya g = Gaya.utama}) => Tombol(t, f, gaya: g);
void bayarTagihan(Doc b) async { HapticFeedback.mediumImpact(); final i = infoTagihan(b), id = b.s('id'), t = await db.put(txBaru('keluar', b.n('jml'), b.s('kat').isEmpty ? 'Tagihan' : b.s('kat'), b.s('nama'), dompet: b['dompet'], wajib: true)); await db.put({...b, 'lunas': {...b.m('lunas'), i.ym: t}}); pesan('${b['nama']} lunas dan tercatat', urung: () => batalBayar(db.get(id)!)); }
void batalBayar(Doc b) { final i = infoTagihan(b), l = b.m('lunas'), t = l.remove(i.ym); if (t is String) db.buang([t]); db.put({...b, 'lunas': l}); }
Future<void> ubahTagihan(BuildContext c, [Doc? b]) async {
  final o = await isian(c, b == null ? 'Tambah tagihan' : 'Ubah tagihan', [const F('nama', 'Nama tagihan', wajib: true, saran: ['Listrik PLN', 'Internet', 'BPJS Kesehatan', 'Air PDAM', 'Pulsa & data', 'Cicilan motor', 'KPR', 'Kartu kredit', 'Kos']), const F('jml', 'Jumlah', t: T.uang, wajib: true), const F('hari', 'Jatuh tempo tiap tanggal', t: T.angka, min: 1, maks: 31, wajib: true), const F('kat', 'Kategori', t: T.pilih, o: {'Tagihan': 'Tagihan', 'Cicilan': 'Cicilan', 'Kesehatan': 'Kesehatan', 'Pendidikan': 'Pendidikan', 'Lainnya': 'Lainnya'}), ...kolomDompet('Dibayar dari', ringkas: true)], nilai: b, hapus: b != null);
  if (o == null) return; if (_hapus(o)) return hapusDoc(b!.s('id'), b.s('nama')); final ym = hariIni.substring(0, 7), t = tglDiBulan(ym, o.i('hari'));
  // tagihan baru yang tanggalnya sudah lewat biasanya sudah dibayar, jadi ditanyakan daripada langsung dianggap terlambat
  final sudah = b == null && t.compareTo(hariIni) < 0 && c.mounted && await yakin(c, '${o['nama']} bulan ini sudah dibayar?', 'Jatuh temponya ${tglPendek(t)}, sudah lewat.', 'Sudah', tidak: 'Belum');
  await db.put({...?b, ...o, if (sudah) 'lunas': {ym: true}, 'k': 'bill'}); await Notif.minta();
}
List<Widget> tagihan(BuildContext c) {
  final B = [...db.all('bill')]..sort((a, b) => infoTagihan(a).due.compareTo(infoTagihan(b).due)), belum = B.where((b) => !infoTagihan(b).lunas);
  if (B.isEmpty) return [const Kepala('Tagihan bulanan'), Kosong('Tidak ada lagi tagihan yang terlewat', 'Masukkan listrik, internet, cicilan, atau BPJS. Harikita mengirim notifikasi sehari sebelum dan pada hari jatuh tempo.', aksi: _btn('Tambah tagihan', () => ubahTagihan(c)))];
  return [Kepala('Tagihan bulanan', aksi: _btn('Tambah', () => ubahTagihan(c))), Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Belum dibayar bulan ini'), AngkaNaik(belum.fold<num>(0, (a, b) => a + b.n('jml')), judul(38, c.w.ink)), Text('${belum.length} dari ${B.length} tagihan', style: TextStyle(color: c.w.redup))])), const SizedBox(height: 8),
    Grup([for (final b in B) () { final i = infoTagihan(b); return Baris(ikon: i.lunas ? Icons.check_rounded : Icons.event_outlined, biru: i.lunas, judulnya: b.s('nama'), ket: '${rp(b.n('jml'))}\n${i.lunas ? 'Lunas. Berikutnya ${tglPendek(i.due)}' : jatuh(i.due)}', telat: !i.lunas && hariKe(i.due) < 0, onTap: () => ubahTagihan(c, b), aksi: i.lunas ? _btn('Batalkan', () => batalBayar(b), g: Gaya.lembut) : _btn('Bayar', () => bayarTagihan(b), g: hariKe(i.due) < 0 ? Gaya.utama : Gaya.lembut)); }()])];
}

// ---------- Langganan ----------
void bayarSub(Doc s) async { HapticFeedback.mediumImpact(); final n = subBerikut(s), t = await db.put(txBaru('keluar', s.n('jml'), 'Langganan', s.s('nama'), dompet: s['dompet'], wajib: true)); await db.put({...s, 'tgl': n}); pesan('${s['nama']} tercatat, berikutnya ${tglP(n)}', urung: () { db.buang([t]); db.put(s); }); }
Future<void> ubahSub(BuildContext c, [Doc? s]) async {
  final o = await isian(c, s == null ? 'Tambah langganan' : 'Ubah langganan', [const F('nama', 'Nama langganan', wajib: true, saran: ['Netflix', 'Spotify', 'YouTube Premium', 'Disney+', 'Vidio', 'iCloud', 'Google One', 'Canva', 'Gym']), const F('jml', 'Biaya', t: T.uang, wajib: true), const F('siklus', 'Ditagih setiap', t: T.pilih, o: {'bulan': 'Bulan', 'tahun': 'Tahun', 'minggu': 'Minggu'}), F('tgl', 'Perpanjangan berikutnya', t: T.tanggal, wajib: true, def: hariIni), ...kolomDompet('Dibayar dari', ringkas: true)], nilai: s, hapus: s != null);
  if (o == null) return; if (_hapus(o)) return hapusDoc(s!.s('id'), s.s('nama')); await db.put({...?s, ...o, 'k': 'sub', 'hari': int.parse(o.s('tgl').substring(8))}); await Notif.minta();
}
List<Widget> langganan(BuildContext c) {
  final L = [...db.all('sub')]..sort((a, b) => a.s('tgl').compareTo(b.s('tgl'))), t = L.fold<num>(0, (a, s) => a + perBulan(s));
  if (L.isEmpty) return [const Kepala('Langganan'), Kosong('Kumpulkan semua langganan', 'Netflix, Spotify, penyimpanan awan, atau gym. Lihat total sebenarnya per bulan dan kapan masing-masing diperpanjang.', aksi: _btn('Tambah langganan', () => ubahSub(c)))];
  return [Kepala('Langganan', aksi: _btn('Tambah', () => ubahSub(c))), Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Rata-rata per bulan'), AngkaNaik(t, judul(38, c.w.ink)), Text('Setahun ${rp(t * 12)}', style: TextStyle(color: c.w.redup))])), const SizedBox(height: 8), Grup([for (final s in L) Baris(ikon: Icons.autorenew_rounded, judulnya: s.s('nama'), ket: '${rp(s.n('jml'))} per ${s['siklus']}\n${jatuh(s.s('tgl'))}', telat: hariKe(s.s('tgl')) < 0, onTap: () => ubahSub(c, s), aksi: _btn('Bayar', () => bayarSub(s), g: Gaya.lembut))])];
}

// ---------- Utang ----------
num sisaUtang(Doc u) => u.n('jml') - u.n('bayar');
Future<void> ubahUtang(BuildContext c, [Doc? u]) async {
  final o = await isian(c, u == null ? 'Catat utang atau piutang' : 'Ubah catatan', [const F('arah', 'Siapa yang berutang?', t: T.pilih, o: {'dia': 'Dia berutang ke saya', 'saya': 'Saya berutang ke dia'}), F('orang', 'Nama orang', wajib: true, saran: {for (final x in db.all('debt')) x.s('orang')}.toList()), const F('jml', 'Jumlah', t: T.uang, wajib: true), const F('tempo', 'Jatuh tempo (opsional)', t: T.tanggal), const F('cat', 'Untuk apa')], nilai: u, hapus: u != null);
  if (o == null) return; if (_hapus(o)) return hapusDoc(u!.s('id'), 'Catatan ${u['orang']}'); await db.put({'bayar': 0, 'tgl': hariIni, ...?u, ...o, 'k': 'debt'}); if (o.s('tempo').isNotEmpty) await Notif.minta();
}
Future<void> cicil(BuildContext c, Doc u) async {
  final s = sisaUtang(u), saya = u['arah'] == 'saya';
  final o = await isian(c, 'Pembayaran ${u['orang']}', [F('jml', 'Jumlah, sisa ${rp(s)}', t: T.uang, wajib: true), F('cat', 'Catat juga di transaksi?', t: T.pilih, o: {'tidak': 'Tidak', 'ya': saya ? 'Ya, sebagai pengeluaran' : 'Ya, sebagai pemasukan'}), ...kolomDompet(saya ? 'Dibayar dari' : 'Masuk ke')], nilai: {'jml': s}, cek: (o) => o.n('jml') > s ? 'Jumlahnya melebihi sisa.' : null);
  if (o == null) return; await db.put({...u, 'bayar': u.n('bayar') + o.n('jml')});
  if (o['cat'] == 'ya') await db.put(txBaru(saya ? 'keluar' : 'masuk', o.n('jml'), saya ? 'Utang' : 'Pelunasan utang', u.s('orang'), dompet: o['dompet'], wajib: saya && u.s('tempo').isNotEmpty));
  pesan('Pembayaran tercatat');
}
List<Widget> utang(BuildContext c) {
  final U = db.all('debt'); if (U.isEmpty) return [const Kepala('Utang-piutang'), Kosong('Siapa berutang ke siapa', 'Catat pinjaman dengan teman atau keluarga, cicil pembayarannya, dan lihat sisanya kapan saja.', aksi: _btn('Tambah catatan', () => ubahUtang(c)))];
  final a = U.where((u) => sisaUtang(u) > 0), lunas = U.where((u) => sisaUtang(u) <= 0);
  Widget br(Doc u) => Baris(judulnya: u.s('orang'), ket: [if (u.s('cat').isNotEmpty) u.s('cat'), sisaUtang(u) > 0 ? 'Sisa ${rp(sisaUtang(u))}${u.n('bayar') > 0 ? ' dari ${rp(u.n('jml'))}' : ''}' : 'Lunas, ${rp(u.n('jml'))}', if (u.s('tempo').isNotEmpty && sisaUtang(u) > 0) jatuh(u.s('tempo'))].join('\n'), onTap: () => ubahUtang(c, u), aksi: sisaUtang(u) > 0 ? _btn(u['arah'] == 'saya' ? 'Bayar' : 'Terima', () => cicil(c, u), g: Gaya.lembut) : null);
  List<Widget> grup(String arah, String t) { final g = a.where((u) => u['arah'] == arah); return [Panel(biru: arah == 'dia', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t), AngkaNaik(g.fold<num>(0, (x, u) => x + sisaUtang(u)), judul(34, arah == 'dia' ? c.w.biru : c.w.ink))])), if (g.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Grup([for (final u in g) br(u)])), const SizedBox(height: 16)]; }
  return [Kepala('Utang-piutang', aksi: _btn('Tambah', () => ubahUtang(c))), ...grup('saya', 'Saya berutang'), ...grup('dia', 'Orang berutang ke saya'), if (lunas.isNotEmpty) ...[const Kepala('Sudah lunas', kecil: true), Grup([for (final u in lunas) br(u)])]];
}

// ---------- Patungan ----------
Future<void> ubahPatungan(BuildContext c, [Doc? s]) async {
  List<String> org(String t) => {for (final x in t.split(',')) if (x.trim().isNotEmpty) x.trim()}.toList();
  final lama = s?.l<String>('orang') ?? [];
  final o = await isian(c, s == null ? 'Patungan baru' : 'Ubah patungan', const [F('nama', 'Nama acara', wajib: true), F('org', 'Siapa saja', wajib: true, h: 'Pisahkan dengan koma. Tulis nama Anda paling depan.'), F('byr', 'Siapa yang membayar', h: 'Kosongkan bila Anda sendiri.'), F('pajak', 'Pajak (%)', t: T.angka, maks: 100), F('layanan', 'Layanan (%)', t: T.angka, maks: 100), F('diskon', 'Diskon', t: T.uang)], nilai: s == null ? {'org': 'Saya, '} : {...s, 'org': lama.join(', '), 'byr': s.i('pembayar') > 0 ? lama[s.i('pembayar')] : ''}, hapus: s != null, cek: (o) => org(o.s('org')).length < 2 ? 'Tulis minimal dua orang.' : o.s('byr').isNotEmpty && !org(o.s('org')).any((x) => x.toLowerCase() == o.s('byr').toLowerCase()) ? 'Nama pembayar tidak ada di daftar orang.' : null);
  if (o == null) return; if (_hapus(o)) { hapusDoc(s!.s('id'), s.s('nama')); if (c.mounted) Navigator.maybePop(c); return; }
  final b = org(o.s('org')), item = [for (final i in s?.ld('item') ?? <Doc>[]) {...i, 'oleh': [for (final j in i.l<int>('oleh')) if (b.contains(lama[j])) b.indexOf(lama[j])]}], by = b.indexWhere((x) => x.toLowerCase() == o.s('byr').toLowerCase());
  final id = await db.put({'tgl': hariIni, ...?s, 'k': 'split', 'nama': o['nama'], 'pajak': o.n('pajak'), 'layanan': o.n('layanan'), 'diskon': o['diskon'], 'orang': b, 'item': item, 'pembayar': by < 0 ? 0 : by});
  if (s == null && c.mounted) Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanPatungan(id)));
}
List<Widget> patungan(BuildContext c) {
  final P = [...db.all('split')]..sort((a, b) => b.s('tgl').compareTo(a.s('tgl')));
  if (P.isEmpty) return [const Kepala('Patungan'), Kosong('Bagi tagihan makan bareng', 'Tulis siapa saja yang ikut dan apa yang dipesan. Pajak, layanan, dan diskon dibagi sesuai pesanan masing-masing.', aksi: _btn('Patungan baru', () => ubahPatungan(c)))];
  return [Kepala('Patungan', aksi: _btn('Baru', () => ubahPatungan(c))), Grup([for (final p in P) Baris(ikon: Icons.groups_2_outlined, warna: Warnanya.emas, judulnya: p.s('nama'), ket: '${p.l<String>('orang').length} orang, ${tglP(p.s('tgl'))}', jumlah: rp(hitungPatungan(p).total), onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanPatungan(p.s('id')))))])];
}
class HalamanPatungan extends StatelessWidget {
  const HalamanPatungan(this.id, {super.key}); final String id;
  Future<void> item(BuildContext c, Doc s, [int? n]) async {
    final org = s.l<String>('orang'), it = s.ld('item'), i = n == null ? null : it[n]; var pil = i == null || i.l<int>('oleh').isEmpty ? {for (var j = 0; j < org.length; j++) j} : i.l<int>('oleh').toSet();
    final o = await isian(c, n == null ? 'Tambah pesanan' : 'Ubah pesanan', const [F('nama', 'Pesanan', wajib: true), F('jml', 'Harga total', t: T.uang, wajib: true)], nilai: i, hapus: n != null, cek: (_) => pil.isEmpty ? 'Pilih minimal satu orang.' : null, atas: (_) => StatefulBuilder(builder: (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Untuk siapa', style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final (j, x) in org.indexed) Cip(x, () => set(() => pil.contains(j) ? pil.remove(j) : pil.add(j)), aktif: pil.contains(j))])])));
    if (o == null) return; if (_hapus(o)) { it.removeAt(n!); pesan('Pesanan dihapus', urung: () => db.put(s)); } else { final b = {'nama': o['nama'], 'jml': o['jml'], 'oleh': pil.length == org.length ? <int>[] : (pil.toList()..sort())}; n == null ? it.add(b) : it[n] = b; }
    await db.put({...s, 'item': it});
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final s = db.get(id); if (s == null) return const Scaffold(); final h = hitungPatungan(s), org = s.l<String>('orang'), it = s.ld('item'), w = context.w;
    return Scaffold(appBar: AppBar(title: Text(s.s('nama')), actions: [IconButton(tooltip: 'Ubah', onPressed: () => ubahPatungan(context, s), icon: const Icon(Icons.edit_outlined))]), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Total'), AngkaNaik(h.total, judul(38, w.ink)), if (h.layanan > 0) Kv('Layanan', rp(h.layanan)), if (h.pajak > 0) Kv('Pajak', rp(h.pajak)), if (h.diskon > 0) Kv('Diskon', rp(-h.diskon)), const SizedBox(height: 10), for (final (i, o) in org.indexed) Kv('$o${i == s.i('pembayar') ? ' (membayar)' : ''}', rp(h.per[i]), besar: true)])),
      Kepala('Pesanan', kecil: true, aksi: _btn('Tambah', () => item(context, s))),
      Grup([for (final (n, i) in it.indexed) Baris(judulnya: i.s('nama'), ket: i.l<int>('oleh').isEmpty ? 'Dibagi semua' : i.l<int>('oleh').map((j) => org[j]).join(', '), jumlah: rp(i.n('jml')), onTap: () => item(context, s, n))]),
      if (it.isEmpty) Text('Belum ada pesanan.', style: TextStyle(color: w.redup)), const SizedBox(height: 20),
      Tombol('Kirim ringkasan', () => SharePlus.instance.share(ShareParams(text: '${s['nama']} (${tglP(s.s('tgl'))})\nTotal ${rp(h.total)}, dibayar ${org[s.i('pembayar')]}\n${[for (final (i, o) in org.indexed) '- $o: ${rp(h.per[i])}'].join('\n')}')), ikon: Icons.ios_share, penuh: true),
      if (s.i('pembayar') == 0 && h.total > 0 && !s.b('dicatat')) Padding(padding: const EdgeInsets.only(top: 10), child: Tombol('Jadikan piutang', () { db.putBanyak({for (var i = 1; i < org.length; i++) if (h.per[i] > 0) '${db.baru()}$i': {'k': 'debt', 'arah': 'dia', 'orang': org[i], 'jml': h.per[i], 'bayar': 0, 'tgl': hariIni, 'tempo': '', 'cat': s['nama']}, id: {...s, 'dicatat': true}}); pesan('Bagian teman masuk ke daftar piutang'); }, gaya: Gaya.lembut, penuh: true)),
    ]));
  });
}

// ---------- Tabungan ----------
Future<void> ubahTarget(BuildContext c, [Doc? g]) async { final o = await isian(c, g == null ? 'Target baru' : 'Ubah target', const [F('nama', 'Menabung untuk', wajib: true), F('target', 'Target', t: T.uang, wajib: true), F('kini', 'Sudah terkumpul', t: T.uang), F('tenggat', 'Tenggat (opsional)', t: T.tanggal)], nilai: g, hapus: g != null); if (o == null) return; if (_hapus(o)) return hapusDoc(g!.s('id'), g.s('nama')); await db.put({...?g, ...o, 'k': 'goal'}); }
Future<void> nabung(BuildContext c, Doc g) async {
  final o = await isian(c, 'Isi ${g['nama']}', [const F('jml', 'Jumlah', t: T.uang, wajib: true), const F('cat', 'Catat sebagai transaksi?', t: T.pilih, o: {'ya': 'Ya, kategori Tabungan', 'tidak': 'Tidak'}), ...kolomDompet('Diambil dari')]); if (o == null) return;
  final b = g.n('kini') + o.n('jml'); await db.put({...g, 'kini': b}); String? t; if (o['cat'] == 'ya') t = await db.put(txBaru('keluar', o.n('jml'), 'Tabungan', g.s('nama'), dompet: o['dompet']));
  if (b >= g.n('target') && c.mounted) _pesta?.call(c); pesan(b >= g.n('target') ? 'Target ${g['nama']} tercapai!' : '${rp(o.n('jml'))} masuk ke ${g['nama']}', urung: () { db.put(g); if (t != null) db.buang([t]); });
}
void Function(BuildContext)? _pesta; set pesta(void Function(BuildContext) f) => _pesta = f;
List<Widget> tabungan(BuildContext c) {
  final G = db.all('goal'), w = c.w; if (G.isEmpty) return [const Kepala('Target tabungan'), Kosong('Menabung dengan tujuan', 'Dana darurat, laptop, umrah, atau liburan. Harikita menghitung berapa yang perlu disisihkan tiap bulan.', aksi: _btn('Tambah target', () => ubahTarget(c)))];
  return [Kepala('Target tabungan', aksi: _btn('Tambah', () => ubahTarget(c))), for (final (n, g) in G.indexed) Muncul(ke: n, Padding(padding: const EdgeInsets.only(bottom: 14), child: Panel(biru: true, child: () { final f = bagian(g.n('kini'), g.n('target')), s = g.n('target') - g.n('kini'), t = g.s('tenggat'); return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(g.s('nama'), style: judul(20, w.ink))), IconButton(tooltip: 'Ubah', onPressed: () => ubahTarget(c, g), icon: const Icon(Icons.edit_outlined, size: 20))]), AngkaNaik((f * 100).floor(), judul(44, w.ink), format: (x) => '${x.floor()}%'), const SizedBox(height: 6), Batang(f, biru: true), const SizedBox(height: 10), Text('${rp(g.n('kini'))} dari ${rp(g.n('target'))}', style: tebal), Text(s <= 0 ? 'Target tercapai.' : t.isEmpty ? 'Kurang ${rp(s)}' : hariKe(t) < 0 ? 'Tenggat ${tglP(t)} sudah lewat, kurang ${rp(s)}' : 'Sisihkan ${rp(s / ((hariKe(t) / 30.4).ceil().clamp(1, 9999)))} per bulan sampai ${tglP(t)}', style: TextStyle(color: w.redup, fontSize: 14)), const SizedBox(height: 12), _btn('Isi tabungan', () => nabung(c, g))]); }())))];
}

// ---------- Cicilan & zakat ----------
mixin _Kolom<S extends StatefulWidget> on State<S> {
  final k = <String, TextEditingController>{};
  @override
  void dispose() { for (final x in k.values) { x.dispose(); } super.dispose(); }
  double v(String n) => k[n] == null ? 0 : k[n]!.text.contains(',') || !n.startsWith('u') ? double.tryParse(k[n]!.text.replaceAll(',', '.')) ?? 0 : digits(k[n]!.text).toDouble();
  /// nama berawalan 'u' = rupiah
  Widget kol(String n, String l, {String def = '', String? h}) { final c = k[n] ??= TextEditingController(text: def); final u = n.startsWith('u'); return Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: tebal.copyWith(fontSize: 15)), const SizedBox(height: 6), TextField(controller: c, keyboardType: TextInputType.numberWithOptions(decimal: !u), inputFormatters: u ? [FormatUang()] : null, decoration: InputDecoration(prefixIcon: u ? const Rupiah() : null, prefixIconConstraints: const BoxConstraints(), hintText: '0'), onChanged: (_) => setState(() {})), if (h != null) Text(h, style: TextStyle(fontSize: 13, color: context.w.redup))])); }
  Widget dua(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
}
class _Cicilan extends StatefulWidget { const _Cicilan(); @override State<_Cicilan> createState() => _CicilanState(); }
class _CicilanState extends State<_Cicilan> with _Kolom {
  bool flat = false;
  @override
  Widget build(BuildContext context) {
    final w = context.w, isi = [kol('uharga', 'Harga', def: '500.000.000'), dua(kol('dp', 'Uang muka (%)', def: '20'), kol('tahun', 'Lama (tahun)', def: '15')), kol('bunga', 'Bunga per tahun (%)', def: '7'), if (!flat) dua(kol('tetap', 'Bunga tetap (tahun)', h: 'Kosongkan bila sampai lunas'), kol('lanjut', 'Bunga setelahnya (%)'))];
    final x = simulasi(harga: v('uharga'), dp: v('dp'), tahun: v('tahun'), bunga: v('bunga'), tetap: flat ? 0 : v('tetap'), lanjut: flat ? 0 : v('lanjut'), flat: flat), g = db.setelan.n('gaji');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Kepala('Simulasi cicilan'), Segmen(const {false: 'Rumah (anuitas)', true: 'Kendaraan (flat)'}, flat, (f) => setState(() => flat = f)), const SizedBox(height: 16), ...isi,
      if (x == null) Text('Isi harga dan lama cicilan.', style: TextStyle(color: w.redup)) else ...[Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Cicilan per bulan'), Text(rp(x.awal), style: judul(38, w.ink)), if ((x.akhir - x.awal).abs() > 1) Text('Menjadi ${rp(x.akhir)} setelah masa bunga tetap', style: tebal), const SizedBox(height: 8), Kv('Uang muka', rp(v('uharga') - x.pokok)), Kv('Pokok pinjaman', rp(x.pokok)), Kv('Total bunga', rp(x.bunga)), Kv('Total dibayar ke bank', rp(x.pokok + x.bunga)), if (g > 0) Padding(padding: const EdgeInsets.only(top: 8), child: () { final m = x.akhir > x.awal ? x.akhir : x.awal; return Text('Setara ${(m / g * 100).round()}% dari gaji Anda. Batas aman yang umum dipakai sekitar 30%.', style: TextStyle(color: m > g * .3 ? w.aksen : w.redup)); }())])),
        ExpansionTile(tilePadding: EdgeInsets.zero, shape: const Border(), title: const Text('Rincian per tahun', style: tebal), children: [for (var i = 0; i < x.p.length; i += 12) () { final e = (i + 12).clamp(0, x.p.length); return Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [SizedBox(width: 62, child: Text('Tahun ${i ~/ 12 + 1}', style: tebal.copyWith(fontSize: 13))), Expanded(child: Text('Pokok ${rp(x.p.sublist(i, e).fold<double>(0, (a, b) => a + b))}\nBunga ${rp(x.i.sublist(i, e).fold<double>(0, (a, b) => a + b))}', style: const TextStyle(fontSize: 13))), Text('Sisa ${rp(x.sisa[e - 1])}', style: const TextStyle(fontSize: 13))])); }()])],
      const SizedBox(height: 8), Text('Perkiraan. Belum termasuk provisi, asuransi, dan biaya notaris.', style: TextStyle(fontSize: 13, color: w.redup))]);
  }
}
class _Zakat extends StatefulWidget { const _Zakat(); @override State<_Zakat> createState() => _ZakatState(); }
class _ZakatState extends State<_Zakat> with _Kolom {
  @override
  Widget build(BuildContext context) {
    final w = context.w, isi = [kol('uemas', 'Harga emas per gram', h: 'Dasar nisab 85 gram'), kol('uhasil', 'Penghasilan sebulan'), dua(kol('uharta', 'Harta setahun', h: 'Tabungan, emas'), kol('uutang', 'Utang jatuh tempo')), dua(kol('jiwa', 'Fitrah (jiwa)'), kol('ufitrah', 'Per jiwa', h: 'Ikuti daerah Anda'))], isi2 = [kol('uupah', 'Gaji pokok + tunjangan tetap'), kol('masa', 'Masa kerja (bulan)')];
    final z = zakat(emas: v('uemas'), hasil: v('uhasil'), harta: v('uharta'), utang: v('uutang'), jiwa: v('jiwa'), fitrah: v('ufitrah')), tot = z.hasil + z.harta + z.fitrah, e = v('uemas') > 0, m = v('masa'), t = thr(v('uupah'), m);
    String st(num nilai, num n) => !e ? 'Isi harga emas' : n > 0 ? rp(n) : 'Belum wajib';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Kepala('Zakat'), ...isi, Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Total zakat'), Text(rp(tot), style: judul(38, w.ink)), if (v('uhasil') > 0) Kv('Penghasilan', st(v('uhasil'), z.hasil)), if (v('uharta') > 0) Kv('Harta (maal)', st(v('uharta'), z.harta)), if (z.fitrah > 0) Kv('Fitrah', rp(z.fitrah)), if (e) Text('Nisab ${rp(z.nisabBulan)} per bulan, ${rp(z.nisabTahun)} per tahun', style: TextStyle(fontSize: 13, color: w.redup)), if (tot > 0) Padding(padding: const EdgeInsets.only(top: 12), child: _btn('Catat di transaksi', () => catat(context, awal: {'tipe': 'keluar', 'jml': tot.round(), 'kat': 'Zakat & sedekah', 'cat': 'Zakat'})))])), const SizedBox(height: 8), Text('Nisab resmi ditetapkan BAZNAS setiap tahun dan bisa sedikit berbeda. Cocokkan sebelum membayar.', style: TextStyle(fontSize: 13, color: w.redup)),
      const Kepala('THR'), ...isi2, Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Perkiraan THR'), Text(rp(t), style: judul(38, w.ink)), Text(m >= 12 ? 'Masa kerja 12 bulan atau lebih: satu bulan upah penuh.' : m >= 1 ? 'Dihitung proporsional: ${m.floor()}/12 dari upah sebulan.' : 'THR berlaku setelah satu bulan bekerja.', style: TextStyle(color: w.redup))]))]);
  }
}
