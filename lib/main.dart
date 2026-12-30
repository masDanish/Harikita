import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'bank.dart';
import 'beranda.dart';
import 'cadangan.dart';
import 'drive.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'jadwal.dart';
import 'kalender.dart';
import 'kunci.dart';
import 'liburan.dart';
import 'lukisan.dart';
import 'kenangan.dart' show LihatFoto;
import 'notif.dart';
import 'panduan.dart';
import 'pekan.dart' show lihatPekan;
import 'suara.dart';
import 'tambah.dart';
import 'tema.dart';
import 'uang.dart';
import 'widget_layar.dart';

void main() { WidgetsFlutterBinding.ensureInitialized(); SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); pesta = hujan; runApp(const Harikita()); }

/// Pekerjaan kecil setiap kali aplikasi dibuka atau dilihat lagi.
Future<void> segar() async { await jalankanRutin(); await Bank.segarkan(); unawaited(Kalender.segarkan()); await FolderCadangan.cadangkan(); unawaited(Awan.segarkan()); }
Timer? _tundaWidget;
/// Ditunda sebentar supaya memasukkan ratusan foto tidak menggambar ulang widget ratusan kali.
void _widget() { _tundaWidget?.cancel(); _tundaWidget = Timer(const Duration(milliseconds: 600), () { final isi = isiWidget(), x = isi.values.join('|'); if (x != _teksWidget) { _teksWidget = x; Asli.widget(isi); } }); }
String _teksWidget = '';

