import 'package:material_ui/material_ui.dart';

import 'album.dart' show pilihAlbumTeman;
import 'asli.dart';
import 'atur_beranda.dart' show aturBeranda;
import 'buku_tempel.dart' show bukuTrip;
import 'cadangan.dart';
import 'cerita.dart';
import 'dokumen.dart';
import 'dompet.dart';
import 'drive.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impian.dart';
import 'jadwal.dart';
import 'liburan.dart';
import 'nama_tempat.dart';
import 'panduan.dart';
import 'paspor.dart';
import 'pekan.dart' show lihatPekan;
import 'photobooth.dart';
import 'rak_buku.dart';
import 'sentuh.dart' show bacaBuku;
import 'tambah.dart' show tripCerita;
import 'tema.dart';
import 'uang.dart';
import 'widget_layar.dart' show pilihWidget;

typedef Temuan = ({IconData ikon, Warnanya warna, String judul, String ket, String jumlah, VoidCallback buka});
/// Alat di aplikasi beserta kata lain yang mungkin diketik.
List<(IconData, Warnanya, String, String, String, VoidCallback)> _alat(BuildContext c, Pindah pindah) {
  void ke(int n, [String? t]) { Navigator.pop(c); pindah(n, t); } void hal(Widget h) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => h));
  return [
    (Icons.event_outlined, Warnanya.merah, 'Tagihan', 'Listrik, internet, cicilan', 'tagihan bayar listrik internet bpjs pdam jatuh tempo', () => ke(1, 'tagihan')), (Icons.autorenew_rounded, Warnanya.merah, 'Langganan', 'Netflix, Spotify, dan lainnya', 'langganan netflix spotify perpanjang', () => ke(1, 'langganan')),
    (Icons.savings_outlined, Warnanya.biru, 'Tabungan', 'Target dan kemajuannya', 'tabungan target nabung dana darurat celengan', () => ke(1, 'tabungan')), (Icons.handshake_outlined, Warnanya.merah, 'Utang-piutang', 'Siapa berutang ke siapa', 'utang piutang pinjam hutang', () => ke(1, 'utang')),
    (Icons.event_repeat_outlined, Warnanya.biru, 'Transaksi rutin', 'Dicatat sendiri setiap bulan', 'rutin otomatis gaji berulang', () => ke(1, 'rutin')), (Icons.pie_chart_outline_rounded, Warnanya.emas, 'Bagi gaji', 'Kebutuhan, tabungan, hiburan', 'bagi gaji anggaran budget alokasi', () => ke(1, 'gaji')),
    (Icons.groups_2_outlined, Warnanya.merah, 'Patungan', 'Bagi tagihan makan bareng', 'patungan split bill bagi makan', () => ke(1, 'patungan')), (Icons.home_work_outlined, Warnanya.emas, 'Cicilan', 'Simulasi KPR dan kendaraan', 'cicilan kpr kredit simulasi bunga rumah motor mobil', () => ke(1, 'cicilan')),
    (Icons.volunteer_activism_outlined, Warnanya.emas, 'Zakat & THR', 'Hitung zakat, fitrah, dan THR', 'zakat thr fitrah nisab sedekah', () => ke(1, 'zakat')), (Icons.speed_outlined, Warnanya.merah, 'Batas belanja', 'Paling banyak per kategori', 'batas belanja limit boros kategori', () => aturBatas(c)),
    (Icons.account_balance_wallet_outlined, Warnanya.biru, 'Dompet', 'Rekening, e-wallet, uang tunai', 'dompet rekening bank ewallet saldo mutasi impor gopay dana ovo bca', () => ke(1, 'dompet')), (Icons.insights_outlined, Warnanya.biru, 'Ringkasan bulanan', 'Dibanding bulan lalu', 'ringkasan laporan bulanan perbandingan grafik', () => ke(1, 'ringkasan')),
    (Icons.menu_book_outlined, Warnanya.emas, 'Buku kenangan', 'Rancang scrapbook liburan', 'buku kenangan rak scrapbook tempel rancang desain tema tata letak layout stiker selotip washi cetak pdf album', () => bukaRak(c)), (Icons.camera_front_outlined, Warnanya.merah, 'Photobooth', 'Empat jepretan jadi satu strip', 'photobooth photobox strip foto kamera selfie properti filter', () => bukaPhotobooth(c, trip: tripCerita?.s('id') ?? '')),
    (Icons.photo_camera_outlined, Warnanya.biru, 'Kamera liburan', 'Kamera instan dan sekali pakai', 'kamera liburan instan polaroid sekali pakai film cuci foto', () => pilihKamera(c, tripCerita?.s('id') ?? '')), if (Asli.ada) (Icons.cloud_upload_outlined, Warnanya.netral, 'Google Drive', 'Cadangan foto, buku, dan catatan', 'google drive cadangan backup awan simpan foto buku pulihkan pindah hp baru', () => bukaDrive(c)),
    (Icons.group_outlined, Warnanya.emas, 'Album dari teman', 'Masukkan foto yang dikirim teman', 'album bersama teman gabung foto kiriman', () => pilihAlbumTeman(c)), (Icons.bar_chart_rounded, Warnanya.merah, 'Uang pekan ini', 'Pengeluaran sejak Senin', 'kabar uang pekan minggu mingguan', () => lihatPekan(c)), (Icons.widgets_outlined, Warnanya.biru, 'Widget layar utama', 'Hitung mundur, foto, dan sisa anggaran', 'widget layar utama hitung mundur foto anggaran', () => pilihWidget(c)), (Icons.lightbulb_outline_rounded, Warnanya.netral, 'Panduan singkat', 'Empat langkah mengenal Harikita', 'panduan bantuan cara pakai mulai', () => bukaPanduan(c)),
    (Icons.tune_rounded, Warnanya.netral, 'Atur beranda', 'Pilih yang tampil di depan', 'atur beranda depan susun sembunyikan tombol cepat', () => aturBeranda(c)), (Icons.edit_location_alt_outlined, Warnanya.emas, 'Ganti nama tempat', 'Di foto, cap, judul, kartu, dan buku', 'ganti ubah nama tempat kota cap stiker judul paspor', () => bukaNamaTempat(c)),
    (Icons.approval_outlined, Warnanya.emas, 'Paspor perjalanan', 'Cap kota dan provinsi', 'paspor cap kota provinsi jejak perjalanan', () => hal(const HalamanPaspor())), (Icons.event_available_outlined, Warnanya.biru, 'Google Calendar', 'Hubungkan dan atur', 'google calendar kalender sinkron hubungkan', () => bukaKalender(c)),
    (Icons.folder_special_outlined, Warnanya.biru, 'Dokumen', 'STNK, SIM, paspor, garansi', 'dokumen stnk sim paspor garansi tiket berkas', () { tabJadwal.value = 'dokumen'; ke(3); }), (Icons.settings_outlined, Warnanya.netral, 'Pengaturan', 'Cadangan, kunci PIN, tampilan', 'pengaturan setelan cadangan backup pin kunci sidik jari gelap terang tampilan notifikasi pulihkan', () => hal(const HalamanSetelan())),
  ];
}
bool _cocok(String isi, List<String> kata) { final s = isi.toLowerCase(); return kata.every(s.contains); }
/// Mencari di semua catatan. Kuncinya nama kelompok, urutannya sesuai tampil.
Map<String, List<Temuan>> cariSemua(BuildContext c, String q, Pindah pindah) {
  final k = q.toLowerCase().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList(); if (k.isEmpty) return const {}; void ke(int n, [String? t]) { Navigator.pop(c); pindah(n, t); }
  Temuan t(IconData i, Warnanya w, String a, String b, VoidCallback f, {String jumlah = ''}) => (ikon: i, warna: w, judul: a, ket: b, jumlah: jumlah, buka: f); final angka = digits(q);
  bool uang(Doc x) => angka >= 1000 && RegExp(r'^[\d.\s]+$').hasMatch(q.trim()) && x.n('jml').round() == angka; final kota = <String, List<Doc>>{}; for (final f in db.foto()) { if (_cocok('${f['kota']} ${f['tempat']} ${f['negara']} ${f['ket']}', k)) (kota[namaKota(f)] ??= []).add(f); }
  final r = <String, List<Temuan>>{
    'Fitur': [for (final a in _alat(c, pindah)) if (_cocok('${a.$3} ${a.$5}', k)) t(a.$1, a.$2, a.$3, a.$4, a.$6)],
    'Liburan': [
      for (final x in db.all('trip')) if (_cocok('${x['nama']} ${x['tujuan']}', k)) t(Icons.luggage_outlined, Warnanya.emas, x.s('nama'), rentang(x), () => bukaTrip(c, x.s('id'))),
      for (final x in db.all('trip')) for (final y in x.ld('cerita')) if (_cocok(y.s('teks'), k)) t(Icons.auto_stories_outlined, Warnanya.emas, y.s('teks'), '${x['nama']}, ${tglPendek(y.s('tgl'))}', () => tulisCerita(c, x.s('id'), y.s('tgl'))),
      for (final x in db.all('trip')) for (final y in x.ld('rencana')) if (_cocok('${y['teks']} ${y['tempat'] ?? ''} ${y['cat'] ?? ''}', k)) t(Icons.schedule, Warnanya.biru, y.s('teks'), '${x['nama']}, ${tglPendek(y.s('tgl'))}', () => bukaTrip(c, x.s('id'), tab: 'rencana')),
      for (final e in kota.entries) t(Icons.photo_library_outlined, Warnanya.emas, e.key.isEmpty ? 'Foto tanpa lokasi' : 'Foto di ${e.key}', '${ribuan(e.value.length)} foto', () => lihat(c, e.value, 0)),
      for (final x in bukuTrip(null)) if (_cocok(x.s('nama'), k)) t(Icons.menu_book_outlined, Warnanya.emas, x.s('nama'), 'Buku kenangan, ${x.l<Object>('hal').length} halaman', () => bacaBuku(c, x.s('id'))),
      for (final x in semuaImpian) if (_cocok('${x['tujuan']} ${x['ket']}', k)) t(Icons.favorite_border_rounded, Warnanya.emas, x.s('tujuan'), 'Tujuan impian', () => bukaImpian(c, x.s('id'))),
    ],
    'Jadwal': [
      for (final x in db.all('acara')) if (_cocok('${x['judul']} ${x['lokasi']} ${x['ket']}', k)) t(Icons.event_outlined, Warnanya.biru, x.s('judul'), [tglP(x.s('tgl')), if (x.s('jam').isNotEmpty) x.s('jam')].join(', '), () { tabJadwal.value = 'agenda'; ke(3); WidgetsBinding.instance.addPostFrameCallback((_) => hariJadwal.value = x.s('tgl')); }),
      for (final x in db.all('tugas')) if (_cocok('${x['judul']} ${x['cat']}', k)) t(x.b('selesai') ? Icons.check_circle : Icons.check_circle_outline, Warnanya.biru, x.s('judul'), x.b('selesai') ? 'Tugas selesai' : x.s('tgl').isEmpty ? 'Tugas tanpa tanggal' : 'Tugas, ${tglP(x.s('tgl'))}', () => isiTugas(c, lama: x)),
      for (final x in db.all('dok')) if (_cocok('${x['nama']} ${x['cat']} ${jenisnya(x).n}', k)) t(jenisnya(x).ikon, Warnanya.biru, x.s('nama'), statusDok(x).teks.isEmpty ? jenisnya(x).n : statusDok(x).teks, () => bukaDok(c, x.s('id'))),
    ],
    'Uang': [
      for (final x in semuaDompet) if (_cocok(x.s('nama'), k)) t(Icons.account_balance_wallet_outlined, Warnanya.biru, x.s('nama'), 'Dompet', () => bukaDompet(c, x), jumlah: rp(saldo[x['id']] ?? 0)),
      for (final x in db.all('bill')) if (_cocok(x.s('nama'), k)) t(Icons.event_outlined, Warnanya.merah, x.s('nama'), 'Tagihan tiap tanggal ${x.i('hari')}', () => ke(1, 'tagihan'), jumlah: rp(x.n('jml'))),
      for (final x in db.all('sub')) if (_cocok(x.s('nama'), k)) t(Icons.autorenew_rounded, Warnanya.merah, x.s('nama'), 'Langganan per ${x['siklus']}', () => ke(1, 'langganan'), jumlah: rp(x.n('jml'))),
      for (final x in db.all('goal')) if (_cocok(x.s('nama'), k)) t(Icons.savings_outlined, Warnanya.biru, x.s('nama'), 'Tabungan', () => ke(1, 'tabungan'), jumlah: rp(x.n('kini'))),
      for (final x in db.all('debt')) if (_cocok('${x['orang']} ${x['cat']}', k)) t(Icons.handshake_outlined, Warnanya.merah, x.s('orang'), x['arah'] == 'saya' ? 'Saya berutang' : 'Berutang ke saya', () => ke(1, 'utang'), jumlah: rp(sisaUtang(x))),
      for (final x in db.all('rutin')) if (_cocok(x.s('nama'), k)) t(Icons.event_repeat_outlined, Warnanya.biru, x.s('nama'), 'Rutin setiap ${x['siklus']}', () => ke(1, 'rutin'), jumlah: rp(x.n('jml'))),
      for (final x in db.all('split')) if (_cocok('${x['nama']} ${x.l<String>('orang').join(' ')}', k)) t(Icons.groups_2_outlined, Warnanya.merah, x.s('nama'), 'Patungan, ${tglP(x.s('tgl'))}', () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanPatungan(x.s('id'))))),
    ],
    'Transaksi': [for (final x in db.tx) if (uang(x) || _cocok('${x['cat']} ${x['kat']} ${namaDompet(x['dompet'])}', k)) t(x['tipe'] == 'masuk' ? Icons.south_rounded : Icons.north_rounded, x['tipe'] == 'masuk' ? Warnanya.biru : Warnanya.merah, x.s('cat').isEmpty ? x.s('kat') : x.s('cat'), '${x['kat']}, ${tglP(x.s('tgl'))}', () => catat(c, lama: x), jumlah: '${x['tipe'] == 'masuk' ? '+' : '−'}${rp(x.n('jml'))}')],
  }; return {for (final e in r.entries) if (e.value.isNotEmpty) e.key: e.value};
}
/// Pencarian untuk seluruh aplikasi: catatan, foto, jadwal, dan nama fiturnya.
class HalamanCari extends StatefulWidget { const HalamanCari(this.pindah, {super.key}); final Pindah pindah; @override State<HalamanCari> createState() => _HalamanCariState(); }
class _HalamanCariState extends State<HalamanCari> {
  final teks = TextEditingController(); final penuh = <String>{};
  @override
  void dispose() { teks.dispose(); super.dispose(); }
  Widget _b(Temuan x) => Baris(ikon: x.ikon, warna: x.warna, judulnya: x.judul.length > 90 ? '${x.judul.substring(0, 88)}…' : x.judul, ket: x.ket, jumlah: x.jumlah.isEmpty ? null : x.jumlah, onTap: x.buka);
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, teks]), builder: (context, _) {
    final w = context.w, q = teks.text.trim(), H = cariSemua(context, q, widget.pindah);
    return Scaffold(appBar: AppBar(toolbarHeight: 68, titleSpacing: 0, title: Padding(padding: const EdgeInsets.only(right: 20), child: TextField(controller: teks, autofocus: true, textInputAction: TextInputAction.search, style: const TextStyle(fontSize: 16), decoration: InputDecoration(hintText: 'Cari', isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), suffixIcon: q.isEmpty ? Icon(Icons.search, color: w.redup) : IconButton(tooltip: 'Kosongkan', onPressed: teks.clear, icon: Icon(Icons.close, color: w.redup)))))), body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(20, 0, 20, 40), children: [
      if (q.isEmpty) ...[const Kepala('Semua fitur', kecil: true), Grup([for (final a in _alat(context, widget.pindah)) _b((ikon: a.$1, warna: a.$2, judul: a.$3, ket: a.$4, jumlah: '', buka: a.$6))])]
      else if (H.isEmpty) Padding(padding: const EdgeInsets.only(top: 24), child: Kosong('Tidak ada yang cocok', 'Coba kata lain, misalnya nama toko, kota, atau jumlah uangnya.', ikon: Icons.search_off_rounded))
      else for (final e in H.entries) ...[Kepala(e.key, kecil: true, aksi: e.value.length > 5 ? Tautan(penuh.contains(e.key) ? 'Ringkas' : 'Semua ${ribuan(e.value.length)}', () => setState(() => penuh.contains(e.key) ? penuh.remove(e.key) : penuh.add(e.key))) : null), Grup([for (final x in e.value.take(penuh.contains(e.key) ? 200 : 5)) _b(x)])],
    ]));
  });
}
void bukaCari(BuildContext c, Pindah pindah) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanCari(pindah)));
