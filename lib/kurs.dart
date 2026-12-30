import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'mutasi.dart' show uangTeks;
import 'tema.dart';

const mataUang = {'USD': 'Dolar Amerika', 'SGD': 'Dolar Singapura', 'MYR': 'Ringgit Malaysia', 'THB': 'Baht Thailand', 'JPY': 'Yen Jepang', 'KRW': 'Won Korea', 'SAR': 'Riyal Arab Saudi', 'EUR': 'Euro', 'AUD': 'Dolar Australia', 'GBP': 'Pound Inggris', 'CNY': 'Yuan Tiongkok', 'HKD': 'Dolar Hong Kong', 'TWD': 'Dolar Taiwan', 'VND': 'Dong Vietnam', 'PHP': 'Peso Filipina', 'INR': 'Rupee India', 'TRY': 'Lira Turki', 'AED': 'Dirham Uni Emirat', 'QAR': 'Riyal Qatar', 'CHF': 'Franc Swiss', 'NZD': 'Dolar Selandia Baru', 'CAD': 'Dolar Kanada', 'BND': 'Dolar Brunei', 'KHR': 'Riel Kamboja', 'LAK': 'Kip Laos', 'EGP': 'Pound Mesir'};
/// Angka mata uang asing: "12,50", "1.250", dan paling banyak dua angka di belakang koma.
String angkaAsing(num n) { final b = n.truncate(), s = ((n - b).abs() * 100).round(); return s == 0 ? ribuan(b) : s == 100 ? ribuan(b + 1) : '${ribuan(b)},${p2(s)}'; }
String teksAsing(Doc t) { final a = t.m('asing'); return a.isEmpty ? '' : '${angkaAsing(a.n('n'))} ${a['m']}'; }
/// Kurs yang mudah dibaca: 16.250 tetap bulat, kurs kecil seperti yen memakai desimal.
String angkaKurs(num k) => k >= 1000 ? ribuan(k.round()) : k >= 1 ? angkaAsing(k) : k.toStringAsFixed(4).replaceAll('.', ',');

/// Rupiah untuk satu satuan tiap mata uang, dari jawaban layanan kurs yang berbasis dolar.
Map<String, double>? bacaKurs(String isi) {
  try { final j = jsonDecode(isi); if (j is! Map || j['result'] != 'success' || j['rates'] is! Map) return null; final r = j['rates'] as Map, idr = (r['IDR'] as num?)?.toDouble() ?? 0; if (idr <= 0) return null; return {for (final m in mataUang.keys) if (r[m] is num && (r[m] as num) > 0) m: idr / (r[m] as num)}; } catch (_) { return null; }
}
/// Kurs yang diketik: titik pemisah ribuan, koma desimal. "0.15" tetap dibaca desimal.
num bacaKursKetik(String s) { final t = s.trim(); if (RegExp(r'^\d+\.\d{1,2}$|^0\.\d+$').hasMatch(t)) return double.parse(t); return double.tryParse(t.replaceAll('.', '').replaceAll(',', '.')) ?? 0; }
class Kurs {
  static Future<String> Function() unduh = () async { final h = HttpClient()..connectionTimeout = const Duration(seconds: 8); try { final r = await (await h.getUrl(Uri.parse('https://open.er-api.com/v6/latest/USD'))).close().timeout(const Duration(seconds: 12)); if (r.statusCode != 200) throw HttpException('${r.statusCode}'); return await r.transform(utf8.decoder).join().timeout(const Duration(seconds: 12)); } finally { h.close(force: true); } };
  static Doc get _d => db.docs['kurs'] ?? {};
  static String get tgl => _d.s('tgl');
  static double? rupiah(String m) => (_d.m('isi')[m] as num?)?.toDouble();
  /// Diambil paling sering sekali sehari, dan hanya saat formulirnya dibuka.
  static Future<bool> segarkan() async { if (tgl == hariIni) return true; try { final k = bacaKurs(await unduh()); if (k == null || k.isEmpty) return false; await db.put({'k': 'kurs', 'isi': k, 'tgl': hariIni}, 'kurs'); return true; } catch (e) { debugPrint('kurs: $e'); return false; } }
}
Future<String?> pilihMata(BuildContext c, String kini) => showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [Text('Mata uang', style: judul(26, c.w.ink)), const SizedBox(height: 6), for (final e in mataUang.entries) Tekan(label: '${e.value}, ${e.key}', onTap: () => Navigator.pop(c, e.key), child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(children: [SizedBox(width: 58, child: Text(e.key, style: judul(17, c.w.ink))), Expanded(child: Text(e.value)), if (e.key == kini) Icon(Icons.check, color: c.w.aksen)])))])));
/// Mata uang liburan yang sedang berjalan.
Doc? tripKini() => db.all('trip').where((t) => t.s('mulai').compareTo(hariIni) <= 0 && t.s('akhir').compareTo(hariIni) >= 0).firstOrNull;
String mataKini([Object? trip]) { final t = db.docs[trip] ?? tripKini(); return t?.s('mata') ?? ''; }

