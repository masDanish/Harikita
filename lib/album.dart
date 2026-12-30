import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'asli.dart';
import 'bank.dart' show sibukkan;
import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'liburan.dart' show bukaTrip;
import 'nama_tempat.dart' show pakaiNamaTempat;
import 'tema.dart';

// Album bersama: foto satu liburan dikirim sebagai satu berkas, lalu digabung di HP teman. Tidak ada peladen, jadi tidak ada yang tersimpan di luar HP kedua orang.

/// Isi berkas kiriman yang sudah diperiksa. Hanya foto dan nama liburannya, tidak pernah ada uang, cerita, atau dokumen.
class Paket { const Paket(this.id, this.dari, this.trip, this.foto); final String id, dari; final Doc trip; final List<Doc> foto; }
class BukanAlbum implements Exception { const BukanAlbum(); }
class AlbumBesar implements Exception { const AlbumBesar(); }

final _acak = Random.secure();
String _kode() => [for (var i = 0; i < 12; i++) _acak.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
final _polaKode = RegExp(r'^[0-9a-f]{8,64}$'), _polaWaktu = RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d'), _polaTgl = RegExp(r'^\d{4}-\d\d-\d\d$');
const _akhiran = {'.jpg', '.jpeg', '.png', '.webp', '.heic', '.heif', '.gif', ...akhiranVideo};
const _besarPaket = 3900000000, _palingBanyak = 20000;

/// Nama pengirim setiap foto yang datang dari teman, dan banyaknya.
Map<String, int> penyumbang(Iterable<Doc> foto) { final r = <String, int>{}; for (final f in foto) { if (f.s('oleh').isNotEmpty) r[f.s('oleh')] = (r[f.s('oleh')] ?? 0) + 1; } return r; }

/// Membungkus [foto] dari liburan [trip]. Tanpa [lokasi], foto ditulis ulang supaya titik GPS di dalam berkasnya ikut hilang, dan video tidak dikirim karena titiknya tidak bisa dibuang.
Future<({File berkas, int foto, int lewat})> buatAlbum(String trip, List<Doc> foto, Directory ke, {required String nama, bool lokasi = true}) async {
  await ke.create(recursive: true); final t = db.docs[trip]!, album = t.s('album').isEmpty ? _kode() : t.s('album'), isi = <Doc>[], berkas = <(String, String)>[], tanda = <String, Doc>{}; var lewat = 0;
  for (final f in foto) {
    final d = db.docs[f['id']]; if (d == null) continue; final besar = db.besar(f), kecil = db.kecil(f), vid = d.b('video'); if (!besar.existsSync() || (!lokasi && vid)) { lewat++; continue; }
    final pid = d.s('pid').isEmpty ? _kode() : d.s('pid'); var dari = besar.path, akhir = p.extension(d.s('a')).toLowerCase();
    if (!lokasi) { dari = p.join(ke.path, '$pid.jpg'); akhir = '.jpg'; if (!await Asli.perkecil(besar.path, dari, 4096)) { lewat++; continue; } }
    if (!_akhiran.contains(akhir)) { lewat++; continue; }
    if (d.s('pid').isEmpty) tanda[f.s('id')] = {...d, 'pid': pid}; berkas.add((dari, 'foto/$pid$akhir')); if (kecil.existsSync()) berkas.add((kecil.path, 'kecil/$pid.jpg'));
    isi.add({'pid': pid, 'x': akhir, 'waktu': d.s('waktu'), 'ket': d.s('ket'), 'oleh': d.s('oleh').isEmpty ? nama : d.s('oleh'), if (vid) 'video': true, if (vid) 'dur': d.i('dur'), if (d.b('tglKira')) 'tglKira': true, if (lokasi) ...{if (d.b('gps') || d.b('manual')) ...{'lat': d['lat'], 'lon': d['lon']}, 'kota': d.s('kota'), 'kotaAsli': d.s('kotaAsli'), 'tempat': d.s('tempat'), 'negara': d.s('negara')}});
  }
  final data = File(p.join(ke.path, 'album.json')), zip = p.join(ke.path, 'Harikita - ${_namaBerkas(t.s('nama'))}.zip');
  await data.writeAsString(jsonEncode({'harikita': 'album', 'versi': 1, 'album': album, 'dari': nama, 'trip': {for (final k in const ['nama', 'mulai', 'akhir']) k: t.s(k), if (lokasi) 'tujuan': t.s('tujuan')}, 'foto': isi})); final jalurData = data.path;
  await Isolate.run(() async {
    var n = 0; for (final (a, _) in berkas) { n += File(a).lengthSync(); } if (n > _besarPaket) throw const AlbumBesar();
    final z = ZipFileEncoder()..create(zip); await z.addFile(File(jalurData), 'album.json', ZipFileEncoder.gzip); for (final (a, b) in berkas) { await z.addFile(File(a), b, ZipFileEncoder.store); } await z.close(); });
  if (!lokasi) { for (final (a, _) in berkas) { if (p.isWithin(ke.path, a)) await File(a).delete(); } } await data.delete();
  // foto yang sudah dikirim diingat, supaya tidak masuk dua kali saat teman mengirimkannya kembali
  await db.putBanyak({...tanda, trip: {...db.docs[trip]!, 'album': album, 'albumKenal': {...t.l<String>('albumKenal'), for (final x in isi) x.s('pid')}.toList()}});
  return (berkas: File(zip), foto: isi.length, lewat: lewat);
}
String _namaBerkas(String s) { final x = s.replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), ' ').replaceAll(RegExp(' +'), ' ').trim(); return x.isEmpty ? 'Album' : x.length > 40 ? x.substring(0, 40).trim() : x; }

