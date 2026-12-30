import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'asli.dart';
import 'cadangan.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'notif.dart' show adaIsi;
import 'studio.dart' show layarMenyala;
import 'tema.dart';
import 'uang.dart' show jalankanRutin;

typedef CadanganAwan = ({String id, String tgl, String hp, String kode, DateTime? waktu});

/// Cadangan ke Google Drive milik pengguna sendiri. Daftar berkasnya disusun di sini; pengirimannya dikerjakan bagian Android, juga saat Harikita tidak dibuka.
class Awan {
  static bool get aktif => db.lokal.b('drive'); static bool get seluler => db.lokal.b('driveSeluler');
  /// Kabar terakhir dari bagian Android: kapan selesai, berapa yang tersisa, dan apa yang menghalangi.
  static final keadaan = ValueNotifier<Doc>(const {});
  /// Berkas yang sudah diambil dan jumlah semuanya, selama memulihkan.
  static final ambil = ValueNotifier<(int, int)?>(null);
  static bool jalan = false, _dengar = false, _antre = false, _terjadwal = false; static String _tanda = '';
  /// Dihentikan pengguna, jadi tidak langsung diteruskan di belakang layar.
  static bool dihentikan = false;
  /// Sedang memilih akun atau menawarkan pemulihan; penyalinan otomatis menunggu dulu.
  static bool tahan = false;
  static bool get menyalin => jalan || keadaan.value.b('jalan') || Asli.drive.value != null;
  static String kata(String sebab) => switch (sebab) {
    'penuh' => 'Google Drive Anda penuh. Kosongkan sebagian ruangnya${db.setelan.b('driveVideo') ? ', atau matikan cadangan video' : ''}.', 'wifi' => 'Wi-Fi terputus. Sisanya dilanjutkan saat tersambung lagi.', 'masuk' => 'Google minta Anda masuk lagi. Ketuk Sambungkan lagi.', 'jaringan' => 'Belum tersambung ke Google Drive. Periksa internetnya, lalu coba lagi.', 'sibuk' => 'Cadangan sedang berjalan di belakang layar.', 'daftar' => 'Harikita belum terdaftar di Google.', _ => 'Google Drive belum bisa dipakai. Coba lagi nanti.' };

