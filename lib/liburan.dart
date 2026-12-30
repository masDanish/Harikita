import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'album.dart';
import 'alat_kamera.dart' show jumlahSiapCuci;
import 'asli.dart';
import 'cari.dart';
import 'cerita.dart';
import 'cuaca.dart';
import 'dokumen.dart';
import 'drive.dart' show AjakDrive;
import 'gudang.dart';
import 'hitung.dart';
import 'nama_tempat.dart';
import 'jadwal.dart' show Pindah;
import 'ide.dart';
import 'impian.dart';
import 'impor.dart';
import 'jelajah.dart';
import 'kartu.dart';
import 'kenangan.dart';
import 'kilas.dart';
import 'kurs.dart';
import 'lukisan.dart';
import 'paspor.dart';
import 'peta.dart';
import 'pilih_foto.dart';
import 'rak_buku.dart';
import 'rombongan.dart';
import 'tema.dart';
import 'uang.dart';
import 'ukiran.dart';

Doc? sampul(Doc t) { final F = db.foto(t.s('id')); return db.docs.containsKey(t['sampul']) ? db.get(t.s('sampul')) : F.where((f) => f.b('suka')).firstOrNull ?? F.firstOrNull; }
Widget gambarSampul(Doc? f, {String untuk = ''}) => f == null ? Lukisan(gerak: false, suasana: untuk.isEmpty ? null : suasanaUntuk(untuk)) : Image.file(f.b('video') ? db.kecil(f) : db.besar(f), fit: BoxFit.cover, cacheWidth: 1000, frameBuilder: (_, c, n, s) => n != null || s ? c : Image.file(db.kecil(f), fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (_, _, _) => const ColoredBox(color: gelap)), errorBuilder: (_, _, _) => Lukisan(gerak: false, suasana: untuk.isEmpty ? null : suasanaUntuk(untuk)));
void bukaTrip(BuildContext c, String id, {String? tab}) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanTrip(id, tab: tab)));