/// Membaca daftar isi [zip]. Semua yang datang dari luar diperiksa di sini: kode, tanggal, titik peta, dan jenis berkas.
Future<Paket> bacaAlbum(File zip) async {
  final jalur = zip.path; final String s; final Map<String, int> ada;
  try {
    (s, ada) = await Isolate.run(() { final m = InputFileStream(jalur); try { final a = ZipDecoder().decodeStream(m), d = a.findFile('album.json'); if (d == null || d.size > 30000000) throw const BukanAlbum(); return (utf8.decode(d.content), {for (final f in a) if (f.isFile && f.compression == CompressionType.none) f.name: f.size}); } finally { m.closeSync(); } });
  } catch (e) { debugPrint('album: $e'); throw const BukanAlbum(); }
  final Object? j; try { j = jsonDecode(s); } on FormatException { throw const BukanAlbum(); } if (j is! Map || j['harikita'] != 'album' || j['trip'] is! Map || j['foto'] is! List || !_polaKode.hasMatch('${j['album']}')) throw const BukanAlbum();
  final jt = j['trip'] as Map; String teks(Object? x, int n) { final y = x is String ? x.replaceAll(RegExp(r'[\u0000-\u0008\u000b-\u001f]'), ' ').trim() : ''; return y.length > n ? y.substring(0, n) : y; } double? titik(Object? x, int maks) => x is num && x.isFinite && x.abs() <= maks ? x.toDouble() : null;
  bool sah(Object? x, RegExp r) => x is String && r.hasMatch(x) && DateTime.tryParse(x) != null; final foto = <Doc>[], lihat = <String>{};
  for (final x in (j['foto'] as List).take(_palingBanyak)) {
    if (x is! Map || !_polaKode.hasMatch('${x['pid']}') || !lihat.add('${x['pid']}') || !_akhiran.contains(x['x']) || !sah(x['waktu'], _polaWaktu) || !ada.containsKey('foto/${x['pid']}${x['x']}')) continue;
    final lat = titik(x['lat'], 90), lon = titik(x['lon'], 180), g = lat != null && lon != null, vid = akhiranVideo.contains(x['x']);
    foto.add({'pid': x['pid'], 'x': x['x'], 'ukuran': ada['foto/${x['pid']}${x['x']}'], 'kecil': ada.containsKey('kecil/${x['pid']}.jpg'), 'waktu': (x['waktu'] as String).substring(0, 19), 'ket': teks(x['ket'], 2000), 'oleh': teks(x['oleh'], 40), if (vid) 'video': true, if (vid) 'dur': x['dur'] is int ? (x['dur'] as int).clamp(0, 86400000) : 0, if (x['tglKira'] == true) 'tglKira': true, 'gps': g, if (g) 'lat': lat, if (g) 'lon': lon, for (final k in const ['kota', 'kotaAsli', 'tempat', 'negara']) k: teks(x[k], 80)});
  }
  final hari = [for (final f in foto) f.s('waktu').substring(0, 10)]..sort(), mulai = sah(jt['mulai'], _polaTgl) ? jt['mulai'] as String : hari.firstOrNull ?? hariIni, akhir = sah(jt['akhir'], _polaTgl) && (jt['akhir'] as String).compareTo(mulai) >= 0 ? jt['akhir'] as String : mulai;
  return Paket('${j['album']}', teks(j['dari'], 40), {'nama': teks(jt['nama'], 80).isEmpty ? 'Liburan bersama' : teks(jt['nama'], 80), 'tujuan': teks(jt['tujuan'], 120), 'mulai': mulai, 'akhir': akhir}, foto);
}
/// Foto di paket yang belum ada di liburan [trip]. Yang pernah masuk lalu dihapus tidak dimasukkan lagi.
List<Doc> fotoBaru(Paket k, String trip) {
  final kenal = {...?db.docs[trip]?.l<String>('albumKenal'), for (final f in db.all('photo')) if (f.s('pid').isNotEmpty) f.s('pid')}, sama = <String>{}; if (trip.isNotEmpty) { for (final f in db.foto(trip)) { final b = db.besar(f); if (b.existsSync()) sama.add('${f.s('waktu')}|${b.lengthSync()}'); } }
  return [for (final f in k.foto) if (!kenal.contains(f['pid']) && !sama.contains('${f['waktu']}|${f['ukuran']}')) f];
}
/// Memasukkan foto teman ke liburan [trip], atau membuat liburan baru bila kosong. Mengembalikan liburan dan foto yang masuk.
Future<({String trip, List<String> foto, int gagal})> gabungAlbum(Paket k, File zip, String trip) async {
  final baru = fotoBaru(k, trip), salin = <String, String>{}, D = <String, Doc>{}; var n = 0; for (final f in baru) { n += f.i('ukuran'); } if (n > _besarPaket) throw const AlbumBesar();
  final id = trip.isEmpty ? await db.put({'k': 'trip', 'bawa': <Doc>[], 'rencana': <Doc>[], ...k.trip, 'album': k.id}) : trip;
  for (final f in baru) { final i = db.baru(), nama = '$i${f['x']}'; salin['foto/${f['pid']}${f['x']}'] = p.join(db.dasar.path, 'foto', nama); if (f.b('kecil')) salin['kecil/${f['pid']}.jpg'] = p.join(db.dasar.path, 'kecil', '$i.jpg');
    D[i] = pakaiNamaTempat({...f, 'k': 'photo', 'a': nama, 'aset': '', 'trip': id, if (f.s('kota').isNotEmpty) 'rinci': true}..removeWhere((x, v) => const {'x', 'ukuran', 'kecil'}.contains(x) || x == 'kotaAsli' && v == '')); }
  final jalur = zip.path; final jadi = salin.isEmpty ? <String>{} : await Isolate.run(() { final m = InputFileStream(jalur), r = <String>{}; try { for (final f in ZipDecoder().decodeStream(m)) { final ke = salin[f.name]; if (ke == null || r.contains(ke) || f.compression != CompressionType.none) continue; final o = OutputFileStream(ke); try { f.writeContent(o); r.add(ke); } finally { o.closeSync(); } } } finally { m.closeSync(); } return r; });
  final masuk = <String, Doc>{};
  for (final e in D.entries) {
    final besar = File(p.join(db.dasar.path, 'foto', e.value.s('a'))), kecil = File(p.join(db.dasar.path, 'kecil', '${e.key}.jpg')); var ok = jadi.contains(besar.path) && besar.lengthSync() > 0;
    if (ok && !kecil.existsSync()) { try { if (e.value.b('video')) { await Asli.bingkai(besar.path, kecil.path); } else { ok = await Asli.perkecil(besar.path, kecil.path, 560); } } catch (x) { debugPrint('album kecil: $x'); ok = false; } }
    if (ok) { masuk[e.key] = e.value; } else { for (final x in [besar, kecil]) { if (x.existsSync()) await x.delete(); } }
  }
  final t = db.docs[id]!; await db.putBanyak({...masuk, id: {...t, 'album': t.s('album').isEmpty ? k.id : t['album'], 'albumKenal': {...t.l<String>('albumKenal'), for (final f in masuk.values) f.s('pid')}.toList()}});
  return (trip: id, foto: [...masuk.keys], gagal: baru.length - masuk.length);
}

