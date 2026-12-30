import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';

import 'bahasa.dart' show tanggalSah;
import 'berkas.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'mutasi.dart' show cariTanggal;
import 'notif.dart';
import 'ocr.dart';
import 'tema.dart';

/// [ingat] berapa hari sebelumnya diingatkan, [panjang] lama perpanjangan yang lazim dalam bulan.
typedef JenisDok = ({String n, IconData ikon, String tgl, List<int> ingat, int panjang, bool sekali});
const jenisDok = <String, JenisDok>{
  'garansi': (n: 'Garansi', ikon: Icons.verified_user_outlined, tgl: 'Garansi sampai', ingat: [30, 7], panjang: 0, sekali: false),
  'stnk': (n: 'STNK', ikon: Icons.directions_car_outlined, tgl: 'Pajak berlaku sampai', ingat: [30, 7, 1], panjang: 12, sekali: false),
  'sim': (n: 'SIM', ikon: Icons.badge_outlined, tgl: 'Berlaku sampai', ingat: [30, 7, 1], panjang: 60, sekali: false),
  'paspor': (n: 'Paspor', ikon: Icons.public, tgl: 'Berlaku sampai', ingat: [210, 30, 7], panjang: 120, sekali: false),
  'visa': (n: 'Visa', ikon: Icons.approval_outlined, tgl: 'Berlaku sampai', ingat: [30, 7, 1], panjang: 0, sekali: false),
  'tiket': (n: 'Tiket', ikon: Icons.confirmation_number_outlined, tgl: 'Tanggal dipakai', ingat: [1], panjang: 0, sekali: true),
  'hotel': (n: 'Penginapan', ikon: Icons.hotel_outlined, tgl: 'Tanggal masuk', ingat: [1], panjang: 0, sekali: true),
  'asuransi': (n: 'Asuransi', ikon: Icons.health_and_safety_outlined, tgl: 'Berlaku sampai', ingat: [30, 7, 1], panjang: 12, sekali: false),
  'identitas': (n: 'KTP, KK, atau kartu lain', ikon: Icons.contact_page_outlined, tgl: 'Berlaku sampai', ingat: [30, 7, 1], panjang: 0, sekali: false),
  'lain': (n: 'Dokumen lain', ikon: Icons.description_outlined, tgl: 'Berlaku sampai', ingat: [30, 7, 1], panjang: 12, sekali: false),
};
const jenisJalan = ['tiket', 'hotel', 'paspor', 'visa', 'asuransi', 'lain'];
JenisDok jenisnya(Doc d) => jenisDok[d['jenis']] ?? jenisDok['lain']!;
File berkasDok(Doc b) => File(p.join(db.dasar.path, 'dokumen', p.basename(b.s('a'))));
bool berupaPdf(String nama) => nama.toLowerCase().endsWith('.pdf');

/// Kalimat masa berlaku. [segera] sudah masuk masa diingatkan, [lewat] sudah habis.
({String teks, bool segera, bool lewat}) statusDok(Doc d, [String? kini]) {
  final j = jenisnya(d), t = d.s('habis'); if (t.isEmpty) return (teks: '', segera: false, lewat: false); final h = hariKe(t, kini);
  if (j.sekali) return (teks: h < 0 ? 'Sudah lewat, ${tglP(t)}' : '${tglHari(t)}, ${kapan(t, kini)}', segera: h >= 0 && h <= 1, lewat: false);
  final g = d['jenis'] == 'garansi' ? 'Garansi habis' : 'Habis'; if (h < 0) return (teks: '$g sejak ${tglP(t)}', segera: false, lewat: true);
  return h <= j.ingat.first ? (teks: h > 60 ? '$g ${(h / 30.4).floor()} bulan lagi, ${tglP(t)}' : '$g ${kapan(t, kini)}, ${tglP(t)}', segera: true, lewat: false) : (teks: '${j.tgl} ${tglP(t)}', segera: false, lewat: false);
}
/// Dokumen yang perlu diurus: hampir habis, atau habis kurang dari dua bulan lalu. Garansi yang sudah habis tidak perlu diurus lagi.
List<Doc> dokPerlu([String? kini]) => [for (final d in db.all('dok')) if (!jenisnya(d).sekali && d.s('habis').isNotEmpty) if (statusDok(d, kini) case final s when s.segera || s.lewat && d['jenis'] != 'garansi' && hariKe(d.s('habis'), kini) > -60) d]..sort((a, b) => a.s('habis').compareTo(b.s('habis')));
/// Peringatan paspor untuk liburan ke luar negeri, null bila tidak ada yang perlu diperhatikan.
String? cekPaspor(Doc trip) {
  final negara = db.kota.where((k) => k.nama == trip['tujuan']).firstOrNull?.negara ?? ''; if (trip.s('mata').isEmpty && (negara.isEmpty || negara == 'Indonesia') || trip.s('akhir').compareTo(hariIni) < 0) return null;
  final P = [for (final d in db.all('dok')) if (d['jenis'] == 'paspor' && d.s('habis').isNotEmpty) d], batas = tambahBulan(trip.s('akhir'), 6);
  for (final d in P) { if (d.s('habis').compareTo(trip.s('akhir')) < 0) return '${d['nama']} habis ${tglP(d.s('habis'))}, sebelum liburan ini selesai.'; if (d.s('habis').compareTo(batas) < 0) return '${d['nama']} habis ${tglP(d.s('habis'))}. Banyak negara meminta paspor masih berlaku 6 bulan, jadi periksa aturannya sebelum berangkat.'; } return null;
}