Future<String?> ubahTrip(BuildContext c, [Doc? t, List<String> masuk = const [], Doc awal = const {}]) async {
  final w = [for (final i in masuk) if (db.docs[i] != null) db.docs[i]!.s('waktu').substring(0, 10)]..sort(), kota = [for (final i in masuk) if (db.docs[i] != null && namaKota(db.docs[i]!).isNotEmpty) namaKota(db.docs[i]!)].firstOrNull;
  final o = await isian(c, t == null ? 'Liburan baru' : 'Ubah liburan', [const F('nama', 'Nama liburan', wajib: true), F('tujuan', 'Tujuan', saran: [for (final k in db.kota) k.nama]), F('mulai', 'Berangkat', t: T.tanggal, wajib: true, def: hariIni), F('akhir', 'Pulang', t: T.tanggal, wajib: true, def: hariIni), const F('anggaran', 'Anggaran', t: T.uang), const F('mata', 'Mata uang di sana', t: T.pilih, o: {'': 'Rupiah', ...mataUang})], nilai: t ?? {if (w.isNotEmpty) ...{'mulai': w.first, 'akhir': w.last, 'tujuan': ?kota, if (kota != null) 'nama': 'Liburan $kota'}, ...awal}, hapus: t != null, cek: (o) => o.s('akhir').compareTo(o.s('mulai')) < 0 ? 'Tanggal pulang lebih awal dari berangkat.' : null);
  if (o == null || !c.mounted) return null;
  if (o['__hapus'] == true) {
    final F = db.foto(t!.s('id')); final x = await showDialog<int>(context: c, builder: (c) => AlertDialog(title: Text('Hapus ${t['nama']}?', style: judul(22, c.w.ink)), content: Text(F.isEmpty ? 'Rencana dan daftar bawaan ikut terhapus.' : 'Album ini berisi ${F.length} foto. Foto bisa tetap disimpan di Harikita tanpa album.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text('Batal', style: TextStyle(color: c.w.ink))), if (F.isNotEmpty) TextButton(onPressed: () => Navigator.pop(c, 2), child: Text('Hapus dengan foto', style: TextStyle(color: c.w.aksen))), TextButton(onPressed: () => Navigator.pop(c, 1), child: Text(F.isEmpty ? 'Hapus' : 'Simpan foto', style: TextStyle(color: c.w.aksen)))]));
    if (x == null) return null; if (x == 2) await db.buangFoto(F); if (x == 1) await db.putBanyak({for (final f in F) f.s('id'): {...f, 'trip': ''}}); await db.buang([t.s('id')]);
    pesan('${t['nama']} dihapus', urung: () async { await db.put(t); x == 2 ? await db.urungFoto(F) : await db.putBanyak({for (final f in F) f.s('id'): f}); }); if (c.mounted) Navigator.maybePop(c); return null;
  }
  // liburan yang digeser tanggalnya membawa serta rencananya
  final geser = t == null || t.s('mulai').compareTo(hariIni) <= 0 ? 0 : selisih(t.s('mulai'), o.s('mulai')), R = t?.ld('rencana') ?? const <Doc>[];
  final id = await db.put({'bawa': <Doc>[], ...awal, ...?t, ...o, 'rencana': [for (final r in R) if (geser == 0) r else {...r, 'tgl': () { final h = hariMaju(r.s('tgl'), geser); return h.compareTo(o.s('akhir')) > 0 ? o['akhir'] : h.compareTo(o.s('mulai')) < 0 ? o['mulai'] : h; }()}], 'k': 'trip'});
  if (geser != 0 && R.isNotEmpty) pesan('Rencananya ikut bergeser ${geser.abs()} hari');
  if (masuk.isNotEmpty) await db.putBanyak({for (final i in masuk) if (db.docs[i] != null) i: {...db.docs[i]!, 'trip': id}});
  if (t == null && c.mounted) bukaTrip(c, id); return id;
}

/// Liburan yang sedang berjalan, atau yang paling dekat berangkat.
Doc? get tripUtama => tripKini() ?? ([for (final t in db.all('trip')) if (t.s('mulai').compareTo(hariIni) > 0) t]..sort((a, b) => a.s('mulai').compareTo(b.s('mulai')))).firstOrNull;
class HalamanLiburan extends StatelessWidget {
  const HalamanLiburan(this.pindah, {super.key}); final Pindah pindah;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final pos = db.posisi, utama = tripUtama, F = db.foto(), T = [for (final t in db.all('trip')) if (t['id'] != utama?['id']) t]..sort((a, b) => b.s('mulai').compareTo(a.s('mulai'))), lepas = F.where((f) => db.docs[f['trip']] == null).toList(), titik = F.where(adaTitik).toList(), w = context.w, tahun = db.hitung('tahunKilas$hariIni', tahunKilas), kota = pasporku.cap.length;
    return GulirKepala(
      kepala: Hero2(latar: pos != null && pos.foto != null ? gambarSampul(pos.foto) : null, tinggi: 344, anak: [
        Row(children: [Expanded(child: Text(pos == null ? 'Liburan' : pos.kini ? 'Anda sedang di' : 'Terakhir di', style: tebal.copyWith(fontSize: 16))), IconButton(tooltip: 'Cari', style: IconButton.styleFrom(backgroundColor: const Color(0x4D2A0713), minimumSize: const Size(44, 44)), onPressed: () => bukaCari(context, pindah), icon: const Icon(Icons.search_rounded, color: Colors.white, size: 22))]), const SizedBox(height: 12),
        Text(pos == null ? 'Lagi liburan di mana?' : namaKota(pos.d), style: judul(44, Colors.white)), const SizedBox(height: 4),
        Text(pos == null ? 'Masukkan foto, dan Harikita membaca lokasinya' : [if (pos.d.s('tempat').isNotEmpty && pos.d['tempat'] != namaKota(pos.d)) pos.d.s('tempat'), if (pos.d.s('negara').isNotEmpty && pos.d['negara'] != namaKota(pos.d)) pos.d.s('negara'), tglP(pos.d.s('waktu'))].join(', ')), const SizedBox(height: 20),
        Wrap(spacing: 12, runSpacing: 12, children: [Tombol('Tambah foto', () => tambahFoto(context), gaya: Gaya.emas, ikon: Icons.add_photo_alternate_outlined), const _CekLokasi()]),
      ]),
      isi: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (utama != null) Muncul(KartuUtama(utama, key: ValueKey(utama['id']))),
        const SizedBox(height: 16), const Muncul(ke: 1, KartuPaspor()), const DeretBuku(),
        Kepala('Album liburan', kecil: true, aksi: Tombol('Baru', () => ubahTrip(context), ikon: Icons.add, gaya: T.isEmpty && utama == null ? Gaya.utama : Gaya.lembut)),
        if (T.isEmpty && utama == null) Kosong('Rencanakan liburan pertama', 'Catat tanggal, anggaran, dan barang bawaan. Foto yang tanggalnya cocok masuk sendiri ke albumnya.', aksi: Tombol('Buat liburan', () => ubahTrip(context)), ikon: Icons.luggage_outlined)
        else if (T.isEmpty) Text('Liburan yang sudah selesai tersimpan di sini', style: TextStyle(color: w.redup)) else DeretAlbum(T.take(5).toList()),
        if (T.length > 5) Padding(padding: const EdgeInsets.only(top: 12), child: Tombol('Lihat ${T.length} album', () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HalamanAlbum())), gaya: Gaya.lembut, penuh: true)),
        if (lepas.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Grup([Baris(ikon: Icons.photo_outlined, warna: Warnanya.netral, judulnya: 'Belum masuk album', ket: '${ribuan(lepas.length)} foto', aksi: Icon(Icons.chevron_right_rounded, color: w.redup), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HalamanLepas())))])),
        if (Asli.ada) const AjakDrive(),
        if (tahun != null) Padding(padding: const EdgeInsets.only(top: 28), child: KartuKilas(db.hitung('kilas$tahun$hariIni', () => kilasTahun(tahun, F, db.all('trip'), db.kota, hariIni)))),
        ...bagianImpian(context),
        if (titik.isNotEmpty || pos != null) ...[Kepala('Jejak perjalanan', kecil: true, aksi: Text('${ribuan(F.length)} foto, $kota kota', style: TextStyle(fontSize: 14, color: w.redup))), PetaMini(titik, 'Jejak perjalanan', pusat: db.docs['posisi'])],
      ])),
    );
  });
}
/// Album dengan ukuran berselang: satu lebar, lalu dua berdampingan.
class DeretAlbum extends StatelessWidget {
  const DeretAlbum(this.t, {super.key}); final List<Doc> t;
  @override
  Widget build(BuildContext context) {
    final R = <Widget>[]; var i = 0, b = 0;
    while (i < t.length) { final dua = b.isOdd && i + 1 < t.length; if (b > 0) R.add(const SizedBox(height: 12)); R.add(Muncul(ke: b, dua ? Row(children: [Expanded(child: KartuTrip(t[i], tinggi: 184, kecil: true)), const SizedBox(width: 12), Expanded(child: KartuTrip(t[i + 1], tinggi: 184, kecil: true))]) : KartuTrip(t[i], tinggi: b == 0 ? 208 : 168))); i += dua ? 2 : 1; b++; }
    return Column(children: R);
  }
}
/// Semua album, dikelompokkan per tahun.
class HalamanAlbum extends StatelessWidget {
  const HalamanAlbum({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) { final G = <String, List<Doc>>{}; for (final t in [...db.all('trip')]..sort((a, b) => b.s('mulai').compareTo(a.s('mulai')))) { (G[t.s('mulai').substring(0, 4)] ??= []).add(t); } return Scaffold(appBar: AppBar(title: const Text('Semua album')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 40), children: [for (final e in G.entries) ...[Kepala(e.key, kecil: true, aksi: Text('${e.value.length} liburan', style: TextStyle(color: context.w.redup))), DeretAlbum(e.value)]])); });
}
/// Kartu besar untuk liburan yang sedang berjalan atau yang berikutnya, berisi hal yang paling berguna saat itu.
class KartuUtama extends StatefulWidget { const KartuUtama(this.t, {super.key, this.ringkas = false}); final Doc t; final bool ringkas; @override State<KartuUtama> createState() => _KartuUtamaState(); }
class _KartuUtamaState extends State<KartuUtama> {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) Cuaca.segarkan(widget.t); }); }
  Widget _butir(IconData i, String a, {String? ket, String? tab}) => InkWell(onTap: () => bukaTrip(context, widget.t.s('id'), tab: tab), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 1), child: Icon(i, size: 20, color: context.w.redup)), const SizedBox(width: 12), Expanded(child: Text(a, style: const TextStyle(fontSize: 15, height: 1.35))), if (ket != null) Padding(padding: const EdgeInsets.only(left: 12), child: Text(ket, style: tebal.copyWith(fontSize: 14, color: context.w.redup)))])));
  @override
  Widget build(BuildContext context) {
    final t = widget.t, id = t.s('id'), w = context.w, jalan = t.s('mulai').compareTo(hariIni) <= 0, n = selisih(t.s('mulai'), t.s('akhir')) + 1, k = selisih(t.s('mulai'), hariIni) + 1, c = Cuaca.isi(t)[jalan ? hariIni : t.s('mulai')], a = t.n('anggaran');
    final R = [for (final r in t.ld('rencana')) if (r['tgl'] == hariIni) r]..sort((a, b) => a.s('jam').compareTo(b.s('jam'))), jam = '${p2(DateTime.now().hour)}:${p2(DateTime.now().minute)}', next = R.where((r) => r.s('jam').isEmpty || r.s('jam').compareTo(jam) >= 0).firstOrNull;
    final pakai = [for (final x in db.tx) if (x['trip'] == id && x['tipe'] != 'masuk') x].fold<num>(0, (s, x) => s + x.n('jml')), S = kesiapan(t, db.all('dok')), siap = S.where((s) => s.f >= 1).length;
    return Container(clipBehavior: Clip.antiAlias, decoration: hiasKartu(context), child: Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Tekan(label: 'Buka ${t['nama']}', onTap: () => bukaTrip(context, id), child: SizedBox(height: (widget.ringkas ? 128 : 168) * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4), child: Stack(fit: StackFit.expand, children: [gambarSampul(sampul(t), untuk: t.s('nama')), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.1, 1], colors: [Color(0x1A2A0713), Color(0xE62A0713)]))), Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [Text(jalan ? 'Sedang berjalan' : 'Liburan berikutnya', style: const TextStyle(fontSize: 14, color: Colors.white)), Text(t.s('nama'), maxLines: 1, overflow: TextOverflow.ellipsis, style: judul(26, Colors.white)), Text(rentang(t), style: const TextStyle(fontSize: 14, color: Colors.white))])), if (c != null) Positioned(right: 12, top: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xCC2A0713), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(ikonCuaca(c.kode), size: 18, color: emas), const SizedBox(width: 6), Text('${c.maks.round()}°', style: tebal.copyWith(fontSize: 14, color: Colors.white))])))]))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (jalan) ...[Row(children: [Expanded(child: Text('Hari ke-$k dari $n', style: judul(18, w.ink))), if (k == n) Text('Hari terakhir', style: TextStyle(fontSize: 14, color: w.redup))]), const SizedBox(height: 10), Batang(k / n, warna: emas), const SizedBox(height: 8), _butir(Icons.schedule, next == null ? (R.isEmpty ? 'Belum ada rencana untuk hari ini' : 'Rencana hari ini sudah selesai') : next.s('teks'), ket: next?.s('jam').isEmpty ?? true ? null : next!.s('jam'), tab: 'rencana'), if (pakai > 0 || a > 0) _butir(Icons.payments_outlined, a > 0 ? 'Terpakai ${rp(pakai)} dari ${rp(a)}' : 'Terpakai ${rp(pakai)}', tab: 'biaya'), const SizedBox(height: 12), Row(children: [Expanded(child: Tombol(ceritaTgl(t, hariIni) == null ? 'Tulis cerita' : 'Buka cerita', () => tulisCerita(context, id, hariIni), penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Catat biaya', () => catat(context, awal: {'tipe': 'keluar', 'kat': 'Liburan', 'trip': id}), gaya: Gaya.lembut, penuh: true))])]
        else ...[Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${hariKe(t.s('mulai'))}', style: judul(40, w.ink)), TextSpan(text: ' hari lagi', style: TextStyle(fontSize: 17, color: w.redup))]))), Text('$siap dari ${S.length} siap', style: tebal.copyWith(fontSize: 14, color: siap == S.length ? w.biru : w.redup))]), const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [for (final s in S) Cip(s.nama, () => bukaTrip(context, id, tab: s.tab), ikon: s.f >= 1 ? Icons.check_circle : Icons.circle_outlined)])],
      ])),
    ])));
  }
}
class _CekLokasi extends StatefulWidget { const _CekLokasi(); @override State<_CekLokasi> createState() => _CekLokasiState(); }
class _CekLokasiState extends State<_CekLokasi> {
  bool s = false;
  @override
  Widget build(BuildContext context) => Tombol(s ? 'Mencari…' : 'Saya di mana?', s ? null : () async { setState(() => s = true); final g = await cekPosisi(); if (!mounted) return; setState(() => s = false); pesan(g ?? 'Anda sedang di ${namaTempat(db.docs['posisi']!)}'); }, gaya: Gaya.putih, ikon: Icons.my_location);
}
class KartuTrip extends StatelessWidget {
  const KartuTrip(this.t, {super.key, this.tinggi = 208, this.kecil = false}); final Doc t; final double tinggi; final bool kecil;
  @override
  Widget build(BuildContext context) => Tekan(label: 'Buka ${t['nama']}', onTap: () => bukaTrip(context, t.s('id')), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: tinggi * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4), width: double.infinity, child: Stack(fit: StackFit.expand, children: [
    gambarSampul(sampul(t), untuk: t.s('nama')), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.25, 1], colors: [Colors.transparent, Color(0xE62A0713)]))),
    Padding(padding: EdgeInsets.all(kecil ? 12 : 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [Text(t.s('nama'), maxLines: 2, overflow: TextOverflow.ellipsis, style: judul(kecil ? 18 : 24, Colors.white)), const SizedBox(height: 2), Text([kecil ? tglP(t.s('mulai')).substring(tglP(t.s('mulai')).indexOf(' ') + 1) : rentang(t), if (t.s('mulai').compareTo(hariIni) > 0) kapan(t.s('mulai')) else if (db.foto(t.s('id')).length case final n when n > 0) '${ribuan(n)} foto'].join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.3, color: Colors.white))])),
  ]))));
}
class PetaMini extends StatelessWidget {
  const PetaMini(this.f, this.j, {super.key, this.rute = false, this.pusat}); final List<Doc> f; final String j; final bool rute; final Doc? pusat;
  @override
  Widget build(BuildContext context) => Tekan(label: 'Buka peta', onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: Text(j)), body: Peta(f, rute: rute, pusat: pusat, buka: (x) => showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true, builder: (c) => ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .7), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('${namaKota(x.last)}, ${ribuan(x.length)} foto', style: judul(24, c.w.ink))), Flexible(child: GridView.builder(shrinkWrap: true, padding: const EdgeInsets.all(3), gridDelegate: _grid, itemCount: x.length, itemBuilder: (_, i) => KotakFoto(x[i], () => lihat(context, x, i), hero: false)))]))))))), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: SizedBox(height: 250, child: IgnorePointer(child: Peta(f, gerak: false, rute: rute, pusat: pusat)))));
}
const _grid = SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 135, mainAxisSpacing: 3, crossAxisSpacing: 3);
void lihat(BuildContext c, List<Doc> f, int i) => Navigator.push(c, PageRouteBuilder<void>(transitionDuration: const Duration(milliseconds: 320), pageBuilder: (_, _, _) => LihatFoto([for (final x in f) x.s('id')], i), transitionsBuilder: (_, a, _, ch) => FadeTransition(opacity: a, child: ch)));
class KotakFoto extends StatelessWidget {
  const KotakFoto(this.f, this.onTap, {super.key, this.onLong, this.pilih, this.hero = true}); final Doc f; final VoidCallback onTap; final VoidCallback? onLong; final bool? pilih; final bool hero;
  @override
  Widget build(BuildContext context) {
    final p = pilih == true; Widget g = Image.file(db.kecil(f), fit: BoxFit.cover, cacheWidth: 380, width: double.infinity, height: double.infinity, errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined, color: context.w.redup)); if (hero) g = Hero(tag: 'f${f['id']}', child: g);
    return Semantics(button: true, selected: pilih, label: '${f.b('video') ? 'Video' : 'Foto'} ${namaKota(f)} ${tglP(f.s('waktu'))}', child: GestureDetector(onTap: onTap, onLongPress: onLong, child: Stack(fit: StackFit.expand, children: [ColoredBox(color: context.w.tint), AnimatedPadding(duration: const Duration(milliseconds: 140), padding: EdgeInsets.all(p ? 9 : 0), child: ClipRRect(borderRadius: BorderRadius.circular(p ? 10 : 0), child: g)), if (f.b('video')) Positioned(right: 5, bottom: 5, child: CapVideo(f.n('dur'))), if (f.b('suka')) const Positioned(left: 6, bottom: 6, child: Icon(Icons.favorite, size: 17, color: Colors.white, shadows: [Shadow(blurRadius: 4)])), if (pilih != null) Positioned(right: 5, top: 5, child: Container(width: 24, height: 24, decoration: BoxDecoration(shape: BoxShape.circle, color: p ? merah : Colors.black26, border: Border.all(color: Colors.white, width: 2)), child: p ? const Icon(Icons.check, size: 15, color: Colors.white) : null))])));
  }
}

