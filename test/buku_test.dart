import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:danish/berkas.dart';
import 'package:danish/buku.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/liburan.dart';
import 'package:danish/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'alat.dart';

/// Foto buatan: langit, gunung, dan matahari, supaya potongannya mudah dilihat.
Uint8List _foto(int w, int h, int n) {
  final g = im.Image(width: w, height: h), a = [im.ColorRgb8(245, 185, 90), im.ColorRgb8(120, 180, 215), im.ColorRgb8(235, 140, 130), im.ColorRgb8(150, 200, 170)][n % 4];
  for (var y = 0; y < h; y++) { final t = y / h; for (var x = 0; x < w; x++) { final puncak = .55 + .12 * sin(x / w * 7 + n) + .05 * sin(x / w * 23 + n * 2); g.setPixelRgb(x, y, t > puncak ? 40 + 30 * t : a.r + (255 - a.r) * t, t > puncak ? 70 + 40 * t : a.g + (255 - a.g) * t, t > puncak ? 60 + 20 * t : a.b + (255 - a.b) * t); } }
  im.fillCircle(g, x: (w * (.25 + .5 * ((n * 37 % 100) / 100))).round(), y: (h * .28).round(), radius: min(w, h) ~/ 11, color: im.ColorRgb8(255, 250, 235)); return im.encodeJpg(g, quality: 80);
}
/// Berapa kali foto benar-benar tercetak di seluruh PDF, dihitung dari perintah gambar di tiap halaman.
int _tercetak(Uint8List b) {
  final s = latin1.decode(b); var n = 0;
  for (final m in RegExp(r'\bstream\r?\n').allMatches(s)) { final z = s.indexOf('endstream', m.end); if (z < 0) continue; try { n += RegExp(r'/I\d+\s+Do').allMatches(latin1.decode(zlib.decode(b.sublist(m.end, z)))).length; } catch (_) { /* gambar JPEG atau fon */ } }
  return n;
}
const _ukuran = [(900, 600), (600, 900), (800, 600), (600, 800), (900, 506), (506, 900), (700, 700), (1200, 400)];
List<Doc> _album() {
  const kota = ['Tokyo', 'Tokyo', 'Kyoto', 'Osaka', 'Osaka'], banyak = [1, 7, 4, 2, 11]; var n = 0; final r = <Doc>[];
  for (var d = 0; d < 5; d++) { for (var i = 0; i < banyak[d]; i++) { r.add({'id': 'f$n', 'k': 'photo', 'a': 'f$n.jpg', 'waktu': '2027-01-0${d + 2}T${p2(8 + i)}:00:00', 'trip': 't', 'kota': kota[d], 'negara': 'Jepang', 'tempat': i == 2 ? 'Fushimi Inari' : '', 'ket': n == 1 ? 'Sarapan pertama di Tokyo 😋 sebelum jalan kaki keliling Asakusa sampai siang' : '', 'suka': n == 4}); n++; } } return r;
}
const _trip = {'id': 't', 'k': 'trip', 'nama': 'Tokyo & Kyoto', 'tujuan': 'Jepang', 'mulai': '2027-01-02', 'akhir': '2027-01-06', 'rencana': <Doc>[], 'bawa': <Doc>[]};