Future<Directory> _tmp(String n) async { final d = Directory(p.join((await getTemporaryDirectory()).path, n)); if (d.existsSync()) await d.delete(recursive: true); return d.create(recursive: true); }

/// Dibuka dari berkas yang dikirim teman, lewat tombol Bagikan, buka dengan, atau dipilih sendiri.
Future<void> terimaAlbum(BuildContext c, String jalur, {String trip = ''}) async {
  final Paket k; try { k = await sibukkan(c, 'Membuka album…', () => bacaAlbum(File(jalur))); } catch (e) { debugPrint('album: $e'); return pesan('Berkas ini bukan album dari Harikita.'); } if (!c.mounted) return; if (k.foto.isEmpty) return pesan('Album ini tidak berisi foto.');
  final T = db.all('trip'), pas = T.where((t) => t['album'] == k.id).firstOrNull, kira = [if (pas != null) pas else ...[for (final t in T) if (t['id'] == trip || t.s('mulai').compareTo(k.trip.s('akhir')) <= 0 && t.s('akhir').compareTo(k.trip.s('mulai')) >= 0) t]], dari = k.dari.isEmpty ? 'teman' : k.dari;
  if (pas != null && fotoBaru(k, pas.s('id')).isEmpty) return pesan('Semua foto di album ini sudah ada di ${pas['nama']}.');
  final x = await lembar<String>(c, k.trip.s('nama'), ket: '${ribuan(k.foto.length)} foto dari $dari, ${rentang(k.trip)}', (c) => [const SizedBox(height: 16), Grup([
    for (final t in kira) Baris(ikon: Icons.luggage_outlined, warna: Warnanya.emas, judulnya: 'Gabungkan ke ${t['nama']}', ket: '${ribuan(fotoBaru(k, t.s('id')).length)} foto baru', onTap: () => Navigator.pop(c, t.s('id'))),
    if (pas == null) Baris(ikon: Icons.add, judulnya: 'Jadikan liburan baru', ket: 'Namanya bisa diubah nanti', onTap: () => Navigator.pop(c, ''))]), const SizedBox(height: 12), Text('Foto Anda yang sudah ada tidak berubah.', style: TextStyle(fontSize: 14, color: c.w.redup))]);
  if (x == null || !c.mounted) return; if (impor.jalan) return pesan('Tunggu, foto sebelumnya masih diproses.');
  final ({String trip, List<String> foto, int gagal}) h; try { h = await sibukkan(c, 'Memasukkan foto…', () => gabungAlbum(k, File(jalur), x)); } catch (e) { debugPrint('album: $e'); return pesan(e is AlbumBesar ? 'Album ini terlalu besar. Minta teman mengirimnya dalam beberapa bagian.' : 'Belum berhasil. Periksa sisa memori HP, lalu coba lagi.'); }
  pesan('${ribuan(h.foto.length)} foto dari $dari masuk ke ${db.docs[h.trip]?['nama']}${h.gagal > 0 ? ', ${h.gagal} tidak terbaca' : ''}'); if (c.mounted && trip != h.trip) bukaTrip(c, h.trip, tab: 'foto'); impor.rinci();
}
Future<void> pilihAlbumTeman(BuildContext c, {String trip = ''}) async { final f = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']), j = f.firstOrNull?.path; if (j != null && c.mounted) await terimaAlbum(c, j, trip: trip); }

Future<void> bukaAlbum(BuildContext c, String trip) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanAlbum(trip)));
class HalamanAlbum extends StatefulWidget { const HalamanAlbum(this.trip, {super.key}); final String trip; @override State<HalamanAlbum> createState() => _HalamanAlbumState(); }
class _HalamanAlbumState extends State<HalamanAlbum> {
  String pilih = 'semua'; bool lokasi = true, video = true;
  List<Doc> get _foto => [for (final f in db.foto(widget.trip)) if ((pilih != 'saya' || f.s('oleh').isEmpty) && (pilih != 'suka' || f.b('suka')) && (video && lokasi || !f.b('video'))) f];
  Future<String> _nama() async { final o = await isian(context, 'Nama Anda', const [F('n', 'Nama', wajib: true, h: 'Tertulis di foto Anda di HP teman')], nilai: {'n': db.lokal.s('namaAlbum')}); if (o == null) return ''; final n = o.s('n').trim(), x = n.length > 40 ? n.substring(0, 40) : n; await db.setelLokal({'namaAlbum': x}); return x; }
  Future<void> _kirim() async {
    var nama = db.lokal.s('namaAlbum'); if (nama.isEmpty) nama = await _nama(); if (nama.isEmpty || !mounted) return;
    try {
      final r = await sibukkan(context, 'Menyiapkan album…', () async => buatAlbum(widget.trip, _foto, await _tmp('album'), nama: nama, lokasi: lokasi)); if (r.foto == 0) return pesan('Tidak ada foto yang bisa dikirim.'); if (r.lewat > 0) pesan('${r.lewat} foto tidak ikut karena berkasnya tidak terbaca.');
      await SharePlus.instance.share(ShareParams(files: [XFile(r.berkas.path, mimeType: 'application/zip')]));
    } on AlbumBesar { pesan('Fotonya lebih dari 4 GB. Kirim yang favorit dulu, atau tanpa video.'); } catch (e) { debugPrint('album: $e'); pesan('Belum berhasil. Periksa sisa memori HP, lalu coba lagi.'); }
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, t = db.docs[widget.trip]; if (t == null) return const Scaffold(); final F = db.foto(widget.trip), S = penyumbang(F), saya = F.where((f) => f.s('oleh').isEmpty).length, K = _foto; var besar = 0; for (final f in K) { final b = db.besar(f); if (b.existsSync()) besar += b.lengthSync(); }
    final mb = besar / 1e6, nama = db.lokal.s('namaAlbum');
    return Scaffold(appBar: AppBar(title: const Text('Album bersama')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Text('Kumpulkan foto ${t['nama']} dari semua yang ikut. Kirim berkas albumnya ke teman, mereka membukanya di Harikita, menambahkan foto, lalu mengirimnya kembali.', style: TextStyle(color: w.redup, height: 1.45)),
      if (S.isNotEmpty) ...[const Kepala('Foto dari', kecil: true), Grup([if (saya > 0) Baris(ikon: Icons.person_outline_rounded, judulnya: 'Saya', aksi: Text('${ribuan(saya)} foto', style: TextStyle(color: w.redup))), for (final e in S.entries) Baris(ikon: Icons.person_outline_rounded, warna: Warnanya.emas, judulnya: e.key, aksi: Text('${ribuan(e.value)} foto', style: TextStyle(color: w.redup)))])],
      const Kepala('Kirim ke teman', kecil: true), if (F.isEmpty) Text('Tambahkan foto ke liburan ini dulu.', style: TextStyle(color: w.redup)) else ...[
        Segmen(const {'semua': 'Semua', 'saya': 'Foto saya', 'suka': 'Favorit'}, pilih, (x) => setState(() => pilih = x)), const SizedBox(height: 12),
        Grup([Saklar('Sertakan lokasi foto', lokasi, (x) => setState(() => lokasi = x), ket: lokasi ? 'Teman bisa melihat titiknya di peta' : 'Titik lokasi dihapus dari fotonya, dan video tidak ikut'), if (lokasi && F.any((f) => f.b('video'))) Saklar('Sertakan video', video, (x) => setState(() => video = x)),
          Baris(ikon: Icons.badge_outlined, judulnya: nama.isEmpty ? 'Nama Anda' : 'Dikirim atas nama $nama', aksi: Icon(Icons.edit_outlined, size: 20, color: w.redup), onTap: _nama)]),
        const SizedBox(height: 16), Tombol(K.isEmpty ? 'Tidak ada foto' : 'Kirim ${ribuan(K.length)} foto', K.isEmpty ? null : _kirim, ikon: Icons.ios_share, penuh: true), const SizedBox(height: 12),
        Text('${besar == 0 ? '' : '${mb < 1 ? 'Kurang dari 1 MB' : mb >= 1000 ? 'Sekitar ${(mb / 1000).toStringAsFixed(1).replaceAll('.', ',')} GB' : 'Sekitar ${mb.round()} MB'}. '}Yang dikirim hanya foto, keterangannya, tanggal, ${lokasi ? 'lokasi, ' : ''}dan nama liburan. Uang, cerita, dan dokumen tidak ikut.', style: TextStyle(fontSize: 14, height: 1.45, color: w.redup))],
      const Kepala('Terima dari teman', kecil: true), Grup([Baris(ikon: Icons.move_to_inbox_outlined, warna: Warnanya.biru, judulnya: 'Pilih berkas album', ket: 'Atau tekan berkasnya di WhatsApp, lalu buka dengan Harikita', onTap: () => pilihAlbumTeman(context, trip: widget.trip))]),
    ]));
  });
}
