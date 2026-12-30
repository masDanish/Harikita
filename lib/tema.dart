import 'dart:math' show max, min;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hitung.dart';

const merah = Color(0xFFB01C42), tua = Color(0xFF7D1230), gelap = Color(0xFF2A0713), emas = Color(0xFFF5B93A), laut = Color(0xFF1B6EA3);

/// Warna layar terang dan gelap. Latar dan kartu netral; merah untuk uang dan tombol utama, biru untuk jadwal, emas untuk liburan.
class Warna {
  const Warna(this.g);
  final bool g;
  Color get bg => g ? const Color(0xFF131012) : const Color(0xFFFAF8F7);
  Color get kartu => g ? const Color(0xFF1D181A) : Colors.white;
  /// Bidang netral di atas kartu: tempat ikon, jalur batang, tombol lembut.
  Color get tint => g ? const Color(0xFF292225) : const Color(0xFFF3EFED);
  Color get garis => g ? const Color(0xFF332B2E) : const Color(0xFFE9E3E1);
  Color get ink => g ? const Color(0xFFF4EDEE) : const Color(0xFF231519);
  Color get redup => g ? const Color(0xFFBBAEB2) : const Color(0xFF685A5E);
  Color get aksen => g ? const Color(0xFFFF8BA5) : merah;
  Color get lembut => g ? const Color(0xFF3A1A24) : const Color(0xFFF8E6EA);
  /// Merah untuk bidang berisi tulisan putih dan batang grafik.
  Color get utama => g ? const Color(0xFFC93A61) : merah;
  Color get biru => g ? const Color(0xFF84CBF0) : const Color(0xFF135A86);
  Color get tintBiru => g ? const Color(0xFF152836) : const Color(0xFFE7F0F6);
  Color get batangBiru => g ? const Color(0xFF4AA8DD) : laut;
  Color get emasTua => g ? const Color(0xFFF2C361) : const Color(0xFF7A5200);
  Color get tintEmas => g ? const Color(0xFF33280F) : const Color(0xFFFBF1DC);
}
extension Ctx on BuildContext {
  Warna get w => Warna(Theme.of(this).brightness == Brightness.dark);
  bool get tenang => MediaQuery.disableAnimationsOf(this);
}
/// Satu lengkung gerak untuk seluruh aplikasi: cepat di awal, berhenti lembut.
const kurva = Cubic(.22, 1, .36, 1);
/// Kartu di atas latar: garis tipis, dan bayangan kecil hanya di layar terang.
BoxDecoration hiasKartu(BuildContext c, {double r = 20, Color? warna}) => BoxDecoration(color: warna ?? c.w.kartu, borderRadius: BorderRadius.circular(r), border: Border.all(color: c.w.garis), boxShadow: c.w.g || warna != null ? null : const [BoxShadow(color: Color(0x0A231519), blurRadius: 12, offset: Offset(0, 4))]);

