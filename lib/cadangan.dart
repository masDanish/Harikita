import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'asli.dart';
import 'atur_beranda.dart' show aturBeranda;
import 'cuaca.dart';
import 'dokumen.dart';
import 'drive.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'kalender.dart';
import 'kunci.dart';
import 'notif.dart';
import 'panduan.dart';
import 'tema.dart';
import 'uang.dart';
import 'widget_layar.dart';

/// Semua catatan dalam satu peta. Pengaturan khusus HP ini tidak ikut.
Map<String, Object?> isiCadangan(bool foto) => {'aplikasi': 'danish', 'versi': 1, 'foto': foto, 'docs': {for (final e in db.docs.entries) if (!const {'sampah', 'lokal', 'kotak'}.contains(e.value['k']) && (foto || e.value['k'] != 'photo')) e.key: e.value}};
class TerlaluBesar implements Exception { const TerlaluBesar(); }

/// Membuat berkas zip berisi semua catatan (dan foto) di [ke].
Future<File> buatCadangan(Directory ke, {bool foto = true}) async {
  await ke.create(recursive: true); final data = File(p.join(ke.path, 'danish.json')), zip = p.join(ke.path, 'Harikita-$hariIni.zip');
  await data.writeAsString(jsonEncode(isiCadangan(foto)));
  final berkas = <(String, String)>[(data.path, 'danish.json'), if (foto) for (final f in db.all('photo')) ...[(db.besar(f).path, 'foto/${f['a']}'), (db.kecil(f).path, 'kecil/${f['id']}.jpg')], if (foto) for (final d in db.all('dok')) for (final b in d.ld('berkas')) (berkasDok(b).path, 'dokumen/${b['a']}'), if (foto) for (final f in db.berkasBuku) (f.path, 'buku/${p.basename(f.path)}')];
  await Isolate.run(() async {
    // format zip biasa berhenti di 4 GB
    var n = 0; for (final (a, _) in berkas) { final f = File(a); if (f.existsSync()) n += f.lengthSync(); } if (n > 3900000000) throw const TerlaluBesar();
    final z = ZipFileEncoder()..create(zip); for (final (a, n) in berkas) { final f = File(a); if (f.existsSync()) await z.addFile(f, n, n.endsWith('json') ? ZipFileEncoder.gzip : ZipFileEncoder.store); } await z.close(); });
  await data.delete(); return File(zip);
}
Map<dynamic, dynamic> bacaCadangan(String s) { final j = jsonDecode(s); if (j is! Map || j['aplikasi'] != 'danish' || j['docs'] is! Map) throw const FormatException('Bukan cadangan Harikita'); return j['docs'] as Map; }
/// Memasukkan catatan; foto diambil dari [b] atau dipakai yang sudah ada di HP.
Future<({int catatan, int foto})> gabungCadangan(Iterable<MapEntry<dynamic, dynamic>> isi, Directory b) async {
  final d = <String, Doc>{}, bk = Directory(p.join(b.path, 'buku')); var n = 0; if (bk.existsSync()) { await for (final f in bk.list()) { if (f is File) await f.copy(p.join(db.dasar.path, 'buku', p.basename(f.path))); } }
  for (final e in isi) {
    if (e.value is! Map || (e.value as Map)['k'] is! String) continue; final x = Doc.from(e.value as Map), id = '${e.key}'; if (x['k'] == 'lokal' || id == 'lokal' || !RegExp(r'^[\w-]+(\.[\w-]+)*$').hasMatch(id)) continue;
    if (x['k'] == 'photo') { final nama = p.basename(x.s('a')), s = File(p.join(b.path, 'foto', nama)), t = File(p.join(b.path, 'kecil', '$id.jpg')); x['a'] = nama; if (nama.isEmpty) continue; if (s.existsSync()) { await s.copy(db.besar(x).path); } else if (!db.besar(x).existsSync()) { continue; } if (t.existsSync()) await t.copy(db.kecil({'id': id}).path); n++; }
    if (x['k'] == 'dok') { final B = [for (final y in x.ld('berkas')) {...y, 'a': p.basename(y.s('a'))}]; x['berkas'] = B; for (final y in B) { final s = File(p.join(b.path, 'dokumen', y.s('a'))); if (y.s('a').isNotEmpty && s.existsSync()) await s.copy(berkasDok(y).path); } }
    d[id] = x;
  }
  await db.putBanyak(d); await db.buang([for (final i in d.keys) if (db.docs.containsKey('s_$i')) 's_$i']); return (catatan: d.length - n, foto: n);
}
/// Menggabungkan cadangan ke data yang ada. Mengembalikan jumlah catatan dan foto.
Future<({int catatan, int foto})> pulihkan(File zip, Directory kerja) async {
  final a = zip.path, b = kerja.path; await Isolate.run(() => extractFileToDisk(a, b));
  final f = File(p.join(b, 'danish.json')); if (!f.existsSync()) throw const FormatException('Bukan cadangan Harikita');
  return gabungCadangan(bacaCadangan(await f.readAsString()).entries, kerja);
}