final _mrz = RegExp(r'[A-Z0-9<]{9}[0-9O][A-Z<]{3}\d{6}\d[MF<X](\d{2})(\d{2})(\d{2})\d'), _kataHabis = RegExp(r'berlaku|habis|sampai|hingga|expir|valid|until|jatuh tempo|s/d', caseSensitive: false);
/// Menebak tanggal penting dari tulisan di dokumen. Hasilnya selalu bisa diubah di formulir.
String? tebakHabis(String jenis, List<String> baris, String kini) {
  if (jenis == 'paspor') { for (final b in baris) { final m = _mrz.firstMatch(b.replaceAll(' ', '').toUpperCase()); if (m != null) { final t = tanggalSah(2000 + int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)); if (t != null) return t; } } }
  final T = [for (final (i, b) in baris.indexed) if (cariTanggal(b.replaceAllMapped(RegExp(r'([A-Za-z]{3,9})\s*/\s*[A-Za-z]{3,9}'), (m) => m[1]!), kini) case final t?) (t: t, dekat: _kataHabis.hasMatch(b) || i > 0 && _kataHabis.hasMatch(baris[i - 1]))]; if (T.isEmpty) return null;
  if (jenis == 'garansi') { final L = [for (final x in T) if (x.t.compareTo(kini) <= 0 && hariKe(x.t, kini) > -1100) x.t]..sort(); return L.isEmpty ? null : tambahBulan(L.last, 12); }
  final D = [for (final x in T) if (x.t.compareTo(kini) >= 0) x]..sort((a, b) => a.t.compareTo(b.t)); if (D.isEmpty) return null;
  return jenisDok[jenis]!.sekali ? D.first.t : (D.where((x) => x.dekat).lastOrNull ?? D.last).t;
}