ThemeData tema(Brightness b) {
  final w = Warna(b == Brightness.dark);
  final cs = ColorScheme.fromSeed(seedColor: merah, brightness: b).copyWith(primary: w.utama, onPrimary: Colors.white, surface: w.kartu, onSurface: w.ink, error: w.aksen, secondary: emas, surfaceTint: Colors.transparent);
  OutlineInputBorder tepi(Color c, [double t = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: t));
  return ThemeData(
    brightness: b, colorScheme: cs, scaffoldBackgroundColor: w.bg, fontFamily: 'Figtree', splashFactory: InkSparkle.splashFactory,
    textTheme: ThemeData(brightness: b, fontFamily: 'Figtree').textTheme.apply(bodyColor: w.ink, displayColor: w.ink, fontFamily: 'Figtree'),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()}),
    inputDecorationTheme: InputDecorationThemeData(filled: true, fillColor: w.kartu, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), border: tepi(w.garis), enabledBorder: tepi(w.garis), focusedBorder: tepi(w.g ? emas : merah, 2), hintStyle: TextStyle(color: w.redup)),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: w.bg, surfaceTintColor: Colors.transparent, dragHandleColor: w.garis, dragHandleSize: const Size(40, 4), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    dialogTheme: DialogThemeData(backgroundColor: w.kartu, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    popupMenuTheme: PopupMenuThemeData(color: w.kartu, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    appBarTheme: AppBarTheme(backgroundColor: w.bg, foregroundColor: w.ink, surfaceTintColor: Colors.transparent, titleTextStyle: judul(20, w.ink)),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: w.g ? const Color(0xFF3A3033) : const Color(0xFF231519), actionTextColor: emas, contentTextStyle: const TextStyle(fontFamily: 'Figtree', fontSize: 15, color: Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)), side: BorderSide(color: w.redup, width: 1.6)),
    dividerColor: w.garis,
  );
}
TextStyle judul(double u, [Color? c]) => TextStyle(fontFamily: 'Gabarito', fontWeight: FontWeight.w700, fontSize: u, height: 1.12, letterSpacing: u >= 40 ? -.6 : 0, color: c, fontFeatures: const [FontFeature.tabularFigures()]);
const tebal = TextStyle(fontWeight: FontWeight.w600);

final pesanKey = GlobalKey<ScaffoldMessengerState>();
void pesan(String t, {VoidCallback? urung}) {
  final m = pesanKey.currentState; if (m == null) return;
  m..clearSnackBars()..showSnackBar(SnackBar(content: Text(t), duration: Duration(seconds: max(urung == null ? 3 : 6, min(7, 2 + t.length ~/ 16))), persist: false, action: urung == null ? null : SnackBarAction(label: 'Urungkan', onPressed: urung)));
}

// ---------- Animasi dasar ----------
/// Muncul sekali: memudar sambil naik.
class Muncul extends StatelessWidget {
  const Muncul(this.child, {super.key, this.ke = 0});
  final Widget child; final int ke;
  @override
  Widget build(BuildContext context) {
    if (context.tenang) return child;
    final tunda = (ke.clamp(0, 6)) * 50, total = 420 + tunda;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: total), child: child, builder: (_, t, c) {
      final x = kurva.transform(((t * total - tunda) / 420).clamp(0, 1));
      return Opacity(opacity: x, child: Transform.translate(offset: Offset(0, 12 * (1 - x)), child: c));
    });
  }
}
class AngkaNaik extends StatelessWidget {
  const AngkaNaik(this.nilai, this.gaya, {super.key, this.format = rp});
  final num nilai; final TextStyle gaya; final String Function(num) format;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: nilai.toDouble()), duration: Duration(milliseconds: context.tenang ? 0 : 900), curve: kurva, builder: (_, v, _) => FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(format(v), style: gaya, maxLines: 1)));
}
class Batang extends StatelessWidget {
  const Batang(this.f, {super.key, this.biru = false, this.warna, this.jalur, this.tebalnya = 8});
  final double f, tebalnya; final bool biru; final Color? warna, jalur;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(4), child: Container(height: tebalnya, color: jalur ?? context.w.tint, alignment: Alignment.centerLeft, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: f), duration: Duration(milliseconds: context.tenang ? 0 : 900), curve: kurva, builder: (_, v, _) => FractionallySizedBox(widthFactor: v.clamp(0, 1), child: Container(decoration: BoxDecoration(color: warna ?? (biru ? context.w.batangBiru : context.w.utama), borderRadius: BorderRadius.circular(4)))))));
}
/// Mengecil sedikit saat ditekan.
class Tekan extends StatefulWidget {
  const Tekan({super.key, required this.child, this.onTap, this.onLongPress, this.label});
  final Widget child; final VoidCallback? onTap, onLongPress; final String? label;
  @override
  State<Tekan> createState() => _TekanState();
}
class _TekanState extends State<Tekan> {
  bool d = false;
  @override
  Widget build(BuildContext context) => Semantics(button: true, label: widget.label, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, onLongPress: widget.onLongPress, onTapDown: (_) => setState(() => d = true), onTapCancel: () => setState(() => d = false), onTapUp: (_) => setState(() => d = false), child: AnimatedScale(scale: d ? .97 : 1, duration: const Duration(milliseconds: 140), curve: kurva, child: widget.child)));
}

