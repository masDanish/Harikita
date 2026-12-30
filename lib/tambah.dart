import 'package:material_ui/material_ui.dart';

import 'bahasa.dart';
import 'cerita.dart';
import 'dokumen.dart';
import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impian.dart';
import 'jadwal.dart';
import 'liburan.dart';
import 'photobooth.dart';
import 'pilih_foto.dart';
import 'rak_buku.dart';
import 'suara.dart';
import 'tema.dart';
import 'uang.dart';

/// Satu lembar untuk menambah apa saja, dibuka dari tombol +. [i] halaman yang sedang terbuka; kelompoknya tampil lebih dulu.
Future<void> tambahApa(BuildContext c, {int i = 0}) async {
  final x = await showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (_) => _Tambah(i)); if (x == null || !c.mounted) return;
  if (x.startsWith('>')) return dariUcapan(c, [x.substring(1)], ketik: true);
  switch (x) {
    case 'keluar' || 'masuk': return catat(c, awal: {'tipe': x}); case 'struk': return struk(c); case 'pindah': return pindahDana(c); case 'asing': return catat(c, awal: const {'tipe': 'keluar'}, asing: true); case 'suara': return i == 3 ? ucapkanJadwal(c) : ucapkan(c);
    case 'foto': return tambahFoto(c); case 'booth': await bukaPhotobooth(c, trip: tripCerita?.s('id') ?? ''); case 'buku': return bukuBaru(c); case 'cerita': final t = tripCerita; if (t != null) tulisCerita(c, t.s('id')); case 'trip': await ubahTrip(c); case 'impian': return ubahImpian(c);
    case 'acara': return isiAcara(c); case 'tugas': return isiTugas(c); case 'dok': return isiDok(c);
  }
}
/// Liburan yang ceritanya paling mungkin ditulis sekarang: yang sedang berjalan, atau yang selesai paling lama dua minggu lalu.
Doc? get tripCerita => ([for (final t in db.all('trip')) if (t.s('mulai').compareTo(hariIni) <= 0 && hariKe(t.s('akhir')) >= -14) t]..sort((a, b) => b.s('akhir').compareTo(a.s('akhir')))).firstOrNull;

