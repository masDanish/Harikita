import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'alat_buku.dart';
import 'alat_kamera.dart';
import 'asli.dart';
import 'buku.dart' show bukuFoto;
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hasil.dart';
import 'hitung.dart';
import 'nama_tempat.dart';
import 'rancangan.dart';
import 'laci_hias.dart' show GambarSeni, buatTema, grupTema;
import 'perancang.dart';
import 'photobooth.dart';
import 'seni.dart';
import 'sentuh.dart';
import 'studio.dart' show pilihFotoBanyak;
import 'tambah.dart' show tripCerita;
import 'tata.dart';
import 'tema.dart';

/// Menanyakan liburannya, hanya kalau ada lebih dari satu.
Future<String?> pilihTrip(BuildContext c, String tanya, String belumAda) async {
  final T = [...db.all('trip')]..sort((a, b) => b.s('mulai').compareTo(a.s('mulai'))); if (T.isEmpty) { pesan(belumAda); return null; }
  return T.length == 1 ? T.first.s('id') : await lembar<String>(c, tanya, (c) => [Grup([for (final t in T) Baris(ikon: Icons.luggage_outlined, warna: Warnanya.emas, judulnya: t.s('nama'), ket: '${fotoTrip(t.s('id')).length} foto', onTap: () => Navigator.pop(c, t.s('id')))])]);
}
/// Buku baru untuk [trip], atau untuk liburan yang dipilih bila kosong.
Future<void> bukuBaru(BuildContext c, [String trip = '']) async {
  await seni.muat(); if (!c.mounted) return; final id = trip.isNotEmpty ? trip : await pilihTrip(c, 'Buku untuk liburan mana?', 'Buat liburannya dulu, lalu bukunya.');
  if (id != null && c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => BuatBuku(id)));
}
/// Rak buku satu liburan, atau semua buku bila [trip] kosong.
Future<void> bukaRak(BuildContext c, {String trip = ''}) async { await seni.muat(); if (c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => RakBuku(trip: trip))); }

// ---------- Sampul di rak ----------
/// Sampul yang sama tidak digambar ulang selama isinya tidak diganti.
final _rapi = Expando<Doc>();
/// Sampul dengan jilid dan tumpukan kertas di baliknya. [cm] piksel per sentimeter, jadi buku saku terlihat lebih kecil daripada A4.
class BukuMini extends StatelessWidget {
  const BukuMini(this.b, {super.key, this.cm = 5.4, this.sampul}); final Doc b; final double cm; final Doc? sampul;
  @override
  Widget build(BuildContext context) {
    final u = ukuranBuku[b.i('ukuran').clamp(0, 4)], t = temaBuku(b.s('tema')), s = sampul ?? sampulnya(b), tebalnya = (b.l<Object>('hal').length / 6).clamp(2, 7).toDouble(), w = u.w * cm, h = u.h * cm;
    return SizedBox(width: w + tebalnya, height: h + tebalnya * .6, child: Stack(children: [
      Positioned(left: 3, top: tebalnya * .6, right: 0, bottom: 0, child: DecoratedBox(decoration: BoxDecoration(color: Color.lerp(t.k['q'], const Color(0xFFD8CCBB), .55), borderRadius: const BorderRadius.horizontal(right: Radius.circular(3)), boxShadow: const [BoxShadow(color: Color(0x38231519), blurRadius: 10, offset: Offset(2, 4))]))),
      Positioned(left: 0, top: 0, width: w, height: h, child: ClipRRect(borderRadius: const BorderRadius.horizontal(right: Radius.circular(2)), child: Stack(fit: StackFit.expand, children: [if (s == null) ColoredBox(color: t.k['q']!) else HalamanMini(_rapi[s] ??= rapikanHal(s), t, u.t, cariTema: temaBuku), CustomPaint(painter: PelukisJilid(b.i('jilid'), u.t, t))]))),
    ]));
  }
}

/// Tiga sampul contoh dari foto liburannya, masing-masing dengan tema lain.
class TigaSampul extends StatefulWidget { const TigaSampul(this.t, this.foto, {super.key, this.tinggi = 228}); final Doc? t; final List<Doc> foto; final double tinggi; @override State<TigaSampul> createState() => _TigaSampulState(); }
class _TigaSampulState extends State<TigaSampul> {
  Object? _k; List<(String, Doc)> _s = const [];
  @override
  Widget build(BuildContext context) {
    final t = widget.t, a = t == null ? 't1' : temaUntuk(t), T = [a, for (final x in const ['t30', 't39', 't1', 't9']) if (x != a) x].take(3).toList(), f = [for (final x in pilihFoto(widget.foto, 6)) x.s('id')], k = widget.tinggi / 228, judulnya = t?.s('nama') ?? 'Liburan pertama', waktu = t == null ? '' : _rentang(t);
    // Disusun ulang hanya kalau isinya berubah, bukan setiap kali ada catatan baru
    final kunci = (T.join(','), judulnya, waktu, f.join(',')); if (kunci != _k) { _k = kunci; _s = [for (final (i, s) in const [0, 11, 7].indexed) () { final tm = temaBuku(T[i]); return (T[i], sampulBaru(s, tm, 0, Bahan(foto: f.isEmpty ? [for (final x in tm.contoh) 'ad:$x'] : [...f.skip(i), ...f.take(i)], judul: judulnya, rentang: waktu))); }()]; }
    Widget satu(int i, double r, double x, double y) => Transform.translate(offset: Offset(x * k, y * k), child: Transform.rotate(angle: r, child: BukuMini({'tema': _s[i].$1, 'ukuran': 0, 'jilid': const [5, 0, 2][i], 'hal': List.filled(24, '')}, cm: 5.2 * k, sampul: _s[i].$2)));
    return ExcludeSemantics(child: SizedBox(height: widget.tinggi, width: double.infinity, child: Stack(alignment: Alignment.center, children: [satu(1, -.16, -88, 12), satu(2, .14, 90, 12), satu(0, 0, 0, -2)])));
  }
}