  static String _aman(String s, String kosong) { final x = s.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), ' ').trim(); return x.isEmpty ? kosong : x.characters.take(90).string.trim(); }
  static String _mime(String n) => switch (p.extension(n).toLowerCase()) { '.png' => 'image/png', '.webp' => 'image/webp', '.mp4' => 'video/mp4', '.mov' => 'video/quicktime', '.3gp' => 'video/3gpp', '.m4a' => 'audio/mp4', '.pdf' => 'application/pdf', '.json' => 'application/json', '.jpg' || '.jpeg' => 'image/jpeg', _ => 'application/octet-stream' };
  /// Semua berkas yang harus ada di Drive, dengan nama dan folder yang enak dibaca di sana.
  static List<Doc> berkas() {
    final video = db.setelan.b('driveVideo'), nama = {for (final t in db.all('trip')) t['id']: _aman(t.s('nama'), 'Liburan')}, r = <Doc>[];
    for (final f in db.foto()) {
      final v = f.b('video'); if (v && !video) continue; final a = f.s('a'), w = f.s('waktu'); if (a.isEmpty) continue;
      r.add({'jalur': 'foto/$a', 'nama': '${_aman([if (w.length >= 16) '${w.substring(0, 10)} ${w.substring(11, 16).replaceAll(':', '.')}', f.s('kota')].join(' '), f.s('id'))}${p.extension(a)}', 'folder': 'Foto/${nama[f['trip']] ?? 'Tanpa album'}', 'mime': _mime(a)}); if (v) r.add({'jalur': 'kecil/${f['id']}.jpg', 'nama': '${f['id']}.jpg', 'folder': 'Data/Kecil', 'mime': 'image/jpeg'});
    }
    final S = {for (final s in db.all('strip')) s.s('file'): s};
    for (final f in db.berkasBuku) { final n = p.basename(f.path), s = S[n]; r.add({'jalur': 'buku/$n', 'nama': s == null ? n : '${_aman('${s.s('waktu').padRight(16).substring(0, 16).replaceAll('T', ' ').replaceAll(':', '.')} ${s.s('judul')}', n)}${p.extension(n)}', 'folder': s == null ? 'Data/Buku' : 'Photobooth/${nama[s['trip']] ?? 'Tanpa album'}', 'mime': _mime(n), 'ubah': true, 'tanda': '${f.lengthSync()}'}); }
    if (db.setelan.b('driveDok')) { for (final d in db.all('dok')) { for (final (i, b) in d.ld('berkas').indexed) { final a = b.s('a'); if (a.isNotEmpty) r.add({'jalur': 'dokumen/$a', 'nama': '${_aman(d.s('nama'), 'Dokumen')}${i > 0 ? ' ${i + 1}' : ''}${p.extension(a)}', 'folder': 'Dokumen', 'mime': _mime(a)}); } } }
    return r;
  }
  static Future<void> _tulis(File f, String isi) async { final t = File('${f.path}.baru'); await t.writeAsString(isi, flush: true); await t.rename(f.path); }
  /// Menulis catatan terbaru dan daftar berkasnya, supaya cadangan terjadwal selalu mengirim keadaan terakhir.
  static Future<void> siapkan() async { if (!aktif) return; while (tulisan != null) { try { await tulisan; } catch (_) { /* sudah dilaporkan ke pemanggilnya */ } } final f = tulisan = _siapkan(); try { await f; } finally { if (identical(tulisan, f)) tulisan = null; } }
  /// Penulisan yang sedang berjalan. Yang berikutnya menunggu, supaya catatan dan daftarnya selalu sepasang.
  static Future<void>? tulisan;
  static Future<void> _siapkan() async {
    if (keadaan.value.isEmpty) await baca(); if (db.lokal.s('perangkat').isEmpty) await db.setelLokal({'perangkat': (Random().nextInt(1679616 - 46656) + 46656).toRadixString(36)});
    final kode = db.lokal.s('perangkat'), d = Directory(p.join(db.dasar.path, 'drive')), nama = 'catatan-$hariIni-$kode.json', f = File(p.join(d.path, nama)), c = isiCadangan(true), satu = [for (final e in (c.remove('docs')! as Map).entries) '${jsonEncode(e.key)}:${jsonEncode(e.value)}'], awal = jsonEncode(c), isi = '${awal.substring(0, awal.length - 1)},"docs":{${satu.join(',')}}}', 
      // urutan catatan berganti setelah Harikita dibuka ulang, dan tanggal cadangan berganti setelah menyalin. Keduanya bukan perubahan
      s = {...db.setelan}..remove('cadangan'), t = '${md5.convert(utf8.encode(([for (final x in satu) if (!x.startsWith('"setelan":')) x]..sort()).followedBy([if (s.length > 1) jsonEncode(s)]).join(',')))}';
    if (t != _tanda || !f.existsSync()) { await _tulis(f, isi); _tanda = t; await for (final x in d.list()) { if (x is File && p.basename(x.path).startsWith('catatan-') && p.basename(x.path) != nama) await x.delete(); } }
    await _tulis(File(p.join(d.path, 'daftar.json')), jsonEncode({'dasar': db.dasar.path, 'perangkat': kode, 'berkas': [{'jalur': 'drive/$nama', 'nama': 'Catatan $hariIni (${_aman(keadaan.value.s('hp'), 'HP')}).json', 'folder': 'Data/Catatan', 'mime': 'application/json', 'ubah': true, 'tanda': t}, ...berkas()]}));
  }
  /// Tugas belakang layar selesai. Kalau tadi ada yang menunggu giliran, sekarang waktunya.
  static Future<void> _usai() async { await baca(); if (_antre) { _antre = false; await segarkan(baru: true); } }
  /// Untuk halaman Drive: daftarnya diperbarui dulu, supaya perubahan yang belum terkirim ikut terlihat.
  static Future<void> periksa() async { try { await siapkan(); } catch (e) { debugPrint('awan: $e'); } await baca(); }
  static Future<Doc> baca() async {
    if (!_dengar) { _dengar = true; Asli.kabar['driveUsai']!.addListener(_usai); }
    keadaan.value = {for (final e in (await Asli.driveKeadaan()).entries) '${e.key}': e.value}; final k = keadaan.value;
    if (k.i('akhir') > 0 && k.i('sisa') == 0 && aktif) { final h = ymd(DateTime.fromMillisecondsSinceEpoch(k.i('akhir'))); if (db.setelan.s('cadangan').compareTo(h) < 0) await db.setel({'cadangan': h}); } return k;
  }
  /// Dipanggil setiap Harikita dibuka. Menyalin bila sudah waktunya dan jaringannya boleh dipakai. Tanpa Wi-Fi, sisanya dititipkan ke belakang layar supaya jalan sendiri begitu tersambung.
  /// Harikita yang masih kosong tidak disalin, supaya tidak menjadi cadangan terbaru di atas cadangan HP lama.
  static Future<void> segarkan({bool baru = false}) async {
    if (!aktif || jalan || tahan || ambil.value != null || impor.jalan || !adaIsi()) return; try { final k = await baca(); if (!_terjadwal) { _terjadwal = true; await Asli.driveJadwal(hidup: true, seluler: seluler); } await siapkan(); if (k.b('jalan')) { _antre = true; return; } if (const {'masuk', 'daftar'}.contains(k.s('galat'))) return; if (!k.b('wifi') && !seluler) { await Asli.driveLanjut(seluler: false); await baca(); return; } if (baru || k.i('sisa') > 0 || DateTime.now().millisecondsSinceEpoch - k.i('akhir') > 12 * 3600000) await cadangkan(diam: true); } catch (e) { debugPrint('awan: $e'); }
  }
  /// Pilihan apa yang ikut disalin berubah. Kiriman yang sedang berjalan dihentikan dulu, lalu daftarnya disusun ulang.
  static Future<void> ganti() async {
    if (jalan) { await Asli.driveHenti(); for (var i = 0; jalan && i < 100; i++) { await Future<void>.delayed(const Duration(milliseconds: 100)); } } await segarkan(baru: true);
  }
  /// Harikita ditinggal. Kiriman yang sedang berjalan diserahkan ke tugas belakang layar.
  static Future<void> pergi() async { if (!aktif) return; try { await siapkan(); if (!dihentikan && !tahan && !const {'masuk', 'daftar'}.contains(keadaan.value.s('galat'))) await Asli.driveLanjut(seluler: seluler); } catch (e) { debugPrint('awan: $e'); } }
  static Future<void> hentikan() { dihentikan = true; return Asli.driveHenti(); }
  static Future<bool> cadangkan({bool diam = false, bool kuota = false}) async {
    if (jalan) return false; jalan = true; dihentikan = false; Asli.drive.value = const {}; try { await siapkan(); await Asli.driveCadangkan(seluler: seluler || kuota); return true; } on PlatformException catch (e) { debugPrint('awan: ${e.message}'); if (e.details == 'sibuk') _antre = true; if (!diam && !const {'henti', 'sibuk'}.contains(e.details)) pesan(kata('${e.details}')); if (const {'jaringan', 'wifi'}.contains(e.details)) unawaited(Asli.driveLanjut(seluler: seluler)); return false; } catch (e) { debugPrint('awan: $e'); if (!diam) pesan(kata('')); return false; } finally { jalan = false; Asli.drive.value = null; await baca(); }
  }

  /// Masuk lewat layar Google. Jawabannya sebab kegagalannya, atau null bila berhasil.
  static Future<String?> masuk() async {
    try { final a = await Asli.driveMasuk(); debugPrint('drive: ${a['akun'] == null ? 'tanpa akun' : 'masuk'}'); await db.setelLokal({'drive': true}); await Asli.driveJadwal(hidup: true, seluler: seluler); await baca(); return null; } on PlatformException catch (e) { debugPrint('masuk: ${e.message}'); return '${e.details}'; } catch (e) { debugPrint('masuk: $e'); return ''; }
  }
  static Future<void> putus() async { await Asli.driveHenti(); await Asli.driveKeluar(); await db.setelLokal({'drive': false, 'pulih': ''}); keadaan.value = const {}; }

  // ---------- Memulihkan ----------
  /// Cadangan terakhir dari setiap HP yang pernah memakai Drive ini, yang paling baru di atas.
  static List<CadanganAwan> tersedia(List<Map<Object?, Object?>> isi) {
    final r = <String, CadanganAwan>{}; for (final x in isi) { final m = RegExp(r'^drive/catatan-(\d{4}-\d\d-\d\d)-(\w+)\.json$').firstMatch('${x['jalur']}'); if (m == null) continue; final k = m.group(2)!, t = m.group(1)!; if ((r[k]?.tgl ?? '').compareTo(t) < 0) r[k] = (id: '${x['id']}', tgl: t, hp: RegExp(r'\((.+)\)').firstMatch('${x['nama']}')?.group(1) ?? 'HP lain', kode: k, waktu: DateTime.tryParse('${x['waktu']}')?.toLocal()); }
    DateTime w(CadanganAwan a) => a.waktu ?? DateTime.parse(a.tgl); return r.values.toList()..sort((a, b) => w(b).compareTo(w(a)));
  }
  /// Kode cadangan yang pemulihannya belum selesai. Kosong bila tidak ada.
  static String get tertunda => ambil.value == null && aktif ? db.lokal.s('pulih') : '';
  /// Mengambil catatan, foto, dan berkas buku. Bisa dihentikan lalu dilanjutkan; yang sudah ada di HP tidak diambil lagi.
  /// Saat [lanjut], catatan yang sudah kembali tidak ditimpa, karena bisa jadi sudah diubah pengguna sejak itu.
  static Future<({int catatan, int foto})> pulih(String id, List<Map<Object?, Object?>> isi, {bool lanjut = false}) async {
    ambil.value = (0, 0); layarMenyala(true);
    try {
      final sudah = lanjut && db.lokal.b('pulihIsi'); await db.setelLokal({'pulih': tersedia(isi).where((a) => a.id == id).firstOrNull?.kode ?? '', 'pulihIsi': sudah});
      final f = File(p.join(db.dasar.path, 'drive', 'pulih.json')); await Asli.driveUnduh(id, f.path); final teks = await f.readAsString(), D = bacaCadangan(teks); await f.delete();
      final ada = {for (final x in isi) '${x['jalur']}': '${x['id']}'}, foto = <MapEntry<dynamic, dynamic>>[], lain = <String>[];
      for (final e in D.entries) { if (e.value is Map && (e.value as Map)['k'] == 'photo' && RegExp(r'^[\w-]+$').hasMatch('${e.key}') && ada.containsKey('foto/${(e.value as Map)['a']}') && !(sudah && (db.docs.containsKey('${e.key}') || db.docs.containsKey('s_${e.key}')))) foto.add(e); }
      for (final j in ada.keys) { if ((j.startsWith('buku/') || j.startsWith('dokumen/')) && teks.contains(p.basename(j)) && !File(p.join(db.dasar.path, j.split('/').first, p.basename(j))).existsSync()) lain.add(j); }
      // catatannya dulu, supaya liburan, uang, dan buku langsung terlihat selagi fotonya menyusul
      final r = sudah ? (catatan: 0, foto: 0) : await gabungCadangan(D.entries.where((e) => e.value is Map && (e.value as Map)['k'] != 'photo'), Directory(p.join(db.dasar.path, 'drive', 'tidak-ada'))); await db.setelLokal({'pulihIsi': true}); Asli.bunyiNyala = db.setelan['bunyi'] != false;
      final total = foto.length + lain.length; var n = 0, i = 0, jf = 0; var kantong = <String, Doc>{}; Object? galat; ambil.value = (0, total);
      Future<void> simpan() async { final k = kantong; kantong = {}; await db.putBanyak(k); await db.buang([for (final x in k.keys) if (db.docs.containsKey('s_$x')) 's_$x']); }
      Future<void> satu(int q) async {
        if (q < lain.length) { final j = lain[q]; return Asli.driveUnduh(ada[j]!, p.join(db.dasar.path, j.split('/').first, p.basename(j))); }
        final e = foto[q - lain.length], x = Doc.from(e.value as Map), kunci = '${e.key}', a = p.basename(x.s('a')), b = File(p.join(db.dasar.path, 'foto', a)), k = db.kecil({'id': kunci}); x['a'] = a;
        if (!b.existsSync()) await Asli.driveUnduh(ada['foto/$a']!, b.path);
        if (!k.existsSync()) { final kj = ada['kecil/$kunci.jpg']; if (kj != null) { await Asli.driveUnduh(kj, k.path); } else if (!x.b('video') && !await Asli.perkecil(b.path, k.path, 560)) { await b.copy(k.path); } }
        kantong[kunci] = x; jf++; if (kantong.length >= 12) await simpan();
      }
      Future<void> pekerja() async { while (i < total && galat == null) { final q = i++; try { await satu(q); } catch (e) { if (e is! PlatformException || e.details != 'hilang') { galat ??= e; return; } } n++; ambil.value = (n, total); } }
      await Future.wait([for (var x = 0; x < 4; x++) pekerja()]); await simpan(); if (galat != null) throw galat!; await db.setelLokal({'pulih': ''}); return (catatan: r.catatan, foto: jf);
    } finally { layarMenyala(false); ambil.value = null; }
  }
}

