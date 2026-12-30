import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'tema.dart';
import 'video.dart' show lama;

/// Menu sumber foto lalu impor. trip kosong = dicocokkan otomatis dengan tanggal liburan.
Future<void> tambahFoto(BuildContext c, {String trip = ''}) async {
  if (impor.jalan) return pesan('Tunggu, foto sebelumnya masih diproses.');
  final x = await showModalBottomSheet<String>(context: c, showDragHandle: true, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Tambah foto atau video', style: judul(26, c.w.ink)), const SizedBox(height: 8), Baris(ikon: Icons.photo_library_outlined, judulnya: 'Pilih dari galeri', ket: 'Foto dan video tanpa batas jumlah, lokasi terbaca otomatis', onTap: () => Navigator.pop(c, 'galeri')), Baris(ikon: Icons.photo_camera_outlined, judulnya: 'Ambil foto sekarang', onTap: () => Navigator.pop(c, 'kamera')), Baris(ikon: Icons.videocam_outlined, judulnya: 'Rekam video sekarang', onTap: () => Navigator.pop(c, 'rekam'))]))));
  if (x == null || !c.mounted) return;
  if (x == 'kamera' || x == 'rekam') { try { final f = x == 'rekam' ? await ImagePicker().pickVideo(source: ImageSource.camera) : await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2560, maxHeight: 2560, imageQuality: 88); if (f != null) await impor.berkas([f.path], trip: trip, kamera: true); } on PlatformException { pesan('Kamera tidak bisa dibuka. Periksa izin kamera di pengaturan HP.'); } return; }
  final izin = await PhotoManager.requestPermissionExtend(requestOption: const PermissionRequestOption(androidPermission: AndroidPermission(type: RequestType.common, mediaLocation: true)));
  if (!c.mounted) return;
  if (!izin.hasAccess) {
    final m = await showDialog<int>(context: c, builder: (c) => AlertDialog(title: Text('Izin galeri dibutuhkan', style: judul(22, c.w.ink)), content: const Text('Izinkan akses foto supaya bisa memilih ratusan foto sekaligus dan membaca lokasinya. Tanpa izin, Anda tetap bisa memakai pemilih foto bawaan HP, tetapi lokasinya tidak ikut terbaca.'), actions: [TextButton(onPressed: () => Navigator.pop(c, 1), child: Text('Pemilih bawaan', style: TextStyle(color: c.w.ink))), TextButton(onPressed: () => Navigator.pop(c, 2), child: Text('Buka pengaturan', style: TextStyle(color: c.w.aksen)))]));
    if (m == 2) await PhotoManager.openSetting();
    if (m == 1) { final f = await ImagePicker().pickMultiImage(); if (f.isNotEmpty) await impor.berkas([for (final a in f) a.path], trip: trip); }
    return;
  }
  final h = await Navigator.push(c, MaterialPageRoute<(List<AssetEntity>, bool)>(fullscreenDialog: true, builder: (_) => PilihFoto(trip: db.docs[trip], terbatas: izin == PermissionState.limited)));
  if (h != null && h.$1.isNotEmpty) await impor.galeri(h.$1, trip: trip, asli: h.$2);
}