/// Tema yang paling dekat dengan tujuan liburannya.
String temaUntuk(Doc t) {
  final s = '${t.s('tujuan')} ${t.s('nama')}'.toLowerCase(); for (final (k, id) in const [('umrah|umroh|haji|mekah|mekkah|madinah|makkah', 't49'), ('lebaran|mudik', 't48'), ('bulan madu|honeymoon', 't45'), ('ulang tahun', 't47'), ('ubud|gianyar', 't11'), ('bali|lombok|gili|pantai|belitung|karimun|kuta|sanur|phuket|maladewa|maldives', 't1'), ('raja ampat|bunaken|derawan|wakatobi|selam|snorkel', 't2'), ('bromo|dieng|merbabu|rinjani|semeru|gunung|kinabalu', 't3'), ('bandung|lembang|puncak|ciwidey|bogor|malang|batu', 't5'), ('jogja|yogya|solo|surakarta|semarang|pekalongan', 't9'), ('sumba|labuan bajo|komodo|flores', 't10'), ('padang|bukittinggi|minang', 't12'), ('toraja|makassar', 't13'), ('jepang|tokyo|osaka|kyoto|japan', 't17'), ('korea|seoul|busan|jeju', 't18'), ('paris|prancis|france', 't19'), ('yunani|santorini|athena', 't20'), ('maroko|dubai|mesir|marrakesh', 't21'), ('swiss|alpen|eropa|salju|austria', 't22'), ('new york|amerika|usa|london', 't23'), ('turki|cappadocia|istanbul', 't24'), ('kereta', 't26'), ('road trip|touring', 't27'), ('kapal|pesiar', 't28'), ('kemah|camping|kemping', 't7')]) { if (RegExp(k).hasMatch(s)) return id; } return 't1';
}
Future<Map<String, Doc>?> hapusDenganUrung(String id) async { final b = db.get(id), m = await hapusBuku(id); if (m.isEmpty) return null; pesan('${b?.s('nama')} dihapus', urung: () => db.putBanyak(m)); return m; }
/// Menaruh halaman satu hari di urutan tanggalnya. Halaman kosong yang sudah disiapkan dipakai lebih dulu.
List<Doc> sisipHari(List<Doc> hal, Doc baru, String tgl) {
  final k = hal.lastIndexWhere((h) => h.s('hari').isNotEmpty && h.s('hari').compareTo(tgl) <= 0), q = hal.indexWhere((h) => !h.b('sampul') && h.i('tl') < 0 && isiHal(h).isEmpty && h.s('latar').isEmpty, k + 1);
  if (q >= 0) return [...hal.take(q), {...baru, 'id': hal[q]['id']}, ...hal.skip(q + 1)]; final i = k >= 0 ? k + 1 : hal.any((h) => h.s('hari').isNotEmpty) ? hal.indexWhere((h) => h.s('hari').isNotEmpty) : hal.length; return [...hal.take(i), baru, ...hal.skip(i)];
}
/// Buku yang diisi pengingat malam: yang terakhir diubah dari liburan itu.
Doc? bukuBerjalan(String trip) => bukuTrip(trip).firstOrNull;
bool adaHalamanHari(Doc buku, String tgl) => bukuUtuh(buku.s('id'))!.ld('hal').any((h) => h.s('hari') == tgl);
Future<void> tempelHari(Doc buku, Doc hal, String tgl) async { final b = bukuUtuh(buku.s('id'))!; await simpanBuku({...b}..remove('hal'), sisipHari(b.ld('hal'), hal, tgl)); }

