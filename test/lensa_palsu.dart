import 'dart:io';
import 'dart:ui' as ui;

import 'package:danish/kamera.dart';
import 'package:danish/seni.dart';
import 'package:danish/studio.dart';
import 'package:material_ui/material_ui.dart';

/// Kamera tiruan: pratinjaunya gambar orang berpose, jepretannya berkas sungguhan.
class LensaPalsu extends Lensa {
  static late Directory tempat; static int jumlah = 0, dibereskan = 0; static String? macet; static bool ditolak = false; static final semua = <LensaPalsu>[];
  LensaPalsu() { semua.add(this); }
  /// Dipanggil sekali di dalam runAsync, setelah seni.muat().
  static Future<void> siapkan(Directory d) async {
    tempat = await Directory('${d.path}/lensa').create(recursive: true); jumlah = dibereskan = 0; macet = null; ditolak = false; semua.clear();
    for (var i = 1; i < 5; i++) { final g = await lukisJadi(600, 800, (c) => pose(c, i, const Size(600, 800))); await simpanPng(g, File('${tempat.path}/pose$i.png')); g.dispose(); }
    Lensa.buat = LensaPalsu.new;
  }
  static void pose(Canvas c, int i, Size s) => lukisGambar(c, 'adegan', 'pose$i', Offset.zero & s, penuh: true);
  bool mati = false;
  @override bool get bisaTukar => true;
  @override Size get ukuran => const Size(3, 4);
  @override
  Future<void> buka({bool? depan}) async { if (depan != null) this.depan = depan; izin = !ditolak; galat = ditolak ? 'Harikita belum boleh memakai kamera' : macet; siap = galat == null; notifyListeners(); }
  @override
  Future<void> tidur() async { siap = false; if (!mati) notifyListeners(); }
  @override
  Widget gambar(BuildContext c) => CustomPaint(size: Size.infinite, painter: _P(jumlah % 4 + 1, depan));
  @override
  Future<File> jepret() async => File('${tempat.path}/pose${jumlah++ % 4 + 1}.png');
  @override Future<void> bereskan(File f) async => dibereskan++;
  @override void dispose() { mati = true; super.dispose(); }
}
class _P extends CustomPainter { _P(this.i, this.cermin); final int i; final bool cermin; @override void paint(Canvas canvas, Size size) { if (cermin) { canvas..translate(size.width, 0)..scale(-1, 1); } LensaPalsu.pose(canvas, i, size); } @override bool shouldRepaint(_P o) => o.i != i; }
Future<ui.Image> bukaPng(File f) => bacaGambar(f);