Future<Directory> _tmp(String n) async { final d = Directory(p.join((await getTemporaryDirectory()).path, n)); if (d.existsSync()) await d.delete(recursive: true); return d.create(recursive: true); }
/// Salinan otomatis ke folder di HP: catatan setiap hari, foto hanya yang baru.
class FolderCadangan {
  static bool jalan = false; static const simpanan = 10; static final kemajuan = ValueNotifier('');
  static String get uri => db.lokal.s('folder');
  static List<String> _json(Map<String, int> d) => [for (final n in d.keys) if (RegExp(r'^danish-[\d-]+\.json$').hasMatch(n)) n]..sort();
  /// Nama catatan terbaru di folder, null bila folder belum berisi cadangan.
  static Future<String?> terbaru(String uri) async => _json(await Asli.daftar(uri, '')).lastOrNull;

  static Future<bool> cadangkan({bool paksa = false, Directory? tmp}) async {
    final u = uri; if (u.isEmpty || jalan || impor.jalan || !adaIsi() || (!paksa && db.lokal['folderTgl'] == hariIni)) return false; jalan = true;
    try {
      final akar = await Asli.daftar(u, ''), kerja = tmp ?? await _tmp('folder');
      if (!akar.containsKey('.nomedia')) { final f = File(p.join(kerja.path, 'kosong')); await f.writeAsBytes([]); await Asli.simpan(u, '', {'.nomedia': f.path}); }
      final kini = DateTime.now(), catatan = jsonEncode(isiCadangan(true)), foto = [...db.all('photo')];
      for (final (sub, isi) in [('foto', [for (final f in foto) db.besar(f)]), ('kecil', [for (final f in foto) db.kecil(f)]), ('buku', db.berkasBuku)]) {
        final ada = await Asli.daftar(u, sub), antre = <String, String>{}; var n = 0; final kurang = [for (final b in isi) if (b.existsSync() && ada[p.basename(b.path)] != b.lengthSync()) b];
        for (final b in kurang) { antre[p.basename(b.path)] = b.path; n++; if (antre.length == 10 || n == kurang.length) { kemajuan.value = sub == 'foto' ? 'Menyalin foto $n dari ${kurang.length}' : 'Hampir selesai'; await Asli.simpan(u, sub, {...antre}); antre.clear(); } }
      }
      // catatan ditulis terakhir, jadi selalu menunjuk ke foto yang sudah tersalin
      final f = File(p.join(kerja.path, 'catatan.json')); await f.writeAsString(catatan); await Asli.simpan(u, '', {'danish-${ymd(kini)}-${p2(kini.hour)}${p2(kini.minute)}${p2(kini.second)}.json': f.path}); await f.delete();
      final j = _json(await Asli.daftar(u, '')); if (j.length > simpanan) await Asli.hapus(u, '', j.sublist(0, j.length - simpanan));
      await db.setelLokal({'folderTgl': hariIni, 'folderGalat': false}); return true;
    } catch (e) { debugPrint('folder: $e'); await db.setelLokal({'folderGalat': true}); return false; } finally { jalan = false; kemajuan.value = ''; }
  }

