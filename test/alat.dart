import 'dart:io';
import 'dart:ui' as ui;

import 'package:danish/gudang.dart';
import 'package:danish/main.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late Directory kerja;
/// Data kosong, huruf asli, dan jembatan Android tiruan untuk semua uji tampilan.
void siapkan(String nama) {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized(); sqfliteFfiInit(); kerja = await Directory.systemTemp.createTemp(nama);
    for (final (f, n) in [('Gabarito', 'Gabarito-Bold'), ('Figtree', 'Figtree-Regular')]) { await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$n.ttf'))).load(); }
    if (_folderFoto != null) { await (FontLoader('Figtree')..addFont(rootBundle.load('assets/fonts/Figtree-SemiBold.ttf'))).load(); for (final f in ['MaterialIcons', 'packages/material_ui/MaterialIcons']) { try { await (FontLoader(f)..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load(); } catch (_) { /* tidak ada */ } } }
    await db.buka(db: await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: OpenDatabaseOptions(version: 1, singleInstance: false, onCreate: Gudang.buat)), dir: Directory('${kerja.path}/data'));
  });
  setUp(() async { asli.clear(); TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('danish/asli'), (c) async { panggilan.add(c); final f = asli[c.method]; return f == null ? null : f(c.arguments); }); TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (c) async => c.method == 'getTemporaryDirectory' ? (await Directory('${kerja.path}/tmp').create(recursive: true)).path : kerja.path); panggilan.clear(); await db.buang([...db.docs.keys]); });
  tearDownAll(() async { try { await kerja.delete(recursive: true); } on FileSystemException { /* masih dipakai SQLite */ } });
}
/// Jawaban tiruan kode Android, menurut nama fungsinya.
final asli = <String, Object? Function(dynamic)>{};
final panggilan = <MethodCall>[];

void layar(WidgetTester t, {Brightness b = Brightness.light, double skala = 1}) { t.view.physicalSize = const Size(360 * 3, 740 * 3); t.view.devicePixelRatio = 3; t.platformDispatcher.platformBrightnessTestValue = b; t.platformDispatcher.textScaleFactorTestValue = skala; t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true); addTearDown(() { t.view.reset(); t.platformDispatcher.clearAllTestValues(); }); }
Future<void> buka(WidgetTester t, {Brightness b = Brightness.light, double skala = 1}) async { layar(t, b: b, skala: skala); await t.pumpWidget(Harikita(siap: Future.value())); await t.pump(const Duration(seconds: 1)); await t.pump(const Duration(seconds: 1)); }
Future<void> geser(WidgetTester t, {int n = 6}) async { for (var i = 0; i < n; i++) { await t.drag(find.byType(Scrollable).hitTestable().last, const Offset(0, -500), warnIfMissed: false); await t.pump(const Duration(milliseconds: 400)); } }
Future<void> tekan(WidgetTester t, Finder f) async { await t.ensureVisible(f); await t.pumpAndSettle(); await t.tap(f); await t.pumpAndSettle(); }
/// Menekan tombol yang menyimpan ke SQLite, lalu menunggu selesai.
Future<void> simpan(WidgetTester t, Finder f) async { await t.ensureVisible(f); await t.pumpAndSettle(); await t.tap(f); await tunggu(t); }
/// Memberi waktu nyata kepada SQLite dan berkas, diselingi gambar ulang.
Future<void> tunggu(WidgetTester t, {int n = 8}) async { for (var i = 0; i < n; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20))); await t.pump(const Duration(milliseconds: 60)); } await t.pumpAndSettle(); }
/// Menunggu pekerjaan berkas selesai sampai [f] muncul, atau hilang bila [ada] false. Aman walau ada lingkaran yang terus berputar.
Future<void> sampai(WidgetTester t, Finder f, {bool ada = true}) async { for (var i = 0; i < 200; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20))); await t.pump(const Duration(milliseconds: 60)); if (f.evaluate().isNotEmpty == ada) { await t.pumpAndSettle(); return; } } fail('Belum ${ada ? 'muncul' : 'hilang'}: $f'); }
Future<void> habiskanPesan(WidgetTester t) => t.pump(const Duration(seconds: 8));
/// Terang dengan huruf biasa, dan gelap dengan huruf besar.
const suasana = [(Brightness.light, 1.0), (Brightness.dark, 1.3)];
final _folderFoto = Platform.environment['JEPRET'];
/// Menyimpan gambar layar ke folder JEPRET. Diam saja saat uji biasa.
Future<void> jepret(WidgetTester t, String nama) async { if (_folderFoto == null) return; await t.runAsync(() async { final v = t.binding.renderViews.first, g = await (v.debugLayer! as OffsetLayer).toImage(Offset.zero & (v.size * v.flutterView.devicePixelRatio), pixelRatio: .5), b = await g.toByteData(format: ui.ImageByteFormat.png); File('$_folderFoto/$nama.png').writeAsBytesSync(b!.buffer.asUint8List()); }); }