// ---------- Komponen ----------
enum Gaya { utama, lembut, putih, emas }
class Tombol extends StatelessWidget {
  const Tombol(this.teks, this.onTap, {super.key, this.ikon, this.gaya = Gaya.utama, this.penuh = false});
  final String teks; final VoidCallback? onTap; final IconData? ikon; final Gaya gaya; final bool penuh;
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (gaya) { Gaya.utama => (context.w.utama, Colors.white), Gaya.lembut => (context.w.tint, context.w.ink), Gaya.putih => (Colors.white, const Color(0xFF231519)), Gaya.emas => (emas, const Color(0xFF3A0716)) };
    return FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: bg, foregroundColor: fg, minimumSize: Size(penuh ? double.infinity : 0, 48), padding: const EdgeInsets.symmetric(horizontal: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w600, fontSize: 15)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (ikon != null) ...[Icon(ikon, size: 20), const SizedBox(width: 8)], Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(teks, maxLines: 1)))]));
  }
}
/// Tautan kecil di sebelah judul bagian.
class Tautan extends StatelessWidget {
  const Tautan(this.teks, this.onTap, {super.key}); final String teks; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton(onPressed: onTap, style: TextButton.styleFrom(foregroundColor: context.w.aksen, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 40)), child: Text(teks, style: tebal.copyWith(fontSize: 15, fontFamily: 'Figtree')));
}
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.biru = false, this.emasnya = false, this.padding = const EdgeInsets.all(20)});
  final Widget child; final bool biru, emasnya; final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: padding, decoration: biru || emasnya ? BoxDecoration(color: biru ? context.w.tintBiru : context.w.tintEmas, borderRadius: BorderRadius.circular(20)) : hiasKartu(context), child: child);
}
class Kepala extends StatelessWidget {
  const Kepala(this.teks, {super.key, this.aksi, this.kecil = false});
  final String teks; final Widget? aksi; final bool kecil;
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(top: kecil ? 28 : 20, bottom: 12), child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 32), child: Row(children: [Expanded(child: Semantics(header: true, child: Text(teks, style: judul(kecil ? 20 : 28, context.w.ink)))), ?aksi])));
}
class Kosong extends StatelessWidget {
  const Kosong(this.h, this.p, {super.key, this.aksi, this.ikon});
  final String h, p; final Widget? aksi; final IconData? ikon;
  @override
  Widget build(BuildContext context) => Muncul(Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (ikon != null) ...[KotakIkon(ikon!, warna: Warnanya.merah), const SizedBox(height: 16)], Text(h, style: judul(20, context.w.ink)), const SizedBox(height: 8), Text(p, style: TextStyle(color: context.w.redup, fontSize: 15, height: 1.45)), if (aksi != null) ...[const SizedBox(height: 16), aksi!]])));
}
class Kv extends StatelessWidget {
  const Kv(this.k, this.v, {super.key, this.warna, this.besar = false});
  final String k, v; final Color? warna; final bool besar;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(k)), const SizedBox(width: 12), Text(v, style: besar ? judul(20, warna) : tebal.copyWith(color: warna, fontFeatures: const [FontFeature.tabularFigures()]))]));
}
/// Warna ikon menurut isinya: merah uang, biru jadwal, emas liburan.
enum Warnanya { netral, merah, biru, emas }
class KotakIkon extends StatelessWidget {
  const KotakIkon(this.ikon, {super.key, this.warna = Warnanya.netral, this.sisi = 44}); final IconData ikon; final Warnanya warna; final double sisi;
  @override
  Widget build(BuildContext context) { final w = context.w; final (bg, fg) = switch (warna) { Warnanya.netral => (w.tint, w.ink), Warnanya.merah => (w.lembut, w.aksen), Warnanya.biru => (w.tintBiru, w.biru), Warnanya.emas => (w.tintEmas, w.emasTua) }; return Container(width: sisi, height: sisi, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(sisi * .32)), child: Icon(ikon, size: sisi * .5, color: fg)); }
}
/// Kartu berisi beberapa baris yang dipisahkan garis tipis.
class Grup extends StatelessWidget {
  const Grup(this.anak, {super.key}); final List<Widget> anak;
  static bool di(BuildContext c) => c.dependOnInheritedWidgetOfExactType<_DalamGrup>() != null;
  @override
  Widget build(BuildContext context) => anak.isEmpty ? const SizedBox() : Container(decoration: hiasKartu(context), child: Material(type: MaterialType.transparency, clipBehavior: Clip.antiAlias, borderRadius: BorderRadius.circular(19), child: _DalamGrup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (n, a) in anak.indexed) ...[if (n > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: context.w.garis), a]]))));
}
class _DalamGrup extends InheritedWidget { const _DalamGrup({required super.child}); @override bool updateShouldNotify(_DalamGrup o) => false; }
class Baris extends StatelessWidget {
  const Baris({super.key, this.ikon, this.biru = false, this.warna, required this.judulnya, this.ket, this.telat = false, this.jumlah, this.warnaJumlah, this.aksi, this.onTap});
  final IconData? ikon; final bool biru, telat; final Warnanya? warna; final String judulnya; final String? ket, jumlah; final Color? warnaJumlah; final Widget? aksi; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    // Saat huruf HP dibesarkan, jumlahnya turun ke baris sendiri supaya namanya tidak terpotong-potong
    final grup = Grup.di(context), besar = MediaQuery.textScalerOf(context).scale(16) > 18.5, nama = Text(judulnya, style: tebal.copyWith(fontSize: 16, height: 1.3)), uang = jumlah == null ? null : Text(jumlah!, style: judul(16, warnaJumlah ?? context.w.ink).copyWith(height: 1.3));
    return InkWell(onTap: onTap, borderRadius: grup ? null : BorderRadius.circular(12), child: Container(decoration: grup ? null : BoxDecoration(border: Border(bottom: BorderSide(color: context.w.garis))), padding: EdgeInsets.symmetric(vertical: 12, horizontal: grup ? 16 : 0), constraints: const BoxConstraints(minHeight: 64), child: Row(children: [
    if (ikon != null) ...[KotakIkon(ikon!, warna: warna ?? (biru ? Warnanya.biru : Warnanya.merah), sisi: 40), const SizedBox(width: 12)],
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (besar) ...[nama, ?uang] else Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: nama), if (uang != null) Padding(padding: const EdgeInsets.only(left: 12), child: uang)]), if ((ket ?? '').isNotEmpty) Text(ket!, style: TextStyle(fontSize: 14, height: 1.35, color: telat ? context.w.aksen : context.w.redup, fontWeight: telat ? FontWeight.w600 : null))])),
    if (aksi != null) Padding(padding: const EdgeInsets.only(left: 12), child: aksi),
  ])));
  }
}
/// Baris dengan saklar hidup dan mati, untuk pengaturan.
class Saklar extends StatelessWidget {
  const Saklar(this.teks, this.nilai, this.ubah, {super.key, this.ket, this.ikon}); final String teks; final bool nilai; final ValueChanged<bool> ubah; final String? ket; final Widget? ikon;
  @override
  Widget build(BuildContext context) { final grup = Grup.di(context); return SwitchListTile(contentPadding: EdgeInsets.symmetric(horizontal: grup ? 16 : 0, vertical: 2), value: nilai, activeThumbColor: Colors.white, activeTrackColor: context.w.utama, secondary: ikon, title: Text(teks, style: tebal.copyWith(fontSize: 16, height: 1.3)), subtitle: ket == null ? null : Text(ket!, style: TextStyle(fontSize: 14, height: 1.35, color: context.w.redup)), onChanged: ubah); }
}
/// Pilihan berdampingan. Penandanya bergeser ke pilihan yang ditekan.
class Segmen<T> extends StatelessWidget {
  const Segmen(this.pilihan, this.nilai, this.ubah, {super.key});
  final Map<T, String> pilihan; final T nilai; final ValueChanged<T> ubah;
  @override
  Widget build(BuildContext context) { final w = context.w, K = pilihan.keys.toList(), i = K.indexOf(nilai); return MediaQuery.withClampedTextScaling(maxScaleFactor: K.length > 3 ? 1.1 : 1.3, child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: w.tint, borderRadius: BorderRadius.circular(14)), child: Stack(children: [
    if (i >= 0) Positioned.fill(child: AnimatedAlign(alignment: Alignment(K.length < 2 ? 0 : -1 + 2 * i / (K.length - 1), 0), duration: Duration(milliseconds: context.tenang ? 0 : 300), curve: kurva, child: FractionallySizedBox(widthFactor: 1 / K.length, heightFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: w.g ? const Color(0xFF4A3E42) : Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))]))))),
    Row(children: [for (final e in pilihan.entries) Expanded(child: Semantics(button: true, selected: e.key == nilai, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () { HapticFeedback.selectionClick(); ubah(e.key); }, child: Container(height: 40, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 4), child: FittedBox(fit: BoxFit.scaleDown, child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 200), style: tebal.copyWith(fontFamily: 'Figtree', fontSize: 14, color: e.key == nilai ? w.ink : w.redup), child: Text(e.value, maxLines: 1)))))))]),
  ]))); }
}
/// Baris tab yang bisa digeser, dengan garis penanda di bawah tab yang aktif.
class DeretTab<T> extends StatelessWidget {
  const DeretTab(this.pilihan, this.nilai, this.ubah, {super.key}); final Map<T, String> pilihan; final T nilai; final ValueChanged<T> ubah;
  @override
  Widget build(BuildContext context) { final w = context.w; return DecoratedBox(decoration: BoxDecoration(color: w.bg, border: Border(bottom: BorderSide(color: w.garis))), child: SizedBox(width: double.infinity, child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [for (final e in pilihan.entries) Builder(builder: (c) => Semantics(button: true, selected: e.key == nilai, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () { HapticFeedback.selectionClick(); ubah(e.key); Scrollable.ensureVisible(c, alignment: .5, duration: Duration(milliseconds: context.tenang ? 0 : 300), curve: kurva); }, child: Container(constraints: const BoxConstraints(minHeight: 48), padding: const EdgeInsets.symmetric(horizontal: 12), child: IntrinsicWidth(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [Padding(padding: const EdgeInsets.only(top: 12, bottom: 9), child: AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 180), style: tebal.copyWith(fontFamily: 'Figtree', fontSize: 16, color: e.key == nilai ? w.ink : w.redup), textAlign: TextAlign.center, child: Text(e.value, maxLines: 1))), AnimatedScale(scale: e.key == nilai ? 1 : 0, duration: Duration(milliseconds: context.tenang ? 0 : 240), curve: kurva, child: Container(height: 3, decoration: BoxDecoration(color: w.aksen, borderRadius: const BorderRadius.vertical(top: Radius.circular(3)))))])))))) ])))); }
}
/// Beberapa angka sebaris dengan keterangannya.
class DeretAngka extends StatelessWidget {
  const DeretAngka(this.isi, {super.key, this.besar = false}); final List<(String, String)> isi; final bool besar;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (n, (a, b)) in isi.indexed) ...[if (n > 0) const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(a, maxLines: 1, style: judul(besar ? 28 : 20, context.w.ink))), const SizedBox(height: 2), Text(b, style: TextStyle(fontSize: 14, height: 1.3, color: context.w.redup))]))]]);
}
/// Tombol pintas: ikon dengan namanya di bawah. Dipasang berjajar dengan [DeretPintas].
typedef Pintas = ({IconData ikon, String teks, Warnanya warna, VoidCallback buka});
class DeretPintas extends StatelessWidget {
  const DeretPintas(this.isi, {super.key}); final List<Pintas> isi;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (n, p) in isi.indexed) Expanded(child: Muncul(ke: n, Tekan(onTap: p.buka, child: Column(children: [KotakIkon(p.ikon, warna: p.warna, sisi: 52), const SizedBox(height: 8), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: Text(p.teks, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 13, height: 1.25, color: context.w.ink))))]))))]);
}
class Cip extends StatelessWidget {
  const Cip(this.teks, this.onTap, {super.key, this.aktif = false, this.ikon});
  final String teks; final VoidCallback onTap; final bool aktif; final IconData? ikon;
  @override
  Widget build(BuildContext context) { final w = context.w; return Tekan(onTap: onTap, child: AnimatedContainer(duration: const Duration(milliseconds: 180), curve: kurva, height: 40, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: aktif ? w.lembut : w.kartu, borderRadius: BorderRadius.circular(12), border: Border.all(color: aktif ? w.aksen : w.garis)), child: Row(mainAxisSize: MainAxisSize.min, children: [if (ikon != null) ...[Icon(ikon, size: 18, color: aktif ? w.aksen : w.redup), const SizedBox(width: 6)], Text(teks, style: tebal.copyWith(fontSize: 14, color: aktif ? w.aksen : w.ink))]))); }
}
Future<bool> yakin(BuildContext c, String t, String isi, String ya, {String tidak = 'Batal'}) async => await showDialog<bool>(context: c, builder: (c) => AlertDialog(title: Text(t, style: judul(20, c.w.ink)), content: Text(isi, style: const TextStyle(height: 1.45)), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tidak, style: TextStyle(color: c.w.ink))), TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ya, style: tebal.copyWith(color: c.w.aksen)))])) ?? false;
/// Lembar dari bawah dengan judul, untuk pilihan dan rincian singkat.
Future<H?> lembar<H>(BuildContext c, String jdl, List<Widget> Function(BuildContext c) isi, {String? ket}) => showModalBottomSheet<H>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(jdl, style: judul(24, c.w.ink)), if (ket != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(ket, style: TextStyle(color: c.w.redup, height: 1.4))), const SizedBox(height: 16), ...isi(c)]))));