class RakBuku extends StatelessWidget {
  const RakBuku({super.key, this.trip = ''}); final String trip;
  Future<void> _baru(BuildContext c) => bukuBaru(c, trip);
  Future<void> _menu(BuildContext c, Doc b) async {
    final id = b.s('id'), x = await lembar<String>(c, b.s('nama'), ket: '${b.l<Object>('hal').length} halaman, tema ${temaBuku(b.s('tema')).nama}', (c) => [Grup([Baris(ikon: Icons.auto_stories_outlined, judulnya: 'Baca', onTap: () => Navigator.pop(c, 'baca')), Baris(ikon: Icons.design_services_outlined, judulnya: 'Rancang', ket: 'Ubah apa pun di halamannya', onTap: () => Navigator.pop(c, 'rancang')), Baris(ikon: Icons.edit_location_alt_outlined, judulnya: 'Ganti nama tempat', ket: 'Di judul, cap, tiket, kartu, dan peta sekaligus', onTap: () => Navigator.pop(c, 'tempat')), Baris(ikon: Icons.ios_share, judulnya: 'Simpan atau bagikan', ket: 'PDF, gambar, video, dan lembar stiker', onTap: () => Navigator.pop(c, 'hasil')), Baris(ikon: Icons.copy_rounded, judulnya: 'Gandakan', ket: 'Untuk mencoba tema lain tanpa mengubah yang ini', onTap: () => Navigator.pop(c, 'ganda')), Baris(ikon: Icons.delete_outline, judulnya: 'Hapus buku', ket: 'Fotonya tetap ada di album', onTap: () => Navigator.pop(c, 'hapus'))])]);
    if (x == null || !c.mounted) return; switch (x) { case 'baca': await bacaBuku(c, id); case 'rancang': await rancangBuku(c, id); case 'hasil': await hasilBuku(c, id); case 'tempat': final r = Rancangan(bukuUtuh(id)!); await gantiTempatBuku(c, r); await r.simpan(); case 'ganda': await gandakanBuku(id); pesan('Salinannya ada di rak'); case 'hapus': await hapusDenganUrung(id); }
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, B = bukuTrip(trip.isEmpty ? null : trip), t = db.get(trip), F = trip.isEmpty ? const <Doc>[] : fotoTrip(trip);
    return Scaffold(appBar: AppBar(title: Text(trip.isEmpty ? 'Rak buku' : 'Buku kenangan')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      if (t != null) ...[if (jumlahSiapCuci(trip) case final n when n > 0) Padding(padding: const EdgeInsets.only(bottom: 20), child: PanelFilm(trip, n)), HalamanMalam(t)],
      if (B.isEmpty) _awal(context, t, F) else ...[LayoutBuilder(builder: (c, u) {
        final kolom = max(2, u.maxWidth ~/ 190), isi = <Widget>[for (final b in B) _buku(context, b, u.maxWidth / kolom - 16), _tambah(context)]; while (isi.length % kolom != 0) { isi.add(const SizedBox()); }
        return Column(children: [for (var i = 0; i < isi.length; i += kolom) _papan(context, isi.sublist(i, i + kolom), i ~/ kolom)]);
      }), const SizedBox(height: 4), Tombol('Buat buku baru', () => _baru(context), ikon: Icons.add, penuh: true)],
      if (trip.isNotEmpty) ...[const Kepala('Kamera', kecil: true), KameraLiburan(trip),
        const Kepala('Cara cepat', kecil: true), Grup([Baris(ikon: Icons.picture_as_pdf_outlined, warna: Warnanya.netral, judulnya: 'Buku PDF sekali ketuk', ket: 'Rapi dan sederhana, langsung bisa dicetak', onTap: () => bukuFoto(context, db.foto(trip), t!.s('nama'), trip: t))])],
      if (B.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 24), child: Text('Ketuk buku untuk membacanya. Tahan untuk pilihan lain.', style: TextStyle(fontSize: 14, color: w.redup))),
    ]));
  });
  Widget _papan(BuildContext c, List<Widget> isi, int n) => Muncul(ke: n, Padding(padding: const EdgeInsets.only(bottom: 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (final x in isi) Expanded(child: Align(alignment: Alignment.bottomCenter, child: x is _Buku ? x.atas : x))]),
    Container(height: 10, decoration: BoxDecoration(color: c.w.g ? const Color(0xFF54444A) : const Color(0xFFE2D3C6), borderRadius: BorderRadius.circular(3), border: Border(bottom: BorderSide(color: c.w.g ? const Color(0xFF33282C) : const Color(0xFFC6B2A2), width: 3)))), const SizedBox(height: 10),
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final x in isi) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: x is _Buku ? x.bawah : const SizedBox()))]),
  ])));
  Widget _buku(BuildContext c, Doc b, double lebar) {
    final n = b.l<Object>('hal').length, u = ukuranBuku[b.i('ukuran').clamp(0, 4)], t = db.docs[b['trip']], cm = min(5.4, (lebar - 12) / u.w);
    return _Buku(atas: Tekan(label: 'Baca ${b['nama']}, $n halaman', onTap: () => bacaBuku(c, b.s('id')), onLongPress: () { HapticFeedback.mediumImpact(); _menu(c, b); }, child: BukuMini(b, cm: cm)),
      bawah: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Padding(padding: const EdgeInsets.only(top: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.s('nama'), maxLines: 2, overflow: TextOverflow.ellipsis, style: tebal.copyWith(fontSize: 15, height: 1.25)), const SizedBox(height: 2), Text(trip.isEmpty && t != null ? t.s('nama') : '$n halaman', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.w.redup))]))), IconButton(onPressed: () => _menu(c, b), tooltip: 'Pilihan ${b['nama']}', icon: Icon(Icons.more_vert_rounded, size: 20, color: c.w.redup), style: IconButton.styleFrom(minimumSize: const Size(36, 40), padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap))]));
  }
  Widget _tambah(BuildContext c) => Tekan(label: 'Buat buku baru', onTap: () => _baru(c), child: Container(width: 100, height: 140, margin: const EdgeInsets.only(bottom: 1), decoration: BoxDecoration(color: c.w.tint, borderRadius: const BorderRadius.vertical(top: Radius.circular(6))), child: Icon(Icons.add_rounded, size: 28, color: c.w.redup)));
  Widget _awal(BuildContext c, Doc? t, List<Doc> F) => Muncul(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    TigaSampul(t, F), const SizedBox(height: 12),
    Text('Jadikan liburan ini sebuah buku', style: judul(28, c.w.ink)), const SizedBox(height: 8), Text('Pilih tema, ukuran, dan sampulnya. Harikita bisa menyusun halamannya, atau Anda merancangnya sendiri dari kertas kosong.', style: TextStyle(color: c.w.redup, height: 1.45)), const SizedBox(height: 20), Tombol('Buat buku', () => _baru(c), ikon: Icons.auto_stories_outlined, penuh: true),
  ]));
}
class _Buku extends StatelessWidget { const _Buku({required this.atas, required this.bawah}); final Widget atas, bawah; @override Widget build(BuildContext context) => atas; }
String _rentang(Doc t) => t['mulai'] == t['akhir'] ? tglP(t.s('mulai')) : '${tglP(t.s('mulai'))} sampai ${tglP(t.s('akhir'))}';

