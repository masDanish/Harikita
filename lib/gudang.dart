import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'hitung.dart';
import 'saldo.dart';

/// Penyimpanan di HP: satu tabel dokumen SQLite, foto sebagai berkas.
class Gudang extends ChangeNotifier {
  Database? _db;
  late Directory dasar;
  final docs = <String, Doc>{};
  final _cache = <String, List<Doc>>{}, _hasil = <String, Object?>{};
  List<Kota> kota = [];

  Future<void> buka({Database? db, Directory? dir}) async {
    dasar = dir ?? await getApplicationDocumentsDirectory();
    for (final d in ['foto', 'kecil', 'dokumen', 'buku', 'drive']) { await Directory(p.join(dasar.path, d)).create(recursive: true); }
    _db = db ?? await openDatabase(p.join(dasar.path, 'danish.db'), version: 1, onCreate: buat);
    for (final r in await _db!.query('docs')) { docs[r['id'] as String] = Doc.from(jsonDecode(r['d'] as String) as Map); }
    kota = bacaKota(await rootBundle.loadString('assets/data/kota.txt'));
    _kabar();
  }
  static Future<void> buat(Database d, int v) => d.execute('CREATE TABLE docs(id TEXT PRIMARY KEY, k TEXT NOT NULL, d TEXT NOT NULL)');

  void _kabar() { _cache.clear(); _hasil.clear(); notifyListeners(); }
  /// Menyimpan hasil hitungan sampai data berubah.
  H hitung<H>(String kunci, H Function() f) => (_hasil.containsKey(kunci) ? _hasil[kunci] : _hasil[kunci] = f()) as H;
  List<Doc> all(String k) => _cache[k] ??= [for (final e in docs.entries) if (e.value['k'] == k) {...e.value, 'id': e.key}];
  Doc? get(String? id) { final d = docs[id]; return d == null ? null : {...jsonDecode(jsonEncode(d)) as Map<String, dynamic>, 'id': id}; }
  Doc get setelan => docs['setelan'] ?? {};

  /// Pengaturan khusus HP ini (PIN, folder, musik). Tidak pernah ikut cadangan.
  Doc get lokal => docs['lokal'] ?? {};
  Future<void> setelLokal(Doc patch) => put({...lokal, ...patch, 'k': 'lokal'}, 'lokal');

  static final _r = Random();
  String baru() => DateTime.now().microsecondsSinceEpoch.toRadixString(36) + _r.nextInt(1 << 30).toRadixString(36);

  Future<String> put(Doc d, [String? id]) async { final i = id ?? (d.s('id').isEmpty ? baru() : d.s('id')); await putBanyak({i: d}); return i; }
  Future<void> putBanyak(Map<String, Doc> m) async {
    if (m.isEmpty) return;
    final b = _db!.batch();
    m.forEach((id, d) { final x = {...d}..remove('id'); docs[id] = x; b.insert('docs', {'id': id, 'k': x['k'], 'd': jsonEncode(x)}, conflictAlgorithm: ConflictAlgorithm.replace); });
    _kabar();
    await b.commit(noResult: true);
  }
  Future<void> buang(Iterable<String> ids) async {
    final b = _db!.batch();
    for (final id in ids) { docs.remove(id); b.delete('docs', where: 'id = ?', whereArgs: [id]); }
    _kabar();
    await b.commit(noResult: true);
  }
  Future<void> setel(Doc patch) => put({...setelan, ...patch, 'k': 'set'}, 'setelan');

