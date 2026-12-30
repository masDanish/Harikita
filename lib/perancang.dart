import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'alat_buku.dart';
import 'atur_benda.dart';
import 'buku_tempel.dart';
import 'gudang.dart';
import 'halaman_buku.dart';
import 'hasil.dart';
import 'hitung.dart';
import 'laci_hias.dart';
import 'meja.dart';
import 'nama_tempat.dart';
import 'pilih_foto.dart';
import 'rancangan.dart';
import 'seni.dart' show seni;
import 'sentuh.dart';
import 'tata.dart';
import 'tema.dart';

Future<void> rancangBuku(BuildContext c, String id, {int hal = 0, String? panel}) async { await seni.muat(); if (c.mounted) await Navigator.push(c, MaterialPageRoute<void>(builder: (_) => Perancang(id, hal: hal, panel: panel))); }

/// Layar merancang buku: setiap bagian halaman bisa dipindah, diputar, diganti, dan dihias sendiri.
class Perancang extends StatefulWidget { const Perancang(this.id, {super.key, this.hal = 0, this.panel}); final String id; final int hal; final String? panel; @override State<Perancang> createState() => PerancangState(); }
class PerancangState extends State<Perancang> with WidgetsBindingObserver {
  late final Rancangan r = Rancangan(bukuUtuh(widget.id)!, mulai: widget.hal); final meja = GlobalKey<MejaState>(); String? panel, _idLama; bool aturFoto = false, ganti = false; Coretan? coret;
  @override
  void initState() { super.initState(); panel = widget.panel; r.addListener(_ikut); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); r..removeListener(_ikut)..dispose(); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state != AppLifecycleState.resumed) unawaited(r.simpan()); }
  void _ikut() { if (!mounted) return; setState(() { if (r.pilih != _idLama) { _idLama = r.pilih; aturFoto = false; ganti = false; if (panel?.startsWith('i:') ?? false) panel = r.pilih == null ? null : panel == 'i:urutan' ? panel : null; if (r.pilih != null && !(panel?.startsWith('i:') ?? true)) { /* laci tetap terbuka supaya bisa menaruh beberapa benda sekaligus */ } } }); }
  void laci(String? p) => setState(() { panel = p; if (p == null) ganti = false; });

  /// Ketukan kedua pada sebuah benda membuka hal yang paling sering diubah.
  void _utama(Doc it) {
    if (it.b('k')) return; switch (it.s('j')) {
      case 'foto' || 'hurufoto' when it.s('f').isEmpty: setState(() { ganti = true; panel = 'foto'; }); case 'foto': setState(() { aturFoto = !aturFoto; panel = null; });
      case 'teks' || 'kata' || 'label' || 'hurufoto' || 'cap' || 'kartu' || 'tiket' || 'nota' || 'daftar' || 'nilai' || 'amplop' || 'lidah' || 'lipat' || 'popup' || 'gosok' || 'kantong' || 'kaset' || 'peta': unawaited(suntingIsi(context, r, it, alat: _alat));
      case 'stiker': laci('i:jenis'); case 'selotip': laci('i:motif'); case 'coret': _alat('coret'); case 'gambar' || 'strip': laci('i:filter'); case 'kertas' || 'bentuk' || 'garis' || 'kalender' || 'angka' || 'tali': laci('i:warna'); default: laci('i:ukuran');
    }
  }
  Future<void> _alat(String id) async {
    final it = r.terpilih; if (id == 'galeri') { await tambahFoto(context, trip: r.trip); return; }
    if (id == 'coret' || id == 'kesan') { final lanjut = id == 'coret' && it != null && it['j'] == 'coret'; setState(() { coret = Coretan(lanjut ? it : null); panel = null; aturFoto = false; }); if (lanjut) r.hapus(it.s('id')); r.pilihkan(null); if (id == 'kesan') pesan('Serahkan HP ke teman. Mereka bisa menulis dan tanda tangan dengan jari.'); return; }
    unawaited(r.simpan()); final dari = it != null && (const {'gunting', 'otomatis'}.contains(id) && const {'foto', 'gambar'}.contains(it['j']) || id == 'kaset' && it['j'] == 'kaset') ? it : null, d = await bukaAlat(context, id, trip: r.trip, tema: r.tema, dari: dari); if (d == null || !mounted) return;
    if (dari != null && id == 'kaset') return r.ubah(dari.s('id'), d); if (dari != null) { r.ubah(dari.s('id'), {...d, 'b': null, 'z': null, 'px': null, 'py': null, 'kt': null, 'w': dari.n('w'), 'h': dari.n('w') * d.n('h') / max(1, d.n('w'))}); return; } r.tambah(d);
  }
  void _selesaiCoret() { final c = coret!, d = c.jadi(); setState(() => coret = null); if (d != null) r.tambah(d, di: Offset(d.n('x').toDouble(), d.n('y').toDouble()), pilihBaru: false); c.dispose(); }
  Future<void> _lihat() async { await r.simpan(); if (mounted) await bacaBuku(context, widget.id, mulai: r.i, kembali: true); }

  Future<void> _menu() async {
    final x = await lembar<String>(context, r.buku.s('nama'), ket: '${ukuranBuku[r.ukuran].nama}, ${jilidBuku[r.buku.i('jilid').clamp(0, 5)].toLowerCase()}, tema ${r.tema.nama}', (c) => [Grup([Baris(ikon: Icons.auto_stories_outlined, judulnya: 'Semua halaman', ket: 'Pindahkan, gandakan, atau hapus', onTap: () => Navigator.pop(c, 'daftar')), Baris(ikon: Icons.note_add_outlined, judulnya: 'Tambah halaman', onTap: () => Navigator.pop(c, 'tambah')), if (Rancangan.papan != null) Baris(ikon: Icons.content_paste_rounded, judulnya: 'Tempel yang tadi disalin', onTap: () => Navigator.pop(c, 'tempel')), Baris(ikon: Icons.aspect_ratio_rounded, judulnya: 'Ukuran dan jilid', onTap: () => Navigator.pop(c, 'ukuran')), Baris(ikon: Icons.drive_file_rename_outline_rounded, judulnya: 'Ganti nama buku', onTap: () => Navigator.pop(c, 'nama')), Baris(ikon: Icons.edit_location_alt_outlined, judulnya: 'Ganti nama tempat', ket: 'Di judul, cap, tiket, kartu, dan peta sekaligus', onTap: () => Navigator.pop(c, 'tempat')), Baris(ikon: Icons.ios_share_rounded, judulnya: 'Simpan atau bagikan', ket: 'PDF, gambar, video, dan lembar stiker', onTap: () => Navigator.pop(c, 'hasil')), Baris(ikon: Icons.help_outline_rounded, judulnya: 'Cara merancang', onTap: () => Navigator.pop(c, 'cara'))])]);
    if (!mounted || x == null) return; switch (x) {
      case 'daftar': await _daftar(); case 'tambah': await _tambah(); case 'tempel': r.tambah({...Rancangan.papan!}); case 'ukuran': await _ukuran(); case 'hasil': await r.simpan(); if (mounted) await hasilBuku(context, widget.id, hal: r.i);
      case 'nama': final o = await isian(context, 'Nama buku', const [F('nama', 'Nama', wajib: true)], nilai: {'nama': r.buku.s('nama')}); if (o != null) r.aturBuku({'nama': o.s('nama')});
      case 'tempat': await gantiTempatBuku(context, r);
      case 'cara': await lembar<void>(context, 'Cara merancang', (c) => [for (final (i, a, b) in const [(Icons.touch_app_outlined, 'Ketuk untuk memilih', 'Ketuk sekali lagi untuk mengubah isinya.'), (Icons.open_with_rounded, 'Satu jari menggeser', 'Garis merah muda muncul saat bendanya pas di tengah atau sejajar.'), (Icons.pinch_outlined, 'Dua jari memutar dan membesarkan', 'Bisa di mana saja di layar setelah bendanya dipilih. Tanpa pilihan, dua jari memperbesar halaman.'), (Icons.layers_outlined, 'Lapisan mengatur depan dan belakang', 'Dari sana benda yang tertutup juga bisa dipilih.'), (Icons.undo_rounded, 'Lima puluh langkah bisa diurungkan', 'Semua perubahan tersimpan sendiri.')]) Padding(padding: const EdgeInsets.only(bottom: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [KotakIkon(i, sisi: 40), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: tebal), Text(b, style: TextStyle(color: c.w.redup, height: 1.4))]))]))]);
    }
  }
  Future<void> _ukuran() => lembar<void>(context, 'Ukuran dan jilid', ket: 'Isi halaman menyesuaikan ukuran baru. Bisa diurungkan.', (c) => [StatefulBuilder(builder: (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Ukuran', style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final (i, u) in ukuranBuku.indexed) Cip(u.nama, () { r.pakaiUkuran(i); meja.currentState?.pasLayar(); set(() {}); }, aktif: r.ukuran == i)]), const SizedBox(height: 20), const Text('Jilid', style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final (i, s) in jilidBuku.indexed) Cip(s, () { r.aturBuku({'jilid': i}); set(() {}); }, aktif: r.buku.i('jilid') == i)])]))]);
  Future<void> _daftar() async { await Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => DaftarHalaman(r, tambah: _tambah))); }
  Future<void> _tambah() async {
    final t = db.docs[r.trip], x = await lembar<String>(context, 'Tambah halaman', ket: 'Ditaruh setelah halaman yang sedang dibuka.', (c) => [Grup([Baris(ikon: Icons.crop_portrait_rounded, judulnya: 'Halaman kosong', ket: 'Dirancang dari nol', onTap: () => Navigator.pop(c, 'kosong')), Baris(ikon: Icons.dashboard_outlined, judulnya: 'Dengan tata letak', ket: 'Diisi foto yang belum dipakai', onTap: () => Navigator.pop(c, 'tata')), if (t != null) Baris(ikon: Icons.today_outlined, judulnya: 'Dari satu hari', ket: 'Foto, cerita, cuaca, dan cap hari itu', onTap: () => Navigator.pop(c, 'hari')), Baris(ikon: Icons.draw_outlined, judulnya: 'Halaman kesan', ket: 'Teman menulis dan tanda tangan dengan jari', onTap: () => Navigator.pop(c, 'kesan'))])]);
    if (x == null || !mounted) return; switch (x) {
      case 'kosong': r.sisipkan([halamanKosong()]); case 'kesan': r.sisipkan([halamanBaru(33, r.tema, r.ukuran, const Bahan(judul: 'Kata mereka'))]); await _alat('kesan');
      case 'tata': final pakai = {for (final h in r.hal) for (final (f, _) in fotoHalaman(h, 1)) f}, F = [for (final f in fotoTrip(r.trip)) if (!pakai.contains(f['id'])) f], b = F.isEmpty || t == null ? const Bahan(judul: 'Judul halaman', tulis: 'Tulis ceritanya di sini') : bahanHari({...t, 'id': r.trip}, F.first.s('waktu').substring(0, 10), F.take(9).toList()); r.sisipkan([halamanBaru(min(F.length, 4) < 2 ? 1 : const [2, 5, 6][min(F.length, 4) - 2], r.tema, r.ukuran, b)]); laci('tata');
      case 'hari': final H = {for (final f in fotoTrip(r.trip)) f.s('waktu').substring(0, 10), for (final c in t!.ld('cerita')) c.s('tgl')}.toList()..sort(); if (H.isEmpty) return pesan('Belum ada foto atau cerita di liburan ini.'); final h = await lembar<String>(context, 'Hari yang mana?', (c) => [Grup([for (final h in H) Baris(ikon: Icons.today_outlined, judulnya: tglHari(h), ket: '${fotoTrip(r.trip).where((f) => f.s('waktu').startsWith(h)).length} foto', onTap: () => Navigator.pop(c, h))])]); if (h != null) r.sisipkan([halamanHari({...t, 'id': r.trip}, h, r.tema, r.ukuran, putar: r.hal.length)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w, it = r.terpilih, c = coret, layar = MediaQuery.sizeOf(context), tinggi = panel == null ? 0.0 : min(panel!.startsWith('i:') ? (panel == 'i:urutan' ? 196.0 : 224.0) : 336.0, layar.height * .44);
    Widget ikon(IconData i, String t, VoidCallback? f, {Color? warna, double l = 40}) => IconButton(onPressed: f, icon: Icon(i, size: 22), color: warna ?? w.ink, disabledColor: w.redup.withValues(alpha: .4), tooltip: t, style: IconButton.styleFrom(minimumSize: Size(l, 48), maximumSize: Size(l, 48), padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap));
    return PopScope(canPop: c == null && panel == null && it == null && !aturFoto, onPopInvokedWithResult: (d, _) { if (d) return; if (c != null) return _selesaiCoret(); if (aturFoto) return setState(() => aturFoto = false); if (panel != null) return laci(null); r.pilihkan(null); }, child: AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: w.g ? Brightness.light : Brightness.dark, statusBarBrightness: w.g ? Brightness.dark : Brightness.light, systemNavigationBarColor: w.bg, systemNavigationBarIconBrightness: w.g ? Brightness.light : Brightness.dark), child: Scaffold(backgroundColor: w.tint, resizeToAvoidBottomInset: false, body: SafeArea(child: Column(children: [
      SizedBox(height: 52, child: Row(children: [const SizedBox(width: 4), ikon(Icons.arrow_back_rounded, 'Kembali', () => c != null ? _selesaiCoret() : Navigator.pop(context)), ikon(Icons.chevron_left_rounded, 'Halaman sebelumnya', r.i > 0 ? () => r.ke(r.i - 1) : null, l: 34), Flexible(flex: 4, child: Tekan(label: 'Halaman ${r.i + 1} dari ${r.hal.length}. Buka daftar halaman', onTap: _daftar, child: Container(height: 36, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 6), child: FittedBox(child: Text(r.i == 0 ? 'Sampul' : '${r.i + 1} dari ${r.hal.length}', style: tebal.copyWith(fontSize: 15, fontFeatures: const [FontFeature.tabularFigures()])))))), ikon(Icons.chevron_right_rounded, 'Halaman berikutnya', r.i < r.hal.length - 1 ? () => r.ke(r.i + 1) : null, l: 34), const Spacer(), ListenableBuilder(listenable: c ?? r, builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [ikon(Icons.undo_rounded, 'Urungkan', c != null ? (c.goresan.isEmpty ? null : c.urung) : r.bisaUrung ? r.urungkan : null), ikon(Icons.redo_rounded, 'Ulangi', c != null ? (c.bisaUlang ? c.ulang : null) : r.bisaUlang ? r.ulangi : null)])), ikon(Icons.play_circle_outline_rounded, 'Lihat bukunya', c == null ? _lihat : null, warna: w.aksen), ikon(Icons.more_vert_rounded, 'Menu buku', c == null ? _menu : null), const SizedBox(width: 4)])),
      Expanded(child: Stack(children: [Positioned.fill(child: TweenAnimationBuilder<double>(key: ValueKey(r.ini['id']), tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: context.tenang ? 0 : 260), curve: kurva, child: Meja(r, key: meja, utama: _utama, halaman: (d) => r.ke(r.i + d), aturFoto: aturFoto, coret: c), builder: (_, v, anak) => Transform.translate(offset: Offset(18 * (1 - v), 0), child: anak))),
        if (aturFoto) Positioned(left: 0, right: 0, bottom: 10, child: Center(child: _Petunjuk('Geser fotonya di dalam bingkai, dua jari untuk membesarkan', tombol: 'Selesai', tekan: () => setState(() => aturFoto = false)))) else if (it == null && c == null && panel == null && r.item.isEmpty) const Positioned(left: 0, right: 0, bottom: 10, child: Center(child: _Petunjuk('Halaman kosong. Pilih isinya dari bilah di bawah.')))])),
      if (c != null) BilahCoret(c, r, selesai: _selesaiCoret) else DecoratedBox(decoration: BoxDecoration(color: w.bg, border: Border(top: BorderSide(color: w.garis))), child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(duration: Duration(milliseconds: context.tenang ? 0 : 240), curve: kurva, width: double.infinity, height: tinggi, clipBehavior: Clip.hardEdge, decoration: const BoxDecoration(), child: panel == null ? null : OverflowBox(alignment: Alignment.topCenter, minHeight: tinggi, maxHeight: tinggi, child: Column(children: [SizedBox(height: 44, child: Row(children: [const SizedBox(width: 20), Expanded(child: Text(_judul(it), maxLines: 1, overflow: TextOverflow.ellipsis, style: judul(20, w.ink))), IconButton(onPressed: () => laci(null), icon: const Icon(Icons.keyboard_arrow_down_rounded), tooltip: 'Tutup', color: w.redup), const SizedBox(width: 8)])), Expanded(child: panel!.startsWith('i:') ? (it == null ? const SizedBox() : PanelBenda(r, it, panel!, key: ValueKey(panel))) : LaciHias(r, panel!, key: ValueKey(panel), tutup: () => laci(null), alat: _alat, gantiFoto: !ganti || it == null ? null : (f) { r.ubah(it.s('id'), {'f': f, 'z': null, 'px': null, 'py': null}); laci(null); }))]))),
        if (it != null) BilahBenda(r, it, panel: panel, buka: laci, aturFoto: (x) => setState(() => aturFoto = x), sedangAtur: aturFoto, alat: _alat, gantiFoto: () => setState(() { ganti = true; panel = 'foto'; }))
        else SizedBox(height: 68, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), children: [for (final (k, i, t) in [('tata', Icons.dashboard_outlined, r.ini.b('sampul') ? 'Sampul' : 'Tata letak'), ('foto', Icons.photo_outlined, 'Foto'), ('stiker', Icons.star_outline_rounded, 'Stiker'), ('teks', Icons.title_rounded, 'Tulisan'), ('selotip', Icons.gesture_rounded, 'Selotip'), ('kertas', Icons.sticky_note_2_outlined, 'Kertas'), ('isi', Icons.approval_outlined, 'Cap dan isi'), ('sentuh', Icons.touch_app_outlined, 'Sentuh'), ('alat', Icons.handyman_outlined, 'Alat'), ('coret', Icons.draw_outlined, 'Coret'), ('latar', Icons.wallpaper_rounded, 'Latar'), ('tema', Icons.palette_outlined, 'Tema'), ('acak', Icons.shuffle_rounded, 'Acak')]) TombolBilah(i, t, () { if (k == 'coret') { unawaited(_alat('coret')); } else if (k == 'acak') { HapticFeedback.mediumImpact(); r.gantiHal(acakHalaman(r.ini, r.tema, r.ukuran)); } else { setState(() { ganti = false; panel = panel == k ? null : k; }); } }, aktif: panel == k)])),
      ])),
    ])))));
  }
  String _judul(Doc? it) => switch (panel) { 'tata' => r.ini.b('sampul') ? 'Sampul' : 'Tata letak', 'foto' => ganti ? 'Ganti foto' : 'Foto', 'stiker' => 'Stiker', 'teks' => 'Tulisan', 'selotip' => 'Selotip dan penempel', 'kertas' => 'Kertas dan bentuk', 'isi' => 'Cap dan isi otomatis', 'sentuh' => 'Bisa disentuh', 'alat' => 'Alat', 'latar' => 'Latar', 'tema' => 'Tema buku', 'i:warna' => 'Warna', 'i:bingkai' => 'Bingkai', 'i:filter' => 'Warna foto', 'i:huruf' => 'Huruf', 'i:gaya' => 'Gaya tulisan', 'i:motif' => 'Motif selotip', 'i:jenis' => 'Ganti jenis', 'i:ukuran' => 'Ukuran dan putaran', 'i:urutan' => 'Lapisan', _ => '' };
}
class _Petunjuk extends StatelessWidget {
  const _Petunjuk(this.t, {this.tombol, this.tekan}); final String t; final String? tombol; final VoidCallback? tekan;
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.symmetric(horizontal: 20), padding: EdgeInsets.only(left: 16, right: tombol == null ? 16 : 4, top: tombol == null ? 10 : 2, bottom: tombol == null ? 10 : 2), decoration: BoxDecoration(color: const Color(0xEB231519), borderRadius: BorderRadius.circular(14)), child: Row(mainAxisSize: MainAxisSize.min, children: [Flexible(child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.35))), if (tombol != null) TextButton(onPressed: tekan, child: Text(tombol!, style: tebal.copyWith(color: emas)))]));
}
/// Alat gambar: delapan pena, warna, dan tebalnya.
class BilahCoret extends StatelessWidget {
  const BilahCoret(this.c, this.r, {super.key, required this.selesai}); final Coretan c; final Rancangan r; final VoidCallback selesai;
  static const _ikon = {'pena': Icons.edit_outlined, 'spidol': Icons.brush_outlined, 'stabilo': Icons.border_color_outlined, 'krayon': Icons.create_outlined, 'air': Icons.water_drop_outlined, 'putih': Icons.drive_file_rename_outline_rounded, 'glitter': Icons.auto_awesome_outlined, 'panah': Icons.north_east_rounded};
  @override
  Widget build(BuildContext context) { final w = context.w; return ListenableBuilder(listenable: c, builder: (context, _) => DecoratedBox(decoration: BoxDecoration(color: w.bg, border: Border(top: BorderSide(color: w.garis))), child: Column(mainAxisSize: MainAxisSize.min, children: [
    SizedBox(height: 64, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), children: [for (final e in alatCoret.entries) TombolBilah(_ikon[e.key]!, e.value, () => c.atur(() { c.alat = e.key; c.penghapus = false; if (e.key == 'putih') c.warna = '#ffffff'; if (e.key == 'stabilo' && !c.warna.startsWith('#')) c.warna = '#f5b93a'; }), aktif: !c.penghapus && c.alat == e.key), TombolBilah(Icons.cleaning_services_outlined, 'Hapus', () => c.atur(() => c.penghapus = true), aktif: c.penghapus)])),
    SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), children: [for (final k in ['i', 'a', 'b', 'd', ...warnaSiap]) Semantics(button: true, selected: c.warna == k, label: 'Warna pena', child: Tekan(onTap: () => c.atur(() => c.warna = k), child: Container(width: 32, height: 32, margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2), decoration: BoxDecoration(shape: BoxShape.circle, color: r.tema.warna(k), border: Border.all(color: c.warna == k ? w.aksen : w.garis, width: c.warna == k ? 3 : 1)))))])),
    Padding(padding: const EdgeInsets.fromLTRB(20, 0, 12, 8), child: Row(children: [Text('Tebal', style: tebal.copyWith(color: w.redup, fontSize: 14)), Expanded(child: Slider(value: c.kali, min: .5, max: 3, activeColor: w.utama, onChanged: (x) => c.atur(() => c.kali = x))), Tombol('Selesai', selesai)])),
  ]))); }
}