/// Film kamera sekali pakai yang sudah boleh dicuci.
class PanelFilm extends StatelessWidget {
  const PanelFilm(this.trip, this.n, {super.key}); final String trip; final int n;
  @override
  Widget build(BuildContext context) => Panel(emasnya: true, child: Row(children: [SizedBox(width: 56, height: 56, child: FutureBuilder(future: seni.muat(), builder: (_, x) => seni.siap ? const GambarSeni('mesin', 'sekali') : const SizedBox())), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('$n foto siap dicuci', style: judul(18, context.w.ink)), const SizedBox(height: 4), const Text('Hasil kamera sekali pakai kemarin', style: TextStyle(height: 1.35))])), const SizedBox(width: 12), Tombol('Cuci', () async { await seni.muat(); if (context.mounted) await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HasilRol(trip: trip))); })]));
}
/// Pilihan kamera, dipakai di rak dan di halaman liburan.
class KameraLiburan extends StatelessWidget {
  const KameraLiburan(this.trip, {super.key, this.tutup}); final String trip; final VoidCallback? tutup;
  @override
  Widget build(BuildContext context) {
    final S = db.all('strip').where((s) => s['trip'] == trip).length, r = rolAktif(trip), tm = db.docs[trip] == null || !seni.siap ? null : temaBuku(bukuBerjalan(trip)?.s('tema') ?? temaUntuk(db.docs[trip]!)), sisa = trip.isEmpty ? 0 : sisaKapsul(trip), alat = Navigator.of(context).context;
    void buka(Future<Object?> Function(BuildContext) f) { tutup?.call(); unawaited(f(alat)); }
    return Grup([
      Baris(ikon: Icons.camera_front_outlined, judulnya: 'Photobooth', ket: 'Berhitung sendiri, lalu stripnya keluar', onTap: () => buka((c) => bukaPhotobooth(c, trip: trip, tema: tm))),
      Baris(ikon: Icons.photo_camera_outlined, warna: Warnanya.emas, judulnya: 'Kamera instan', ket: 'Fotonya muncul perlahan, goyang supaya cepat', onTap: () => buka((c) => bukaInstan(c, trip: trip, tema: tm))),
      Baris(ikon: Icons.camera_roll_outlined, warna: Warnanya.biru, judulnya: 'Kamera sekali pakai', ket: r == null ? '24 jepretan, hasilnya baru terlihat besok' : 'Sisa ${sisaRol(r)} jepretan', onTap: () => buka((c) async { final id = trip.isNotEmpty ? trip : await pilihTrip(c, 'Rol ini untuk liburan mana?', 'Buat liburannya dulu, lalu rolnya.'); return id == null || !c.mounted ? null : await bukaSekaliPakai(c, trip: id); })),
      if (S > 0) Baris(ikon: Icons.inventory_2_outlined, warna: Warnanya.netral, judulnya: 'Laci strip', ket: '$S strip dari photobooth', onTap: () => buka((c) async { await seni.muat(); if (c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => LaciStrip(trip: trip))); return null; })),
      if (trip.isNotEmpty) Baris(ikon: Icons.egg_outlined, warna: Warnanya.netral, judulnya: 'Kapsul stiker', ket: sisa > 0 ? '$sisa kapsul bisa diputar hari ini' : 'Satu kapsul lagi besok', onTap: () => buka((c) async { await seni.muat(); return c.mounted ? bukaAlat(c, 'kapsul', trip: trip, tema: tm ?? seni.tema.first) : null; })),
    ]);
  }
}
Future<void> pilihKamera(BuildContext c, String trip) async { await seni.muat(); if (c.mounted) await lembar<void>(c, 'Kamera', (x) => [KameraLiburan(trip, tutup: () => Navigator.pop(x))]); }

/// Selama liburan: satu halaman untuk hari ini, tinggal ditempel di bukunya.
class HalamanMalam extends StatefulWidget { const HalamanMalam(this.t, {super.key, this.kini}); final Doc t; final String? kini; @override State<HalamanMalam> createState() => _HalamanMalamState(); }
class _HalamanMalamState extends State<HalamanMalam> {
  int putar = 0; String get tgl => widget.kini ?? hariIni; Object? _k; late Doc _h;
  @override
  Widget build(BuildContext context) {
    final t = widget.t, w = context.w, b = bukuBerjalan(t.s('id')); if (b == null || tgl.compareTo(t.s('mulai')) < 0 || tgl.compareTo(t.s('akhir')) > 0 || !fotoTrip(t.s('id')).any((f) => f.s('waktu').startsWith(tgl)) || adaHalamanHari(b, tgl)) return const SizedBox();
    final u = b.i('ukuran').clamp(0, 4), tm = temaBuku(b.s('tema')), k = (tgl, putar, b['id'], b['tema'], u, db.foto(t.s('id')).length, ceritaHari(t, tgl)); if (k != _k) { _k = k; _h = halamanHari(t, tgl, tm, u, putar: putar); } final h = _h;
    return Padding(padding: const EdgeInsets.only(bottom: 24), child: Panel(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      SizedBox(width: u == 1 ? 132 : 108, child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 12, offset: Offset(0, 4))]), child: HalamanMini(h, tm, ukuranBuku[u].t, cariTema: temaBuku))), const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Halaman hari ini', style: judul(20, w.ink)), const SizedBox(height: 4), Text('Dari foto dan cerita ${tglPendek(tgl)}, untuk ${b['nama']}', style: TextStyle(fontSize: 14, height: 1.35, color: w.redup)), const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [Tombol('Tempel', () async { await tempelHari(b, h, tgl); HapticFeedback.mediumImpact(); Asli.bunyi('kertas'); pesan('Halaman ${tglPendek(tgl)} ada di ${b['nama']}'); }), Tombol('Acak', () => setState(() => putar++), gaya: Gaya.lembut)])])),
    ])));
  }
}