  static Future<({int catatan, int foto})> pulih(String u, {Directory? tmp}) async {
    final n = await terbaru(u); if (n == null) throw const FormatException('Tidak ada cadangan'); final b = tmp ?? await _tmp('pulih'); for (final d in ['foto', 'kecil', 'buku']) { await Directory(p.join(b.path, d)).create(recursive: true); }
    final c = p.join(b.path, 'c.json'); await Asli.ambil(u, '', {n: c}); final d = bacaCadangan(await File(c).readAsString()), foto = [for (final e in d.entries) if (e.value is Map && (e.value as Map)['k'] == 'photo') e]; var jf = 0;
    for (var i = 0; i < foto.length; i += 10) {
      final x = foto.sublist(i, i + 10 < foto.length ? i + 10 : foto.length); kemajuan.value = 'Memulihkan foto ${i + x.length} dari ${foto.length}';
      String nama(MapEntry<dynamic, dynamic> e) => p.basename('${(e.value as Map)['a']}'); final perlu = [for (final e in x) if (!db.besar({'a': nama(e)}).existsSync()) e];
      await Asli.ambil(u, 'foto', {for (final e in perlu) nama(e): p.join(b.path, 'foto', nama(e))}); await Asli.ambil(u, 'kecil', {for (final e in perlu) p.basename('${e.key}.jpg'): p.join(b.path, 'kecil', p.basename('${e.key}.jpg'))});
      jf += (await gabungCadangan(x, b)).foto; for (final s in ['foto', 'kecil']) { await for (final f in Directory(p.join(b.path, s)).list()) { await f.delete(); } }
    }
    final bk = (await Asli.daftar(u, 'buku')).keys.toList(); for (var i = 0; i < bk.length; i += 10) { await Asli.ambil(u, 'buku', {for (final n in bk.skip(i).take(10)) n: p.join(b.path, 'buku', p.basename(n))}); }
    final r = await gabungCadangan(d.entries.where((e) => e.value is Map && (e.value as Map)['k'] != 'photo'), b); kemajuan.value = ''; return (catatan: r.catatan, foto: jf);
  }
}