class Rupiah extends StatelessWidget {
  const Rupiah({super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(left: 14, right: 8), child: Text('Rp', style: judul(17, context.w.redup)));
}
class FormatUang extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue a, TextEditingValue b) {
    final kanan = b.text.length - b.selection.end, n = digits(b.text.length > 19 ? b.text.substring(0, 19) : b.text), t = n == 0 ? '' : ribuan(n);
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: (t.length - kanan).clamp(0, t.length)));
  }
}

// ---------- Formulir ----------
enum T { teks, uang, angka, tanggal, jam, pilih, area, sandi }
class F {
  const F(this.n, this.l, {this.t = T.teks, this.wajib = false, this.o = const {}, this.saran = const [], this.h, this.def, this.maks, this.min = 0});
  final String n, l; final T t; final bool wajib; final Map<String, String> o; final List<String> saran; final String? h; final Object? def; final num? maks; final num min;
}
/// Lembar isian serbaguna. Mengembalikan null bila batal; {'__hapus': true} bila Hapus ditekan. [ikut] memberi nilai kolom lain yang ikut berubah saat tanggal atau jam diganti.
Future<Doc?> isian(BuildContext c, String jdl, List<F> f, {Doc? nilai, bool hapus = false, String tombol = 'Simpan', String? Function(Doc)? cek, Widget Function(void Function(String, Object?) isi)? atas, Doc Function(String n, String lama, Doc v)? ikut}) =>
    showModalBottomSheet<Doc>(context: c, isScrollControlled: true, useSafeArea: true, showDragHandle: true, builder: (_) => _Isian(jdl, f, nilai ?? {}, hapus, tombol, cek, atas, ikut));

