import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'nama_tempat.dart';
import 'studio.dart' show bacaGambar, keGaleri, simpanPng;

const akhiranVideo = {'.mp4', '.mov', '.m4v', '.3gp', '.webm', '.mkv', '.avi', '.ts'};
/// Memindahkan foto sebanyak apa pun ke album, tiga sekaligus, sambil layar lain tetap bisa dipakai.
class Impor extends ChangeNotifier {
  int total = 0, selesai = 0, gagal = 0, ganda = 0; bool jalan = false, batal = false; List<String> masuk = [];
  void _mulai(int n) { total = n; selesai = gagal = ganda = 0; batal = false; masuk = []; jalan = true; notifyListeners(); }

  Future<void> galeri(List<AssetEntity> aset, {String trip = '', bool asli = false}) async {
    if (jalan) return;
    final ada = {for (final f in db.all('photo')) if (f.s('aset').isNotEmpty && (trip.isEmpty || f['trip'] == trip || f.s('trip').isEmpty)) f.s('aset'): f};
    // foto lepas yang dipilih lagi untuk sebuah liburan cukup dipindahkan
    final pindah = {for (final a in aset) if (ada[a.id] case final f? when trip.isNotEmpty && f.s('trip').isEmpty) f.s('id'): {...f, 'trip': trip}};
    await db.putBanyak(pindah);
    final baru = [for (final a in aset) if (!ada.containsKey(a.id)) a];
    _mulai(baru.length); ganda = aset.length - baru.length - pindah.length; masuk = [...pindah.keys];
    final sementara = (await getTemporaryDirectory()).path;
    await _kerja(baru, (a) async {
      final id = db.baru(), vid = a.type == AssetType.video, w = a.orientatedWidth, h = a.orientatedHeight, sisi = max(w, h); var nama = '$id.jpg'; var beres = false;
      final o = await a.originFile; var x = bacaExif(const []);
      if (vid && o == null) throw const FileSystemException('kosong');
      if (o != null && !vid) { final r = await o.open(); try { x = bacaExif(await r.read(262144)); } finally { await r.close(); } }
      if ((asli || vid) && o != null) { final e = p.extension(o.path).toLowerCase(); nama = '$id${RegExp(r'^\.\w{2,5}$').hasMatch(e) ? e : vid ? '.mp4' : '.jpg'}'; await o.copy(p.join(db.dasar.path, 'foto', nama)); beres = true; }
      if (!beres) { final k = sisi > 2560 ? 2560 / sisi : 1.0, d = await a.thumbnailDataWithSize(sisi > 0 ? ThumbnailSize(max(1, (w * k).round()), max(1, (h * k).round())) : const ThumbnailSize(2560, 2560), quality: 88); if (d == null) throw const FileSystemException('kosong'); await File(p.join(db.dasar.path, 'foto', nama)).writeAsBytes(d); }
      final kk = sisi > 0 ? (vid ? 900 : 400) / max(1, min(w, h)) : 1.0, t = await a.thumbnailDataWithSize(sisi > 0 && kk < 1 ? ThumbnailSize(max(1, (w * kk).round()), max(1, (h * kk).round())) : const ThumbnailSize(400, 400), quality: 80);
      if (t != null) await File(p.join(db.dasar.path, 'kecil', '$id.jpg')).writeAsBytes(t);
      LatLng? g; try { g = await a.latlngAsync(); } catch (_) { /* tanpa lokasi */ }
      // salinan sementara saja yang dibuang, jangan pernah menyentuh foto di galeri
      if (o != null && p.isWithin(sementara, o.path)) { try { await o.delete(); } on FileSystemException { /* sudah tidak ada */ } }
      return (id, {..._doc(nama, x.waktu ?? iso(a.createDateTime), trip, g?.latitude ?? x.lat, g?.longitude ?? x.lon, aset: a.id), if (vid) 'video': true, if (vid) 'dur': a.duration * 1000});
    });
    unawaited(PhotoManager.clearFileCache());
  }