String besarnya(num b) => b >= 1e9 ? '${(b / 1e9).toStringAsFixed(1).replaceAll('.', ',')} GB' : '${max(1, (b / 1e6).round())} MB';
String get _diambil { final (n, t) = Awan.ambil.value!; return t == 0 ? 'Membaca catatannya dulu' : '${ribuan(n)} dari ${ribuan(t)} berkas'; }
String _sisa(Doc k) => '${ribuan(k.i('sisa'))} berkas menunggu ${k.b('wifi') || Awan.seluler ? 'dikirim' : 'Wi-Fi'}';
String _kapan(int ms, {bool jam = false}) { final d = DateTime.fromMillisecondsSinceEpoch(ms), h = ymd(d), j = '${p2(d.hour)}.${p2(d.minute)}'; return h == hariIni ? 'hari ini pukul $j' : h == ymd(DateTime.now().subtract(const Duration(days: 1))) ? 'kemarin pukul $j' : '${tglP(h)}${jam ? ' pukul $j' : ''}'; }
void bukaDrive(BuildContext c, {bool pulih = false}) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanDrive(pulih: pulih)));

const _belumKembali = 'Sebagian isi cadangan belum ada di HP ini. Yang sudah diambil tidak diulang.', _tetapBuka = 'Biarkan Harikita terbuka sampai selesai.';