typedef _Isi = ({String k, String t, IconData i});
class _Tambah extends StatefulWidget { const _Tambah(this.i); final int i; @override State<_Tambah> createState() => _TambahState(); }
class _TambahState extends State<_Tambah> {
  final teks = TextEditingController();
  @override
  void dispose() { teks.dispose(); super.dispose(); }
  /// Yang akan dibuat dari tulisan di kolom, supaya terlihat sebelum dikirim.
  ({IconData ikon, String kata})? _baca(String s) {
    if (s.trim().length < 3) return null; final u = bacaUcapan(s, hariIni, dompet: namaKeDompet());
    if (u.length > 1) return (ikon: Icons.receipt_long_outlined, kata: '${u.length} catatan uang'); if (u.length == 1) { final x = u.first; return (ikon: x.tipe == 'masuk' ? Icons.south_rounded : Icons.north_rounded, kata: '${x.tipe == 'masuk' ? 'Pemasukan' : 'Pengeluaran'} ${rp(x.jml)}${x.tgl == hariIni ? '' : ', ${judulHari(x.tgl).toLowerCase()}'}'); }
    if (adaJadwal(s)) { final j = bacaJadwal(s, hariIni); return (ikon: Icons.event_outlined, kata: 'Acara ${judulHari(j.tgl).toLowerCase()}${j.jam.isEmpty ? '' : ' pukul ${j.jam}'}'); } return (ikon: Icons.check_circle_outline, kata: 'Tugas tanpa tanggal');
  }
  void _kirim() { final x = teks.text.trim(); if (x.isNotEmpty) Navigator.pop(context, '>$x'); }
  @override
  Widget build(BuildContext context) {
    final w = context.w, b = _baca(teks.text), G = <(int, String, Warnanya, List<_Isi>)>[
      (1, 'Uang', Warnanya.merah, [(k: 'keluar', t: 'Uang keluar', i: Icons.north_rounded), (k: 'masuk', t: 'Uang masuk', i: Icons.south_rounded), (k: 'struk', t: 'Foto struk', i: Icons.receipt_long_outlined), if (semuaDompet.length > 1) (k: 'pindah', t: 'Pindah dana', i: Icons.swap_horiz_rounded), (k: 'asing', t: 'Mata uang asing', i: Icons.currency_exchange_rounded)]),
      (2, 'Liburan', Warnanya.emas, [(k: 'foto', t: 'Foto', i: Icons.add_photo_alternate_outlined), (k: 'booth', t: 'Photo\u200Bbooth', i: Icons.camera_front_outlined), if (tripCerita != null) (k: 'cerita', t: 'Cerita hari ini', i: Icons.auto_stories_outlined), if (db.all('trip').isNotEmpty) (k: 'buku', t: 'Buku baru', i: Icons.menu_book_outlined), (k: 'trip', t: 'Liburan baru', i: Icons.luggage_outlined), (k: 'impian', t: 'Tujuan impian', i: Icons.favorite_border_rounded)]),
      (3, 'Jadwal', Warnanya.biru, [(k: 'acara', t: 'Acara', i: Icons.event_outlined), (k: 'tugas', t: 'Tugas', i: Icons.check_circle_outline), (k: 'dok', t: 'Dokumen', i: Icons.folder_special_outlined)]),
    ]; final urut = [...G.where((g) => g.$1 == widget.i), ...G.where((g) => g.$1 != widget.i)];
    Widget kotak(_Isi x, Warnanya warna) => Tekan(onTap: () => Navigator.pop(context, x.k), child: Column(children: [KotakIkon(x.i, warna: warna, sisi: 52), const SizedBox(height: 8), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Text(x.t, textAlign: TextAlign.center, maxLines: 3, style: TextStyle(fontSize: 13, height: 1.25, color: w.ink))))]));
    return SafeArea(child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(controller: teks, textCapitalization: TextCapitalization.sentences, textInputAction: TextInputAction.done, onSubmitted: (_) => _kirim(), onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: widget.i == 3 ? 'Rapat besok jam 2 siang' : 'Makan siang 25 ribu', suffixIcon: teks.text.trim().isEmpty ? IconButton(tooltip: 'Ucapkan', onPressed: () => Navigator.pop(context, 'suara'), icon: Icon(Icons.mic_none_rounded, color: w.aksen)) : IconButton(tooltip: 'Lanjut', onPressed: _kirim, icon: Icon(Icons.arrow_circle_up_rounded, color: w.aksen)))),
      () { final hasil = b == null ? const SizedBox(width: double.infinity) : Padding(padding: const EdgeInsets.only(top: 10), child: InkWell(onTap: _kirim, borderRadius: BorderRadius.circular(12), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: w.lembut, borderRadius: BorderRadius.circular(12)), child: Row(children: [Icon(b.ikon, size: 20, color: w.aksen), const SizedBox(width: 10), Expanded(child: Text(b.kata, style: tebal.copyWith(color: w.aksen))), Icon(Icons.chevron_right_rounded, color: w.aksen)])))); return context.tenang ? hasil : AnimatedSize(duration: const Duration(milliseconds: 180), curve: kurva, alignment: Alignment.topCenter, child: hasil); }(),
      for (final g in urut) ...[Padding(padding: const EdgeInsets.only(top: 24, bottom: 12), child: Text(g.$2, style: tebal.copyWith(fontSize: 14, color: w.redup))), LayoutBuilder(builder: (_, b) => Wrap(runSpacing: 16, children: [for (final x in g.$4) SizedBox(width: (b.maxWidth / (MediaQuery.textScalerOf(context).scale(13) > 14 ? 4 : 5)).floorToDouble(), child: kotak(x, g.$3))]))],
    ])));
  }
}