  /// Foto dari kamera atau pemilih foto bawaan HP.
  Future<void> berkas(List<String> jalur, {String trip = '', bool kamera = false}) async {
    if (jalan) return; _mulai(jalur.length); Position? pos; if (kamera) pos = await posisiHp(diam: true);
    await _kerja(jalur, (j) async {
      if (akhiranVideo.contains(p.extension(j).toLowerCase())) {
        final id = db.baru(), nama = '$id${p.extension(j).toLowerCase()}', d = await Asli.bingkai(j, p.join(db.dasar.path, 'kecil', '$id.jpg')); await File(j).copy(p.join(db.dasar.path, 'foto', nama));
        return (id, {..._doc(nama, iso(DateTime.now()), trip, pos?.latitude, pos?.longitude), 'video': true, 'dur': d});
      }
      final id = db.baru(), f = File(j), b = await f.readAsBytes(), x = bacaExif(b), e = p.extension(j).toLowerCase(), nama = '$id${RegExp(r'^\.\w{2,5}$').hasMatch(e) ? e : '.jpg'}';
      final info = await ui.ImmutableBuffer.fromUint8List(b), des = await ui.ImageDescriptor.encoded(info), l = des.width < des.height, c = await des.instantiateCodec(targetWidth: l ? min(400, des.width) : null, targetHeight: l ? null : min(400, des.height)), g = (await c.getNextFrame()).image;
      final t = (await g.toByteData(format: ui.ImageByteFormat.png))!; g.dispose(); c.dispose(); des.dispose(); info.dispose();
      await File(p.join(db.dasar.path, 'foto', nama)).writeAsBytes(b); await File(p.join(db.dasar.path, 'kecil', '$id.jpg')).writeAsBytes(t.buffer.asUint8List());
      final td = db.docs[trip], w = x.waktu ?? (kamera || td == null || td.s('akhir').compareTo(hariIni) >= 0 ? iso(DateTime.now()) : '${td['mulai']}T12:00:00');
      return (id, {..._doc(nama, w, trip, x.lat ?? pos?.latitude, x.lon ?? pos?.longitude), 'tglKira': x.waktu == null && !kamera});
    });
    // yang diambil lewat Harikita belum ada di galeri HP, jadi salinannya ditaruh di sana
    if (kamera) { for (final id in [...masuk]) { final d = db.docs[id]; if (d != null) unawaited(keGaleri(db.besar(d), nama: d.b('video') ? 'Video' : 'Foto')); } }
  }

  /// Foto dari kamera di dalam Harikita. Langsung masuk album liburan, salinannya masuk album Harikita di galeri HP. Jawabannya id foto.
  Future<String> jepretan(File f, {String trip = '', DateTime? waktu, double? lat, double? lon, bool galeri = true}) async {
    final id = db.baru(), ke = File(p.join(db.dasar.path, 'foto', '$id.jpg')); await f.copy(ke.path);
    if (!await Asli.perkecil(ke.path, p.join(db.dasar.path, 'kecil', '$id.jpg'), 560)) { final g = await bacaGambar(ke, maks: 560); try { await simpanPng(g, File(p.join(db.dasar.path, 'kecil', '$id.jpg'))); } finally { g.dispose(); } }
    await db.put(_doc('$id.jpg', iso(waktu ?? DateTime.now()), trip, lat, lon), id); if (galeri) unawaited(keGaleri(ke, nama: 'Foto')); if (lat == null) await _warisi(); unawaited(rinci()); return id;
  }

  Doc _doc(String nama, String waktu, String trip, double? lat, double? lon, {String aset = ''}) {
    final g = lat != null && lon != null && (lat != 0 || lon != 0) && lat.abs() <= 90 && lon.abs() <= 180, k = g ? terdekat(db.kota, lat, lon) : null;
    return pakaiNamaTempat({'k': 'photo', 'a': nama, 'waktu': waktu, 'aset': aset, 'ket': '', 'gps': g, if (g) 'lat': lat, if (g) 'lon': lon, 'tempat': '', 'kota': k?.kota.nama ?? '', 'negara': k?.kota.negara ?? '', 'trip': trip.isNotEmpty ? trip : liburanUntuk(db.all('trip'), waktu.substring(0, 10)) ?? ''});
  }