class Harikita extends StatefulWidget { const Harikita({super.key, this.siap}); final Future<void>? siap; @override State<Harikita> createState() => _HarikitaState(); }
class _HarikitaState extends State<Harikita> with WidgetsBindingObserver {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.paused) { Kunci.pergi(); unawaited(Awan.pergi()); } if (s == AppLifecycleState.resumed) { Kunci.kembali(); if (db.lokal.s('mulai').isNotEmpty) unawaited(segar()); } }
  // Saat terkunci, tombol kembali menutup aplikasi dan tidak menyentuh layar di bawahnya.
  @override
  Future<bool> didPopRoute() async { if (!Kunci.terkunci.value) return false; await SystemNavigator.pop(); return true; }
  @override
  bool handleStartBackGesture(PredictiveBackEvent e) => Kunci.terkunci.value;
  @override
  void handleCommitBackGesture() { if (Kunci.terkunci.value) SystemNavigator.pop(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (_, _) => MaterialApp(title: 'Harikita', debugShowCheckedModeBanner: false, scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), themeMode: switch (db.setelan['tampilan']) { 'terang' => ThemeMode.light, 'gelap' => ThemeMode.dark, _ => ThemeMode.system }, locale: const Locale('id'), supportedLocales: const [Locale('id'), Locale('en')], localizationsDelegates: GlobalMaterialLocalizations.delegates, builder: (_, c) => LapisKunci(c!), home: Pembuka(siap: widget.siap)));
}
class Pembuka extends StatefulWidget { const Pembuka({super.key, this.siap}); final Future<void>? siap; @override State<Pembuka> createState() => _PembukaState(); }
class _PembukaState extends State<Pembuka> {
  Object? galat; bool siap = false;
  @override
  void initState() { super.initState(); _mulai(); }
  Future<void> _mulai() async { setState(() => galat = null); try { await (widget.siap ?? db.buka()); if (widget.siap == null) Kunci.mulai(); if (mounted) setState(() => siap = true); if (widget.siap == null) { Asli.bunyiNyala = db.setelan['bunyi'] != false; await Asli.mulai(); if (db.lokal.s('mulai').isEmpty) { await db.setelLokal({'mulai': hariIni}); Asli.aksi.value ??= 'panduan'; } db.addListener(_widget); _widget(); await db.kosongkanSampah(); await db.sapuBuku(); await Notif.mulai(); Bank.mulai(); unawaited(Kalender.mulai()); await segar(); await impor.rinci(); } } catch (e) { debugPrint('mulai: $e'); if (mounted && !siap) setState(() => galat = e); } }
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 500), child: siap ? const Rangka() : Scaffold(backgroundColor: merah, body: Center(child: galat == null ? Text('Harikita', style: judul(54, Colors.white)) : Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Data belum bisa dibuka. Pastikan memori HP tidak penuh.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17)), const SizedBox(height: 18), Tombol('Coba lagi', _mulai, gaya: Gaya.putih)])))));
}
class Rangka extends StatefulWidget { const Rangka({super.key}); @override State<Rangka> createState() => _RangkaState(); }
class _RangkaState extends State<Rangka> {
  int i = 0; bool _jalan = false;
  @override
  void initState() { super.initState(); impor.addListener(_impor); Asli.aksi.addListener(_aksi); Kunci.terkunci.addListener(_aksi); WidgetsBinding.instance.addPostFrameCallback((_) => _aksi()); }
  @override
  void dispose() { impor.removeListener(_impor); Asli.aksi.removeListener(_aksi); Kunci.terkunci.removeListener(_aksi); super.dispose(); }
  /// Tombol di widget layar utama, dijalankan setelah kunci terbuka.
  void _aksi() { final a = Asli.aksi.value; if (a == null || Kunci.terkunci.value || !mounted) return; Asli.aksi.value = null; if (a == 'struk') { struk(context); } else if (a == 'suara') { ucapkan(context); } else if (a == 'bagi') { terimaBagi(context); } else if (a == 'pekan') { lihatPekan(context); } else if (a == 'panduan') { bukaPanduan(context); } else if (a == 'batas') { aturBatas(context); } else if (a == 'liburan') { pindah(2); } else if (a.split(':') case [final j, final id] when db.docs.containsKey(id)) { if (j == 'foto') { Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LihatFoto([id], 0))); } else { bukaTrip(context, id, tab: j == 'biaya' ? 'biaya' : null); } } else if (a == 'keluar' || a == 'masuk') { catat(context, awal: {'tipe': a}); } }
  void _impor() { final selesai = _jalan && !impor.jalan; _jalan = impor.jalan; if (selesai) unawaited(Awan.segarkan(baru: true)); if (selesai && mounted) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) hasilImpor(context); }); }
  void pindah(int n, [String? tab]) { if (tab != null) tabAktif.value = tab; setState(() => i = n); }
  @override
  Widget build(BuildContext context) {
    final w = context.w, gelapAtas = i == 0 || i == 2 || w.g; const nav = [(Icons.home_outlined, Icons.home_rounded, 'Beranda'), (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Uang'), (Icons.luggage_outlined, Icons.luggage, 'Liburan'), (Icons.calendar_month_outlined, Icons.calendar_month, 'Jadwal')];
    Widget tb(int n) { final a = i == n, x = nav[n]; return Expanded(child: Semantics(selected: a, button: true, child: InkResponse(radius: 40, onTap: () { HapticFeedback.selectionClick(); if (a && n == 1 && alatTerbuka) { tabAktif.value = 'kelola'; } else { pindah(n); } }, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [AnimatedContainer(duration: Duration(milliseconds: context.tenang ? 0 : 280), curve: kurva, width: a ? 56 : 32, height: 32, decoration: BoxDecoration(color: a ? w.lembut : w.lembut.withValues(alpha: 0), borderRadius: BorderRadius.circular(16)), child: Icon(a ? x.$2 : x.$1, size: 24, color: a ? w.aksen : w.redup)), const SizedBox(height: 4), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: FittedBox(fit: BoxFit.scaleDown, child: Text(x.$3, style: TextStyle(fontSize: 12, fontWeight: a ? FontWeight.w600 : FontWeight.w400, color: a ? w.ink : w.redup))))])))); }
    return PopScope(canPop: i == 0, onPopInvokedWithResult: (d, _) { if (d) return; if (i == 1 && alatTerbuka) { tabAktif.value = 'kelola'; } else { pindah(0); } }, child: AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: gelapAtas ? Brightness.light : Brightness.dark, statusBarBrightness: gelapAtas ? Brightness.dark : Brightness.light, systemNavigationBarColor: w.kartu, systemNavigationBarIconBrightness: w.g ? Brightness.light : Brightness.dark), child: Scaffold(
      body: AnimatedSwitcher(duration: Duration(milliseconds: context.tenang ? 0 : 240), switchInCurve: kurva, child: KeyedSubtree(key: ValueKey(i), child: switch (i) { 1 => HalamanUang(pindah), 2 => HalamanLiburan(pindah), 3 => HalamanJadwal(pindah), _ => HalamanBeranda(pindah) })),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [const BilahImpor(aman: false), DecoratedBox(decoration: BoxDecoration(color: w.kartu, border: Border(top: BorderSide(color: w.garis))), child: SafeArea(top: false, child: SizedBox(height: 72, child: Row(children: [tb(0), tb(1), Tekan(label: 'Tambah', onTap: () => tambahApa(context, i: i), child: Container(width: 56, height: 56, margin: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: w.utama, borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.add_rounded, color: Colors.white, size: 30))), tb(2), tb(3)]))))]),
    )));
  }
}
