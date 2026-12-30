import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'tema.dart';

const panjangPin = 6;
/// PIN tidak disimpan, hanya hasil acakannya.
String acakPin(String pin, String garam) { final h = Hmac(sha256, utf8.encode(garam)); var d = h.convert(utf8.encode(pin)).bytes; for (var i = 0; i < 12000; i++) { d = h.convert(d).bytes; } return base64Encode(d); }

/// Kunci aplikasi: PIN enam angka, sidik jari, dan kunci layar HP sebagai cadangan bila PIN lupa.
class Kunci {
  static final terkunci = ValueNotifier(false); static final _hp = LocalAuthentication(); static DateTime? _keluar;
  static bool get aktif => db.lokal.s('pin').isNotEmpty;
  static bool get sidik => aktif && db.lokal['sidik'] != false;
  static void mulai() { terkunci.value = aktif; Asli.sembunyikan(aktif); }
  /// Dikunci lagi setelah 30 detik ditinggalkan.
  static void pergi() => _keluar ??= DateTime.now();
  static void kembali([DateTime? kini]) { final k = _keluar; _keluar = null; if (k == null || !aktif) return; final d = (kini ?? DateTime.now()).difference(k); if (d.isNegative || d.inSeconds >= 30) terkunci.value = true; }

  static Future<void> pasang(String pin) async { final g = base64Encode([for (var i = 0, r = Random.secure(); i < 16; i++) r.nextInt(256)]); await db.setelLokal({'garam': g, 'pin': acakPin(pin, g), 'salah': 0, 'tunggu': 0}); await Asli.sembunyikan(true); }
  static Future<void> lepas() async { await db.setelLokal({'garam': null, 'pin': null, 'salah': 0, 'tunggu': 0}); await Asli.sembunyikan(false); }
  static int get sisaTunggu => max(0, ((db.lokal.n('tunggu') - DateTime.now().millisecondsSinceEpoch) / 1000).ceil());
  /// Setelah lima kali salah harus menunggu, makin lama makin panjang.
  static Future<bool> cocok(String pin) async {
    if (sisaTunggu > 0) return false;
    if (acakPin(pin, db.lokal.s('garam')) == db.lokal['pin']) { if (db.lokal.n('salah') > 0) await db.setelLokal({'salah': 0, 'tunggu': 0}); return true; }
    final n = db.lokal.i('salah') + 1; await db.setelLokal({'salah': n, if (n >= 5) 'tunggu': DateTime.now().millisecondsSinceEpoch + 30000 * pow(2, min(n - 5, 6)).round()}); return false;
  }
  static Future<bool> adaSidik() async { try { return await _hp.canCheckBiometrics && (await _hp.getAvailableBiometrics()).isNotEmpty; } catch (_) { return false; } }
  static Future<bool> adaKunciHp() async { try { return await _hp.isDeviceSupported(); } catch (_) { return false; } }
  static Future<bool> lewatHp({bool sidikSaja = true}) async { try { return await _hp.authenticate(localizedReason: sidikSaja ? 'Buka Harikita' : 'Buktikan ini HP Anda untuk membuat PIN baru', biometricOnly: sidikSaja); } catch (e) { debugPrint('sidik: $e'); return false; } }
}