  Future<void> _kerja<A>(List<A> antre, Future<(String, Doc)> Function(A) f) async {
    var i = 0; var kantong = <String, Doc>{};
    Future<void> simpan() async { final k = kantong; kantong = {}; masuk.addAll(k.keys); await db.putBanyak(k); }
    Future<void> pekerja() async { while (i < antre.length && !batal) { final a = antre[i++]; try { final (id, d) = await f(a); kantong[id] = d; } catch (e) { gagal++; debugPrint('impor: $e'); } selesai++; if (kantong.length >= 24) await simpan(); notifyListeners(); } }
    try { await Future.wait([pekerja(), pekerja(), pekerja()]); await simpan(); await _warisi(); } finally { jalan = false; notifyListeners(); }
    unawaited(rinci());
  }
  Future<void> _warisi() async => db.putBanyak({for (final d in warisiLokasi(db.foto())) d.s('id'): d});
  void hentikan() { batal = true; notifyListeners(); }

  /// Melengkapi nama tempat lewat layanan peta HP bila ada internet. Titik berdekatan hanya ditanyakan sekali.
  bool _rinci = false;
  Future<void> rinci() async {
    if (_rinci) return; _rinci = true;
    try {
      final f = [for (final x in db.foto()) if (x.b('gps') && !x.b('rinci') && !x.b('manual')) x]; final grup = <List<Doc>>[];
      for (final x in f) { final g = grup.where((g) => jarak(g.first.n('lat'), g.first.n('lon'), x.n('lat'), x.n('lon')) < .5).firstOrNull; g == null ? grup.add([x]) : g.add(x); }
      for (final g in grup.take(60)) {
        final n = await namaiTitik(g.first.n('lat').toDouble(), g.first.n('lon').toDouble()); if (n == null) break;
        await db.putBanyak({for (final x in g) if (db.docs[x['id']] case final kini? when !kini.b('manual')) x.s('id'): pakaiNamaTempat({...kini, ...n, 'kotaAsli': '', 'rinci': true})});
      }
      // foto tanpa GPS ikut nama terbaru
      final kira = {for (final x in db.foto()) if (x.b('kira') && !x.b('manual')) x.s('id'): {...x, 'lat': null, 'lon': null, 'kota': '', 'tempat': '', 'negara': ''}};
      if (grup.isNotEmpty && kira.isNotEmpty) await db.putBanyak({for (final d in warisiLokasi([for (final x in db.foto()) kira[x['id']] ?? x])) d.s('id'): d});
    } finally { _rinci = false; }
  }
}
final impor = Impor();

final _geo = Geocoding(locale: const Locale('id', 'ID'));
/// null bila tidak ada internet.
Future<Doc?> namaiTitik(double lat, double lon) async {
  final k = terdekat(db.kota, lat, lon);
  try {
    final r = await _geo.placemarkFromCoordinates(lat, lon).timeout(const Duration(seconds: 12)); if (r.isEmpty) return susunNama(dekat: k); final x = r.first;
    return susunNama(sub: x.subLocality, lokal: x.locality, kab: x.subAdministrativeArea, prov: x.administrativeArea, negara: x.country, dekat: k);
  } catch (e) { debugPrint('geocode: $e'); return null; }
}
Future<Position?> posisiHp({bool diam = false}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var i = await Geolocator.checkPermission(); if (i == LocationPermission.denied && !diam) i = await Geolocator.requestPermission();
    if (i == LocationPermission.denied || i == LocationPermission.deniedForever) return null;
    try { return await Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: diam ? 6 : 15))); } on TimeoutException { return await Geolocator.getLastKnownPosition(); }
  } catch (e) { debugPrint('posisi: $e'); return null; }
}
/// Mengembalikan pesan galat, atau null bila berhasil.
Future<String?> cekPosisi() async {
  final x = await posisiHp(); if (x == null) return 'Lokasi belum terbaca. Nyalakan GPS dan izinkan akses lokasi.';
  final k = terdekat(db.kota, x.latitude, x.longitude), n = await namaiTitik(x.latitude, x.longitude) ?? susunNama(dekat: k);
  if (namaKota(n).isEmpty) return 'Titik ditemukan, tetapi nama tempatnya butuh internet.';
  await db.put({'k': 'pos', ...n, 'lat': x.latitude, 'lon': x.longitude, 'waktu': iso(DateTime.now())}, 'posisi'); return null;
}