/// Baris Google Drive di halaman Pengaturan.
class BarisDrive extends StatelessWidget {
  const BarisDrive({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Awan.keadaan, Awan.ambil, Asli.drive]), builder: (context, _) { final k = Awan.keadaan.value, g = k.s('galat'); return Baris(ikon: Icons.cloud_upload_outlined, biru: true, judulnya: 'Google Drive', telat: Awan.aktif && const {'penuh', 'masuk'}.contains(g), ket: !Awan.aktif ? 'Foto, strip, buku, dan catatan tersalin sendiri' : Awan.ambil.value != null ? _diambil : Awan.tertunda.isNotEmpty ? 'Pemulihan belum selesai' : Awan.menyalin ? 'Sedang menyalin' : g == 'penuh' ? 'Drive penuh, cadangan berhenti' : g == 'masuk' ? 'Perlu masuk lagi' : k.i('sisa') > 0 ? _sisa(k) : k.i('akhir') == 0 ? 'Menunggu Wi-Fi' : 'Terakhir ${_kapan(k.i('akhir'))}', aksi: Icon(Icons.chevron_right_rounded, color: context.w.redup), onTap: () => bukaDrive(context)); });
}

/// Ajakan menghubungkan Drive di halaman Liburan, setelah ada cukup banyak foto yang sayang kalau hilang.
class AjakDrive extends StatelessWidget {
  const AjakDrive({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) { final n = db.all('photo').length, t = db.lokal.s('tundaDrive'); if (Awan.aktif || n < 12 || t.isNotEmpty && hariKe(t) > 0) return const SizedBox(); return Padding(padding: const EdgeInsets.only(top: 24), child: Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${ribuan(n)} foto ini baru ada di HP', style: judul(20, context.w.ink)), const SizedBox(height: 8), const SizedBox(width: double.infinity, child: Text('Hubungkan Google Drive supaya semuanya tersalin sendiri lewat Wi-Fi.', style: TextStyle(height: 1.45))), const SizedBox(height: 16), Wrap(spacing: 12, runSpacing: 12, children: [Tombol('Hubungkan', () => bukaDrive(context)), Tombol('Nanti', () => db.setelLokal({'tundaDrive': ymd(DateTime.now().add(const Duration(days: 30)))}), gaya: Gaya.lembut)])]))); });
}
/// Untuk HP baru yang masih kosong: jalan pintas mengembalikan isi Harikita dari HP lama.
class PindahHp extends StatelessWidget {
  const PindahHp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Awan.ambil]), builder: (context, _) => adaIsi() || Awan.ambil.value != null || Awan.tertunda.isNotEmpty ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 16), child: Grup([Baris(ikon: Icons.cloud_download_outlined, biru: true, judulnya: 'Pindah dari HP lama?', ket: 'Kembalikan foto, buku, dan catatan dari Google Drive', aksi: Icon(Icons.chevron_right_rounded, color: context.w.redup), onTap: () => bukaDrive(context, pulih: Awan.aktif))])));
}