/// Titik PIN dan tombol angka.
class PapanPin extends StatefulWidget { const PapanPin({super.key, required this.judulnya, required this.isi, this.ket, this.sidik}); final String judulnya; final String? ket; final Future<String?> Function(String) isi; final VoidCallback? sidik; @override State<PapanPin> createState() => _PapanPinState(); }
class _PapanPinState extends State<PapanPin> {
  String p = '', galat = ''; bool sibuk = false;
  Future<void> _tekan(String x) async {
    if (sibuk) return; HapticFeedback.selectionClick();
    if (x == '<') return setState(() => p = p.isEmpty ? '' : p.substring(0, p.length - 1));
    if (p.length >= panjangPin) return; setState(() { p += x; galat = ''; });
    if (p.length < panjangPin) return;
    sibuk = true; await Future<void>.delayed(const Duration(milliseconds: 60)); final g = await widget.isi(p); sibuk = false;
    if (!mounted) return; if ((g ?? '').isNotEmpty) HapticFeedback.heavyImpact(); setState(() { p = ''; galat = g ?? ''; });
  }
  @override
  Widget build(BuildContext context) {
    Widget t(String x, {Widget? isi, String? label, VoidCallback? f}) => Expanded(child: Padding(padding: const EdgeInsets.all(6), child: Semantics(button: true, label: label ?? x, excludeSemantics: true, onTap: f ?? () => _tekan(x), child: Material(color: Colors.white.withValues(alpha: .13), borderRadius: BorderRadius.circular(20), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: f ?? () => _tekan(x), child: SizedBox(height: 64, child: Center(child: isi ?? Text(x, style: judul(28, Colors.white)))))))));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(widget.judulnya, textAlign: TextAlign.center, style: judul(30, Colors.white)), if (widget.ket != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.ket!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4))), const SizedBox(height: 24),
      Semantics(label: '${p.length} dari $panjangPin angka terisi', child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < panjangPin; i++) AnimatedContainer(duration: const Duration(milliseconds: 140), width: 16, height: 16, margin: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(shape: BoxShape.circle, color: i < p.length ? emas : Colors.transparent, border: Border.all(color: i < p.length ? emas : Colors.white60, width: 2)))])),
      ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Center(child: Semantics(liveRegion: true, child: Text(galat, textAlign: TextAlign.center, style: tebal.copyWith(color: emas))))),
      for (final b in const ['123', '456', '789']) Row(children: [for (final x in b.split('')) t(x)]),
      Row(children: [widget.sidik == null ? const Expanded(child: SizedBox()) : t('', label: 'Sidik jari', f: widget.sidik, isi: const Icon(Icons.fingerprint, color: Colors.white, size: 30)), t('0'), t('<', label: 'Hapus angka', isi: const Icon(Icons.backspace_outlined, color: Colors.white))]),
    ]);
  }
}
class _Latar extends StatelessWidget { const _Latar(this.anak); final List<Widget> anak; @override Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Material(color: tua, child: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: Column(mainAxisSize: MainAxisSize.min, children: anak))))))); }