/// Kisi foto per hari dengan mode pilih banyak.
mixin PilihBanyak<S extends StatefulWidget> on State<S> {
  Set<String>? pil; String saring = '';
  List<Widget> kisi(BuildContext c, List<Doc> F) {
    final kota = <String, int>{}; for (final f in F) { final k = namaKota(f); kota[k] = (kota[k] ?? 0) + 1; } final suka = F.where((f) => f.b('suka')).length;
    final S = [for (final f in F) if (saring.isEmpty || (saring == '♥' ? f.b('suka') : saring == '?' ? namaKota(f).isEmpty : namaKota(f) == saring)) f]; if (S.isEmpty && saring.isNotEmpty) { saring = ''; return kisi(c, F); }
    final hari = <String, List<int>>{}; for (final (i, f) in S.indexed) { (hari[f.s('waktu').substring(0, 10)] ??= []).add(i); }
    void tukar(Iterable<String> i, {bool? jadi}) => setState(() { final s = pil ??= {}; for (final x in i) { (jadi ?? !s.contains(x)) ? s.add(x) : s.remove(x); } if (s.isEmpty) pil = null; });
    return [
      if (kota.length > 1 || suka > 0) SliverToBoxAdapter(child: SizedBox(height: 54, child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 6), scrollDirection: Axis.horizontal, children: [for (final (k, l) in [('', 'Semua'), if (suka > 0) ('♥', 'Favorit $suka'), for (final e in kota.entries) if (e.key.isNotEmpty) (e.key, '${e.key} ${e.value}'), if (kota.containsKey('')) ('?', 'Tanpa lokasi ${kota['']}')]) Padding(padding: const EdgeInsets.only(right: 8), child: Cip(l, () => setState(() => saring = k), aktif: k == saring))]))),
      for (final e in hari.entries) ...[
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 8), child: Row(children: [Expanded(child: Text(tglHari(e.key), style: judul(18, c.w.ink))), if (pil != null) TextButton(onPressed: () { final id = e.value.map((i) => S[i].s('id')); tukar(id, jadi: !id.every(pil!.contains)); }, child: Text('Pilih hari ini', style: TextStyle(color: c.w.aksen))) else Padding(padding: const EdgeInsets.only(right: 8), child: Text('${e.value.length} foto', style: TextStyle(color: c.w.redup)))]))),
        SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 3), sliver: SliverGrid.builder(gridDelegate: _grid, itemCount: e.value.length, itemBuilder: (_, n) { final i = e.value[n], f = S[i], id = f.s('id'); return KotakFoto(f, () => pil == null ? lihat(c, S, i) : tukar([id]), onLong: () { HapticFeedback.mediumImpact(); tukar([id], jadi: true); }, pilih: pil?.contains(id)); })),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 120)),
    ];
  }
  Widget? bilah(BuildContext c, List<Doc> F) {
    if (pil == null) return null; List<Doc> d() => [for (final f in F) if (pil!.contains(f['id'])) f]; void beres() => setState(() => pil = null);
    Widget b(IconData i, String t, VoidCallback f) => Expanded(child: InkWell(onTap: f, child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(i, color: c.w.aksen), Text(t, style: const TextStyle(fontSize: 12.5))]))));
    return Material(color: c.w.bg, elevation: 12, child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [Padding(padding: const EdgeInsets.fromLTRB(20, 4, 8, 0), child: Row(children: [Expanded(child: Text('${ribuan(pil!.length)} dipilih', style: tebal)), TextButton(onPressed: () => setState(() => pil = {for (final f in F) f.s('id')}), child: Text('Semua', style: TextStyle(color: c.w.aksen))), TextButton(onPressed: beres, child: Text('Batal', style: TextStyle(color: c.w.ink)))])), Row(children: [
      b(Icons.ios_share, 'Bagikan', () => bagikan(d())), b(Icons.place_outlined, 'Lokasi', () async { await ubahLokasi(c, d()); if (mounted) beres(); }), b(Icons.drive_file_move_outline, 'Pindah', () async { final x = d(); final t = await pilihAlbum(c); if (t == null || !c.mounted) return; if (t == 'baru') { await ubahTrip(c, null, [for (final f in x) f.s('id')]); } else { await db.putBanyak({for (final f in x) f.s('id'): {...f, 'trip': t}}); pesan('${x.length} foto dipindahkan'); } if (mounted) beres(); }), b(Icons.delete_outline, 'Hapus', () { hapusFoto(d()); beres(); }),
    ])])));
  }
}
Future<String?> pilihAlbum(BuildContext c) => showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [Text('Masukkan ke album', style: judul(24, c.w.ink)), Baris(ikon: Icons.add, judulnya: 'Album baru', onTap: () => Navigator.pop(c, 'baru')), for (final t in db.all('trip')) Baris(ikon: Icons.luggage_outlined, biru: true, judulnya: t.s('nama'), ket: rentang(t), onTap: () => Navigator.pop(c, t.s('id')))]));