/// Kabar di beranda saat cadangan berhenti dan perlu dibantu, atau dengan [pulih] saat isi cadangan sedang kembali. Kosong selama semuanya lancar.
class PanelDrive extends StatelessWidget {
  const PanelDrive({super.key, this.pulih = false}); final bool pulih;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Awan.keadaan, Awan.ambil]), builder: (context, _) {
    final g = Awan.keadaan.value.s('galat'), a = Awan.ambil.value, salah = const {'penuh', 'masuk'}.contains(g), tunda = !salah && Awan.tertunda.isNotEmpty; if (!Awan.aktif || (pulih ? a == null && !tunda : !salah)) return const SizedBox();
    return Padding(padding: const EdgeInsets.only(top: 16), child: Panel(biru: pulih, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(!pulih ? 'Cadangan Google Drive berhenti' : a != null ? 'Mengambil dari Drive' : 'Pemulihan belum selesai', style: judul(20, context.w.ink)), const SizedBox(height: 8), SizedBox(width: double.infinity, child: Text(!pulih ? Awan.kata(g) : a != null ? '$_diambil. $_tetapBuka' : _belumKembali, style: const TextStyle(height: 1.45, fontFeatures: [FontFeature.tabularFigures()]))), const SizedBox(height: 16), if (pulih && a != null) Batang(bagian(a.$1, a.$2), biru: true) else Tombol(pulih ? 'Lanjutkan' : 'Buka Google Drive', () => bukaDrive(context))])));
  });
}