/// Semua halaman buku. Tahan lalu geser untuk memindahkan.
class DaftarHalaman extends StatelessWidget {
  const DaftarHalaman(this.r, {super.key, required this.tambah}); final Rancangan r; final Future<void> Function() tambah;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Semua halaman')), floatingActionButton: FloatingActionButton.extended(backgroundColor: context.w.utama, foregroundColor: Colors.white, elevation: 2, onPressed: () async { Navigator.pop(context); await tambah(); }, icon: const Icon(Icons.note_add_outlined), label: const Text('Tambah halaman', style: tebal)), body: ListenableBuilder(listenable: r, builder: (context, _) { final w = context.w; return ReorderableListView.builder(padding: const EdgeInsets.fromLTRB(20, 4, 20, 100), buildDefaultDragHandles: false, itemCount: r.hal.length, onReorderItem: (a, b) { HapticFeedback.mediumImpact(); r.pindahHal(a, max(1, b)); }, itemBuilder: (context, i) { final h = r.hal[i], judulnya = isiHal(h).where((x) => x['pr'] == 'judul').firstOrNull?.s('t') ?? ''; return Material(key: ValueKey(h['id']), type: MaterialType.transparency, child: InkWell(onTap: () { r.ke(i); Navigator.pop(context); }, borderRadius: BorderRadius.circular(16), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
    Container(width: 72, foregroundDecoration: BoxDecoration(border: Border.all(color: i == r.i ? w.aksen : w.garis, width: i == r.i ? 2 : 1)), child: HalamanMini(h, r.tema, r.h, cariTema: temaBuku)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(i == 0 ? 'Sampul' : 'Halaman ${i + 1}', style: tebal.copyWith(fontSize: 16)), Text(judulnya.isNotEmpty ? judulnya : h['tl'] is num && h.i('tl') >= 0 && h.i('tl') < tataLetak.length ? tataLetak[h.i('tl')].nama : 'Rancangan sendiri', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: w.redup))])),
    if (i > 0) PopupMenuButton<String>(tooltip: 'Pilihan halaman', icon: Icon(Icons.more_vert_rounded, color: w.redup), onSelected: (x) { if (x == 'ganda') r.gandakanHal(i); if (x == 'hapus') { r.hapusHal(i); pesan('Halaman dihapus', urung: r.urungkan); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'ganda', child: Text('Gandakan')), PopupMenuItem(value: 'hapus', child: Text('Hapus'))]), if (i > 0) ReorderableDragStartListener(index: i, child: Semantics(label: 'Geser halaman ${i + 1}', child: Padding(padding: const EdgeInsets.all(10), child: Icon(Icons.drag_handle_rounded, color: w.redup))))])))); }); }));
}