void main() {
  siapkan('danish_buku');
  setUp(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => kerja.path));

  test('setiap foto masuk sekali, urut, dan tidak keluar halaman', () {
    final r = Random(7); for (var x = 0; x < 60; x++) {
      final n = 1 + r.nextInt(40), rasio = [for (var i = 0; i < n; i++) [1.5, .67, 1.33, .75, 1.78, .56, 1.0, 3.0, .45][r.nextInt(9)]], persegi = x.isOdd, L = 523.0, T = persegi ? 509.0 : 756.0, kepala = x % 3 == 0 ? 0.0 : 71.0, huruf = [for (var i = 0; i < n; i++) r.nextInt(4) == 0 ? r.nextInt(150) : 0], H = susunBuku(rasio, L, T, kepala: kepala, huruf: huruf, suka: {if (n > 3) 2});
      expect([for (final h in H) for (final b in h) for (final k in b) k.i], [for (var i = 0; i < n; i++) i]);
      for (final (no, h) in H.indexed) { var tinggi = 8.0 * (h.length - 1); for (final b in h) { expect(b.length, inInclusiveRange(1, 3)); expect(b.fold(0.0, (s, k) => s + k.w) + 8 * (b.length - 1), lessThanOrEqualTo(L + .1)); tinggi += b.first.h + b.first.teks; for (final k in b) { final potong = (k.w / k.h) / rasio[k.i]; expect(potong, inInclusiveRange(.78, 1.27), reason: 'foto terpotong terlalu banyak'); } } expect(tinggi, lessThanOrEqualTo((no == 0 ? T - kepala : T) + .1), reason: 'percobaan $x halaman $no'); }
    }
    expect(susunBuku(const [], 500, 700), isEmpty); expect(susunBuku(const [1.5, 1.5], 523, 756, kepala: 71).length, 1); expect(susunBuku([for (var i = 0; i < 150; i++) 1.5], 523, 756).length, inInclusiveRange(25, 80));
  });
  test('buku PDF berisi sampul, ringkasan, semua hari, dan tulisan yang bersih', () async {
    final F = _album(), G = [for (final (n, _) in F.indexed) _foto(_ukuran[n % 8].$1, _ukuran[n % 8].$2, n)];
    for (final persegi in [false, true]) {
      final b = await susunPdf(F, G, 'Tokyo & Kyoto', trip: _trip, persegi: persegi, sampul: 4); expect(_tercetak(b), F.length + 1);
      final f = File('${kerja.path}/buku$persegi.pdf'); await f.writeAsBytes(b); final s = await selPdf(f.path); final teks = [for (final h in s) h.map((x) => x.t).join(' ')];
      expect(teks.first, contains('Tokyo & Kyoto')); expect(teks.first, contains('2027')); expect(teks[1], allOf(contains('Perjalanan ini'), contains('25'), contains('Sabtu, 2 Januari'))); for (var i = 1; i <= 5; i++) { expect(teks.where((x) => x.contains('Hari ke-$i')), hasLength(1)); } expect(teks.join(' '), allOf(contains('Sarapan pertama di Tokyo sebelum'), contains('Fushimi Inari'))); expect(teks.last.trim(), 'Harikita');
      final j = Platform.environment['JEPRET']; if (j != null) { final d = await bukaPdf(f.path); for (final (n, p) in d.pages.indexed) { final g = await p.render(width: 360, height: 360 * p.height ~/ p.width, fullWidth: 360, fullHeight: 360 * p.height / p.width), i = await g!.createImage(); File('$j/buku-${persegi ? 'p' : 'a'}${p2(n)}.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); g.dispose(); } await d.dispose(); }
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
  test('tidak ada foto yang hilang dari buku', () async {
    final kecil = [for (final (n, u) in _ukuran.indexed) _foto(u.$1 ~/ 20, u.$2 ~/ 20, n)], r = Random(3);
    for (var x = 0; x < 40; x++) {
      final F = <Doc>[], G = <Uint8List>[]; for (var h = 0; h < 1 + r.nextInt(4); h++) { for (var i = 0; i < 1 + r.nextInt(12); i++) { F.add({'waktu': '2027-01-0${h + 2}T${p2(i)}:00:00', 'kota': r.nextBool() ? 'Uluwatu' : '', 'tempat': r.nextInt(3) == 0 ? 'Pecatu' : '', 'ket': r.nextInt(5) == 0 ? 'Makan siang di tepi pantai sambil menunggu matahari terbenam bersama semua' : ''}); G.add(kecil[r.nextInt(8)]); } }
      expect(_tercetak(await susunPdf(F, G, 'Liburan', trip: x.isEven ? _trip : null, persegi: x % 3 == 0)), F.length + 1, reason: 'percobaan $x, ${F.length} foto');
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
  test('foto yang rusak dilewati', () async {
    final F = _album().take(3).toList(); await File('${db.dasar.path}/foto/f0.jpg').writeAsBytes(_foto(300, 200, 1)); await File('${db.dasar.path}/foto/f1.jpg').writeAsString('bukan foto'); final maju = <double>[];
    final f = await buatBuku(F, 'Coba / buku?', maju: maju.add); expect(f!.path, endsWith('Coba  buku.pdf')); expect(maju.last, 1); expect((await selPdf(f.path)).length, 3); // sampul, satu hari, penutup
    expect(await buatBuku([F[1]], 'Kosong'), isNull); expect(await buatBuku(F, 'Batal', batal: () => true), isNull);
  });
  for (final (b, skala) in suasana) {
    testWidgets('halaman buku dan tombol di liburan ${b.name} huruf $skala', (t) async {
      await t.runAsync(() async { for (final (n, f) in _album().take(8).indexed) { final g = _foto(_ukuran[n].$1 ~/ 2, _ukuran[n].$2 ~/ 2, n); await File('${db.dasar.path}/foto/f$n.jpg').writeAsBytes(g); await File('${db.dasar.path}/kecil/f$n.jpg').writeAsBytes(g); await db.put({...f}..remove('id'), 'f$n'); } await db.put({..._trip}..remove('id'), 't'); });
      layar(t, b: b, skala: skala); await t.pumpWidget(MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), debugShowCheckedModeBanner: false, home: const HalamanTrip('t'))); await tunggu(t); await jepret(t, 'buku-trip-${b.name}');
      await t.tap(find.text('Buku')); await tunggu(t); await sampai(t, find.text('Buku kenangan')); await t.scrollUntilVisible(find.text('Buku PDF sekali ketuk'), 200, scrollable: find.byType(Scrollable).last); await t.pumpAndSettle(); await t.tap(find.text('Buku PDF sekali ketuk')); await tunggu(t); expect(find.text('Buku kenangan'), findsOneWidget); expect(find.text('Jumlah foto'), findsNothing); await jepret(t, 'buku-hal-${b.name}'); await tekan(t, find.text('Persegi 21 cm')); await jepret(t, 'buku-hal2-${b.name}'); expect(t.takeException(), isNull);
    });
  }
}