/// Dengan [pulih], daftar cadangannya langsung dibuka.
class HalamanDrive extends StatefulWidget { const HalamanDrive({super.key, this.pulih = false}); final bool pulih; @override State<HalamanDrive> createState() => _HalamanDriveState(); }
class _HalamanDriveState extends State<HalamanDrive> {
  bool sibuk = false;
  @override void initState() { super.initState(); unawaited(Awan.periksa()); if (widget.pulih) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) unawaited(_mulaiPulih()); }); }
  Future<void> _hubungkan() async {
    Awan.tahan = true;
    try {
      setState(() => sibuk = true); final x = await Awan.masuk(); if (!mounted) return; setState(() => sibuk = false); if (x == 'batal') return; if (x == 'daftar') { await _daftar(); return; } if (x != null) return pesan(x == 'masuk' ? 'Google belum memberi izin. Coba hubungkan sekali lagi.' : Awan.kata(x));
      // HP baru sebaiknya memulihkan dulu, supaya cadangan lamanya langsung kembali
      if (!await _pulih(tawarkan: true) || !mounted) return;
    } finally { Awan.tahan = false; }
    if (adaIsi()) unawaited(Awan.segarkan(baru: true));
  }
  /// Mengembalikan false bila pemulihannya gagal atau dihentikan.
  Future<bool> _pulih({bool tawarkan = false, bool lanjut = false}) async {
    setState(() => sibuk = true); List<Map<Object?, Object?>> I; try { I = await Asli.driveIsi(); } on PlatformException catch (e) { if (mounted) setState(() => sibuk = false); pesan(Awan.kata('${e.details}')); return tawarkan; } catch (_) { I = const []; } if (!mounted) return false; setState(() => sibuk = false);
    final semua = Awan.tersedia(I), A = tawarkan ? [for (final a in semua) if (a.kode != db.lokal['perangkat']) a] : semua; if (A.isEmpty) { if (!tawarkan) pesan('Belum ada cadangan Harikita di Drive ini.'); return true; }
    CadanganAwan? pilih = A.first; if (lanjut) { pilih = A.where((a) => a.kode == db.lokal['pulih']).firstOrNull; if (pilih == null) { await db.setelLokal({'pulih': ''}); pesan('Cadangan itu sudah tidak ada di Drive.'); return true; } } else if (A.length > 1) { pilih = await lembar<CadanganAwan>(context, 'Cadangan yang mana?', ket: 'Setiap HP punya cadangannya sendiri.', (c) => [Grup([for (final (i, a) in A.indexed) Baris(ikon: Icons.smartphone_rounded, warna: Warnanya.netral, judulnya: a.kode == db.lokal['perangkat'] ? '${a.hp} (HP ini)' : a.hp, ket: '${i == 0 ? 'Terbaru,' : 'Terakhir'} ${a.waktu == null ? tglP(a.tgl) : _kapan(a.waktu!.millisecondsSinceEpoch, jam: true)}', onTap: () => Navigator.pop(c, a))])]); if (pilih == null || !mounted) return true; }
    final besar = I.fold<num>(0, (n, x) => n + ((x['besar'] as num?) ?? 0));
    if (!(lanjut && Awan.keadaan.value.b('wifi')) && !await yakin(context, lanjut ? 'Lanjutkan pemulihan?' : 'Pulihkan dari Drive?', 'Cadangan ${pilih.hp} tanggal ${tglP(pilih.tgl)}, sampai ${besarnya(besar)}, digabung dengan isi HP ini. Catatan yang sama memakai versi dari Drive.${Awan.keadaan.value.b('wifi') ? '' : ' HP ini belum tersambung Wi-Fi, jadi kuota internet ikut terpakai.'}', lanjut ? 'Lanjutkan' : 'Pulihkan', tidak: tawarkan ? 'Lewati' : 'Batal') || !mounted) return true;
    try { final r = await Awan.pulih(pilih.id, I, lanjut: lanjut); await jalankanRutin(); pesan(r.catatan == 0 ? 'Semuanya sudah kembali' : '${ribuan(r.foto)} foto dan ${ribuan(r.catatan)} catatan kembali'); return true; } on PlatformException catch (e) { pesan(e.details == 'henti' ? 'Pemulihan dihentikan. Yang sudah diambil tetap tersimpan.' : Awan.kata('${e.details}')); return false; } catch (e) { debugPrint('pulih: $e'); pesan('Belum semuanya kembali. Periksa sisa memori HP, lalu coba lagi.'); return false; }
  }
  Future<void> _mulaiPulih({bool lanjut = false}) async { if (await _pulih(lanjut: lanjut) && adaIsi()) unawaited(Awan.segarkan(baru: true)); }
  Future<void> _salin() async {
    await Awan.baca(); if (!mounted) return; final lepas = !Awan.keadaan.value.b('wifi') && !Awan.seluler; if (lepas && !await yakin(context, 'Salin lewat data seluler?', 'HP ini belum tersambung Wi-Fi, jadi menyalin sekarang memakai kuota internet.', 'Salin')) return; await Awan.cadangkan(kuota: lepas);
  }
  Future<void> _daftar() async {
    final s = await Asli.sidik(); if (!mounted) return;
    await lembar<void>(context, 'Harikita perlu didaftarkan sekali', ket: 'Google hanya mengizinkan aplikasi yang sudah terdaftar. Pendaftarannya gratis, lewat komputer, dan cukup sekali. Langkahnya ada di berkas “Cara menyalakan Google Drive” di folder Danish App.', (c) => [Grup([for (final (a, b) in [('Nama paket', '${s['paket'] ?? 'id.danish.app'}'), ('Sidik jari SHA-1', '${s['sha1'] ?? ''}')]) Baris(judulnya: a, ket: b, aksi: IconButton(tooltip: 'Salin $a', icon: Icon(Icons.copy_rounded, size: 20, color: c.w.redup), onPressed: () { Clipboard.setData(ClipboardData(text: b)); pesan('$a disalin'); }))]), const SizedBox(height: 16), Tombol('Mengerti', () => Navigator.pop(c), penuh: true)]);
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Awan.keadaan, Awan.ambil, Asli.drive]), builder: (context, _) => Scaffold(appBar: AppBar(title: const Text('Google Drive')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: Awan.aktif ? _nyala(context) : _mati(context))));
  List<Widget> _mati(BuildContext c) { final w = c.w; return [
    const Align(alignment: Alignment.centerLeft, child: KotakIkon(Icons.cloud_upload_outlined, warna: Warnanya.biru, sisi: 64)), const SizedBox(height: 20), Text('Simpan semua kenangan di Google Drive Anda', style: judul(28, w.ink)), const SizedBox(height: 8), Text('Foto, strip, buku, dan catatan disalin sendiri saat HP tersambung Wi-Fi. Kalau HP hilang atau diganti, semuanya bisa dikembalikan.', style: TextStyle(color: w.redup, height: 1.45)), const SizedBox(height: 24),
    const Grup([Baris(ikon: Icons.lock_outline_rounded, warna: Warnanya.netral, judulnya: 'Hanya berkas buatan Harikita', ket: 'Isi Drive yang lain tidak bisa dilihat dari sini'), Baris(ikon: Icons.photo_library_outlined, warna: Warnanya.netral, judulnya: 'Foto asli di galeri tidak disentuh', ket: 'Yang dikirim salinan ringannya, sekitar 1 MB per foto'), Baris(ikon: Icons.power_settings_new_rounded, warna: Warnanya.netral, judulnya: 'Bisa dimatikan kapan saja', ket: 'Yang sudah tersimpan tetap ada di Drive Anda')]), const SizedBox(height: 24),
    if (sibuk) const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator())) else Tombol('Hubungkan Google Drive', _hubungkan, ikon: Icons.link_rounded, penuh: true), const SizedBox(height: 12), Text('Anda masuk lewat layar Google. Harikita tidak melihat kata sandinya.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: w.redup)),
  ]; }
  List<Widget> _nyala(BuildContext c) {
    final w = c.w, k = Awan.keadaan.value, g = k.s('galat'), a = Awan.ambil.value, m = Asli.drive.value, L = db.lokal, jalan = Awan.menyalin, total = (m?['total'] as num?)?.toInt() ?? 0, n = (m?['selesai'] as num?)?.toInt() ?? 0, besar = (m?['besar'] as num?) ?? 0, kirim = (m?['kirim'] as num?) ?? 0, salah = const {'penuh', 'masuk'}.contains(g), tunda = !jalan && !salah && Awan.tertunda.isNotEmpty, baru = k.b('beda') && k.i('sisa') == 0;
    return [
      Panel(biru: !salah, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a != null ? 'Mengambil dari Drive' : jalan ? 'Menyalin ke Drive' : g == 'penuh' ? 'Drive Anda penuh' : g == 'masuk' ? 'Perlu masuk lagi' : tunda ? 'Pemulihan belum selesai' : k.i('sisa') > 0 && (k.i('akhir') > 0 || k.b('pernah')) ? 'Belum selesai' : k.i('akhir') == 0 ? 'Siap menyalin' : baru ? 'Ada perubahan baru' : 'Semua sudah tersimpan', style: judul(24, w.ink)), const SizedBox(height: 6),
        Text(a != null ? _diambil : jalan ? (total == 0 ? 'Memeriksa apa yang baru' : '${ribuan(n)} dari ${ribuan(total)} berkas, ${besarnya(kirim)} dari ${besarnya(besar)}') : salah ? Awan.kata(g) : tunda ? _belumKembali : [if (k.i('akhir') > 0) 'Terakhir ${_kapan(k.i('akhir'))}' else if (!k.b('wifi') && !Awan.seluler) 'Dimulai saat HP tersambung Wi-Fi' else 'Bisa dimulai sekarang', if (k.i('sisa') > 0) _sisa(k) else if (baru && k.i('akhir') > 0) 'Perubahan sesudahnya disalin ${k.b('wifi') || Awan.seluler ? 'sendiri nanti' : 'saat HP tersambung Wi-Fi'}', if (k.i('lewat') > 0) '${ribuan(k.i('lewat'))} berkas ditolak Google'].join('. '), style: const TextStyle(height: 1.4, fontFeatures: [FontFeature.tabularFigures()])),
        if (a != null || jalan) ...[const SizedBox(height: 16), Batang(a != null ? bagian(a.$1, a.$2) : besar > 0 ? (kirim / besar).clamp(0, 1).toDouble() : 0, biru: true)], if (a != null) ...[const SizedBox(height: 12), Text(_tetapBuka, style: TextStyle(fontSize: 14, color: w.redup))], const SizedBox(height: 16),
        if (a != null || jalan) Tombol('Hentikan', Awan.hentikan, gaya: Gaya.putih) else if (sibuk) const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)) else if (tunda) Wrap(spacing: 12, runSpacing: 12, children: [Tombol('Lanjutkan', () => _mulaiPulih(lanjut: true)), Tombol('Lewati', () => db.setelLokal({'pulih': ''}), gaya: Gaya.putih)]) else Tombol(g == 'masuk' ? 'Sambungkan lagi' : 'Salin sekarang', g == 'masuk' ? () async { final x = await Awan.masuk(); if (x == null) { unawaited(Awan.cadangkan()); } else if (x == 'daftar') { await _daftar(); } else if (x != 'batal') { pesan(Awan.kata(x)); } } : _salin, gaya: Gaya.utama),
      ])), const SizedBox(height: 20),
      if (k.s('akun').isNotEmpty) Row(children: [Icon(Icons.account_circle_outlined, size: 20, color: w.redup), const SizedBox(width: 8), Expanded(child: Text(k.s('akun'), overflow: TextOverflow.ellipsis, style: tebal.copyWith(fontSize: 15)))]), if (k.n('batas') > 0) ...[const SizedBox(height: 10), Batang(bagian(k.n('pakai'), k.n('batas')), biru: true, tebalnya: 6), const SizedBox(height: 6), Text('${besarnya(k.n('pakai'))} dari ${besarnya(k.n('batas'))} ruang Google Anda terpakai', style: TextStyle(fontSize: 14, color: w.redup))],
      const Kepala('Yang ikut disalin', kecil: true), Grup([const Baris(ikon: Icons.check_rounded, warna: Warnanya.netral, judulnya: 'Foto, strip, buku, dan catatan', ket: 'Selalu ikut'), Saklar('Video', db.setelan.b('driveVideo'), (x) async { await db.setel({'driveVideo': x}); await Awan.ganti(); }, ket: 'Memakan ruang jauh lebih banyak daripada foto'), Saklar('Dokumen', db.setelan.b('driveDok'), (x) async { await db.setel({'driveDok': x}); await Awan.ganti(); }, ket: 'Foto paspor, tiket, dan kartu di menu Berkas'), Saklar('Boleh lewat data seluler', L.b('driveSeluler'), (x) async { await db.setelLokal({'driveSeluler': x}); await Asli.driveJadwal(hidup: true, seluler: x); await Awan.ganti(); }, ket: 'Kalau mati, hanya lewat Wi-Fi')]),
      const Kepala('Lainnya', kecil: true), Grup([Baris(ikon: Icons.cloud_download_outlined, biru: true, judulnya: 'Pulihkan dari Drive', ket: 'Untuk HP baru, atau kalau ada yang hilang', onTap: jalan || a != null || sibuk ? null : _mulaiPulih), Baris(ikon: Icons.link_off_rounded, judulnya: 'Putuskan Google Drive', ket: 'Cadangan yang sudah ada tidak dihapus', onTap: () async { if (await yakin(c, 'Putuskan Google Drive?', 'Harikita berhenti menyalin yang baru. Cadangan yang sudah ada tetap tersimpan di Drive Anda, dan bisa disambungkan lagi kapan saja.', 'Putuskan')) await Awan.putus(); })]),
      const SizedBox(height: 20), Text('Tersimpan di folder Harikita di Drive Anda. Yang baru disalin sendiri begitu Harikita ditutup, dan sekitar dua kali sehari. Foto yang dihapus di Harikita tetap ada di sana. PIN Harikita tidak mengunci berkas di Drive.', style: TextStyle(fontSize: 14, height: 1.45, color: w.redup)),
    ];
  }
}