class Lampiran { Lampiran(this.path, {this.lama, this.nama = ''}); final String path, nama; final Doc? lama; }
Future<String?> _pilihJenis(BuildContext c, {bool jalan = false}) => showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .85), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [Text('Simpan dokumen apa?', style: judul(26, c.w.ink)), const SizedBox(height: 6), for (final k in jalan ? jenisJalan : jenisDok.keys) Baris(ikon: jenisDok[k]!.ikon, biru: jenisJalan.contains(k) && k != 'lain' && k != 'asuransi', judulnya: jenisDok[k]!.n, onTap: () => Navigator.pop(c, k))])));
/// Menambah dokumen baru atau mengubah yang ada. [berkas] jalur yang dibagikan dari aplikasi lain.
Future<void> isiDok(BuildContext c, {Doc? lama, String? jenis, String trip = '', List<String> berkas = const []}) async {
  final k = lama?.s('jenis') ?? jenis ?? await _pilihJenis(c, jalan: trip.isNotEmpty); if (k == null || !c.mounted) return; final j = jenisDok[k] ?? jenisDok['lain']!, trips = db.all('trip'), L = [for (final b in lama?.ld('berkas') ?? const <Doc>[]) Lampiran(berkasDok(b).path, lama: b, nama: b.s('n')), for (final x in berkas) Lampiran(x, nama: p.basename(x))];
  final o = await isian(c, lama == null ? 'Simpan ${j.n == 'STNK' || j.n == 'SIM' || k == 'identitas' ? j.n : j.n.toLowerCase()}' : 'Ubah dokumen', [
    F('nama', k == 'garansi' ? 'Nama barang' : 'Nama', wajib: true, def: const {'stnk': 'STNK', 'sim': 'SIM', 'paspor': 'Paspor', 'identitas': 'KTP'}[k], h: const {'stnk': 'Tambahkan nomor pelat supaya mudah dikenali', 'sim': 'Misalnya SIM A atau SIM C'}[k]),
    F('habis', j.tgl, t: T.tanggal, h: k == 'stnk' ? 'Tanggalnya ada di lembar pajak' : null, def: k == 'garansi' ? tambahBulan(hariIni, 12) : null),
    if (trips.isNotEmpty && (jenisJalan.contains(k) || (lama?.s('trip') ?? '').isNotEmpty)) F('trip', 'Untuk liburan', t: T.pilih, o: {'': 'Tidak khusus', for (final t in trips) t.s('id'): t.s('nama')}), const F('cat', 'Catatan'),
  ], nilai: lama ?? {if (trip.isNotEmpty) 'trip': trip}, hapus: lama != null, atas: (isi) => IsianBerkas(L, jenis: k, terbaca: lama == null || lama.s('habis').isEmpty ? (t) => isi('habis', t) : null));
  if (o == null) return; if (o['__hapus'] == true) return hapusDok(lama!);
  try {
    final B = <Doc>[]; for (final x in L) { if (x.lama != null) { B.add(x.lama!); continue; } final e = p.extension(x.path).toLowerCase(), a = '${db.baru()}${RegExp(r'^\.\w{2,5}$').hasMatch(e) ? e : '.jpg'}'; await File(x.path).copy(p.join(db.dasar.path, 'dokumen', a)); B.add({'a': a, 'n': x.nama}); }
    final sisa = {for (final b in B) b.s('a')}, buang = [for (final b in lama?.ld('berkas') ?? const <Doc>[]) if (!sisa.contains(b['a'])) b.s('a')]; if (buang.isNotEmpty) await db.put({'k': 'sampah', 'dok': buang}, 's_${db.baru()}');
    await db.put({...?lama, ...o, 'k': 'dok', 'jenis': k, 'berkas': B}); pesan(lama == null ? '${o['nama']} tersimpan${o.s('habis').isEmpty || j.sekali ? '' : ', nanti diingatkan sebelum habis'}' : 'Tersimpan'); if (o.s('habis').isNotEmpty) await Notif.minta();
  } on FileSystemException catch (e) { debugPrint('dokumen: $e'); pesan('Berkasnya tidak bisa disimpan. Periksa sisa memori HP, lalu coba lagi.'); }
}
Future<void> hapusDok(Doc d) async { final s = 's_${d['id']}'; await db.put({'k': 'sampah', 'dok': [for (final b in d.ld('berkas')) b.s('a')]}, s); await db.buang([d.s('id')]); pesan('${d['nama']} dihapus', urung: () async { await db.buang([s]); await db.put(d); }); }
Future<void> perpanjangDok(BuildContext c, Doc d) async {
  final j = jenisnya(d), dasar = d.s('habis').compareTo(hariIni) < 0 && d['jenis'] != 'stnk' ? hariIni : d.s('habis'); var t = tambahBulan(dasar, j.panjang); while (t.compareTo(hariIni) <= 0) { t = tambahBulan(t, j.panjang); }
  final o = await isian(c, 'Sudah diperpanjang', [F('habis', j.tgl, t: T.tanggal, wajib: true)], nilai: {'habis': t}); if (o == null) return; await db.put({...d, 'habis': o['habis']}); pesan('${d['nama']} berlaku sampai ${tglP(o.s('habis'))}', urung: () => db.put(d));
}

