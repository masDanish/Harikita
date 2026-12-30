import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'tema.dart';

/// Kamera di dalam Harikita, dipakai photobooth, kamera instan, dan kamera sekali pakai. Saat diuji diganti kamera tiruan.
abstract class Lensa extends ChangeNotifier {
  static Lensa Function() buat = LensaHp.new;
  bool siap = false, depan = true, izin = true; String? galat;
  bool get bisaTukar; bool get adaLampu => !depan;
  /// Ukuran gambar pratinjau dalam posisi tegak.
  Size get ukuran;
  Future<void> buka({bool? depan}); Future<void> tidur(); Widget gambar(BuildContext c); Future<File> jepret(); Future<void> lampu(bool x) async {}
  /// Dipanggil setelah jepretannya dirapikan. Berkas mentah dari kamera besar dan tidak dipakai lagi.
  Future<void> bereskan(File f) async {}
}

class LensaHp extends Lensa {
  CameraController? _c; List<CameraDescription> _semua = const []; int _giliran = 0; bool _mati = false;
  void _kabar() { if (!_mati) notifyListeners(); }
  @override bool get bisaTukar { final a = {for (final d in _semua) d.lensDirection}; return a.contains(CameraLensDirection.front) && a.contains(CameraLensDirection.back); }
  @override Size get ukuran { final s = _c?.value.previewSize; return s == null ? const Size(3, 4) : Size(min(s.width, s.height), max(s.width, s.height)); }
  @override
  Future<void> buka({bool? depan}) async {
    final n = ++_giliran; if (depan != null) this.depan = depan; siap = false; galat = null; final lama = _c; _c = null; _kabar();
    try {
      await lama?.dispose(); if (_semua.isEmpty) _semua = await availableCameras(); if (n != _giliran || _mati) return;
      final a = this.depan ? CameraLensDirection.front : CameraLensDirection.back, d = _semua.where((x) => x.lensDirection == a).firstOrNull ?? _semua.firstOrNull; if (d == null) throw CameraException('kosong', null);
      this.depan = d.lensDirection == CameraLensDirection.front; final c = CameraController(d, ResolutionPreset.max, enableAudio: false, imageFormatGroup: ImageFormatGroup.jpeg); await c.initialize(); if (n != _giliran || _mati) { await c.dispose(); return; }
      try { await c.lockCaptureOrientation(DeviceOrientation.portraitUp); await c.setFlashMode(FlashMode.off); } on CameraException { /* tidak semua kamera punya lampu */ }
      _c = c; izin = true; siap = true; _kabar();
    } on CameraException catch (e) { debugPrint('kamera: ${e.code} ${e.description}'); if (n != _giliran) return; izin = !e.code.startsWith('CameraAccess'); galat = !izin ? 'Harikita belum boleh memakai kamera' : e.code == 'kosong' ? 'HP ini tidak punya kamera yang bisa dipakai' : 'Kamera belum bisa dibuka'; _kabar(); }
    on PlatformException catch (e) { debugPrint('kamera: $e'); if (n != _giliran) return; galat = 'Kamera belum bisa dibuka'; _kabar(); }
  }
  @override
  Future<void> tidur() async { _giliran++; final c = _c; _c = null; siap = false; _kabar(); await c?.dispose(); }
  @override
  Widget gambar(BuildContext c) { final x = _c; return x == null || !x.value.isInitialized ? const SizedBox() : CameraPreview(x); }
  @override
  Future<File> jepret() async { final c = _c; if (c == null) throw CameraException('tidur', null); return File((await c.takePicture()).path); }
  @override
  Future<void> bereskan(File f) async { try { await f.delete(); } on FileSystemException { /* sudah tidak ada */ } }
  @override
  Future<void> lampu(bool x) async { try { await _c?.setFlashMode(x ? FlashMode.always : FlashMode.off); } on CameraException { /* tanpa lampu */ } }
  @override
  void dispose() { _mati = true; _giliran++; unawaited(_c?.dispose()); super.dispose(); }
}

/// Pratinjau kamera yang memenuhi kotaknya, atau penjelasan bila kameranya belum bisa dibuka.
class JendelaLensa extends StatelessWidget {
  const JendelaLensa(this.l, {super.key, this.saring, this.ganti}); final Lensa l; final List<double>? saring; final VoidCallback? ganti;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: l, builder: (c, _) {
    if (l.galat != null) return ColoredBox(color: const Color(0xFF231519), child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.no_photography_outlined, color: Color(0xFFCDB9BE), size: 32), const SizedBox(height: 12), Text(l.galat!, textAlign: TextAlign.center, style: tebal.copyWith(color: Colors.white)), if (!l.izin) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Izinkan di pengaturan HP, bagian Izin, lalu Kamera.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFCDB9BE), height: 1.4))), const SizedBox(height: 16), Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [Tombol(l.izin ? 'Coba lagi' : 'Buka pengaturan', () => l.izin ? l.buka() : Asli.infoAplikasi(), gaya: Gaya.emas), if (ganti != null) Tombol('Pakai foto dari galeri', ganti, gaya: Gaya.putih)])]))));
    if (!l.siap) return const ColoredBox(color: Color(0xFF231519), child: Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFFCDB9BE)))));
    Widget g = FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: 300, height: 300 * l.ukuran.height / l.ukuran.width, child: l.gambar(c))); if (saring != null) g = ColorFiltered(colorFilter: ColorFilter.matrix(saring!), child: g); return SizedBox.expand(child: g);
  });
}

/// Menutup kamera saat Harikita di latar belakang dan membukanya lagi saat kembali.
mixin PakaiLensa<T extends StatefulWidget> on State<T> {
  final Lensa lensa = Lensa.buat(); bool _tertidur = false; AppLifecycleListener? _siklus;
  void bukaLensa({bool depan = true}) {
    _siklus = AppLifecycleListener(onPause: () { if (!lensa.siap && lensa.galat == null) return; _tertidur = true; keLatar(); unawaited(lensa.tidur()); }, onResume: () { if (!_tertidur) return; _tertidur = false; unawaited(lensa.buka()); });
    unawaited(lensa.buka(depan: depan));
  }
  void tutupLensa() { _siklus?.dispose(); lensa.dispose(); }
  /// Dipanggil saat Harikita ditinggalkan, misalnya untuk menghentikan hitungan mundur.
  void keLatar() {}
}