/// Lapisan di atas seluruh aplikasi, supaya isian yang belum selesai tidak hilang saat terkunci.
class LapisKunci extends StatelessWidget {
  const LapisKunci(this.child, {super.key}); final Widget child;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: Kunci.terkunci, child: child, builder: (_, x, c) => Stack(children: [ExcludeSemantics(excluding: x, child: ExcludeFocus(excluding: x, child: c!)), if (x) const Positioned.fill(child: _LayarKunci())]));
}
class _LayarKunci extends StatefulWidget { const _LayarKunci(); @override State<_LayarKunci> createState() => _LayarKunciState(); }
class _LayarKunciState extends State<_LayarKunci> {
  bool ada = false, hp = false, baru = false, _tanya = false;
  @override
  void initState() { super.initState(); FocusManager.instance.primaryFocus?.unfocus(); _cek(); }
  Future<void> _cek() async { ada = Kunci.sidik && await Kunci.adaSidik(); hp = await Kunci.adaKunciHp(); if (!mounted) return; setState(() {}); if (ada) await _sidik(); }
  Future<void> _sidik() async { if (_tanya) return; _tanya = true; final x = await Kunci.lewatHp(); _tanya = false; if (x && mounted && !baru) Kunci.terkunci.value = false; }
  Future<void> _lupa() async { if (_tanya) return; _tanya = true; final x = await Kunci.lewatHp(sidikSaja: false); _tanya = false; if (x && mounted) setState(() => baru = true); }
  @override
  Widget build(BuildContext context) => _Latar(baru ? [BuatPin(() => Kunci.terkunci.value = false)] : [
    const Icon(Icons.lock_outline, color: emas, size: 40), const SizedBox(height: 14),
    PapanPin(judulnya: 'Masukkan PIN', sidik: ada ? _sidik : null, isi: (p) async { if (await Kunci.cocok(p)) { Kunci.terkunci.value = false; return null; } final s = Kunci.sisaTunggu; return s > 0 ? 'Terlalu banyak salah. Coba lagi ${s >= 60 ? '${(s / 60).ceil()} menit' : '$s detik'} lagi.' : 'PIN salah.'; }),
    if (hp) TextButton(onPressed: _lupa, child: const Text('Lupa PIN?', style: TextStyle(color: Colors.white))),
  ]);
}
class BuatPin extends StatefulWidget { const BuatPin(this.selesai, {super.key}); final VoidCallback selesai; @override State<BuatPin> createState() => _BuatPinState(); }
class _BuatPinState extends State<BuatPin> {
  String? satu;
  @override
  Widget build(BuildContext context) => PapanPin(judulnya: satu == null ? 'Buat PIN 6 angka' : 'Ulangi PIN', ket: satu == null ? 'Jangan pakai tanggal lahir atau 123456.' : null, isi: (p) async {
    if (satu == null) { if (RegExp(r'^(\d)\1+$').hasMatch(p) || '01234567890 09876543210'.contains(p)) return 'PIN itu terlalu mudah ditebak.'; setState(() => satu = p); return null; }
    if (p != satu) { setState(() => satu = null); return 'PIN tidak sama. Mulai lagi.'; } await Kunci.pasang(p); widget.selesai(); return null; });
}
class HalamanPin extends StatelessWidget {
  const HalamanPin(this.isi, {super.key}); final Widget Function(BuildContext) isi;
  @override
  Widget build(BuildContext context) => _Latar([Align(alignment: Alignment.centerLeft, child: IconButton(onPressed: () => Navigator.pop(context, false), icon: const Icon(Icons.arrow_back, color: Colors.white, semanticLabel: 'Kembali'))), const SizedBox(height: 10), isi(context)]);
  static Future<bool> buat(BuildContext c) async => await Navigator.push<bool>(c, MaterialPageRoute(builder: (_) => HalamanPin((c) => BuatPin(() => Navigator.pop(c, true))))) ?? false;
  static Future<bool> tanya(BuildContext c) async => await Navigator.push<bool>(c, MaterialPageRoute(builder: (_) => HalamanPin((c) => PapanPin(judulnya: 'Masukkan PIN sekarang', isi: (p) async { if (await Kunci.cocok(p)) { if (c.mounted) Navigator.pop(c, true); return null; } return Kunci.sisaTunggu > 0 ? 'Terlalu banyak salah. Tunggu sebentar.' : 'PIN salah.'; })))) ?? false;
}

class PanelKunci extends StatelessWidget {
  const PanelKunci({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: _susun);
  Widget _susun(BuildContext context, Widget? _) {
    Widget sak(String t, String k, bool v, ValueChanged<bool> f) => Saklar(t, v, f, ket: k);
    return Grup([
      sak('Kunci dengan PIN', 'Diminta saat dibuka atau setelah ditinggal 30 detik', Kunci.aktif, (x) async {
        if (!x) { if (await HalamanPin.tanya(context)) { await Kunci.lepas(); pesan('Kunci dimatikan'); } return; }
        if (!await Kunci.adaKunciHp() && context.mounted && !await yakin(context, 'HP Anda belum terkunci', 'Tanpa kunci layar HP, PIN yang lupa tidak bisa diganti dan data tidak bisa dibuka lagi. Sebaiknya pasang kunci layar HP dulu.', 'Tetap lanjut')) return;
        if (context.mounted && await HalamanPin.buat(context)) pesan('Harikita sekarang terkunci dengan PIN'); }),
      if (Kunci.aktif) ...[sak('Buka dengan sidik jari', 'Memakai sidik jari atau wajah yang terdaftar di HP', Kunci.sidik, (x) => db.setelLokal({'sidik': x})), Baris(ikon: Icons.pin_outlined, judulnya: 'Ganti PIN', onTap: () async { if (await HalamanPin.tanya(context) && context.mounted && await HalamanPin.buat(context)) pesan('PIN diganti'); })],
    ]); }
}