class HalamanLepas extends StatefulWidget { const HalamanLepas({super.key}); @override State<HalamanLepas> createState() => _HalamanLepasState(); }
class _HalamanLepasState extends State<HalamanLepas> with PilihBanyak {
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) { final F = [for (final f in db.foto()) if (db.docs[f['trip']] == null) f]; return PopScope(canPop: pil == null, onPopInvokedWithResult: (d, _) { if (!d) setState(() => pil = null); }, child: Scaffold(appBar: AppBar(title: const Text('Belum masuk album')), bottomNavigationBar: bilah(context, F), body: F.isEmpty ? const Center(child: Text('Semua foto sudah punya album.')) : CustomScrollView(slivers: kisi(context, F)))); });
}

class HalamanTrip extends StatefulWidget { const HalamanTrip(this.id, {super.key, this.tab}); final String id; final String? tab; @override State<HalamanTrip> createState() => _HalamanTripState(); }
class _HalamanTripState extends State<HalamanTrip> with PilihBanyak {
  late String? tab = widget.tab; final baru = TextEditingController(), gulir = ScrollController(); bool lipat = false; double _batas = 280;
  @override
  void initState() { super.initState(); gulir.addListener(() { final x = gulir.offset > _batas; if (x != lipat) setState(() => lipat = x); }); }
  @override
  void dispose() { baru.dispose(); gulir.dispose(); super.dispose(); }
  void _ke(String x) => setState(() { tab = x; pil = null; });
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final t = db.get(widget.id); if (t == null) return const Scaffold();
    final w = context.w, F = db.foto(widget.id), kota = {for (final f in F) if (namaKota(f).isNotEmpty) namaKota(f)}.length, titik = F.where(adaTitik).toList(), belum = t.s('mulai').compareTo(hariIni) > 0, skala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4), tinggi = 300 + 40 * skala; tab ??= belum && F.isEmpty ? 'rencana' : 'cerita'; _batas = tinggi - kToolbarHeight - 40;
    final pakai = [for (final x in db.tx) if (x['trip'] == t['id'] && x['tipe'] != 'masuk') x].fold<num>(0, (s, x) => s + x.n('jml'));
    Widget tombol(IconData i, String l, VoidCallback f) => Padding(padding: const EdgeInsets.all(6), child: IconButton(tooltip: l, style: IconButton.styleFrom(backgroundColor: lipat ? Colors.transparent : const Color(0x73000000)), onPressed: f, icon: Icon(i, color: lipat ? w.ink : Colors.white)));
    return PopScope(canPop: pil == null, onPopInvokedWithResult: (d, _) { if (!d) setState(() => pil = null); }, child: Scaffold(
      bottomNavigationBar: tab == 'foto' && pil != null ? bilah(context, F) : const BilahImpor(),
      floatingActionButton: (tab == 'foto' || tab == 'cerita') && pil == null && F.isNotEmpty ? FloatingActionButton.extended(tooltip: 'Tambah foto', isExtended: !lipat, backgroundColor: w.utama, foregroundColor: Colors.white, elevation: 2, onPressed: () => tambahFoto(context, trip: widget.id), icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('Tambah foto', style: tebal)) : null,
      body: CustomScrollView(controller: gulir, slivers: [
        SliverAppBar(pinned: true, expandedHeight: tinggi, backgroundColor: w.bg, surfaceTintColor: Colors.transparent, scrolledUnderElevation: 0, automaticallyImplyLeading: false, titleSpacing: 4, systemOverlayStyle: lipat && !w.g ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light, leading: tombol(Icons.arrow_back, 'Kembali', () => Navigator.maybePop(context)), actions: [tombol(Icons.edit_location_alt_outlined, 'Ganti nama tempat', () => bukaNamaTempat(context, trip: widget.id)), tombol(Icons.edit_outlined, 'Ubah liburan', () => ubahTrip(context, t))],
          title: ExcludeSemantics(excluding: !lipat, child: AnimatedOpacity(opacity: lipat ? 1 : 0, duration: const Duration(milliseconds: 180), child: Text(t.s('nama'), maxLines: 1, overflow: TextOverflow.ellipsis, style: judul(20, w.ink)))), flexibleSpace: _Sampul(t, sampul(t), tinggi)),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(children: [
          DeretAngka([('${selisih(t.s('mulai'), t.s('akhir')) + 1}', 'hari'), if (F.isNotEmpty) ...[('$kota', 'kota'), (ribuan(F.length), 'foto')] else ('${t.ld('rencana').length}', 'kegiatan'), (pakai >= 1000000 ? 'Rp${(pakai / 1000000).toStringAsFixed(pakai >= 10000000 ? 0 : 1).replaceAll('.', ',')} jt' : rp(pakai), 'terpakai')]), const SizedBox(height: 24),
          DeretPintas(F.isEmpty ? [(ikon: Icons.add_photo_alternate_outlined, teks: 'Tambah foto', warna: Warnanya.emas, buka: () => tambahFoto(context, trip: widget.id)), (ikon: Icons.add_task_rounded, teks: 'Kegiatan', warna: Warnanya.biru, buka: () { _ke('rencana'); _kegiatan(t); }), (ikon: Icons.confirmation_number_outlined, teks: 'Tiket', warna: Warnanya.merah, buka: () { _ke('berkas'); isiDok(context, trip: widget.id); }), (ikon: Icons.photo_camera_outlined, teks: 'Kamera', warna: Warnanya.netral, buka: () => pilihKamera(context, widget.id)), (ikon: Icons.menu_book_outlined, teks: 'Buku', warna: Warnanya.netral, buka: () => bukaRak(context, trip: widget.id))]
            : [(ikon: Icons.play_arrow_rounded, teks: 'Putar', warna: Warnanya.emas, buka: () => putar(context, F, t.s('nama'))), (ikon: Icons.auto_awesome_motion_outlined, teks: 'Kilas', warna: Warnanya.merah, buka: () => putarKilas(context, kilasTrip(t, F, db.kota, hariIni))), (ikon: Icons.menu_book_outlined, teks: 'Buku', warna: Warnanya.biru, buka: () => bukaRak(context, trip: widget.id)), (ikon: Icons.photo_camera_outlined, teks: 'Kamera', warna: Warnanya.netral, buka: () => pilihKamera(context, widget.id)), (ikon: Icons.mail_outline_rounded, teks: 'Kartu pos', warna: Warnanya.netral, buka: () => buatKartu(context, F, trip: t))]),
          if (jumlahSiapCuci(widget.id) case final n when n > 0) Padding(padding: const EdgeInsets.only(top: 24), child: PanelFilm(widget.id, n)),
        ]))),
        SliverPersistentHeader(pinned: true, delegate: _TabTetap(28 + 22 * MediaQuery.textScalerOf(context).scale(1), DeretTab(const {'cerita': 'Cerita', 'foto': 'Foto', 'rencana': 'Rencana', 'bawa': 'Bawaan', 'biaya': 'Biaya', 'berkas': 'Berkas'}, tab!, _ke))),
        if (tab == 'foto') ...[
          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: Grup([Baris(ikon: Icons.group_outlined, warna: Warnanya.emas, judulnya: 'Album bersama', ket: penyumbang(F).isEmpty ? 'Gabungkan foto dengan teman seperjalanan' : 'Ada foto dari ${penyumbang(F).keys.take(3).join(', ')}', aksi: Icon(Icons.chevron_right_rounded, color: w.redup), onTap: () => bukaAlbum(context, widget.id))]))),
          if (F.isEmpty) _kotak([const SizedBox(height: 12), Kosong('Isi album kenangan', 'Pilih foto sebanyak apa pun sekaligus. Harikita mencari foto dari tanggal liburan ini dan membaca lokasinya.', aksi: Tombol('Tambah foto', () => tambahFoto(context, trip: widget.id)), ikon: Icons.photo_library_outlined)]),
          if (titik.isNotEmpty) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 4), child: PetaMini(titik, t.s('nama'), rute: true))),
          if (F.isNotEmpty) ...kisi(context, F),
        ] else _kotak(switch (tab) { 'rencana' => _rencana(context, t), 'bawa' => _bawa(context, t), 'berkas' => dokTrip(context, t), 'biaya' => _biaya(context, t), _ => [if (Cuaca.boleh && Cuaca.perlu(t)) Padding(padding: const EdgeInsets.only(top: 16), child: PanelCuaca(widget.id)), ...ceritaTrip(context, t)] }),
      ])));
  });
  Widget _kotak(List<Widget> w) => SliverPadding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 96), sliver: SliverList.list(children: w));

  Future<void> _kegiatan(Doc t, [Doc? r, String teks = '', String? tgl]) async {
    final o = await isian(context, r == null ? 'Tambah kegiatan' : 'Ubah kegiatan', [F('teks', 'Kegiatan', wajib: true, saran: teks.isEmpty ? const ['Berangkat', 'Check-in penginapan', 'Makan siang', 'Makan malam', 'Belanja oleh-oleh', 'Pulang'] : const []), F('tgl', 'Tanggal', t: T.tanggal, wajib: true, def: tgl ?? (hariIni.compareTo(t.s('mulai')) >= 0 && hariIni.compareTo(t.s('akhir')) <= 0 ? hariIni : t['mulai'])), const F('jam', 'Jam', t: T.jam), F('tempat', 'Tempat', saran: ideTempat(tujuanAsli(t), db.kota), h: 'Diisi supaya petunjuk arahnya bisa dibuka di peta'), const F('cat', 'Catatan')], nilai: r ?? (teks.isEmpty ? null : {'teks': teks, 'tempat': teks}), hapus: r != null, cek: (o) => o.s('tgl').compareTo(t.s('mulai')) < 0 || o.s('tgl').compareTo(t.s('akhir')) > 0 ? 'Pilih tanggal antara ${tglPendek(t.s('mulai'))} dan ${tglP(t.s('akhir'))}.' : null);
    if (o == null) return; final d = db.get(t.s('id')); if (d == null) return; final R = d.ld('rencana').where((x) => x['id'] != r?['id']).toList(); if (o['__hapus'] == true) { pesan('Kegiatan dihapus', urung: () => db.put(d)); } else { R.add({...o, 'id': r?['id'] ?? db.baru()}); } await db.put({...d, 'rencana': R});
  }
  List<Widget> _rencana(BuildContext c, Doc t) {
    final w = c.w, R = t.ld('rencana')..sort((a, b) => (a.s('tgl') + a.s('jam')).compareTo(b.s('tgl') + b.s('jam'))), C = Cuaca.isi(t), hari = <String, List<Doc>>{}, ide = ideTempat(tujuanAsli(t), db.kota, sudah: [for (final r in R) ...[r.s('teks'), if (r.s('tempat').isNotEmpty) r.s('tempat')]]); for (final r in R) { (hari[r.s('tgl')] ??= []).add(r); }
    return [if (t.s('mulai').compareTo(hariIni) > 0) Padding(padding: const EdgeInsets.only(top: 16), child: PanelSiap(t, _ke)), if (Cuaca.perlu(t)) Padding(padding: const EdgeInsets.only(top: 12), child: PanelCuaca(widget.id)),
      Kepala('Rencana perjalanan', kecil: true, aksi: Row(mainAxisSize: MainAxisSize.min, children: [if (R.isNotEmpty) IconButton(tooltip: 'Kirim rencana ke teman', onPressed: () => kirimRencana(t), icon: Icon(Icons.ios_share, size: 22, color: w.ink)), Tombol('Tambah', () => _kegiatan(t), ikon: Icons.add, gaya: R.isEmpty ? Gaya.utama : Gaya.lembut)])),
      if (R.isEmpty) Text('Susun kegiatan per hari supaya tidak ada yang terlewat', style: TextStyle(color: w.redup)),
      for (final (n, e) in hari.entries.indexed) Muncul(ke: n, Padding(padding: EdgeInsets.only(top: n == 0 ? 0 : 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('Hari ke-${selisih(t.s('mulai'), e.key) + 1}, ${tglHari(e.key)}', style: tebal.copyWith(color: e.key == hariIni ? w.aksen : w.ink))), if (C[e.key] case final x?) ...[Icon(ikonCuaca(x.kode), size: 18, color: w.redup), const SizedBox(width: 4), Text('${x.maks.round()}°', style: TextStyle(fontSize: 14, color: w.redup))], IconButton(tooltip: 'Tambah kegiatan ${tglPendek(e.key)}', visualDensity: VisualDensity.compact, onPressed: () => _kegiatan(t, null, '', e.key), icon: Icon(Icons.add, size: 20, color: w.redup))]), const SizedBox(height: 4),
        Grup([for (final r in e.value) InkWell(onTap: () => _kegiatan(t, r), child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 4, 12), child: Row(children: [SizedBox(width: 56 * MediaQuery.textScalerOf(c).scale(1).clamp(1.0, 1.5), child: Text(r.s('jam').isEmpty ? 'Bebas' : r.s('jam'), style: judul(16, r.s('jam').isEmpty ? w.redup : w.biru))), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.s('teks'), style: tebal.copyWith(height: 1.3)), if (r.s('cat').isNotEmpty || r.s('tempat').isNotEmpty && r['tempat'] != r['teks']) Text([if (r['tempat'] != r['teks'] && r.s('tempat').isNotEmpty) r.s('tempat'), if (r.s('cat').isNotEmpty) r.s('cat')].join('. '), style: TextStyle(fontSize: 14, height: 1.35, color: w.redup))])), if (r.s('tempat').isNotEmpty) IconButton(tooltip: 'Petunjuk arah ke ${r['tempat']}', onPressed: () async { if (!await Asli.peta('${r['tempat']}, ${t['tujuan']}')) pesan('Tidak ada aplikasi peta di HP ini'); }, icon: Icon(Icons.directions_outlined, color: w.biru)) else const SizedBox(width: 12, height: 40)])))]),
      ]))),
      if (ide.isNotEmpty) ...[Kepala('Ide tempat', kecil: true, aksi: Text(t.s('tujuan'), style: TextStyle(fontSize: 14, color: w.redup))), Wrap(spacing: 8, runSpacing: 8, children: [for (final x in ide) Cip(x, () => _kegiatan(t, null, x), ikon: Icons.add)]), const SizedBox(height: 12), Text('Periksa jam buka dan tiketnya sebelum berangkat', style: TextStyle(fontSize: 14, color: w.redup))],
    ];
  }
  List<Widget> _bawa(BuildContext c, Doc t) {
    final w = c.w, B = t.ld('bawa'), ok = B.where((b) => b.b('ok')).length; void tambah() { final x = baru.text.trim(); if (x.isEmpty) return; baru.clear(); db.put({...t, 'bawa': [...B, {'t': x, 'ok': false}]}); }
    return [Kepala('Barang bawaan', kecil: true, aksi: Text('$ok dari ${B.length} siap', style: TextStyle(color: w.redup))), if (B.isNotEmpty) ...[Batang(bagian(ok, B.length), biru: true), const SizedBox(height: 16),
      Grup([for (final (i, b) in B.indexed) Row(children: [Expanded(child: CheckboxListTile(contentPadding: const EdgeInsets.only(left: 4), controlAffinity: ListTileControlAffinity.leading, activeColor: w.utama, checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)), value: b.b('ok'), title: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 200), style: TextStyle(fontFamily: 'Figtree', fontSize: 16, color: b.b('ok') ? w.redup : w.ink, decoration: b.b('ok') ? TextDecoration.lineThrough : null), child: Text(b.s('t'))), onChanged: (x) { HapticFeedback.selectionClick(); final n = [for (final (j, y) in B.indexed) j == i ? {...y, 'ok': x} : y]; db.put({...t, 'bawa': n}); if (x == true && n.every((y) => y['ok'] == true)) { hujan(c); pesan('Semua barang siap, selamat jalan'); } })), IconButton(tooltip: 'Hapus ${b['t']}', onPressed: () { db.put({...t, 'bawa': [...B]..removeAt(i)}); pesan('${b['t']} dihapus', urung: () => db.put(t)); }, icon: Icon(Icons.close, size: 19, color: w.redup))])]), const SizedBox(height: 16)],
      Row(children: [Expanded(child: TextField(controller: baru, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Tambah barang'), onSubmitted: (_) => tambah())), const SizedBox(width: 12), Tombol('Tambah', tambah)]), const SizedBox(height: 16), Text(B.isEmpty ? 'Atau mulai dari daftar jadi' : 'Tambahkan daftar jadi', style: TextStyle(fontSize: 14, color: w.redup)), const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final p in paketBawa.entries) Cip(p.key, () { final ada = {for (final b in B) b.s('t').toLowerCase()}; db.put({...t, 'bawa': [...B, for (final x in p.value) if (!ada.contains(x.toLowerCase())) {'t': x, 'ok': false}]}); }, ikon: Icons.add)])];
  }
  List<Widget> _biaya(BuildContext c, Doc t) {
    final w = c.w, X = [for (final x in db.tx) if (x['trip'] == t['id'] && x['tipe'] != 'masuk') x], k = X.fold<num>(0, (a, x) => a + x.n('jml')), a = t.n('anggaran'), hari = selisih(t.s('mulai'), t.s('akhir')) + 1, sisaHari = t.s('akhir').compareTo(hariIni) < 0 ? 0 : t.s('mulai').compareTo(hariIni) > 0 ? hari : hariKe(t.s('akhir')) + 1, g = db.get(t.s('goal'));
    final per = <String, num>{for (var i = 0; i < min(hari, 31); i++) hariMaju(t.s('mulai'), i): 0}; for (final x in X) { if (per.containsKey(x['tgl'])) per[x.s('tgl')] = per[x['tgl']]! + x.n('jml'); }
    return [Kepala('Biaya liburan', kecil: true, aksi: Tombol('Catat', () => catat(c, awal: {'tipe': 'keluar', 'kat': 'Liburan', 'trip': t['id']}), ikon: Icons.add)),
      Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a > 0 ? (k > a ? 'Lebih dari anggaran' : 'Sisa anggaran') : 'Terpakai', style: TextStyle(color: w.redup)), const SizedBox(height: 4), AngkaNaik(a > 0 ? (a - k).abs() : k, judul(36, k > a && a > 0 ? w.aksen : w.ink)), if (a > 0) ...[const SizedBox(height: 12), Batang(bagian(k, a)), const SizedBox(height: 8), Text('${rp(k)} dari ${rp(a)}', style: TextStyle(fontSize: 14, color: w.redup))], const SizedBox(height: 4), Text(a > k && sisaHari > 0 ? 'Cukup untuk ${rp((a - k) / sisaHari)} per hari selama $sisaHari hari' : 'Rata-rata ${rp(k / hari)} per hari', style: TextStyle(fontSize: 14, color: w.redup)), if (per.values.where((x) => x > 0).length > 1) ...[const SizedBox(height: 20), BiayaHarian(per)]])),
      if (g != null) Padding(padding: const EdgeInsets.only(top: 12), child: Grup([Baris(ikon: Icons.savings_outlined, biru: true, judulnya: g.s('nama'), ket: 'Terkumpul ${rp(g.n('kini'))} dari ${rp(g.n('target'))}', aksi: Icon(Icons.chevron_right_rounded, color: w.redup), onTap: () => nabung(c, g))])),
      ...bagianRombongan(c, t),
      Kepala('Pengeluaran', kecil: true, aksi: X.isEmpty ? null : Text('${X.length} catatan', style: TextStyle(fontSize: 14, color: w.redup))), if (X.isEmpty) Text('Belum ada pengeluaran untuk liburan ini', style: TextStyle(color: w.redup)) else Grup([for (final x in X) barisTx(c, x)])];
  }
}
Future<void> kirimRencana(Doc t) async { if (t.ld('rencana').isEmpty) return pesan('Susun rencananya dulu, lalu kirim ke teman seperjalanan'); await SharePlus.instance.share(ShareParams(text: teksRencana(t))); }
/// Sampul yang mengecil saat halaman digulir, gambarnya bergerak lebih lambat.
class _Sampul extends StatelessWidget {
  const _Sampul(this.t, this.f, this.tinggi); final Doc t; final Doc? f; final double tinggi;
  @override
  Widget build(BuildContext context) { final w = context.w, atas = MediaQuery.paddingOf(context).top; return LayoutBuilder(builder: (c, b) {
    final penuh = tinggi + atas, x = ((b.maxHeight - kToolbarHeight - atas) / (tinggi - kToolbarHeight)).clamp(0.0, 1.0), tampak = ((x - .25) / .5).clamp(0.0, 1.0);
    return ColoredBox(color: w.bg, child: Stack(clipBehavior: Clip.hardEdge, children: [
      Positioned(left: 0, right: 0, top: (b.maxHeight - penuh) * (c.tenang ? 1 : .55), height: penuh, child: Opacity(opacity: (x * 3).clamp(0.0, 1.0), child: Stack(fit: StackFit.expand, children: [gambarSampul(f, untuk: t.s('nama')), const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .3, 1], colors: [Color(0x802A0713), Color(0x1A2A0713), Color(0xE62A0713)])))]))),
      Positioned(left: 20, right: 20, bottom: 44, child: Opacity(opacity: tampak, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: emas, borderRadius: BorderRadius.circular(8)), child: Text(statusTrip(t), style: tebal.copyWith(fontSize: 14, color: const Color(0xFF3A0716)))), const SizedBox(height: 10), Text(t.s('nama'), maxLines: 2, overflow: TextOverflow.ellipsis, style: judul(36, Colors.white)), const SizedBox(height: 4), Text([rentang(t), if (t.s('tujuan').isNotEmpty) t.s('tujuan')].join(', '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, color: Colors.white))])))),
      Positioned(left: 0, right: 0, bottom: -1, child: Container(height: 25, decoration: BoxDecoration(color: w.bg, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))))),
    ]));
  }); }
}
class _TabTetap extends SliverPersistentHeaderDelegate {
  _TabTetap(this.t, this.child); final double t; final Widget child;
  @override
  double get minExtent => t;
  @override
  double get maxExtent => t;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => SizedBox.expand(child: child);
  @override
  bool shouldRebuild(_TabTetap o) => true;
}
/// Yang perlu siap sebelum berangkat. Setiap baris membuka bagiannya.
class PanelSiap extends StatelessWidget {
  const PanelSiap(this.t, this.buka, {super.key}); final Doc t; final ValueChanged<String> buka;
  @override
  Widget build(BuildContext context) {
    final w = context.w, S = kesiapan(t, db.all('dok')), n = S.where((s) => s.f >= 1).length, h = hariKe(t.s('mulai'));
    return Container(decoration: hiasKartu(context), clipBehavior: Clip.antiAlias, child: Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LatarUkir(r: 0, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('$h', style: judul(56, Colors.white).copyWith(height: 1)), const SizedBox(width: 10), Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('hari lagi\nberangkat ${tglHari(t.s('mulai'))}', style: const TextStyle(color: Colors.white, height: 1.35)))), if (n == S.length) const Icon(Icons.check_circle, color: emas, size: 32)])),
      for (final (i, s) in S.indexed) ...[if (i > 0) Divider(height: 1, thickness: 1, indent: 48, endIndent: 16, color: w.garis), InkWell(onTap: () => buka(s.tab), child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 12, 14), child: Row(children: [SizedBox(width: 20, height: 20, child: s.f >= 1 ? Icon(Icons.check_circle, size: 20, color: w.biru) : CircularProgressIndicator(value: s.f == 0 ? 0 : s.f, strokeWidth: 2.5, color: w.biru, backgroundColor: w.garis)), const SizedBox(width: 12), Expanded(child: Text(s.nama, style: tebal.copyWith(fontSize: 15))), const SizedBox(width: 8), Flexible(child: Text(s.ket, textAlign: TextAlign.right, style: TextStyle(fontSize: 14, color: w.redup))), const SizedBox(width: 4), Icon(Icons.chevron_right_rounded, size: 20, color: w.redup)])))],
    ])));
  }
}
/// Pengeluaran per hari. Ketuk batangnya untuk melihat jumlahnya.
class BiayaHarian extends StatefulWidget { const BiayaHarian(this.per, {super.key}); final Map<String, num> per; @override State<BiayaHarian> createState() => _BiayaHarianState(); }
class _BiayaHarianState extends State<BiayaHarian> {
  String? pilih;
  @override
  Widget build(BuildContext context) {
    final w = context.w, E = widget.per.entries.toList(), maks = E.fold<num>(1, (a, e) => max(a, e.value)), p = E.where((e) => e.key == pilih).firstOrNull ?? E.reduce((a, b) => b.value > a.value ? b : a), rapat = E.length > 14;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(pilih == null ? 'Terbanyak ${tglHari(p.key)}' : tglHari(p.key), style: TextStyle(fontSize: 14, color: w.redup))), Text(rp(p.value), style: judul(16, w.ink))]), const SizedBox(height: 12),
      SizedBox(height: 96, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final e in E) Expanded(child: Semantics(button: true, label: '${tglHari(e.key)}, ${rp(e.value)}', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () { HapticFeedback.selectionClick(); setState(() => pilih = e.key); }, child: Align(alignment: Alignment.bottomCenter, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: e.value / maks), duration: Duration(milliseconds: context.tenang ? 0 : 700), curve: kurva, builder: (_, f, _) => Container(width: rapat ? 6 : 20, height: max(3, 96 * f), decoration: BoxDecoration(color: e.key == p.key ? w.utama : e.value > 0 ? (w.g ? const Color(0xFF6A565C) : const Color(0xFFDCCDC9)) : w.garis, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))))))))])),
      Container(height: 1, color: w.garis), const SizedBox(height: 6), ExcludeSemantics(child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Row(children: [for (final (i, e) in E.indexed) Expanded(child: Text(rapat && i % 5 != 0 ? '' : '${tg(e.key).day}', maxLines: 1, softWrap: false, overflow: TextOverflow.visible, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: e.key == p.key ? FontWeight.w600 : null, color: e.key == p.key ? w.ink : w.redup)))])))]);
  }
}

