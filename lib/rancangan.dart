import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Offset;

import 'buku_tempel.dart';
import 'halaman_buku.dart';
import 'hitung.dart';
import 'nama_tempat.dart' show ubahHalaman;
import 'seni.dart';
import 'tata.dart';

typedef Jejak = ({Doc buku, List<Doc> hal, int i});

/// Buku yang sedang dirancang: halaman, benda yang dipilih, langkah yang bisa diurungkan, dan simpan otomatis.
class Rancangan extends ChangeNotifier {
  Rancangan(Doc utuh, {int mulai = 0}) { hal = [for (final h in utuh.ld('hal')) rapikanHal(h)]; if (hal.isEmpty) hal = [rapikanHal(halamanKosong())]; buku = {...utuh}..remove('hal'); i = mulai.clamp(0, hal.length - 1); _lama = {for (final h in hal) h.s('id'): h}; }
  static const langkah = 50;
  /// Benda yang disalin, bisa ditempel di halaman atau buku lain.
  static Doc? papan;
  late Doc buku; late List<Doc> hal; late int i; String? pilih; late Map<String, Doc> _lama;
  /// Benda yang sedang digeser jari. Belum tercatat sampai jarinya diangkat.
  final hidup = ValueNotifier<Doc?>(null); final _mundur = <Jejak>[], _maju = <Jejak>[]; Timer? _tunda; bool _kotor = false; Future<void> _tulis = Future.value();
  Tema get tema => temaBuku(buku.s('tema')); int get ukuran => buku.i('ukuran').clamp(0, 4).toInt(); double get h => ukuranBuku[ukuran].t; String get trip => buku.s('trip');
  Doc get ini => hal[i]; List<Doc> get item => isiHal(ini); Doc? get terpilih => pilih == null ? null : item.where((x) => x['id'] == pilih).firstOrNull;
  bool get bisaUrung => _mundur.isNotEmpty; bool get bisaUlang => _maju.isNotEmpty;

  Jejak get _kini => (buku: buku, hal: hal, i: i);
  void _catat() { _mundur.add(_kini); if (_mundur.length > langkah) _mundur.removeAt(0); _maju.clear(); }
  void _pakai(Jejak j) { buku = j.buku; hal = j.hal; i = min(j.i, hal.length - 1); if (terpilih == null) pilih = null; hidup.value = null; _berubah(); }
  void urungkan() { if (_mundur.isEmpty) return; _maju.add(_kini); _pakai(_mundur.removeLast()); }
  void ulangi() { if (_maju.isEmpty) return; _mundur.add(_kini); _pakai(_maju.removeLast()); }
  void _berubah() { _kotor = true; _tunda?.cancel(); _tunda = Timer(const Duration(milliseconds: 900), simpan); notifyListeners(); }
  /// Menulis yang berubah ke penyimpanan. Dipanggil sendiri beberapa saat setelah perubahan, dan saat layar ditutup.
  Future<void> simpan() { _tunda?.cancel(); if (!_kotor) return _tulis; _kotor = false; final b = buku, H = hal, l = _lama; _lama = {for (final h in H) h.s('id'): h}; return _tulis = _tulis.then((_) => simpanBuku(b, H, l)).then((_) {}); }
  @override
  void dispose() { unawaited(simpan()); hidup.dispose(); super.dispose(); }

