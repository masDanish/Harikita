/// Membuka berkas mutasi: PDF, CSV, dan Excel. Kata sandi PDF hanya dipakai sekali dan tidak disimpan.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:xml/xml.dart';

import 'mutasi.dart';

class PerluSandi implements Exception { const PerluSandi(this.salah); final bool salah; }
class BerkasDitolak implements Exception { const BerkasDitolak(this.pesan); final String pesan; }

/// Menyusun huruf PDF menjadi kata dengan letaknya. Sumbu y dibalik supaya baris atas lebih dulu.
List<Sel> kataPdf(String teks, List<PdfRect> r, double tinggi) {
  final n = min(teks.length, r.length), tt = [for (var i = 0; i < n; i++) if (teks[i].trim().isNotEmpty) r[i].top - r[i].bottom]..sort(), lazim = tt.isEmpty ? 6.0 : tt[tt.length ~/ 2], out = <Sel>[], b = StringBuffer(); var x = 0.0, z = 0.0, a = 0.0, w = 0.0;
  void tutup() { if (b.isNotEmpty) out.add((t: b.toString(), x: x, z: z, y: tinggi - (a + w) / 2, h: max(a - w, lazim))); b.clear(); }
  for (var i = 0; i < n; i++) {
    final c = teks[i], q = r[i]; if (c.trim().isEmpty) { tutup(); continue; } final h = max(a - w, lazim);
    if (b.isNotEmpty && (q.left - z > h * 1.1 || q.left < z - h * 1.5 || q.bottom > a + h * .3 || q.top < w - h * .3)) tutup();
    if (b.isEmpty) { x = q.left; z = q.right; a = q.top; w = q.bottom; } else { x = min(x, q.left); z = max(z, q.right); a = max(a, q.top); w = min(w, q.bottom); } b.write(c);
  }
  tutup(); return out;
}
Future<PdfDocument> bukaPdf(String path, {String? sandi}) async { await pdfrxFlutterInitialize(); try { return await PdfDocument.openFile(path, passwordProvider: createSimplePasswordProvider(sandi)); } on PdfPasswordException { throw PerluSandi(sandi != null); } }
Future<List<List<Sel>>> selPdf(String path, {String? sandi}) async { final d = await bukaPdf(path, sandi: sandi); try { final out = <List<Sel>>[]; for (final p in d.pages) { final t = await p.loadStructuredText(ensureLoaded: true); out.add(kataPdf(t.fullText, t.charRects, p.height)); } return out; } finally { await d.dispose(); } }

String bacaTeks(List<int> b) {
  if (b.length > 1 && (b[0] == 0xff && b[1] == 0xfe || b[0] == 0xfe && b[1] == 0xff)) { final le = b[0] == 0xff; return String.fromCharCodes([for (var i = 2; i + 1 < b.length; i += 2) le ? b[i] | b[i + 1] << 8 : b[i] << 8 | b[i + 1]]); }
  try { return utf8.decode(b); } on FormatException { return latin1.decode(b); }
}
/// Semua lembar Excel menjadi baris teks.
List<List<List<String>>> bacaXlsx(List<int> b) {
  final z = ZipDecoder().decodeBytes(b); XmlDocument? x(String n) { final f = z.findFile(n); return f == null ? null : XmlDocument.parse(utf8.decode(f.content)); } String teks(XmlElement e) => e.descendantElements.where((t) => t.name.local == 't' && t.parentElement?.name.local != 'rPh').map((t) => t.innerText).join();
  final s = x('xl/sharedStrings.xml'), bersama = s == null ? const <String>[] : [for (final e in s.rootElement.childElements) teks(e)], nama = [for (final f in z.files) if (RegExp(r'^xl/worksheets/sheet\d+\.xml$').hasMatch(f.name)) f.name]..sort((a, b) => a.length != b.length ? a.length - b.length : a.compareTo(b)), out = <List<List<String>>>[];
  for (final n in nama) {
    final baris = <List<String>>[]; for (final r in x(n)!.rootElement.descendantElements.where((e) => e.name.local == 'row')) {
      final sel = <String>[]; for (final c in r.childElements.where((e) => e.name.local == 'c')) {
        final huruf = RegExp(r'^[A-Z]+').stringMatch(c.getAttribute('r') ?? '') ?? '', i = huruf.isEmpty ? sel.length : huruf.codeUnits.fold(0, (a, k) => a * 26 + k - 64) - 1; if (i > 200) continue; while (sel.length <= i) { sel.add(''); }
        final v = c.childElements.where((e) => e.name.local == 'v').firstOrNull?.innerText ?? '', t = c.getAttribute('t'); sel[i] = t == 's' ? bersama.elementAtOrNull(int.tryParse(v) ?? -1) ?? '' : t == 'inlineStr' ? teks(c) : t == null || t == 'n' ? _angka(v) : v;
      } baris.add(sel);
    } out.add(baris);
  }
  return out;
}
String _angka(String v) { final n = double.tryParse(v); if (n == null) return v; return n == n.roundToDouble() && n.abs() < 1e15 ? '${n.round()}' : n > 36526 && n < 73050 ? '$n' : n.toStringAsFixed(2); }
/// Beberapa bank memberi berkas .xls yang isinya sebenarnya tabel HTML.
List<List<String>> bacaHtml(String s) => [for (final r in RegExp(r'<tr[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true).allMatches(s)) [for (final c in RegExp(r'<t[dh][^>]*>(.*?)</t[dh]>', caseSensitive: false, dotAll: true).allMatches(r[1]!)) c[1]!.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim()]];

/// Membaca berkas apa pun yang didukung. Jenisnya dilihat dari isi, bukan dari namanya.
Future<HasilMutasi> bacaBerkas(String path, String kini, {String? sandi}) async {
  final f = File(path); if (await f.length() > 40 << 20) throw const BerkasDitolak('Berkasnya terlalu besar. Pilih mutasi yang lebih pendek, misalnya satu bulan.'); final b = await f.readAsBytes(); bool awal(List<int> k) => b.length > k.length && [for (var i = 0; i < k.length; i++) b[i] == k[i]].every((x) => x);
  HasilMutasi terbaik(Iterable<List<List<String>>> t) => t.map((x) => bacaTabel(x, kini)).fold(HasilMutasi([]), (a, x) => x.isi.length > a.isi.length ? x : a);
  if (b.length > 1024 ? String.fromCharCodes(b.take(1024)).contains('%PDF') : awal(const [0x25, 0x50, 0x44, 0x46])) { final h = await selPdf(path, sandi: sandi); if (h.every((x) => x.length < 5)) throw const BerkasDitolak('PDF ini berupa gambar, jadi tulisannya tidak bisa dibaca. Kirim tangkapan layar riwayatnya saja.'); return bacaHalaman(h, kini); }
  if (awal(const [0x50, 0x4b, 3, 4])) { try { return terbaik(bacaXlsx(b)); } catch (_) { throw const BerkasDitolak('Berkas Excel ini tidak bisa dibuka.'); } }
  if (awal(const [0xd0, 0xcf, 0x11, 0xe0])) throw const BerkasDitolak('Berkas Excel lama atau terkunci belum bisa dibaca. Unduh mutasinya sebagai PDF atau CSV.');
  final t = bacaTeks(b); return RegExp('<table', caseSensitive: false).hasMatch(t) ? terbaik([bacaHtml(t)]) : bacaTabel(bacaCsv(t), kini);
}