class _Isian extends StatefulWidget {
  const _Isian(this.jdl, this.f, this.nilai, this.hapus, this.tombol, this.cek, this.atas, this.ikut);
  final String jdl, tombol; final List<F> f; final Doc nilai; final bool hapus; final String? Function(Doc)? cek; final Widget Function(void Function(String, Object?))? atas; final Doc Function(String, String, Doc)? ikut;
  @override
  State<_Isian> createState() => _IsianState();
}
class _IsianState extends State<_Isian> {
  late final v = <String, Object?>{for (final f in widget.f) f.n: widget.nilai[f.n] ?? f.def ?? (f.t == T.pilih ? f.o.keys.first : null)};
  late final c = {for (final f in widget.f) if (f.t.index < 3 || f.t == T.area || f.t == T.sandi) f.n: TextEditingController(text: _teks(f))};
  String? galat;
  String _teks(F f) { final x = v[f.n]; if (x == null) return ''; if (f.t == T.uang) return x is num && x > 0 ? ribuan(x) : ''; return x is double && x == x.roundToDouble() ? '${x.round()}' : '$x'; }
  void isi(String n, Object? x) => setState(() { v[n] = x; final f = widget.f.firstWhere((f) => f.n == n); c[n]?.text = _teks(f); });
  void ganti(String n, String x) => setState(() { final lama = '${v[n] ?? ''}'; v[n] = x; final i = widget.ikut; if (i != null) v.addAll(i(n, lama, v)); });
  @override
  void dispose() { for (final x in c.values) { x.dispose(); } super.dispose(); }
  void simpan() {
    final o = <String, dynamic>{};
    for (final f in widget.f) {
      Object? x = c[f.n] != null ? c[f.n]!.text.trim() : v[f.n];
      if (f.t == T.uang) x = digits(x as String);
      if (f.t == T.angka) { final a = double.tryParse((x as String).replaceAll(',', '.')); x = a; if (a != null && (a < f.min || (f.maks != null && a > f.maks!)) || (x == null && c[f.n]!.text.trim().isNotEmpty)) return setState(() => galat = '${f.l} belum benar.'); }
      if (f.wajib && (x == null || x == '' || (f.t == T.uang && x == 0))) return setState(() => galat = '${f.l} belum diisi.');
      o[f.n] = x ?? (f.t == T.angka ? null : '');
    }
    final g = widget.cek?.call(o); if (g != null) return setState(() => galat = g);
    Navigator.pop(context, o);
  }
  Widget kolom(F f) {
    Widget w;
    switch (f.t) {
      case T.pilih:
        w = DropdownButtonFormField<String>(initialValue: f.o.containsKey('${v[f.n]}') ? '${v[f.n]}' : f.o.keys.first, isExpanded: true, dropdownColor: context.w.bg, borderRadius: BorderRadius.circular(14), items: [for (final e in f.o.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))], onChanged: (x) => v[f.n] = x);
      case T.tanggal:
        w = _tombol(v[f.n] == null || v[f.n] == '' ? 'Pilih tanggal' : tglP('${v[f.n]}'), Icons.calendar_today_outlined, () async { final a = '${v[f.n] ?? ''}'; final d = await showDatePicker(context: context, initialDate: a.isEmpty ? DateTime.now() : tg(a), firstDate: DateTime(1990), lastDate: DateTime(2100)); if (d != null) ganti(f.n, ymd(d)); }, hapus: !f.wajib && '${v[f.n] ?? ''}'.isNotEmpty ? () => setState(() => v[f.n] = '') : null);
      case T.jam:
        w = _tombol('${v[f.n] ?? ''}'.isEmpty ? 'Pilih jam' : '${v[f.n]}', Icons.schedule, () async { final a = '${v[f.n] ?? ''}'.split(':'); final d = await showTimePicker(context: context, initialTime: a.length == 2 ? TimeOfDay(hour: int.parse(a[0]), minute: int.parse(a[1])) : const TimeOfDay(hour: 9, minute: 0)); if (d != null) ganti(f.n, '${p2(d.hour)}:${p2(d.minute)}'); }, hapus: !f.wajib && '${v[f.n] ?? ''}'.isNotEmpty ? () => setState(() => v[f.n] = '') : null);
      default:
        w = TextField(key: ValueKey('f-${f.n}'), controller: c[f.n], minLines: f.t == T.area ? 4 : 1, maxLines: f.t == T.area ? 10 : 1, keyboardType: switch (f.t) { T.uang => TextInputType.number, T.angka => const TextInputType.numberWithOptions(decimal: true), T.area => TextInputType.multiline, _ => TextInputType.text }, textCapitalization: f.t == T.sandi ? TextCapitalization.none : TextCapitalization.sentences, autocorrect: f.t != T.sandi, enableSuggestions: f.t != T.sandi, inputFormatters: f.t == T.uang ? [FormatUang()] : null, style: f.t == T.uang ? judul(22, context.w.ink) : null, decoration: InputDecoration(hintText: f.t == T.uang ? '0' : null, prefixIcon: f.t == T.uang ? const Rupiah() : null, prefixIconConstraints: const BoxConstraints()), textInputAction: f.t == T.area ? null : TextInputAction.next);
        if (f.saran.isNotEmpty) w = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [w, ListenableBuilder(listenable: c[f.n]!, builder: (_, _) { final q = c[f.n]!.text.toLowerCase(), s = f.saran.where((x) => x.toLowerCase().contains(q) && x.toLowerCase() != q).take(12).toList(); return AnimatedSize(duration: const Duration(milliseconds: 180), alignment: Alignment.topCenter, child: s.isEmpty ? const SizedBox(width: double.infinity) : Container(height: 50, padding: const EdgeInsets.only(top: 8), child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: s.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (_, i) => Cip(s[i], () => c[f.n]!.text = s[i])))); })]);
    }
    return Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.l, style: tebal.copyWith(fontSize: 15)), const SizedBox(height: 6), w, if (f.h != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(f.h!, style: TextStyle(fontSize: 13, color: context.w.redup)))]));
  }
  Widget _tombol(String t, IconData i, VoidCallback a, {VoidCallback? hapus}) => InkWell(onTap: a, borderRadius: BorderRadius.circular(12), child: InputDecorator(decoration: InputDecoration(suffixIcon: hapus == null ? null : IconButton(tooltip: 'Kosongkan', onPressed: hapus, icon: Icon(Icons.close, size: 20, color: context.w.ink))), child: Row(children: [Icon(i, size: 19, color: context.w.aksen), const SizedBox(width: 10), Expanded(child: Text(t, style: const TextStyle(fontSize: 16)))])));
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    Text(widget.jdl, style: judul(26, context.w.ink)), const SizedBox(height: 16),
    if (widget.atas != null) Padding(padding: const EdgeInsets.only(bottom: 16), child: widget.atas!(isi)),
    for (final f in widget.f) kolom(f),
    if (galat != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(galat!, style: tebal.copyWith(color: context.w.aksen))),
    Row(children: [if (widget.hapus) ...[Tombol('Hapus', () => Navigator.pop(context, {'__hapus': true}), gaya: Gaya.lembut), const SizedBox(width: 10)], Expanded(child: Tombol(widget.tombol, simpan, penuh: true))]),
  ])));
}
