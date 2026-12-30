import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'asli.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'nama_tempat.dart';
import 'jelajah.dart';
import 'tema.dart';

IconData ikonCuaca(int k) => k == 0 ? Icons.wb_sunny_outlined : k <= 2 ? Icons.wb_cloudy_outlined : k == 3 ? Icons.cloud_outlined : k == 45 || k == 48 ? Icons.foggy : k >= 95 ? Icons.thunderstorm_outlined : k >= 71 && k <= 77 || k == 85 || k == 86 ? Icons.ac_unit_rounded : k >= 51 ? Icons.umbrella_outlined : Icons.cloud_outlined;
/// Titik kota tujuan. Bila kotanya tidak dikenal, dipakai lokasi foto terakhir di liburan itu.
({double lat, double lon})? titikTujuan(Doc t) {
  final n = tujuanAsli(t).toLowerCase().trim(), k = db.kota.where((k) => k.nama.toLowerCase() == n).firstOrNull ?? db.kota.where((k) => n.isNotEmpty && (n.contains(k.nama.toLowerCase()) || k.wilayah.toLowerCase() == n)).firstOrNull; if (k != null) return (lat: k.lat, lon: k.lon);
  final f = db.foto(t.s('id')).where(adaTitik).lastOrNull; return f == null ? null : (lat: f.n('lat').toDouble(), lon: f.n('lon').toDouble());
}
/// Ramalan cuaca kota tujuan, hanya setelah pengguna menyetujui. Yang dikirim hanya titik kotanya, dibulatkan.
class Cuaca {
  static Future<String> Function(double lat, double lon) unduh = (lat, lon) async { final h = HttpClient()..connectionTimeout = const Duration(seconds: 8); try { final r = await (await h.getUrl(Uri.https('api.open-meteo.com', '/v1/forecast', {'latitude': lat.toStringAsFixed(1), 'longitude': lon.toStringAsFixed(1), 'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max', 'forecast_days': '16', 'timezone': 'auto'}))).close().timeout(const Duration(seconds: 12)); if (r.statusCode != 200) throw HttpException('${r.statusCode}'); return await r.transform(utf8.decoder).join().timeout(const Duration(seconds: 12)); } finally { h.close(force: true); } };
  static bool get boleh => db.lokal['cuaca'] == true;
  static final _coba = <String, DateTime>{};
  static Map<String, CuacaHari> isi(Doc t) => {for (final e in t.m('cuaca').m('hari').entries) if (e.value case [final num k, final num x, final num n, final num h]) e.key: (kode: k.round(), maks: x, min: n, hujan: h)};
  /// Masih dalam jangkauan ramalan: berangkat paling lama 15 hari lagi dan belum pulang.
  static bool perlu(Doc t) => t.s('akhir').compareTo(hariIni) >= 0 && hariKe(t.s('mulai')) <= 15 && titikTujuan(t) != null;
  static Future<bool> segarkan(Doc t, {bool paksa = false}) async {
    final id = t.s('id'), w = DateTime.tryParse(t.m('cuaca').s('w')), kini = DateTime.now(), c = _coba[id], o = titikTujuan(t); if (!boleh || !perlu(t) || o == null) return false;
    if (!paksa && (w != null && kini.difference(w).inHours < 3 || c != null && kini.difference(c).inMinutes < 10)) return true; _coba[id] = kini;
    try { final r = bacaCuaca(jsonDecode(await unduh(o.lat, o.lon)) as Map<String, dynamic>), d = db.get(id); if (r.isEmpty || d == null) return false; await db.put({...d, 'cuaca': {'w': iso(kini), 'hari': {for (final e in d.m('cuaca').m('hari').entries) if (e.key.compareTo(d.s('mulai')) >= 0) e.key: e.value, for (final e in r.entries) if (e.key.compareTo(d.s('mulai')) >= 0 && e.key.compareTo(d.s('akhir')) <= 0) e.key: [e.value.kode, e.value.maks, e.value.min, e.value.hujan]}}}); return true; } catch (e) { debugPrint('cuaca: $e'); return false; }
  }
}
/// Ramalan per hari selama liburan, atau ajakan menyalakannya.
class PanelCuaca extends StatefulWidget { const PanelCuaca(this.id, {super.key}); final String id; @override State<PanelCuaca> createState() => _PanelCuacaState(); }
class _PanelCuacaState extends State<PanelCuaca> {
  bool cari = false, gagal = false;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _ambil()); }
  Future<void> _ambil({bool paksa = false}) async { final t = db.get(widget.id); if (t == null || !Cuaca.boleh || !Cuaca.perlu(t)) return; if (mounted) setState(() => cari = true); final ok = await Cuaca.segarkan(t, paksa: paksa); if (mounted) setState(() { cari = false; gagal = !ok; }); }
  @override
  Widget build(BuildContext context) {
    final t = db.get(widget.id), w = context.w; if (t == null || !Cuaca.perlu(t)) return const SizedBox(); final C = Cuaca.isi(t), H = C.keys.where((h) => h.compareTo(hariIni) >= 0).toList()..sort();
    if (!Cuaca.boleh) return Panel(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const KotakIkon(Icons.wb_sunny_outlined, warna: Warnanya.emas), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Cuaca di tujuan', style: tebal), const SizedBox(height: 2), Text('Harikita mengirim perkiraan titik kotanya ke Open-Meteo untuk mengambil ramalan. Tidak ada data lain yang dikirim.', style: TextStyle(fontSize: 14, height: 1.4, color: w.redup))]))]), Align(alignment: Alignment.centerRight, child: Tautan('Tampilkan cuaca', () async { await db.setelLokal({'cuaca': true}); await _ambil(paksa: true); }))]));
    if (H.isEmpty) return cari || gagal ? Panel(padding: const EdgeInsets.fromLTRB(16, 4, 8, 4), child: Row(children: [Icon(cari ? Icons.cloud_sync_outlined : Icons.cloud_off_outlined, color: w.redup), const SizedBox(width: 12), Expanded(child: Text(cari ? 'Mengambil ramalan cuaca' : 'Ramalan belum bisa diambil. Periksa internet.', style: TextStyle(color: w.redup))), if (gagal && !cari) Tautan('Coba lagi', () => _ambil(paksa: true)) else const SizedBox(height: 40)])) : const SizedBox();
    return Panel(padding: const EdgeInsets.fromLTRB(0, 16, 0, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [for (final (n, h) in H.indexed) () { final c = C[h]!, d = tg(h); return Semantics(label: '${tglHari(h)}, ${kataCuaca(c.kode)}, ${c.maks.round()} derajat, peluang hujan ${c.hujan.round()} persen', child: ExcludeSemantics(child: Muncul(ke: n, Container(width: MediaQuery.textScalerOf(context).scale(76).clamp(76.0, 104.0), padding: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: h == hariIni ? w.tint : null, borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(h == hariIni ? 'Hari ini' : '${tglHari(h).substring(0, 3)} ${d.day}', style: TextStyle(fontSize: 13, color: w.redup)), const SizedBox(height: 8), Icon(ikonCuaca(c.kode), color: c.kode >= 51 ? w.biru : w.emasTua, size: 26), const SizedBox(height: 8), Text('${c.maks.round()}°', style: judul(18, w.ink)), Text('${c.min.round()}°', style: TextStyle(fontSize: 13, color: w.redup)), const SizedBox(height: 4), Text(c.hujan >= 20 ? 'Hujan ${c.hujan.round()}%' : 'Kering', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.hujan >= 50 ? w.biru : w.redup))]))))); }()])),
      Padding(padding: const EdgeInsets.only(left: 16), child: TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)), onPressed: () => Asli.tautan('https://open-meteo.com/'), child: Text('Data cuaca dari Open-Meteo.com', style: TextStyle(fontSize: 12, color: w.redup)))),
    ]));
  }
}