/// Foto dan PDF yang dilampirkan, di atas formulir dokumen.
class IsianBerkas extends StatefulWidget { const IsianBerkas(this.isi, {super.key, required this.jenis, this.terbaca}); final List<Lampiran> isi; final String jenis; final ValueChanged<String>? terbaca; @override State<IsianBerkas> createState() => _IsianBerkasState(); }
class _IsianBerkasState extends State<IsianBerkas> {
  String ket = ''; bool _sudah = false;
  @override
  void initState() { super.initState(); final b = [for (final x in widget.isi) if (x.lama == null) x.path]; if (b.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _baca(b)); }
  /// Tanggalnya dicari di HP ini juga, tidak ada yang dikirim.
  Future<void> _baca(List<String> f) async {
    if (widget.terbaca == null || _sudah) return; for (final x in f) { try { final b = berupaPdf(x) ? [for (final h in await selPdf(x)) ...barisGambar(h)] : barisGambar(await bacaGambar(x)), t = tebakHabis(widget.jenis, b, hariIni); if (t == null) continue; if (!mounted) return; _sudah = true; widget.terbaca!(t); setState(() => ket = 'Tanggal terisi dari dokumennya. Periksa lagi, ya.'); return; } catch (e) { debugPrint('baca dokumen: $e'); } }
  }
  Future<void> _tambah(Future<List<String>> Function() f) async { try { final h = await f(); if (h.isEmpty || !mounted) return; setState(() => widget.isi.addAll([for (final x in h) Lampiran(x, nama: p.basename(x))])); _baca(h); } on PlatformException catch (e) { debugPrint('berkas: $e'); pesan('Berkasnya tidak bisa dibuka. Periksa izin aplikasi di pengaturan HP.'); } }
  @override
  Widget build(BuildContext context) { final w = context.w; return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (widget.isi.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Wrap(spacing: 10, runSpacing: 10, children: [for (final x in widget.isi) SizedBox(width: 84, height: 84, child: Stack(children: [Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: berupaPdf(x.path) ? ColoredBox(color: w.tintBiru, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.picture_as_pdf_outlined, color: w.biru), Text('PDF', style: tebal.copyWith(fontSize: 12))]))) : Image.file(File(x.path), fit: BoxFit.cover, cacheWidth: 260, errorBuilder: (_, _, _) => ColoredBox(color: w.tint, child: Icon(Icons.broken_image_outlined, color: w.redup))))), Positioned(right: 0, top: 0, child: IconButton(tooltip: 'Lepas berkas', visualDensity: VisualDensity.compact, style: IconButton.styleFrom(backgroundColor: Colors.black54), onPressed: () => setState(() => widget.isi.remove(x)), icon: const Icon(Icons.close, size: 16, color: Colors.white)))]))])),
    Wrap(spacing: 8, runSpacing: 8, children: [Cip('Foto', () => _tambah(() async { final f = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2560, maxHeight: 2560, imageQuality: 88); return [?f?.path]; }), ikon: Icons.photo_camera_outlined), Cip('Galeri', () => _tambah(() async => [for (final f in await ImagePicker().pickMultiImage(maxWidth: 2560, maxHeight: 2560, imageQuality: 88)) f.path]), ikon: Icons.photo_library_outlined), Cip('PDF', () => _tambah(() async => [for (final f in await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'])) ?f.path]), ikon: Icons.picture_as_pdf_outlined)]),
    if (ket.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(ket, style: TextStyle(fontSize: 14, color: w.biru))),
  ]); }
}

Widget barisDok(BuildContext c, Doc d) { final j = jenisnya(d), s = statusDok(d), n = d.ld('berkas').length, trip = db.docs[d['trip']]; return Baris(ikon: j.ikon, biru: jenisJalan.contains(d['jenis']) && d['jenis'] != 'lain', judulnya: d.s('nama'), ket: [if (s.teks.isNotEmpty) s.teks, if (trip != null) trip.s('nama'), if (s.teks.isEmpty && trip == null) n == 0 ? 'Belum ada berkas' : '$n berkas'].join('\n'), telat: s.segera && !j.sekali || s.lewat && d['jenis'] != 'garansi', onTap: () => bukaDok(c, d.s('id'))); }
void bukaDok(BuildContext c, String id) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanDok(id)));
/// Semua dokumen, yang perlu diurus lebih dulu.
List<Widget> dokumenku(BuildContext c) {
  final D = db.all('dok').toList(), perlu = dokPerlu(), ada = {for (final d in perlu) d['id']}, sisa = [for (final d in D) if (!ada.contains(d['id'])) d], jalan = [for (final d in sisa) if (jenisnya(d).sekali || (d.s('trip').isNotEmpty && db.docs.containsKey(d['trip']))) d]..sort((a, b) { final x = a.s('habis').compareTo(hariIni) < 0, y = b.s('habis').compareTo(hariIni) < 0; return x != y ? (x ? 1 : -1) : a.s('habis').compareTo(b.s('habis')); }), lain = [for (final d in sisa) if (!jalan.contains(d)) d]..sort((a, b) => a.s('habis').isEmpty != b.s('habis').isEmpty ? (a.s('habis').isEmpty ? 1 : -1) : a.s('habis').compareTo(b.s('habis')));
  if (D.isEmpty) return [const SizedBox(height: 18), Kosong('Simpan dokumen penting', 'STNK, SIM, paspor, garansi, dan tiket dalam satu tempat, bisa dibuka tanpa internet. Harikita mengingatkan sebelum masa berlakunya habis.', aksi: Tombol('Simpan dokumen', () => isiDok(c), ikon: Icons.add))];
  return [Kepala('Dokumen', aksi: Tombol('Tambah', () => isiDok(c), ikon: Icons.add)), if (perlu.isNotEmpty) ...[for (final d in perlu) barisDok(c, d), const SizedBox(height: 8)], if (lain.isNotEmpty) ...[if (perlu.isNotEmpty) const Kepala('Lainnya', kecil: true), for (final d in lain) barisDok(c, d)], if (jalan.isNotEmpty) ...[const Kepala('Perjalanan', kecil: true), for (final d in jalan) barisDok(c, d)],
    const SizedBox(height: 16), Text('Berkasnya hanya ada di HP ini. Salinannya ikut saat Anda mengirim cadangan ke luar HP, tetapi tidak ikut ke folder cadangan otomatis.', style: TextStyle(fontSize: 13, color: c.w.redup))];
}
/// Tab Berkas di halaman liburan: tiket dan penginapan perjalanan ini, lalu paspor yang selalu perlu.
List<Widget> dokTrip(BuildContext c, Doc t) {
  final id = t.s('id'), D = [for (final d in db.all('dok')) if (d['trip'] == id) d]..sort((a, b) => a.s('habis').compareTo(b.s('habis'))), umum = [for (final d in db.all('dok')) if (d['trip'] != id && d.s('trip').isEmpty && const {'paspor', 'visa', 'asuransi'}.contains(d['jenis'])) d], x = cekPaspor(t);
  return [Kepala('Berkas perjalanan', kecil: true, aksi: Tombol('Tambah', () => isiDok(c, trip: id))), if (x != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Panel(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.warning_amber_rounded, color: c.w.aksen), const SizedBox(width: 10), Expanded(child: Text(x))]))), for (final d in D) barisDok(c, d), if (D.isEmpty) Text('Simpan tiket, pesanan hotel, dan foto paspor di sini. Semuanya bisa dibuka tanpa internet.', style: TextStyle(color: c.w.redup)), if (umum.isNotEmpty) ...[const Kepala('Selalu dibawa', kecil: true), for (final d in umum) barisDok(c, d)]];
}