  // ---------- Benda ----------
  void pilihkan(String? id) { if (id == pilih) return; pilih = id; hidup.value = null; notifyListeners(); }
  void _isi(List<Doc> it, {bool gs = false, bool gabung = false, Doc lebih = const {}}) { if (!gabung) _catat(); hal = [...hal]; hal[i] = {...ini, ...lebih, 'item': it, if (gs) 'gs': true}; _berubah(); }
  /// Mengganti foto atau judul bawaan tidak dihitung sebagai menggeser, jadi temanya masih bisa menyusun ulang halaman ini.
  bool _gs(Doc x, Iterable<String> k) => x.b('tl') && !(x['j'] == 'foto' ? k.every(const {'f', 'z', 'px', 'py', 'fl'}.contains) : k.every((y) => y == 't') && const {'judul', 'tulis', 'cerita'}.contains(x['pr']) && !const {29, 33}.contains(ini['tl']));
  void ubah(String id, Doc d, {bool gabung = false}) { final n = item.indexWhere((x) => x['id'] == id); if (n < 0) return; final x = item[n]; _isi([...item]..[n] = {...x, ...d}..[n].removeWhere((_, v) => v == null), gs: _gs(x, d.keys), gabung: gabung); }
  /// Menaruh benda baru di tempat yang lapang, atau di tengah bila benda itu besar.
  String tambah(Doc d, {Offset? di, bool pilihBaru = true}) {
    final x = <String, dynamic>{'w': 24, 'h': 24, 'r': 0, ...d, 'id': idItem()}..remove('tl'), b = batasItem(x, tema), o = di ?? (b.width < 46 && b.height < 46 ? cariTempat(item, tema, h, b.width + 2, b.height + 2, acak: item.length) : Offset(50, h / 2 + (item.length % 5 - 2) * 2)); x['x'] = o.dx; x['y'] = o.dy; if (pilihBaru) pilih = x.s('id'); _isi([...item, x]); return x.s('id');
  }
  void hapus(String id) { if (pilih == id) pilih = null; hidup.value = null; _isi([for (final x in item) if (x['id'] != id) x], gs: item.any((x) => x['id'] == id && x.b('tl'))); }
  void gandakan(String id) { final x = item.firstWhere((x) => x['id'] == id); tambah({...x}, di: Offset(min(94, x.n('x') + 5), min(h - 6, x.n('y') + 5))); }
  /// Memindahkan lapisan sebuah benda. 0 paling belakang.
  void urut(String id, int ke) { final n = item.indexWhere((x) => x['id'] == id); if (n < 0) return; final l = [...item], x = l.removeAt(n), k = ke.clamp(0, l.length); if (k == n) return; _isi(l..insert(k, x), gs: x.b('tl')); }
  int letak(String id) => item.indexWhere((x) => x['id'] == id);
  void gantiHal(Doc x, {bool lepas = true}) { _catat(); if (lepas) pilih = null; hidup.value = null; hal = [...hal]..[i] = rapikanHal({...x, 'id': ini['id']}); _berubah(); }
  void latar(Doc d) { _catat(); hal = [...hal]..[i] = ({...ini, ...d}..removeWhere((_, v) => v == null)); _berubah(); }

  // ---------- Halaman ----------
  void ke(int n) { final k = n.clamp(0, hal.length - 1); if (k == i) return; i = k; pilih = null; hidup.value = null; notifyListeners(); }
  void sisipkan(List<Doc> x, {int? di}) { if (x.isEmpty) return; _catat(); final n = max(1, di ?? i + 1); hal = [...hal]..insertAll(min(n, hal.length), [for (final y in x) rapikanHal(y)]); i = min(n, hal.length - 1); pilih = null; _berubah(); }
  void gandakanHal(int n) => sisipkan([salinHal({...hal[n]}..remove('sampul'))], di: n + 1);
  bool hapusHal(int n) { if (hal.length < 2 || n == 0) return false; _catat(); hal = [...hal]..removeAt(n); if (i >= n) i = max(0, i - 1); pilih = null; _berubah(); return true; }
  /// Sampul selalu halaman pertama.
  void pindahHal(int dari, int ke) { if (dari == 0 || dari == ke) return; _catat(); final x = hal[dari], kini = ini; hal = [...hal]..removeAt(dari); hal.insert(max(1, min(ke, hal.length)), x); i = hal.indexWhere((y) => identical(y, kini)); _berubah(); }

  // ---------- Buku ----------
  void aturBuku(Doc d) { _catat(); buku = {...buku, ...d}; _berubah(); }
  /// Mengubah tulisan di semua halaman dan nama bukunya dalam satu langkah. Mengembalikan banyak halaman yang berubah.
  int gantiTulisan(String Function(String) f) {
    var n = 0; final H = [for (final h in hal) () { var beda = false; final x = ubahHalaman(h, (s) { final y = f(s); beda = beda || y != s; return y; }); if (beda) n++; return beda ? x : h; }()], nama = f(buku.s('nama')); if (n == 0 && nama == buku['nama']) return 0;
    _catat(); hal = H; buku = {...buku, 'nama': nama}; hidup.value = null; _berubah(); return max(1, n);
  }
  void _seluruh(Doc b) { _catat(); hal = [for (final h in b.ld('hal')) rapikanHal(h)]; buku = {...b}..remove('hal'); pilih = null; hidup.value = null; _berubah(); }
  void pakaiTema(String id) { if (id != buku['tema']) _seluruh(gantiTema({...buku, 'hal': hal}, id)); }
  void pakaiUkuran(int u) { if (u != ukuran) _seluruh(gantiUkuran({...buku, 'hal': hal}, u)); }
}