  // ---------- Turunan ----------
  List<Doc> get tx => _cache['_tx'] ??= [...all('tx')]..sort(urutTx);
  List<Doc> foto([String? trip]) => _cache['_f${trip ?? '*'}'] ??= ([for (final f in all('photo')) if (trip == null || f['trip'] == trip) f]..sort((a, b) => a.s('waktu').compareTo(b.s('waktu'))));
  File besar(Doc f) => File(p.join(dasar.path, 'foto', f.s('a')));
  File kecil(Doc f) { assert(f['id'] != null, 'Foto tanpa id: pakai db.get, bukan db.docs'); return File(p.join(dasar.path, 'kecil', '${f['id']}.jpg')); }
  /// Foto dihapus dari daftar dulu; berkasnya baru dibuang saat aplikasi dibuka berikutnya, supaya bisa diurungkan.
  Future<void> buangFoto(List<Doc> f) async { await putBanyak({for (final x in f) 's_${x['id']}': {'k': 'sampah', 'a': x['a'], 'foto': x['id']}}); await buang([for (final x in f) x.s('id')]); }
  Future<void> urungFoto(List<Doc> f) async { await buang([for (final x in f) 's_${x['id']}']); await putBanyak({for (final x in f) x.s('id'): x}); }
  Future<void> kosongkanSampah() async {
    final s = all('sampah'); if (s.isEmpty) return;
    final pakai = {for (final d in all('dok')) for (final b in d.ld('berkas')) b.s('a')};
    for (final x in s) { if (x['dok'] is List) { for (final a in x.l<String>('dok')) { if (!pakai.contains(a)) { try { await File(p.join(dasar.path, 'dokumen', p.basename(a))).delete(); } on FileSystemException { /* sudah tidak ada */ } } } continue; } if (docs.containsKey(x['foto'])) continue; for (final b in [besar(x), kecil({'id': x['foto']})]) { try { await b.delete(); } on FileSystemException { /* sudah tidak ada */ } } }
    await buang([for (final x in s) x.s('id')]);
  }
  /// Nama berkas di folder buku yang disebut di catatan.
  Set<String> get _dipakai { final r = <String>{}, pola = RegExp(r'[\w-]+\.(?:png|jpe?g|m4a|webp)'); for (final d in docs.values) { if (const {'tx', 'photo', 'acara', 'tugas'}.contains(d['k'])) continue; for (final m in pola.allMatches(jsonEncode(d))) { r.add(m.group(0)!); } } return r; }
  /// Berkas di folder buku yang tidak disebut di catatan mana pun, misalnya jepretan yang diulang. Yang umurnya kurang dari dua hari dibiarkan, siapa tahu diurungkan.
  Future<int> sapuBuku([DateTime? kini]) async {
    final L = [await for (final f in Directory(p.join(dasar.path, 'buku')).list()) if (f is File) f]; if (L.isEmpty) return 0; final pakai = _dipakai;
    var n = 0; final batas = (kini ?? DateTime.now()).subtract(const Duration(days: 2)); for (final f in L) { if (pakai.contains(p.basename(f.path)) || (await f.lastModified()).isAfter(batas)) continue; try { await f.delete(); n++; } on FileSystemException { /* sedang dipakai */ } } return n;
  }
  /// Semua berkas milik buku, strip, guntingan, dan kaset. Jepretan yang belum jadi dipakai tidak termasuk.
  List<File> get berkasBuku { final pakai = _dipakai; return [for (final f in Directory(p.join(dasar.path, 'buku')).listSync()) if (f is File && pakai.contains(p.basename(f.path))) f]; }
  /// Lokasi terkini: posisi GPS atau foto terakhir, mana yang lebih baru.
  ({Doc d, bool kini, Doc? foto})? get posisi {
    final f = foto().where((x) => namaKota(x).isNotEmpty).lastOrNull, g = docs['posisi'];
    if (f == null && g == null) return null;
    final pakaiGps = g != null && (f == null || g.s('waktu').compareTo(f.s('waktu')) >= 0), d = pakaiGps ? g : f!, h = hariKe(d.s('waktu'));
    return (d: d, kini: !d.b('tglKira') && (h == 0 || h == -1), foto: f);
  }
}

/// Terbaru di atas: tanggal, lalu jam, lalu urutan mencatat.
int urutTx(Doc a, Doc b) { final c = momen(b).compareTo(momen(a)); return c != 0 ? c : b.s('id').compareTo(a.s('id')); }

final db = Gudang();