class HalamanDok extends StatelessWidget {
  const HalamanDok(this.id, {super.key}); final String id;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final d = db.get(id); if (d == null) { WidgetsBinding.instance.addPostFrameCallback((_) { if (context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context); }); return const Scaffold(); }
    final w = context.w, j = jenisnya(d), s = statusDok(d), B = d.ld('berkas'), ada = [for (final b in B) if (berkasDok(b).existsSync()) b], trip = db.docs[d['trip']];
    return Scaffold(appBar: AppBar(title: Text(d.s('nama')), actions: [if (ada.isNotEmpty) IconButton(tooltip: 'Bagikan', onPressed: () => SharePlus.instance.share(ShareParams(files: [for (final b in ada) XFile(berkasDok(b).path)])), icon: const Icon(Icons.ios_share)), IconButton(tooltip: 'Ubah dokumen', onPressed: () => isiDok(context, lama: d), icon: const Icon(Icons.edit_outlined))]), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Panel(biru: !s.segera && !s.lewat, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(j.ikon, color: s.segera || s.lewat ? w.aksen : w.biru, size: 28), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(j.n), if (s.teks.isNotEmpty) Text(s.teks, style: judul(20, w.ink)), if (trip != null) Text('Untuk ${trip['nama']}'), if (d.s('cat').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(d.s('cat'))), if ((s.segera || s.lewat) && j.panjang > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Tombol('Sudah diperpanjang', () => perpanjangDok(context, d)))]))])),
      for (final b in B) Padding(padding: const EdgeInsets.only(top: 16), child: _Pratinjau(b, key: ValueKey(b['a']))),
      if (B.isEmpty) Padding(padding: const EdgeInsets.only(top: 16), child: Kosong('Belum ada berkas', 'Foto dokumennya atau pilih PDF, supaya bisa dibuka kapan saja tanpa internet.', aksi: Tombol('Tambah berkas', () => isiDok(context, lama: d)))),
    ]));
  });
}
class _Pratinjau extends StatelessWidget {
  const _Pratinjau(this.b, {super.key}); final Doc b;
  @override
  Widget build(BuildContext context) {
    final f = berkasDok(b), w = context.w; Widget kotak(IconData i, String t) => Container(constraints: const BoxConstraints(minHeight: 120), width: double.infinity, color: w.tint, padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, color: w.aksen), const SizedBox(height: 6), Text(t, textAlign: TextAlign.center)]));
    if (!f.existsSync()) return ClipRRect(borderRadius: BorderRadius.circular(16), child: kotak(Icons.cloud_off_outlined, 'Berkas ini tidak ikut di cadangan yang dipulihkan. Foto atau pilih lagi lewat tombol ubah.'));
    void buka() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => berupaPdf(f.path) ? LayarPdf(f, b.s('n')) : LayarGambar(f)));
    return Tekan(label: 'Buka ${berupaPdf(f.path) ? 'PDF' : 'gambar'}', onTap: buka, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: !berupaPdf(f.path) ? Image.file(f, width: double.infinity, fit: BoxFit.fitWidth, cacheWidth: 1200, errorBuilder: (_, _, _) => kotak(Icons.broken_image_outlined, 'Gambar ini tidak bisa ditampilkan.')) : PdfDocumentViewBuilder.file(f.path, loadingBuilder: (_) => kotak(Icons.picture_as_pdf_outlined, 'Membuka PDF…'), errorBuilder: (_, _, _) => kotak(Icons.picture_as_pdf_outlined, 'Buka PDF'), builder: (_, doc) { final h = doc?.pages.firstOrNull; return h == null ? kotak(Icons.picture_as_pdf_outlined, 'Membuka PDF…') : Column(children: [IgnorePointer(child: AspectRatio(aspectRatio: h.width / h.height, child: ColoredBox(color: Colors.white, child: PdfPageView(document: doc, pageNumber: 1, decoration: const BoxDecoration(color: Colors.white))))), Container(width: double.infinity, color: w.tint, padding: const EdgeInsets.all(12), child: Text('PDF, ${doc!.pages.length} halaman', textAlign: TextAlign.center, style: tebal))]); })));
  }
}
class LayarGambar extends StatelessWidget {
  const LayarGambar(this.f, {super.key}); final File f;
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, systemOverlayStyle: SystemUiOverlayStyle.light), body: InteractiveViewer(maxScale: 8, child: SizedBox.expand(child: Image.file(f, fit: BoxFit.contain))));
}
class LayarPdf extends StatelessWidget {
  const LayarPdf(this.f, this.nama, {super.key, this.bawah}); final File f; final String nama;
  /// Tombol di bawah halamannya, misalnya untuk mencetak.
  final Widget? bawah;
  @override
  Widget build(BuildContext context) { var n = 0; return Scaffold(appBar: AppBar(title: Text(nama.isEmpty ? 'PDF' : nama, maxLines: 1, overflow: TextOverflow.ellipsis)), bottomNavigationBar: bawah == null ? null : ColoredBox(color: context.w.bg, child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), child: bawah))), body: PdfViewer.file(f.path, passwordProvider: () async { if (!context.mounted) return null; final o = await isian(context, n++ == 0 ? 'PDF ini memakai kata sandi' : 'Kata sandinya belum cocok', [const F('sandi', 'Kata sandi PDF', t: T.sandi, wajib: true)], tombol: 'Buka'); return o?.s('sandi'); }, params: PdfViewerParams(backgroundColor: context.w.tint, errorBannerBuilder: (c, _, _, _) => const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('PDF ini tidak bisa dibuka.')))))); }
}