/// Bilah kemajuan impor, tampil di semua layar utama.
class BilahImpor extends StatelessWidget {
  const BilahImpor({super.key, this.aman = true}); final bool aman;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: impor, builder: (_, _) => AnimatedSize(duration: const Duration(milliseconds: 250), child: !impor.jalan ? const SizedBox(width: double.infinity) : Material(color: gelap, child: SafeArea(top: false, bottom: aman, child: Padding(padding: const EdgeInsets.fromLTRB(20, 10, 8, 10), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(impor.batal ? 'Menghentikan…' : 'Menyimpan foto ${ribuan(impor.selesai)} dari ${ribuan(impor.total)}', style: tebal.copyWith(color: Colors.white, fontSize: 14)), const SizedBox(height: 6), ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: impor.total == 0 ? null : impor.selesai / impor.total, minHeight: 5, color: emas, backgroundColor: Colors.white24))])), TextButton(onPressed: impor.hentikan, child: const Text('Hentikan', style: TextStyle(color: emas)))]))))));
}
/// Lembar hasil setelah impor selesai.
Future<void> hasilImpor(BuildContext c) async {
  final id = [...impor.masuk], F = [for (final i in id) if (db.docs[i] != null) db.get(i)!]..sort((a, b) => a.s('waktu').compareTo(b.s('waktu'))), ada = F.where((f) => namaKota(f).isNotEmpty), p = ada.lastOrNull, lepas = [for (final f in F) if (db.docs[f['trip']] == null) f.s('id')];
  if (F.isEmpty) return pesan(impor.ganda > 0 ? 'Semua foto itu sudah ada di Harikita.' : impor.gagal > 0 ? 'Foto tidak bisa dibaca.' : 'Tidak ada foto yang disimpan.');
  final kota = {for (final f in ada) namaKota(f)}, kini = p != null && !p.b('tglKira') && hariKe(p.s('waktu')) >= -1, tanpa = F.length - ada.length;
  await showModalBottomSheet<void>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (s) => SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (p != null) Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(kini ? 'Anda sedang di' : 'Foto ini diambil di'), Text(namaKota(p), style: judul(40, s.w.biru)), Text(kota.length > 1 ? 'Juga ${kota.where((k) => k != namaKota(p)).take(4).join(', ')}' : [if (p.s('tempat').isNotEmpty) p.s('tempat'), if (p.s('negara').isNotEmpty) p.s('negara')].join(', '))])),
    const SizedBox(height: 14), Text('${ribuan(F.length)} foto tersimpan', style: judul(24, s.w.ink)), if (impor.ganda > 0) Text('${ribuan(impor.ganda)} dilewati karena sudah ada.'), if (impor.gagal > 0) Text('${ribuan(impor.gagal)} tidak bisa dibaca.'),
    if (tanpa > 0) Text('${ribuan(tanpa)} foto tidak menyimpan lokasi. Tahan fotonya di album, lalu pilih Lokasi untuk mengisinya sekaligus.', style: TextStyle(color: s.w.redup)),
    const SizedBox(height: 16), if (lepas.isNotEmpty) ...[Tombol('Masukkan ${ribuan(lepas.length)} foto ke album', () async { final t = await pilihAlbum(s); if (t == null || !s.mounted) return; Navigator.pop(s); if (!c.mounted) return; if (t == 'baru') { await ubahTrip(c, null, lepas); } else { await db.putBanyak({for (final i in lepas) i: {...db.docs[i]!, 'trip': t}}); if (c.mounted) bukaTrip(c, t); } }, penuh: true), const SizedBox(height: 10)],
    Tombol('Selesai', () => Navigator.pop(s), gaya: lepas.isEmpty ? Gaya.utama : Gaya.lembut, penuh: true),
  ])));
}
