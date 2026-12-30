import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dompet.dart' show pindahDana, semuaDompet;
import 'gudang.dart';
import 'hitung.dart';
import 'jadwal.dart';
import 'photobooth.dart' show bukaPhotobooth;
import 'pilih_foto.dart';
import 'rak_buku.dart' show bukaRak, pilihKamera;
import 'suara.dart' show ucapkan;
import 'tambah.dart' show tripCerita;
import 'tema.dart';
import 'uang.dart' show catat, struk;

/// Bagian beranda yang bisa diurutkan dan disembunyikan. Peringatan cadangan dan transaksi yang menunggu diperiksa tidak ada di sini, karena selalu tampil.
const bagianBeranda = <String, (IconData, Warnanya, String, String)>{
  'pintas': (Icons.apps_rounded, Warnanya.netral, 'Tombol cepat', 'Paling banyak empat, pilih di atas'),
  'liburan': (Icons.luggage_outlined, Warnanya.emas, 'Liburan', 'Yang sedang jalan atau paling dekat'),
  'hariini': (Icons.today_outlined, Warnanya.biru, 'Jadwal hari ini', 'Acara dan tugas, juga untuk besok'),
  'dompet': (Icons.account_balance_wallet_outlined, Warnanya.biru, 'Dompet', 'Saldo rekening dan e-wallet'),
  'kenangan': (Icons.photo_library_outlined, Warnanya.emas, 'Hari ini, dulu', 'Foto pada tanggal yang sama'),
  'pekan': (Icons.bar_chart_rounded, Warnanya.merah, 'Uang pekan ini', 'Pengeluaran sejak Senin'),
  'ringkasan': (Icons.insights_outlined, Warnanya.biru, 'Ringkasan bulanan', 'Hanya pada minggu pertama'),
  'batas': (Icons.speed_outlined, Warnanya.merah, 'Batas belanja', 'Hanya yang hampir habis'),
  'tempo': (Icons.event_outlined, Warnanya.merah, 'Segera jatuh tempo', 'Tagihan, langganan, dan dokumen'),
  'tabungan': (Icons.savings_outlined, Warnanya.biru, 'Tabungan', 'Tiga target yang belum tercapai'),
  'tx': (Icons.receipt_long_outlined, Warnanya.merah, 'Transaksi terakhir', 'Lima catatan terbaru'),
};
/// Susunan siap pakai: bagian yang tampil dari atas ke bawah, tombol cepatnya, dan isi kepala halamannya.
const susunanBeranda = <String, ({List<String> tampil, List<String> pintas, String kepala})>{
  'Ringkas': (tampil: ['pintas', 'liburan', 'hariini', 'tempo'], pintas: ['keluar', 'masuk', 'struk', 'foto'], kepala: 'uang'),
  'Uang': (tampil: ['pintas', 'dompet', 'pekan', 'tempo', 'batas', 'tabungan', 'tx', 'ringkasan'], pintas: ['keluar', 'masuk', 'struk', 'ucapkan'], kepala: 'uang'),
  'Liburan': (tampil: ['pintas', 'liburan', 'kenangan', 'hariini'], pintas: ['foto', 'booth', 'kamera', 'buku'], kepala: 'liburan'),
  'Jadwal': (tampil: ['pintas', 'hariini', 'tempo', 'liburan'], pintas: ['acara', 'tugas', 'keluar', 'foto'], kepala: 'uang'),
};
const _pintasAwal = ['keluar', 'masuk', 'struk', 'ucapkan'], _matiAwal = {'pekan'};

Doc get _isi => db.setelan.m('beranda');
/// Sudah pernah diatur sendiri. Selama belum, liburan yang dekat naik sendiri ke atas.
bool get berandaDiatur => _isi.l<String>('urut').isNotEmpty;
/// Urutan semua bagian. Bagian baru dari versi berikutnya masuk di belakang.
List<String> urutBeranda({bool dekat = false}) {
  final u = [for (final x in _isi.l<String>('urut')) if (bagianBeranda.containsKey(x)) x]; if (u.isNotEmpty) return [...u, for (final x in bagianBeranda.keys) if (!u.contains(x)) x];
  return dekat ? [...bagianBeranda.keys] : [for (final x in bagianBeranda.keys) if (x != 'liburan') x, 'liburan'];
}
Set<String> get matiBeranda => _isi['mati'] is List ? _isi.l<String>('mati').toSet() : _matiAwal;
List<String> get pintasBeranda { final p = [for (final x in _isi.l<String>('pintas')) if (_nama.containsKey(x)) x]; return p.isEmpty ? _pintasAwal : p.take(4).toList(); }
bool get kepalaLiburan => _isi['kepala'] == 'liburan';
Future<void> _simpan(Doc x) => db.setel({'beranda': {..._isi, ...x}});
/// Memakai salah satu [susunanBeranda].
Future<void> pakaiSusunan(String nama) { final s = susunanBeranda[nama]!; return _simpan({'urut': [...s.tampil, for (final x in bagianBeranda.keys) if (!s.tampil.contains(x)) x], 'mati': [for (final x in bagianBeranda.keys) if (!s.tampil.contains(x)) x], 'pintas': s.pintas, 'kepala': s.kepala}); }

