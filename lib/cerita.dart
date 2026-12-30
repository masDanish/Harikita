import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'cuaca.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jelajah.dart';
import 'liburan.dart' show lihat;
import 'pilih_foto.dart';
import 'suara.dart' show dengar;
import 'tema.dart';

const rasa = <int, (IconData, String)>{1: (Icons.sentiment_very_dissatisfied_rounded, 'Berat'), 2: (Icons.sentiment_dissatisfied_rounded, 'Kurang'), 3: (Icons.sentiment_neutral_rounded, 'Biasa'), 4: (Icons.sentiment_satisfied_rounded, 'Senang'), 5: (Icons.sentiment_very_satisfied_rounded, 'Luar biasa')};
Doc? ceritaTgl(Doc t, String tgl) => t.ld('cerita').where((c) => c['tgl'] == tgl).firstOrNull;
Future<void> simpanCerita(String id, String tgl, int r, String teks) async {
  final t = db.get(id); if (t == null) return; final lain = [for (final c in t.ld('cerita')) if (c['tgl'] != tgl) c], x = teks.trim();
  await db.put({...t, 'cerita': x.isEmpty && r == 0 ? lain : ([...lain, {'tgl': tgl, 'rasa': r, 'teks': x, 'w': iso(DateTime.now())}]..sort((a, b) => a.s('tgl').compareTo(b.s('tgl'))))});
}
void tulisCerita(BuildContext c, String id, [String? tgl]) { final t = db.get(id); if (t == null) return; final h = tgl ?? (hariIni.compareTo(t.s('akhir')) > 0 ? t.s('akhir') : hariIni.compareTo(t.s('mulai')) < 0 ? t.s('mulai') : hariIni); Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanTulis(id, h))); }

/// Menulis cerita satu hari. Tersimpan sendiri saat ditutup.
class HalamanTulis extends StatefulWidget { const HalamanTulis(this.id, this.tgl, {super.key}); final String id, tgl; @override State<HalamanTulis> createState() => _HalamanTulisState(); }
class _HalamanTulisState extends State<HalamanTulis> {
  late final lama = ceritaTgl(db.get(widget.id) ?? {}, widget.tgl); late final teks = TextEditingController(text: lama?.s('teks') ?? ''); late int r = lama?.i('rasa') ?? 0; late final AppLifecycleListener _hidup;
  @override
  void initState() { super.initState(); _hidup = AppLifecycleListener(onHide: () { if (berubah && (r > 0 || teks.text.trim().isNotEmpty)) simpanCerita(widget.id, widget.tgl, r, teks.text); }); }
  @override
  void dispose() { _hidup.dispose(); teks.dispose(); super.dispose(); }
  bool get berubah => teks.text.trim() != (lama?.s('teks') ?? '') || r != (lama?.i('rasa') ?? 0);
  void _tambah(String s) { final a = teks.text.trimRight(); setState(() => teks.text = a.isEmpty ? s : '$a${s.length > 40 ? '\n' : ' '}$s'); teks.selection = TextSelection.collapsed(offset: teks.text.length); }
  Future<void> _suara() async { final s = await dengar('Ceritakan hari ini'); if (s.isEmpty || !mounted) return; final x = s.first; _tambah('${x[0].toUpperCase()}${x.substring(1)}${RegExp(r'[.!?]$').hasMatch(x) ? '' : '.'}'); }
  Future<void> _simpan() async { if (!berubah) return; await simpanCerita(widget.id, widget.tgl, r, teks.text); if (teks.text.trim().isEmpty && r == 0) { final l = lama; pesan('Cerita dihapus', urung: l == null ? null : () => simpanCerita(widget.id, widget.tgl, l.i('rasa'), l.s('teks'))); } else { pesan('Cerita tersimpan'); } }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final t = db.get(widget.id), w = context.w; if (t == null) return const Scaffold(); final h = hariTrip(t, db.foto(widget.id), db.tx).where((x) => x.tgl == widget.tgl).firstOrNull, draf = h == null ? '' : drafCerita(h);
    return PopScope(onPopInvokedWithResult: (d, _) { if (d) _simpan(); }, child: Scaffold(appBar: AppBar(title: Text(h == null || h.ke == 0 ? 'Cerita' : 'Cerita hari ke-${h.ke}'), actions: [TextButton(onPressed: () => Navigator.maybePop(context), child: Text('Selesai', style: tebal.copyWith(color: w.aksen, fontSize: 16))), const SizedBox(width: 8)]), body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
      Text(tglHari(widget.tgl), style: judul(28, w.ink)), if (h != null && h.kota.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(gabung(h.kota), style: TextStyle(color: w.redup))), const SizedBox(height: 20),
      Row(children: [for (final e in rasa.entries) Expanded(child: Semantics(selected: r == e.key, child: Tekan(label: e.value.$2, onTap: () { HapticFeedback.selectionClick(); setState(() => r = r == e.key ? 0 : e.key); }, child: Column(children: [AnimatedContainer(duration: const Duration(milliseconds: 180), curve: kurva, width: 52, height: 52, decoration: BoxDecoration(color: r == e.key ? w.tintEmas : w.tint, borderRadius: BorderRadius.circular(16)), child: AnimatedScale(scale: r == e.key ? 1.12 : 1, duration: const Duration(milliseconds: 180), curve: kurva, child: Icon(e.value.$1, size: 28, color: r == e.key ? w.emasTua : w.redup))), const SizedBox(height: 6), ExcludeSemantics(child: FittedBox(fit: BoxFit.scaleDown, child: Text(e.value.$2, style: TextStyle(fontSize: 13, fontWeight: r == e.key ? FontWeight.w600 : null, color: r == e.key ? w.ink : w.redup))))]))))]),
      const SizedBox(height: 20), TextField(controller: teks, minLines: 7, maxLines: 24, autofocus: lama == null, textCapitalization: TextCapitalization.sentences, style: const TextStyle(fontSize: 17, height: 1.55), decoration: const InputDecoration(hintText: 'Apa yang paling berkesan hari ini?', contentPadding: EdgeInsets.all(16)), onChanged: (_) => setState(() {})),
      const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [Cip('Ucapkan', _suara, ikon: Icons.mic_none_rounded), if (draf.isNotEmpty && teks.text.trim().isEmpty) Cip('Isi dari catatan hari ini', () => _tambah(draf), ikon: Icons.auto_stories_outlined)]),
      if (h != null && h.foto.isNotEmpty) ...[const Kepala('Foto hari ini', kecil: true), Mosaik(h.foto, tinggi: 200)] else Padding(padding: const EdgeInsets.only(top: 20), child: Tombol('Tambah foto', () => tambahFoto(context, trip: widget.id), gaya: Gaya.lembut, ikon: Icons.add_photo_alternate_outlined)),
    ]))));
  });
}