/// Ajakan di halaman Liburan selama belum ada satu buku pun. Contohnya memakai liburan yang fotonya paling banyak.
class AjakBuku extends StatelessWidget {
  const AjakBuku({super.key});
  @override
  Widget build(BuildContext context) {
    final w = context.w, T = [for (final t in db.all('trip')) (t, fotoTrip(t.s('id')))]..sort((a, b) => b.$2.length.compareTo(a.$2.length)); final (t, F) = T.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Kepala('Buku kenangan', kecil: true), Panel(padding: const EdgeInsets.fromLTRB(20, 12, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TigaSampul(t, F, tinggi: 196), const SizedBox(height: 12), Text('Jadikan liburan sebuah buku', style: judul(22, w.ink)), const SizedBox(height: 8), Text('Pilih satu dari 50 tema, lalu tata foto, strip photobooth, stiker, dan tulisannya sesuka Anda.', style: TextStyle(color: w.redup, fontSize: 15, height: 1.45)), const SizedBox(height: 16),
      Row(children: [Expanded(child: Tombol('Buat buku', () => bukuBaru(context), penuh: true)), const SizedBox(width: 12), Expanded(child: Tombol('Photobooth', () => bukaPhotobooth(context, trip: tripCerita?.s('id') ?? ''), gaya: Gaya.lembut, penuh: true))]),
    ]))]);
  }
}

/// Buku dari semua liburan, berjajar di halaman Liburan.
class DeretBuku extends StatelessWidget {
  const DeretBuku({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) { final B = bukuTrip(null); if (B.isEmpty && db.all('trip').isEmpty) return const SizedBox(); return FutureBuilder(future: seni.muat(), builder: (context, _) => !seni.siap ? SizedBox(height: B.isEmpty ? 440 : 240) : B.isEmpty ? const AjakBuku() : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Kepala('Rak buku', kecil: true, aksi: Tautan('Semua', () => bukaRak(context))),
    SizedBox(height: 164 + 44 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6), child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: min(8, B.length), separatorBuilder: (_, _) => const SizedBox(width: 20), itemBuilder: (_, i) { final b = B[i], u = ukuranBuku[b.i('ukuran').clamp(0, 4)], cm = min(5.0, 140 / u.w), l = u.w * cm + 8; return Tekan(label: 'Baca ${b['nama']}', onTap: () => bacaBuku(context, b.s('id')), child: SizedBox(width: max(l, 96), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(height: 156, child: Align(alignment: Alignment.bottomLeft, child: BukuMini(b, cm: cm))), const SizedBox(height: 10), Text(b.s('nama'), maxLines: 2, overflow: TextOverflow.ellipsis, style: tebal.copyWith(fontSize: 14, height: 1.25))]))); })),
  ])); });
}