class HalamanSetelan extends StatefulWidget { const HalamanSetelan({super.key}); @override State<HalamanSetelan> createState() => _HalamanSetelanState(); }
class _HalamanSetelanState extends State<HalamanSetelan> {
  String sibuk = ''; int? ukuran;
  @override
  void initState() { super.initState(); _hitung(); }
  Future<void> _hitung() async { var n = 0; for (final d in ['foto', 'kecil', 'dokumen', 'buku']) { await for (final f in Directory(p.join(db.dasar.path, d)).list()) { if (f is File) n += await f.length(); } } if (mounted) setState(() => ukuran = n); }
  Future<void> _jalan(String t, Future<void> Function() f) async { if (impor.jalan || FolderCadangan.jalan) return pesan('Tunggu, masih ada yang sedang disimpan.'); setState(() => sibuk = t); try { await f(); } on FormatException { pesan('Tidak ada cadangan Harikita di situ.'); } on TerlaluBesar { pesan('Fotonya lebih dari 4 GB, terlalu besar untuk satu berkas. Pakai folder cadangan otomatis.'); } catch (e) { debugPrint('cadangan: $e'); pesan('Gagal. Periksa sisa memori HP, lalu coba lagi.'); } if (mounted) setState(() => sibuk = ''); _hitung(); }
  Future<void> _cadang(bool foto) => _jalan('Menyiapkan cadangan…', () async { final z = await buatCadangan(await _tmp('cadangan'), foto: foto); final r = await SharePlus.instance.share(ShareParams(files: [XFile(z.path, mimeType: 'application/zip')])); if (r.status == ShareResultStatus.success) await db.setel({'cadangan': hariIni}); });
  Future<void> _pulih() async {
    final f = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']); final j = f.firstOrNull?.path; if (j == null || !mounted) return;
    if (!await yakin(context, 'Pulihkan cadangan?', 'Isi cadangan digabung dengan data sekarang. Catatan yang sama memakai versi dari cadangan.', 'Pulihkan')) return;
    await _jalan('Memulihkan…', () async { final d = await _tmp('pulih'); final r = await pulihkan(File(j), d); await d.delete(recursive: true); await jalankanRutin(); pesan('${r.catatan} catatan dan ${r.foto} foto dipulihkan'); });
  }
  Future<void> _folder() async {
    final ({String uri, String nama})? f; try { f = await Asli.pilihFolder(); } catch (e) { debugPrint('folder: $e'); return pesan('Folder itu tidak bisa dipakai. Pilih folder lain, misalnya Documents.'); } if (f == null || !mounted) return; final u = f;
    await _jalan('Memeriksa folder…', () async {
      final n = await FolderCadangan.terbaru(u.uri); if (!mounted) return;
      if (n != null && u.uri != FolderCadangan.uri && await yakin(context, 'Pulihkan isi folder ini?', 'Folder ${u.nama} berisi cadangan Harikita tanggal ${tglP(n.substring(7, 17))}. Pulihkan dulu sebelum dipakai lagi?', 'Pulihkan')) { if (mounted) setState(() => sibuk = 'Memulihkan…'); final r = await FolderCadangan.pulih(u.uri); await jalankanRutin(); pesan('${r.catatan} catatan dan ${r.foto} foto dipulihkan'); }
      await db.setelLokal({'folder': u.uri, 'folderNama': u.nama, 'folderTgl': ''}); if (mounted) setState(() => sibuk = 'Menyalin…'); if (!await FolderCadangan.cadangkan(paksa: true) && adaIsi()) pesan('Salinan belum berhasil. Coba folder lain.'); });
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: _susun);
  Widget _susun(BuildContext context, Widget? _) { final L = db.lokal, w = context.w, n = db.all('photo').length, c = db.setelan.s('cadangan'); return Scaffold(appBar: AppBar(title: const Text('Pengaturan')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Tersimpan di HP ini', style: judul(20, w.ink)), const SizedBox(height: 6), Text('${ribuan(n)} foto${ukuran == null ? '' : ', ${ukuran! > 1e9 ? '${(ukuran! / 1e9).toStringAsFixed(1).replaceAll('.', ',')} GB' : '${(ukuran! / 1e6).round()} MB'}'}. ${Awan.aktif ? 'Salinannya hanya dikirim ke Google Drive Anda sendiri.' : '${Kalender.aktif ? 'Selain acara di Google Calendar, catatan' : 'Catatan'} dan foto tidak dikirim ke mana pun. Kalau HP hilang atau aplikasi dihapus, datanya ikut hilang, jadi nyalakan cadangan Google Drive atau simpan salinannya di luar HP.'}', style: const TextStyle(height: 1.45)), const SizedBox(height: 6), Text(c.isEmpty ? 'Belum pernah disalin ke luar HP.' : 'Terakhir disalin ke luar HP ${tglP(c)}.', style: tebal)])),
    const Kepala('Keamanan', kecil: true), const PanelKunci(),
    const Kepala('Cadangan', kecil: true), if (sibuk.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Row(children: [const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)), const SizedBox(width: 14), Expanded(child: ValueListenableBuilder(valueListenable: FolderCadangan.kemajuan, builder: (_, k, _) => Text(k.isEmpty ? sibuk : k)))])) else Grup([
      if (Asli.ada) const BarisDrive(),
      if (Asli.ada) Baris(ikon: Icons.folder_copy_outlined, biru: FolderCadangan.uri.isNotEmpty, judulnya: FolderCadangan.uri.isEmpty ? 'Salinan di folder HP' : 'Otomatis ke ${L['folderNama']}', telat: L.b('folderGalat'), ket: FolderCadangan.uri.isEmpty ? 'Pilih folder di HP. Tetap ada walau aplikasi dihapus' : L.b('folderGalat') ? 'Salinan terakhir gagal. Tekan untuk memilih folder lagi' : 'Setiap hari saat dibuka. Terakhir ${L.s('folderTgl').isEmpty ? 'belum ada' : tglP(L.s('folderTgl'))}. Foto yang Anda hapus tetap tersimpan di sana${Kunci.aktif ? ', dan folder itu tidak terkunci PIN' : ''}', onTap: _folder),
      if (Asli.ada && FolderCadangan.uri.isNotEmpty) Baris(ikon: Icons.sync, judulnya: 'Salin ke folder sekarang', onTap: () => _jalan('Menyalin…', () async { if (await FolderCadangan.cadangkan(paksa: true)) { pesan('Folder cadangan sudah terbaru'); } else { pesan('Belum berhasil menyalin ke folder.'); } })),
      Baris(ikon: Icons.backup_outlined, judulnya: 'Kirim salinan ke luar HP', ket: 'Semua catatan, foto, dan dokumen dalam satu berkas, misalnya ke Google Drive', onTap: () => _cadang(true)), Baris(ikon: Icons.description_outlined, judulnya: 'Cadangkan catatan saja', ket: 'Kecil, tanpa foto dan dokumen', onTap: () => _cadang(false)), Baris(ikon: Icons.restore, biru: true, judulnya: 'Pulihkan dari cadangan', ket: 'Pilih berkas zip Harikita', onTap: _pulih),
      Saklar('Ingatkan setiap bulan', db.setelan['ingatCadang'] != false, (x) async { await db.setel({'ingatCadang': x}); if (x) await Notif.minta(); }, ket: 'Notifikasi untuk mengirim salinan ke luar HP')]),
    const Kepala('Liburan', kecil: true), Grup([
      Saklar('Ingatkan menulis cerita', db.setelan['ingatCerita'] != false, (x) async { await db.setel({'ingatCerita': x}); if (x) await Notif.minta(); }, ket: 'Pukul 20:00, hanya selama liburan'),
      Saklar('Prakiraan cuaca tujuan', Cuaca.boleh, (x) => db.setelLokal({'cuaca': x}), ket: 'Titik perkiraan kotanya dikirim ke Open-Meteo')]),
    const Kepala('Buku dan kamera', kecil: true), Grup([
      Saklar('Satu halaman tiap malam', db.setelan['ingatHalaman'] != false, (x) async { await db.setel({'ingatHalaman': x}); if (x) await Notif.minta(); }, ket: 'Pukul 20:00 selama liburan yang bukunya sudah dibuat'),
      Saklar('Simpan hasil kamera ke galeri', db.setelan['galeri'] != false, (x) => db.setel({'galeri': x}), ket: 'Strip dan foto yang diambil di Harikita masuk ke album Harikita di galeri HP'),
      Saklar('Bunyi kertas dan kamera', db.setelan['bunyi'] != false, (x) { Asli.bunyiNyala = x; db.setel({'bunyi': x}); })]),
    if (Asli.ada) ...[const Kepala('Widget', kecil: true), Grup([Baris(ikon: Icons.widgets_outlined, judulnya: 'Pasang di layar utama', ket: 'Catat cepat, hitung mundur, foto, atau sisa anggaran', onTap: () => pilihWidget(context))])],
    const Kepala('Beranda dan kabar', kecil: true), Grup([Baris(ikon: Icons.tune_rounded, judulnya: 'Atur beranda', ket: 'Pilih, urutkan, atau sembunyikan isinya', aksi: Icon(Icons.chevron_right_rounded, color: context.w.redup), onTap: () => aturBeranda(context)), Baris(ikon: Icons.lightbulb_outline_rounded, judulnya: 'Panduan singkat', ket: 'Empat langkah yang tampil saat pertama dibuka', aksi: Icon(Icons.chevron_right_rounded, color: context.w.redup), onTap: () => bukaPanduan(context)),
      Saklar('Kabar uang mingguan', db.setelan['kabarPekan'] != false, (x) async { await db.setel({'kabarPekan': x}); if (x) await Notif.minta(); }, ket: 'Minggu pukul 18:00: total keluar, kategori terbesar, dan yang segera jatuh tempo')]),
    const Kepala('Tampilan', kecil: true), Segmen(const {'': 'Ikuti HP', 'terang': 'Terang', 'gelap': 'Gelap'}, db.setelan.s('tampilan'), (x) { db.setel({'tampilan': x}); setState(() {}); }),
    const SizedBox(height: 28), Text('Nama tempat dicari lewat layanan peta bawaan HP, yang hanya menerima titik koordinat. Kurs dari Exchange Rate API dan cuaca dari Open-Meteo hanya diambil saat dipakai, tanpa mengirim catatan Anda. Peta daratan dari Natural Earth dan ECharts.', style: TextStyle(fontSize: 14, height: 1.45, color: w.redup)),
  ])); }
}