/// Beberapa foto dalam satu susunan: satu besar dan sisanya di samping.
class Mosaik extends StatelessWidget {
  const Mosaik(this.f, {super.key, this.tinggi = 188}); final List<Doc> f; final double tinggi;
  @override
  Widget build(BuildContext context) {
    // foto favorit tampil lebih dulu, urutan lainnya tetap menurut waktu
    final L = [for (final x in f) if (x.b('suka')) x, for (final x in f) if (!x.b('suka')) x], n = L.length; if (n == 0) return const SizedBox();
    Widget k(int i, {int lebih = 0}) => Expanded(child: Tekan(label: '${L[i].b('video') ? 'Video' : 'Foto'} ${namaKota(L[i])}', onTap: () => lihat(context, f, f.indexOf(L[i])), child: Stack(fit: StackFit.expand, children: [ColoredBox(color: context.w.tint), Image.file(db.kecil(L[i]), fit: BoxFit.cover, cacheWidth: 700, errorBuilder: (_, _, _) => Icon(Icons.broken_image_outlined, color: context.w.redup)), if (L[i].b('video')) Align(alignment: Alignment.bottomRight, child: Padding(padding: const EdgeInsets.all(6), child: CapVideo(L[i].n('dur')))), if (lebih > 0) ColoredBox(color: const Color(0x992A0713), child: Center(child: Text('+$lebih', style: judul(24, Colors.white))))])));
    const s = SizedBox(width: 4, height: 4);
    return ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(height: tinggi, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (n == 1) k(0) else if (n == 2) ...[k(0), s, k(1)] else ...[Expanded(flex: 3, child: Column(children: [k(0)])), s, Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [k(1), s, k(2, lebih: n - 3)]))],
    ])));
  }
}