class PilihFoto extends StatefulWidget { const PilihFoto({super.key, this.trip, this.terbatas = false}); final Doc? trip; final bool terbatas; @override State<PilihFoto> createState() => _PilihFotoState(); }
class _PilihFotoState extends State<PilihFoto> {
  static const hal = 120;
  List<AssetPathEntity> album = []; AssetPathEntity? kini, saatLibur; int n = 0, nLibur = 0; bool muat = true, asli = false, sibuk = false; int? terakhir;
  final pilih = <String, AssetEntity>{}, _hal = <int, List<AssetEntity>>{}, _minta = <int>{}, _kecil = <String, Future<Uint8List?>>{};
  @override
  void initState() { super.initState(); asli = db.setelan.b('asli'); _awal(); }
  Future<void> _awal() async {
    const urut = [OrderOption()];
    final a = await PhotoManager.getAssetPathList(type: RequestType.common, filterOption: FilterOptionGroup(orders: urut)); final t = widget.trip;
    if (t != null) { final x = await PhotoManager.getAssetPathList(type: RequestType.common, onlyAll: true, filterOption: FilterOptionGroup(orders: urut, createTimeCond: DateTimeCond(min: tg(t.s('mulai')), max: tg(t.s('akhir')).add(const Duration(hours: 23, minutes: 59, seconds: 59))))); if (x.isNotEmpty) { saatLibur = x.first; nLibur = await x.first.assetCountAsync; } }
    album = a; if (!mounted) return; if (a.isEmpty) return setState(() => muat = false); await _buka(nLibur > 0 ? saatLibur! : a.first);
  }
  Future<void> _buka(AssetPathEntity a) async { setState(() { muat = true; kini = a; }); final c = await a.assetCountAsync; if (!mounted || !identical(kini, a)) return; setState(() { n = c; _hal.clear(); _minta.clear(); terakhir = null; muat = false; }); }
  AssetEntity? _aset(int i) { final h = i ~/ hal, x = _hal[h]; if (x != null) return i % hal < x.length ? x[i % hal] : null; if (_minta.add(h)) { final a = kini!; a.getAssetListRange(start: h * hal, end: (h + 1) * hal).then((l) { if (mounted && identical(kini, a)) setState(() => _hal[h] = l); }); } return null; }
  Future<Uint8List?> _gambar(AssetEntity a) { if (_kecil.length > 600) { for (final k in _kecil.keys.take(200).toList()) { _kecil.remove(k); } } return _kecil[a.id] ??= a.thumbnailDataWithSize(const ThumbnailSize.square(220), quality: 80); }
  Future<List<AssetEntity>> _rentang(int a, int b) async { final r = <AssetEntity>[]; for (var i = a; i < b; i += 500) { r.addAll(await kini!.getAssetListRange(start: i, end: i + 500 < b ? i + 500 : b)); } return r; }
  Future<void> _semua() async {
    if (sibuk) return; setState(() => sibuk = true); final s = await _rentang(0, n); if (!mounted) return;
    setState(() { sibuk = false; if (s.every((a) => pilih.containsKey(a.id))) { for (final a in s) { pilih.remove(a.id); } } else { for (final a in s) { pilih[a.id] = a; } } }); HapticFeedback.mediumImpact();
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, libur = kini != null && identical(kini, saatLibur);
    return Scaffold(
      appBar: AppBar(leading: IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)), title: Text(pilih.isEmpty ? 'Pilih foto dan video' : '${ribuan(pilih.length)} dipilih'), actions: [if (n > 0) TextButton(onPressed: _semua, child: Text(sibuk ? 'Memilih…' : pilih.length >= n ? 'Batal semua' : 'Pilih semua', style: tebal.copyWith(color: w.aksen))), const SizedBox(width: 8)]),
      body: Column(children: [
        SizedBox(height: 54, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(14, 4, 14, 8), children: [if (nLibur > 0) Padding(padding: const EdgeInsets.only(right: 8), child: Cip('Tanggal liburan (${ribuan(nLibur)})', () => _buka(saatLibur!), aktif: libur, ikon: Icons.auto_awesome)), for (final a in album) Padding(padding: const EdgeInsets.only(right: 8), child: Cip(a.isAll ? 'Semua foto' : a.name, () => _buka(a), aktif: identical(a, kini)))])),
        if (widget.terbatas) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [const Expanded(child: Text('Hanya sebagian foto yang diizinkan.', style: TextStyle(fontSize: 14))), TextButton(onPressed: () async { await PhotoManager.presentLimited(); await _awal(); }, child: Text('Tambah izin', style: TextStyle(color: w.aksen)))])),
        Expanded(child: muat ? const Center(child: CircularProgressIndicator()) : n == 0 ? Center(child: Text('Tidak ada foto di sini.', style: TextStyle(color: w.redup))) : GridView.builder(padding: const EdgeInsets.all(3), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 125, mainAxisSpacing: 3, crossAxisSpacing: 3), itemCount: n, itemBuilder: (_, i) {
          final a = _aset(i); if (a == null) return ColoredBox(color: w.tint); final p = pilih.containsKey(a.id);
          return Semantics(button: true, selected: p, label: '${a.type == AssetType.video ? 'Video' : 'Foto'} ${tglP(ymd(a.createDateTime))}', child: GestureDetector(
            onTap: () => setState(() { p ? pilih.remove(a.id) : pilih[a.id] = a; terakhir = i; }),
            onLongPress: () async { final t = terakhir ?? i, x = await _rentang(t < i ? t : i, (t < i ? i : t) + 1); HapticFeedback.mediumImpact(); if (mounted) setState(() { for (final b in x) { pilih[b.id] = b; } terakhir = i; }); },
            child: Stack(fit: StackFit.expand, children: [ColoredBox(color: w.tint), AnimatedPadding(duration: const Duration(milliseconds: 140), padding: EdgeInsets.all(p ? 9 : 0), child: ClipRRect(borderRadius: BorderRadius.circular(p ? 10 : 0), child: FutureBuilder(future: _gambar(a), builder: (_, s) => s.data == null ? const SizedBox.expand() : Image.memory(s.data!, fit: BoxFit.cover, gaplessPlayback: true, width: double.infinity, height: double.infinity)))), if (a.type == AssetType.video) Positioned(left: 6, bottom: 5, child: CapVideo(a.duration * 1000)), Positioned(right: 5, top: 5, child: AnimatedContainer(duration: const Duration(milliseconds: 140), width: 24, height: 24, decoration: BoxDecoration(shape: BoxShape.circle, color: p ? merah : Colors.black26, border: Border.all(color: Colors.white, width: 2)), child: p ? const Icon(Icons.check, size: 15, color: Colors.white) : null))])));
        })),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 12), child: Column(children: [
          SwitchListTile(contentPadding: EdgeInsets.zero, value: asli, activeThumbColor: Colors.white, activeTrackColor: merah, title: const Text('Simpan ukuran asli', style: TextStyle(fontSize: 15)), subtitle: Text(asli ? 'Memori HP lebih cepat penuh' : 'Foto diperkecil sekitar 1 MB. Video selalu utuh', style: TextStyle(fontSize: 13, color: w.redup)), onChanged: (x) { setState(() => asli = x); db.setel({'asli': x}); }),
          Tombol(pilih.isEmpty ? 'Tekan foto, atau tahan untuk memilih deretan' : 'Simpan ${ribuan(pilih.length)} pilihan', pilih.isEmpty ? null : () => Navigator.pop(context, (pilih.values.toList(), asli)), penuh: true)]))),
      ]));
  }
}

/// Tanda video dengan lama putarnya.
class CapVideo extends StatelessWidget { const CapVideo(this.ms, {super.key}); final num ms; @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.fromLTRB(3, 1, 7, 1), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(9)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white), Text(lama(ms), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))])); }