/// Goresan jari di atas halaman. Setelah selesai disatukan menjadi satu benda yang bisa digeser.
class Coretan extends ChangeNotifier {
  Coretan([Doc? x]) { if (x != null) { id = x.s('id'); goresan.addAll(_buka(x)); } }
  String? id; String alat = 'pena', warna = 'i'; double kali = 1; bool penghapus = false; final goresan = <Doc>[], _buang = <Doc>[]; Doc? jalan; int versi = 0;
  static List<Doc> _buka(Doc x) {
    final a = x.n('r') * pi / 180, sx = x.n('w') / max(.1, x.n('w0')), sy = x.n('h') / max(.1, x.n('h0')); return [for (final g in x.l<Object>('is')) () { final d = Doc.from(g as Map), t = d.l<num>('t'); return {...d, 'w': d.n('w') * (sx + sy) / 2, 't': [for (var i = 0; i + 1 < t.length; i += 2) ...() { final px = t[i] * sx, py = t[i + 1] * sy; return [_b(x.n('x') + px * cos(a) - py * sin(a)), _b(x.n('y') + px * sin(a) + py * cos(a))]; }()]}; }()];
  }
  static double _b(num x) => (x * 10).round() / 10;
  double get tebal => (tebalCoret[alat] ?? 1) * kali;
  void atur(VoidCallback f) { f(); notifyListeners(); }
  void mulai(Offset o) { if (penghapus) return tarik(o); jalan = {'a': alat, 'c': warna, 'w': tebal, 't': <double>[_b(o.dx), _b(o.dy)]}; notifyListeners(); }
  void tarik(Offset o) {
    if (penghapus) { final n = goresan.length; goresan.removeWhere((g) { final t = g['t'] as List; for (var i = 0; i + 1 < t.length; i += 2) { if ((Offset((t[i] as num).toDouble(), (t[i + 1] as num).toDouble()) - o).distance < 2.2 + g.n('w') / 2) return true; } return false; }); if (n != goresan.length) { versi++; notifyListeners(); } return; }
    final t = jalan?['t'] as List<double>?; if (t == null || (Offset(t[t.length - 2], t.last) - o).distance < .35) return; t..add(_b(o.dx))..add(_b(o.dy)); notifyListeners();
  }
  void lepas() { final g = jalan; if (g == null) return; jalan = null; goresan.add(g); _buang.clear(); versi++; notifyListeners(); }
  void batal() { jalan = null; notifyListeners(); }
  void urung() { if (goresan.isEmpty) return; _buang.add(goresan.removeLast()); versi++; notifyListeners(); }
  void ulang() { if (_buang.isEmpty) return; goresan.add(_buang.removeLast()); versi++; notifyListeners(); }
  bool get bisaUlang => _buang.isNotEmpty;
  Doc? jadi() {
    if (goresan.isEmpty) return null; var l = double.infinity, a = l, k = -l, b = -l; for (final g in goresan) { final t = g['t'] as List, s = g.n('w') / 2 + .4; for (var i = 0; i + 1 < t.length; i += 2) { final x = (t[i] as num).toDouble(), y = (t[i + 1] as num).toDouble(); l = min(l, x - s); k = max(k, x + s); a = min(a, y - s); b = max(b, y + s); } }
    final cx = (l + k) / 2, cy = (a + b) / 2, w = max(2.0, k - l), h = max(2.0, b - a); return {'j': 'coret', 'x': cx, 'y': cy, 'w': w, 'h': h, 'w0': w, 'h0': h, 'r': 0, 'is': [for (final g in goresan) {...g, 't': [for (final (i, x) in (g['t'] as List).indexed) _b((x as num) - (i.isEven ? cx : cy))]}]};
  }
}