/// Garis perjalanan di kiri lini masa, dengan titik di setiap hari.
class _Jalur extends CustomPainter {
  _Jalur(this.w, this.isi, this.kini, this.akhir); final Warna w; final bool isi, kini, akhir;
  @override
  void paint(Canvas c, Size z) {
    const x = 9.0, y = 11.0; final g = Paint()..color = w.garis..strokeWidth = 2..strokeCap = StrokeCap.round;
    if (!akhir) { for (var a = y + 14; a < z.height + 2; a += 8) { c.drawLine(Offset(x, a), Offset(x, a + 3), g..color = w.g ? const Color(0xFF5A4C51) : const Color(0xFFD5C9C6)); } }
    final t = Paint()..color = isi || kini ? w.aksen : w.garis; if (kini) c.drawCircle(const Offset(x, y), 9, Paint()..color = w.aksen.withValues(alpha: .18));
    isi || kini ? c.drawCircle(const Offset(x, y), 5.5, t) : c.drawCircle(const Offset(x, y), 4.5, t..style = PaintingStyle.stroke..strokeWidth = 2..color = w.g ? const Color(0xFF5A4C51) : const Color(0xFFD5C9C6));
  }
  @override
  bool shouldRepaint(_Jalur o) => o.isi != isi || o.kini != kini || o.akhir != akhir || o.w.g != w.g;
}
/// Lini masa liburan: cerita, foto, kegiatan, cuaca, dan pengeluaran per hari.
List<Widget> ceritaTrip(BuildContext c, Doc t) {
  final H = hariTrip(t, db.foto(t.s('id')), db.tx), id = t.s('id'), w = c.w, C = Cuaca.isi(t), belum = t.s('mulai').compareTo(hariIni) > 0; bool isi(HariTrip h) => h.cerita != null || h.foto.isNotEmpty || h.biaya > 0 || h.rencana.isNotEmpty;
  // hari yang belum datang hanya tampil kalau ada rencananya
  final L = [for (final h in H) if (h.tgl.compareTo(hariIni) <= 0 || isi(h)) h];
  if (L.isEmpty) return [const SizedBox(height: 12), Kosong('Ceritanya dimulai saat berangkat', 'Setiap hari tampil di sini bersama foto, kegiatan, dan pengeluarannya. Anda tinggal menambahkan ceritanya.', ikon: Icons.auto_stories_outlined)];
  return [const SizedBox(height: 20), for (final (n, h) in L.indexed) () {
    final x = h.cerita, r = rasa[x?.i('rasa')], cu = C[h.tgl], nanti = h.tgl.compareTo(hariIni) > 0, ket = [if (h.kota.isNotEmpty) gabung(h.kota.length > 3 ? h.kota.sublist(0, 3) : h.kota), if (cu != null) '${kataCuaca(cu.kode)} ${cu.maks.round()}°'].join(', ');
    return Muncul(key: ValueKey(h.tgl), ke: n, CustomPaint(painter: _Jalur(w, isi(h), h.tgl == hariIni, n == L.length - 1), child: Padding(padding: const EdgeInsets.only(left: 32, bottom: 28), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.ke > 0 ? 'Hari ke-${h.ke}${h.tgl == hariIni ? ', hari ini' : ''}' : 'Di luar tanggal liburan', style: tebal.copyWith(fontSize: 14, color: h.tgl == hariIni ? w.aksen : w.redup)), const SizedBox(height: 2), Text(tglHari(h.tgl), style: judul(20, w.ink)), if (ket.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(ket, style: TextStyle(fontSize: 14, color: w.redup)))])), if (r != null) Tooltip(message: r.$2, child: Icon(r.$1, size: 28, color: w.emasTua, semanticLabel: r.$2))]),
      if (x != null && x.s('teks').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Tekan(onTap: () => tulisCerita(c, id, h.tgl), child: Text(x.s('teks'), maxLines: 12, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, height: 1.55)))),
      if (h.foto.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Mosaik(h.foto)),
      if (h.rencana.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Column(children: [for (final r in h.rencana.take(6)) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 52, child: Text(r.s('jam').isEmpty ? 'Bebas' : r.s('jam'), style: tebal.copyWith(fontSize: 14, color: w.biru, fontFeatures: const [FontFeature.tabularFigures()]))), Expanded(child: Text(r.s('teks'), style: const TextStyle(fontSize: 15, height: 1.35)))]))])),
      if (h.biaya > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Pengeluaran ${rp(h.biaya)}', style: TextStyle(fontSize: 14, color: w.redup))),
      if (!nanti && !belum && (x == null || x.s('teks').isEmpty)) Padding(padding: const EdgeInsets.only(top: 12), child: h.tgl == hariIni ? Tombol('Tulis cerita hari ini', () => tulisCerita(c, id, h.tgl), ikon: Icons.edit_outlined) : Cip('Tulis cerita', () => tulisCerita(c, id, h.tgl), ikon: Icons.edit_outlined)),
    ]))));
  }()];
}