const _nama = <String, (IconData, String, Warnanya)>{
  'keluar': (Icons.north_rounded, 'Keluar', Warnanya.merah), 'masuk': (Icons.south_rounded, 'Masuk', Warnanya.biru), 'struk': (Icons.receipt_long_outlined, 'Struk', Warnanya.emas), 'ucapkan': (Icons.mic_none_rounded, 'Ucapkan', Warnanya.netral), 'pindah': (Icons.swap_horiz_rounded, 'Pindah dana', Warnanya.biru),
  'foto': (Icons.add_photo_alternate_outlined, 'Foto', Warnanya.emas), 'booth': (Icons.camera_front_outlined, 'Photobooth', Warnanya.merah), 'kamera': (Icons.photo_camera_outlined, 'Kamera', Warnanya.netral), 'buku': (Icons.menu_book_outlined, 'Buku', Warnanya.biru),
  'acara': (Icons.event_outlined, 'Acara', Warnanya.biru), 'tugas': (Icons.check_circle_outline, 'Tugas', Warnanya.biru),
};
/// Tombol cepat pilihan pengguna, siap ditekan.
List<Pintas> tombolCepat(BuildContext c) => [for (final x in pintasBeranda) (ikon: _nama[x]!.$1, teks: x == 'booth' ? 'Photo\u200Bbooth' : _nama[x]!.$2, warna: _nama[x]!.$3, buka: () { switch (x) {
  case 'keluar' || 'masuk': catat(c, awal: {'tipe': x}); case 'struk': struk(c); case 'ucapkan': ucapkan(c); case 'pindah': semuaDompet.length > 1 ? pindahDana(c) : pesan('Buat minimal dua dompet dulu untuk memindahkan dana.');
  case 'foto': tambahFoto(c); case 'booth': bukaPhotobooth(c, trip: tripCerita?.s('id') ?? ''); case 'kamera': pilihKamera(c, tripCerita?.s('id') ?? ''); case 'buku': bukaRak(c); case 'acara': isiAcara(c); case 'tugas': isiTugas(c);
} })];

Future<void> aturBeranda(BuildContext c) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const HalamanAturBeranda()));
class HalamanAturBeranda extends StatelessWidget {
  const HalamanAturBeranda({super.key});
  void _pilihPintas(String x) {
    final p = [...pintasBeranda]; if (p.contains(x)) { if (p.length == 1) return pesan('Sisakan minimal satu tombol, atau matikan Tombol cepat di bawah.'); p.remove(x); } else { if (p.length >= 4) return pesan('Sudah empat tombol. Lepas satu dulu.'); p.add(x); }
    HapticFeedback.selectionClick(); _simpan({'pintas': p});
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final w = context.w, U = urutBeranda(dekat: true), mati = matiBeranda, P = pintasBeranda;
    void geser(int a, int b) { final u = [...U], x = u.removeAt(a); u.insert(b, x); HapticFeedback.selectionClick(); _simpan({'urut': u, 'mati': mati.toList()}); }
    return Scaffold(appBar: AppBar(title: const Text('Atur beranda')), body: ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), buildDefaultDragHandles: false, itemCount: U.length, onReorderItem: geser,
      proxyDecorator: (c, _, _) => Material(color: Colors.transparent, child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x33231519), blurRadius: 16, offset: Offset(0, 6))]), child: c)),
      header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Kepala('Susunan siap pakai', kecil: true), Wrap(spacing: 8, runSpacing: 8, children: [for (final n in susunanBeranda.keys) Cip(n, () async { final lama = db.setelan['beranda']; await pakaiSusunan(n); pesan('Beranda memakai susunan $n', urung: () => db.setel({'beranda': lama})); })]),
        const Kepala('Bagian paling atas', kecil: true), Segmen(const {false: 'Uang', true: 'Liburan'}, kepalaLiburan, (x) => _simpan({'kepala': x ? 'liburan' : 'uang'})),
        Kepala('Tombol cepat', kecil: true, aksi: Text('${P.length} dari 4', style: TextStyle(fontSize: 14, color: w.redup))), Wrap(spacing: 8, runSpacing: 8, children: [for (final e in _nama.entries) Cip(e.value.$2, () => _pilihPintas(e.key), aktif: P.contains(e.key), ikon: e.value.$1)]),
        const Kepala('Isi beranda', kecil: true), Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Tahan tanda garis di kanan, lalu geser untuk mengubah urutan.', style: TextStyle(color: w.redup, height: 1.45))),
      ]),
      footer: Padding(padding: const EdgeInsets.only(top: 16), child: Align(alignment: Alignment.centerLeft, child: Tombol('Kembalikan seperti semula', !berandaDiatur && _isi.isEmpty ? null : () { final lama = db.setelan['beranda']; db.setel({'beranda': null}); pesan('Beranda kembali seperti semula', urung: () => db.setel({'beranda': lama})); }, gaya: Gaya.lembut))),
      itemBuilder: (c, i) { final k = U[i], b = bagianBeranda[k]!, ada = !mati.contains(k); return Padding(key: ValueKey(k), padding: const EdgeInsets.only(bottom: 8), child: Container(decoration: hiasKartu(c, r: 16), padding: const EdgeInsets.fromLTRB(12, 8, 4, 8), child: Row(children: [
        AnimatedOpacity(opacity: ada ? 1 : .45, duration: Duration(milliseconds: c.tenang ? 0 : 180), child: KotakIkon(b.$1, warna: b.$2, sisi: 40)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.$3, style: tebal.copyWith(fontSize: 16, color: ada ? w.ink : w.redup)), const SizedBox(height: 2), Text(b.$4, style: TextStyle(fontSize: 14, height: 1.3, color: w.redup))])),
        Semantics(label: 'Tampilkan ${b.$3}', child: Switch(value: ada, activeThumbColor: Colors.white, activeTrackColor: w.utama, onChanged: (x) => _simpan({if (!berandaDiatur) 'urut': U, 'mati': [for (final m in mati) if (m != k) m, if (!x) k]}))),
        ReorderableDragStartListener(index: i, child: Semantics(label: 'Geser ${b.$3}', child: SizedBox(width: 44, height: 48, child: Icon(Icons.drag_handle_rounded, color: w.redup)))),
      ]))); },
    ));
  });
}
