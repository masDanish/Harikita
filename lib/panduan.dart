import 'package:material_ui/material_ui.dart';

import 'atur_beranda.dart';
import 'dompet.dart' show tambahDompet;
import 'gudang.dart';
import 'jadwal.dart' show bukaKalender;
import 'laci_hias.dart' show GambarSeni;
import 'liburan.dart' show ubahTrip;
import 'tema.dart';

Future<void> bukaPanduan(BuildContext c) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const Panduan()));
/// Empat langkah saat Harikita pertama dibuka. Bisa dilewati, dan dibuka lagi dari Pengaturan.
class Panduan extends StatefulWidget { const Panduan({super.key}); @override State<Panduan> createState() => _PanduanState(); }
class _PanduanState extends State<Panduan> {
  static const _isi = [
    ('kota', 'Catat uang lewat tombol tambah', 'Ketik kalimat biasa seperti "makan siang 25 ribu", foto struknya, atau ucapkan. Jumlah dan kategorinya terisi sendiri.'),
    ('pantai', 'Simpan foto per liburan', 'Buat liburan, lalu masukkan fotonya. Tempat, peta, paspor, dan buku kenangannya disusun dari foto itu.'),
    ('kereta', 'Lihat jadwal di satu tempat', 'Acara, tugas, tagihan, dan rencana liburan tampil bersama. Google Calendar di HP ini bisa ikut ditampilkan.'),
    ('jendela', 'Pilih isi beranda', 'Tampilkan yang paling sering Anda butuhkan. Semuanya bisa diubah lagi lewat Atur beranda.'),
  ];
  final hal = PageController(); int i = 0; String susunan = '';
  @override
  void dispose() { hal.dispose(); super.dispose(); }
  void _ke(int n) { if (context.tenang) { hal.jumpToPage(n); } else { hal.animateToPage(n, duration: const Duration(milliseconds: 280), curve: kurva); } }
  Widget _aksi(BuildContext c, int n) => ListenableBuilder(listenable: db, builder: (c, _) => switch (n) {
    0 => db.all('dompet').isEmpty ? Tombol('Isi saldo pertama', () => tambahDompet(c), gaya: Gaya.lembut, ikon: Icons.account_balance_wallet_outlined) : _sudah(c, '${db.all('dompet').length} dompet tersimpan'),
    1 => db.all('trip').isEmpty ? Tombol('Buat liburan', () => ubahTrip(c), gaya: Gaya.lembut, ikon: Icons.luggage_outlined) : _sudah(c, '${db.all('trip').last['nama']} tersimpan'),
    2 => Tombol('Hubungkan kalender', () => bukaKalender(c), gaya: Gaya.lembut, ikon: Icons.calendar_month_outlined),
    _ => Wrap(spacing: 8, runSpacing: 8, children: [for (final s in susunanBeranda.keys) Cip(s, () { pakaiSusunan(s); setState(() => susunan = s); }, aktif: susunan == s)]) });
  Widget _sudah(BuildContext c, String s) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check_circle_rounded, color: c.w.biru), const SizedBox(width: 8), Flexible(child: Text(s, style: tebal))]);
  @override
  Widget build(BuildContext context) {
    final w = context.w, akhir = i == _isi.length - 1;
    return Scaffold(backgroundColor: w.bg, body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 4, 8, 0), child: Row(children: [Expanded(child: Text('Langkah ${i + 1} dari ${_isi.length}', style: TextStyle(color: w.redup))), SizedBox(height: 48, child: akhir ? null : TextButton(onPressed: () => Navigator.pop(context), child: Text('Lewati', style: tebal.copyWith(color: w.aksen))))])),
      Expanded(child: PageView.builder(controller: hal, itemCount: _isi.length, onPageChanged: (x) => setState(() => i = x), itemBuilder: (c, n) { final (g, j, t) = _isi[n]; return LayoutBuilder(builder: (c, b) => SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(24), child: SizedBox(width: double.infinity, height: (b.maxHeight * .46).clamp(160.0, 360.0), child: _Adegan(g))), const SizedBox(height: 24), Text(j, style: judul(28, w.ink)), const SizedBox(height: 8), Text(t, style: TextStyle(fontSize: 16, height: 1.45, color: w.redup)), const SizedBox(height: 20), _aksi(c, n)]))); })),
      Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Row(children: [
        Expanded(child: ExcludeSemantics(child: Row(children: [for (var n = 0; n < _isi.length; n++) AnimatedContainer(duration: Duration(milliseconds: context.tenang ? 0 : 200), curve: kurva, width: n == i ? 24 : 8, height: 8, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: n == i ? w.utama : w.garis, borderRadius: BorderRadius.circular(4)))]))),
        Tombol(akhir ? 'Mulai' : 'Lanjut', () => akhir ? Navigator.pop(context) : _ke(i + 1))])),
    ])));
  }
}
/// Gambar pemandangan yang memenuhi kotaknya.
class _Adegan extends StatelessWidget { const _Adegan(this.nama); final String nama;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, b) => FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox.square(dimension: b.maxWidth, child: GambarSeni('adegan', nama, isi: 1)))); }