/// Isian jumlah dalam mata uang asing di atas formulir catat. Rupiahnya terhitung sambil diketik.
class IsianAsing extends StatefulWidget {
  const IsianAsing({super.key, required this.isi, required this.ubah, this.awal, this.mata = ''}); final void Function(String, Object?) isi; final ValueChanged<Doc?> ubah; final Doc? awal; final String mata;
  @override
  State<IsianAsing> createState() => _IsianAsingState();
}
class _IsianAsingState extends State<IsianAsing> {
  late String m = widget.awal?.s('m') ?? (mataUang.containsKey(widget.mata) ? widget.mata : db.lokal.s('mata').isEmpty ? 'USD' : db.lokal.s('mata')); late final n = TextEditingController(text: widget.awal == null ? '' : angkaAsing(widget.awal!.n('n'))), k = TextEditingController(); bool sibuk = false, gagal = false, sendiri = false;
  @override
  void initState() { super.initState(); if ((widget.awal?.n('kurs') ?? 0) > 0) { k.text = angkaKurs(widget.awal!.n('kurs')); sendiri = true; } _muat(); }
  @override
  void dispose() { n.dispose(); k.dispose(); super.dispose(); }
  Future<void> _muat() async { _isiKurs(); if (!sendiri && widget.awal != null) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _hitung(); }); if (Kurs.tgl == hariIni) return; setState(() => sibuk = true); final ok = await Kurs.segarkan(); if (!mounted) return; setState(() { sibuk = false; gagal = !ok; }); _isiKurs(); _hitung(); }
  void _isiKurs() { if (sendiri) return; final r = Kurs.rupiah(m); k.text = r == null ? '' : angkaKurs(r); }
  num get kurs => sendiri ? bacaKursKetik(k.text) : Kurs.rupiah(m) ?? 0;
  void _hitung() { final x = uangTeks(n.text) ?? 0, r = kurs; if (x <= 0 || r <= 0) { widget.ubah(null); return; } widget.ubah({'m': m, 'n': x, 'kurs': r}); widget.isi('jml', (x * r).round()); }
  @override
  Widget build(BuildContext context) { final w = context.w, x = uangTeks(n.text) ?? 0, r = kurs; return Padding(padding: const EdgeInsets.only(bottom: 16), child: Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Jumlah di struk', style: tebal), const SizedBox(height: 8),
    Row(children: [Tekan(label: 'Mata uang $m, ubah', onTap: () async { final v = await pilihMata(context, m); if (v == null || !mounted) return; setState(() { m = v; sendiri = false; _isiKurs(); }); db.setelLokal({'mata': m}); _hitung(); }, child: Container(padding: const EdgeInsets.fromLTRB(14, 14, 8, 14), decoration: BoxDecoration(color: w.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: w.garis)), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(m, style: judul(18, w.ink)), Icon(Icons.expand_more, size: 20, color: w.redup)]))), const SizedBox(width: 10),
      Expanded(child: TextField(key: const ValueKey('asing'), controller: n, autofocus: widget.awal == null, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: judul(22, w.ink), decoration: const InputDecoration(hintText: '0'), onChanged: (_) { setState(() {}); _hitung(); }))]),
    const SizedBox(height: 10), Row(children: [Expanded(child: Text('1 $m = Rp', style: const TextStyle(fontSize: 15))), const SizedBox(width: 10), SizedBox(width: 120, child: TextField(key: const ValueKey('kurs'), controller: k, keyboardType: const TextInputType.numberWithOptions(decimal: true), textAlign: TextAlign.right, decoration: const InputDecoration(hintText: 'kurs', isDense: true), onChanged: (_) { setState(() => sendiri = true); _hitung(); }))]),
    if (x > 0 && r > 0) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Sekitar ${rp((x * r).round())}', style: judul(20, w.biru))),
    const SizedBox(height: 8), if (sibuk) Text('Mengambil kurs hari ini…', style: TextStyle(fontSize: 13, color: w.redup)) else if (gagal && Kurs.tgl.isEmpty) Text('Kurs belum bisa diambil. Isi sendiri, atau coba lagi saat ada internet.', style: TextStyle(fontSize: 13, color: w.redup)) else ...[Text('${sendiri ? 'Kurs Anda sendiri' : 'Kurs ${tglP(Kurs.tgl.isEmpty ? hariIni : Kurs.tgl)}'}. Tagihan bank bisa sedikit berbeda.', style: TextStyle(fontSize: 13, color: w.redup)), InkWell(onTap: () => Asli.tautan('https://www.exchangerate-api.com'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text('Rates By Exchange Rate API', style: TextStyle(fontSize: 13, color: w.biru, decoration: TextDecoration.underline, decorationColor: w.biru))))],
  ]))); }
}