// ---------- Membuat buku ----------
/// Semua keputusan sebelum bukunya jadi, dengan halamannya langsung terlihat di atas.
class BuatBuku extends StatefulWidget { const BuatBuku(this.trip, {super.key}); final String trip; @override State<BuatBuku> createState() => BuatBukuState(); }
class BuatBukuState extends State<BuatBuku> {
  late final Doc t = {...?db.docs[widget.trip], 'id': widget.trip}; late final List<Doc> semua = fotoTrip(widget.trip); late String cara = semua.isEmpty ? 'kosong' : 'otomatis', tema = temaUntuk(t), nama = t.s('nama'), pilihan = 'semua', _kat = 'semua', tab = 'mulai'; int ukuran = 0, jilid = 0, sampul = 0, panjang = 1, kosong = 8, hal = 0; final tata = <int>[]; late final isi = {...isiOtomatis.keys}; List<String> sendiri = []; bool sibuk = false; late final PageController geser = PageController(viewportFraction: .58);
  Object? _kunci; List<Doc> _hal = const [];
  @override void dispose() { geser.dispose(); super.dispose(); }
  Tema get tm => temaBuku(tema); void atur(VoidCallback f) => setState(f); double get h => ukuranBuku[ukuran].t;
  List<Doc> get foto => switch (pilihan) { 'suka' => [for (final f in semua) if (f.b('suka')) f], 'sendiri' => [for (final id in sendiri) if (db.docs[id] != null) {...db.docs[id]!, 'id': id}]..sort((a, b) => a.s('waktu').compareTo(b.s('waktu'))), _ => semua };
  Bahan get _bahan { final F = foto, s = fotoSampul(t, F); return Bahan(foto: F.isEmpty ? const [] : [s!.s('id'), for (final f in pilihFoto(F, 9)) if (f['id'] != s['id']) f.s('id')], judul: nama, tulis: 'Tulis ceritanya di sini', rentang: _rentang(t), tgl: t.s('mulai')); }
  Doc _sampul(int n, Tema x, [int? u]) => n < 0 ? {...halamanKosong(), 'sampul': true} : sampulBaru(n, x, u ?? ukuran, _bahan);
  /// Semua halaman buku menurut pilihan yang sekarang.
  List<Doc> get halaman {
    final k = (cara, tema, nama, pilihan, ukuran, sampul, panjang, kosong, tata.join(','), isi.join(','), sendiri.length); if (k == _kunci) return _hal; _kunci = k; final F = foto;
    return _hal = switch (cara) {
      'kosong' => [_sampul(sampul, tm), for (var i = 0; i < kosong; i++) halamanKosong()],
      'tata' => () { final T = tata.isEmpty ? const [2, 6, 5] : tata; if (F.isEmpty) return [_sampul(sampul, tm), for (final x in T) halamanBaru(x, tm, ukuran, _bahan.salin(judul: 'Judul halaman'))]; return _ganti(susunOtomatis(t, tm, ukuran, sampul: max(0, sampul), panjang: panjang, isi: isi, tata: T, foto: F, nama: nama)); }(),
      _ => _ganti(susunOtomatis(t, tm, ukuran, sampul: max(0, sampul), panjang: panjang, isi: isi, foto: F, nama: nama)),
    };
  }
  List<Doc> _ganti(List<Doc> H) => sampul < 0 ? [_sampul(-1, tm), ...H.skip(1)] : H;
  void _ubah(VoidCallback f) { HapticFeedback.selectionClick(); setState(f); }
  Future<void> _jadi() async {
    setState(() => sibuk = true); final id = await simpanBuku({'k': 'buku', 'trip': widget.trip, 'nama': nama, 'tema': tema, 'ukuran': ukuran, 'jilid': jilid}, halaman); if (!mounted) return;
    unawaited(Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Perancang(id, hal: cara == 'kosong' && halaman.length > 1 ? 1 : 0)))); pesan(cara == 'kosong' ? 'Buku siap dirancang. Pilih isinya dari bilah di bawah.' : 'Buku jadi. Ketuk apa pun di halamannya untuk mengubahnya.');
  }
  Map<String, String> get _tab => {'mulai': 'Mulai', 'tema': 'Tema', 'sampul': 'Sampul', 'ukuran': 'Ukuran', 'jilid': 'Jilid', if (cara == 'tata') 'tata': 'Tata letak', if (cara != 'kosong') 'isi': 'Isi' else 'lembar': 'Halaman', if (cara != 'kosong') 'foto': 'Foto'};
  void _ke(String x) { setState(() => tab = x); if (geser.hasClients && const {'sampul', 'jilid'}.contains(x) && hal != 0) geser.animateToPage(0, duration: Duration(milliseconds: context.tenang ? 1 : 300), curve: kurva); }

  @override
  Widget build(BuildContext context) {
    final w = context.w, H = halaman, kini = min(hal, H.length - 1);
    return Scaffold(appBar: AppBar(title: const Text('Buku baru')), body: Column(children: [
      Expanded(flex: 10, child: Column(children: [
        Expanded(child: PageView.builder(controller: geser, itemCount: H.length, onPageChanged: (i) => setState(() => hal = i), itemBuilder: (_, i) => AnimatedScale(scale: i == kini ? 1 : .86, duration: Duration(milliseconds: context.tenang ? 0 : 240), curve: kurva, child: Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 12), child: Center(child: DecoratedBox(decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x33231519), blurRadius: 16, offset: Offset(0, 6))]), child: AspectRatio(aspectRatio: 100 / h, child: Stack(fit: StackFit.expand, children: [HalamanMini(H[i], tm, h, cariTema: temaBuku), CustomPaint(painter: PelukisJilid(jilid, h, tm))])))))))),
        Text(kini == 0 ? 'Sampul' : 'Halaman ${kini + 1} dari ${H.length}', style: TextStyle(fontSize: 14, color: w.redup, fontFeatures: const [FontFeature.tabularFigures()])), const SizedBox(height: 8),
      ])),
      DeretTab(_tab, _tab.containsKey(tab) ? tab : 'mulai', _ke),
      Expanded(flex: 11, child: switch (tab) { 'tema' => _tema(w), 'sampul' => _pilihSampul(w), 'ukuran' => _ukuran(w), 'jilid' => _pilihJilid(w), 'tata' when cara == 'tata' => _tata(w), 'isi' when cara != 'kosong' => _isi(w), 'lembar' when cara == 'kosong' => _lembar(w), 'foto' when cara != 'kosong' => _foto(w), _ => _mulai(w) }),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Tombol(cara == 'kosong' ? 'Mulai merancang' : 'Buat buku, ${H.length} halaman', sibuk ? null : _jadi, ikon: cara == 'kosong' ? Icons.design_services_outlined : Icons.auto_stories_outlined, penuh: true))),
    ]));
  }
  Widget _daftar(List<Widget> x) => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: x);
  Widget _petak({required bool aktif, required String nama, String ket = '', required VoidCallback f, required Widget isi, String? nomor, VoidCallback? tahan}) { final w = context.w; return Semantics(selected: aktif, child: Tekan(label: ket.isEmpty ? nama : '$nama, $ket', onTap: f, onLongPress: tahan, child: ExcludeSemantics(child: Column(children: [Expanded(child: Center(child: Stack(clipBehavior: Clip.none, children: [Container(foregroundDecoration: BoxDecoration(border: Border.all(color: aktif ? w.aksen : w.garis, width: aktif ? 2 : 1)), child: isi), if (aktif) Positioned(right: -6, top: -6, child: Container(constraints: const BoxConstraints(minWidth: 22), height: 22, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(11)), child: nomor == null ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : Text(nomor, style: tebal.copyWith(fontSize: 12, height: 1.2, color: Colors.white))))]))), const SizedBox(height: 6), Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.25, fontWeight: aktif ? FontWeight.w600 : null, color: aktif ? w.aksen : w.ink)), if (ket.isNotEmpty) Text(ket, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, height: 1.25, color: w.redup))])))); }
  Widget _kisi(int n, Widget Function(int) f, {double tinggi = 168, double maks = 118}) => GridView.builder(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: maks, mainAxisExtent: tinggi + 16 * (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 1), mainAxisSpacing: 16, crossAxisSpacing: 16), itemCount: n, itemBuilder: (_, i) => f(i));
  double get _t => ukuran == 1 ? 104 : ukuran == 2 ? 132 : 172;
  Widget _mini(Doc x, Tema q, [double? t]) => HalamanMini(x, q, t ?? h, cariTema: temaBuku);

  Widget _mulai(Warna w) => _daftar([for (final (k, i, a, b) in [('otomatis', Icons.auto_awesome_motion_outlined, 'Disusun Harikita', semua.isEmpty ? 'Butuh foto di album liburan ini' : 'Foto, cerita, peta, dan cap ditata otomatis. Semuanya tetap bisa diubah'), ('tata', Icons.dashboard_customize_outlined, 'Pilih tata letak sendiri', 'Anda memilih susunannya, Harikita mengisi foto dan tulisannya'), ('kosong', Icons.crop_portrait_rounded, 'Rancang dari kosong', 'Halaman polos, semua Anda tempel sendiri')]) Padding(padding: const EdgeInsets.only(bottom: 12), child: Semantics(selected: cara == k, child: Opacity(opacity: k == 'otomatis' && semua.isEmpty ? .5 : 1, child: Tekan(onTap: k == 'otomatis' && semua.isEmpty ? () => pesan('Tambahkan foto ke album liburan ini dulu.') : () => _ubah(() { cara = k; if (k == 'tata' && tata.isEmpty) tab = 'tata'; }), child: AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: cara == k ? w.lembut : w.kartu, borderRadius: BorderRadius.circular(16), border: Border.all(color: cara == k ? w.aksen : w.garis, width: cara == k ? 2 : 1)), child: Row(children: [KotakIkon(i, warna: cara == k ? Warnanya.merah : Warnanya.netral), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: tebal.copyWith(fontSize: 16)), const SizedBox(height: 2), Text(b, style: TextStyle(fontSize: 14, height: 1.35, color: w.redup))]))]))))))]);
  Widget _tema(Warna w) {
    final U = db.all('tema'), L = [if (_kat == 'semua' || _kat == 'saya') for (final d in U) temaBuku('u:${d['id']}'), if (_kat != 'saya') for (final x in seni.tema) if (_kat == 'semua' || x.d['grup'] == _kat) x], b = _bahan;
    return Column(children: [SizedBox(height: 60, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), children: [Cip('Buat tema sendiri', () async { final id = await buatTema(context, dari: tm, ukuran: ukuran); if (id != null && mounted) setState(() => tema = id); }, ikon: Icons.palette_outlined), for (final k in ['semua', ...grupTema, if (U.isNotEmpty) 'saya']) Padding(padding: const EdgeInsets.only(left: 8), child: Cip(switch (k) { 'semua' => 'Semua', 'saya' => 'Buatan saya', _ => k }, () => setState(() => _kat = k), aktif: _kat == k))])),
      Expanded(child: _kisi(L.length, (i) { final x = L[i], c = Bahan(foto: b.foto.isEmpty ? [for (final y in x.contoh) 'ad:$y'] : b.foto, judul: x.d['judul'] is String && b.foto.isEmpty ? x.d.s('judul') : nama, tulis: x.d.s('tulis')); return _petak(aktif: x.id == tema, nama: x.nama, f: () => _ubah(() => tema = x.id), isi: _mini(_ingat(('t', x.id, ukuran, nama, b.foto.join()), () => halamanBaru(tataTema(x), x, ukuran, c)), x)); }, tinggi: _t))]);
  }
  final _simpan = <Object, Doc>{}; Doc _ingat(Object k, Doc Function() f) => _simpan[k] ??= f();
  Widget _pilihSampul(Warna w) => Column(children: [Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: Baris(ikon: Icons.title_rounded, warna: Warnanya.netral, judulnya: nama, ket: 'Judul di sampul', aksi: Icon(Icons.edit_outlined, size: 20, color: w.redup), onTap: () async { final o = await isian(context, 'Judul buku', const [F('nama', 'Judul', wajib: true)], nilai: {'nama': nama}); if (o != null && mounted) setState(() => nama = o.s('nama')); })),
    Expanded(child: _kisi(sampulBuku.length + 1, (i) { final n = i == sampulBuku.length ? -1 : i; return _petak(aktif: sampul == n, nama: n < 0 ? 'Kosong' : sampulBuku[n].nama, f: () => _ubah(() => sampul = n), isi: _mini(_ingat(('s', n, tema, ukuran, nama, pilihan, sendiri.length), () => _sampul(n, tm)), tm)); }, tinggi: _t))]);
  Widget _ukuran(Warna w) => _daftar([Wrap(spacing: 12, runSpacing: 12, children: [for (final (i, u) in ukuranBuku.indexed) SizedBox(width: 104, height: 158 + 14 * (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 1) * 2, child: _petak(aktif: ukuran == i, nama: u.nama, ket: u.ket, f: () => _ubah(() => ukuran = i), isi: SizedBox(width: u.w * 3.4, height: u.h * 3.4, child: _mini(_ingat(('u', i, tema, sampul, nama), () => _sampul(sampul, tm, i)), tm, u.t))))]), const SizedBox(height: 16), Text(ukuran == 4 ? 'Pas untuk status dan cerita di HP. Untuk dicetak, pilih ukuran lain.' : 'Ukuran bisa diganti lagi setelah bukunya jadi.', style: TextStyle(fontSize: 14, height: 1.4, color: w.redup))]);
  Widget _pilihJilid(Warna w) => _kisi(jilidBuku.length, (i) => _petak(aktif: jilid == i, nama: jilidBuku[i], f: () => _ubah(() => jilid = i), isi: AspectRatio(aspectRatio: 100 / min(h, 100), child: ClipRect(child: OverflowBox(alignment: Alignment.topLeft, maxHeight: double.infinity, child: AspectRatio(aspectRatio: 100 / h, child: Stack(fit: StackFit.expand, children: [_mini(halaman.first, tm), CustomPaint(painter: PelukisJilid(i, h, tm))])))))), tinggi: ukuran == 1 ? 104 : 132);
  Widget _tata(Warna w) { final b = _bahan.salin(judul: 'Judul'); return Column(children: [Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: Row(children: [Expanded(child: Text(tata.isEmpty ? 'Ketuk tata letak menurut urutan yang Anda mau' : semua.isEmpty ? '${tata.length} halaman' : '${tata.length} dipilih, berulang sampai bukunya penuh', style: TextStyle(fontSize: 14, height: 1.35, color: w.redup))), if (tata.isNotEmpty) Tautan('Kosongkan', () => setState(tata.clear))])), Expanded(child: _kisi(28, (i) { final k = tata.indexOf(i); return _petak(aktif: k >= 0, nomor: k < 0 ? null : '${k + 1}', nama: tataLetak[i].nama, f: () => _ubah(() => k >= 0 ? tata.removeAt(k) : tata.add(i)), isi: _mini(_ingat(('l', i, tema, ukuran, b.foto.join()), () => halamanBaru(i, tm, ukuran, b)), tm)); }, tinggi: _t))]); }
  Widget _isi(Warna w) => _daftar([const Text('Panjang buku', style: tebal), const SizedBox(height: 8), Segmen({for (final (i, p) in panjangBuku.indexed) i: p.$1}, panjang, (x) => setState(() => panjang = x)), const SizedBox(height: 8), Text('Paling banyak sekitar ${panjangBuku[panjang].$2} halaman, menurut jumlah fotonya.', style: TextStyle(fontSize: 14, height: 1.4, color: w.redup)), const SizedBox(height: 20), const Text('Ditempel otomatis', style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final e in isiOtomatis.entries) Cip(e.value, () => setState(() => isi.contains(e.key) ? isi.remove(e.key) : isi.add(e.key)), aktif: isi.contains(e.key), ikon: isi.contains(e.key) ? Icons.check_rounded : Icons.add_rounded)])]);
  Widget _lembar(Warna w) => _daftar([const Text('Halaman kosong di dalamnya', style: tebal), const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [for (final n in const [4, 8, 12, 16, 24, 32]) Cip('$n halaman', () => _ubah(() => kosong = n), aktif: kosong == n)]), const SizedBox(height: 16), Text('Halaman bisa ditambah, dipindah, atau dihapus kapan saja.', style: TextStyle(fontSize: 14, height: 1.4, color: w.redup))]);
  Widget _foto(Warna w) { final n = foto.length; return _daftar([Segmen(const {'semua': 'Semua foto', 'suka': 'Yang disukai', 'sendiri': 'Pilih sendiri'}, pilihan, (x) async { if (x == 'suka' && !semua.any((f) => f.b('suka'))) return pesan('Belum ada foto yang disukai di album ini.'); if (x == 'sendiri') return _pilih(); setState(() => pilihan = x); }), const SizedBox(height: 16), Text('$n foto dipakai', style: judul(20, w.ink)), const SizedBox(height: 4), Text(pilihan == 'sendiri' ? 'Foto pertama tidak harus yang paling bagus. Gambar sampul bisa diganti nanti.' : 'Harikita mengutamakan foto yang disukai dan membaginya rata ke setiap hari.', style: TextStyle(fontSize: 14, height: 1.4, color: w.redup)), if (pilihan == 'sendiri') ...[const SizedBox(height: 16), Align(alignment: Alignment.centerLeft, child: Tombol('Ubah pilihan', _pilih, gaya: Gaya.lembut))]]); }
  Future<void> _pilih() async { final x = await pilihFotoBanyak(context, widget.trip, 200, jdl: 'Foto untuk buku'); if (x != null && x.isNotEmpty && mounted) setState(() { pilihan = 'sendiri'; sendiri = [for (final k in x) if (db.docs.containsKey(k)) k]; _kunci = null; }); }
}
