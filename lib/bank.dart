import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'album.dart' show terimaAlbum;
import 'asli.dart';
import 'berkas.dart';
import 'dokumen.dart';
import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'impor.dart';
import 'kurs.dart';
import 'mutasi.dart';
import 'ocr.dart';
import 'periksa.dart';
import 'tema.dart';
import 'uang.dart';

// ---------- Notifikasi bank ----------
/// Notifikasi aplikasi bank yang dipilih dibaca di HP, lalu menunggu di kotak masuk sampai diperiksa.
class Bank {
  /// [ada] versi ini punya pembaca notifikasi, [izin] sudah diizinkan, [aplikasi] bank yang terpasang di HP.
  static final keadaan = ValueNotifier<({bool ada, bool izin, List<String> aplikasi})>((ada: false, izin: false, aplikasi: const []));
  static Map<String, String> get pasangan => {for (final e in db.lokal.m('notif').entries) if (db.docs['${e.value}']?['k'] == 'dompet') e.key: '${e.value}'};
  static bool get langsung => db.lokal.b('notifLangsung');
  static bool get jalan => keadaan.value.ada && keadaan.value.izin && pasangan.isNotEmpty;
  static bool _sibuk = false, _lagi = false, _pasang = false;

  static void mulai() { if (_pasang) return; _pasang = true; Asli.kabar['notif']!.addListener(segarkan); }
  static Future<void> segarkan() async {
    if (_sibuk) { _lagi = true; return; } _sibuk = true;
    try { do { _lagi = false; keadaan.value = await Asli.pendengar([...aplikasiUang.keys]); if (keadaan.value.ada) await masukkan(await Asli.ambilNotif()); } while (_lagi); } catch (e) { debugPrint('bank: $e'); } finally { _sibuk = false; }
  }
  static Future<void> pilih(String app, String? dompet) async { final m = {...pasangan}; if (dompet == null) { m.remove(app); } else { m[app] = dompet; } await db.setelLokal({'notif': m}); await Asli.aturNotif([...m.keys]); await segarkan(); }

  /// Menyimpan notifikasi yang berisi transaksi ke kotak masuk. Mengembalikan jumlah yang langsung tercatat.
  static Future<int> masukkan(List<Map<Object?, Object?>> L, [DateTime? kini]) async {
    final m = <String, Doc>{}, P = pasangan, basi = iso((kini ?? DateTime.now()).subtract(const Duration(days: 60)));
    bool kembar(Doc a, String app, DateTime w, Doc b) => a['app'] != app && a['dompet'] == b['dompet'] && a['jml'] == b['jml'] && a['tipe'] == b['tipe'] && DateTime.parse(a.s('w')).difference(w).inSeconds.abs() < 180;
    for (final x in L) {
      final app = '${x['app']}', d = P[app], a = aplikasiUang[app]; if (d == null || a == null) continue;
      final j = '${x['judul'] ?? ''}'.trim(), i = '${x['isi'] ?? ''}'.trim(), r = bacaNotif(a.jenis, j, i); if (r == null) continue; final teks = '$j. $i', w = DateTime.fromMillisecondsSinceEpoch((x['w'] as num).toInt());
      final doc = <String, dynamic>{'k': 'kotak', 'app': app, 'teks': j.isEmpty ? i : '$j\n$i', 'w': iso(w), 'tipe': r.tipe, 'jml': r.jml, 'ket': r.ket, 'ke': r.ke ?? (r.tipe == 'masuk' ? asalSendiri(teks) : null) ?? '', 'dompet': d};
      // GoPay dan Gojek bisa memberi tahu transaksi yang sama
      if ([...db.all('kotak'), ...m.values].any((k) => kembar(k, app, w, doc))) continue; m['n_${sha1.convert(utf8.encode('$app|${x['w']}|$teks')).toString().substring(0, 20)}'] = doc;
    }
    await db.putBanyak(m); if (L.isNotEmpty) await Asli.selesaiNotif(); final lama = [for (final k in db.all('kotak')) if (k.s('w').compareTo(basi) < 0) k.s('id')]; if (lama.isNotEmpty) await db.buang(lama);
    return langsung && m.isNotEmpty ? _catat(m.keys.toSet()) : 0;
  }
  /// Hanya yang jelas yang dicatat tanpa diperiksa. Pindah dana dan yang ragu tetap menunggu.
  static Future<int> _catat(Set<String> baru) async {
    final L = siapkan(calonKotak()), ya = [for (final x in L) if (baru.contains(x.id) && x.siap && !x.ganda && !x.ragu && x.tipe != 'pindah' && x.keNama.isEmpty && x.dompet.isNotEmpty) x], ada = [for (final x in L) if (x.ganda) ...[x.id, ...x.ikut]]; if (ya.isEmpty && ada.isEmpty) return 0;
    await simpanCalon(ya, buang: ada, kabar: ya.length == 1 ? '${rp(ya.first.jml)} ${ya.first.tipe == 'masuk' ? 'masuk ke' : 'dari'} ${namaDompet(ya.first.dompet)} tercatat: ${ya.first.ket}' : '${ya.length} transaksi dari notifikasi bank tercatat'); return ya.length;
  }
}
List<Calon> calonKotak() => [for (final k in db.all('kotak')) Calon(id: k.s('id'), tgl: k.s('w').substring(0, 10), jam: k.s('w').substring(11, 16), tipe: k['tipe'] as String?, jml: k.i('jml'), ket: k.s('ket'), dompet: namaDompet(k['dompet']).isEmpty ? '' : k.s('dompet'), keNama: k.s('ke'), asal: 'notif', asli: k.s('teks'))];
Future<void> bukaKotak(BuildContext c) => Navigator.push(c, MaterialPageRoute<int>(builder: (_) => HalamanPeriksa((_) => calonKotak(), judulnya: 'Transaksi baru', ket: 'Terbaca dari notifikasi. Tekan satu baris untuk mengubahnya. Harikita mengingat kategori yang Anda ganti.', tanyaSisa: true)));
String kataKotak(List<Doc> K) { final n = {for (final k in K) if (namaDompet(k['dompet']).isNotEmpty) namaDompet(k['dompet'])}.toList(); return '${K.length} transaksi${n.isEmpty ? '' : ' dari ${n.length == 1 ? n.first : '${n.take(n.length - 1).join(', ')} dan ${n.last}'}'}'; }
/// Ajakan memeriksa kotak masuk, untuk beranda.
Widget? panelKotak(BuildContext c) { final K = db.all('kotak'); if (K.isEmpty) return null; return Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(kataKotak(K), style: judul(20, c.w.ink)), const SizedBox(height: 6), const Text('Terbaca dari notifikasi. Periksa sebentar, lalu simpan.'), const SizedBox(height: 12), Tombol('Periksa', () => bukaKotak(c))])); }

// ---------- Impor mutasi ----------
/// Menampilkan tanda sibuk selama [f] berjalan.
Future<H> sibukkan<H>(BuildContext c, String t, Future<H> Function() f) async {
  final nav = Navigator.of(c, rootNavigator: true), r = DialogRoute<void>(context: c, barrierDismissible: false, builder: (_) => PopScope(canPop: false, child: AlertDialog(content: Row(children: [const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)), const SizedBox(width: 18), Expanded(child: Text(t))]))));
  unawaited(nav.push(r)); try { return await f(); } finally { if (r.isActive) nav.removeRoute(r); }
}
bool berupaGambar(String path, [String mime = '']) => mime.startsWith('image/') || const {'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif', 'bmp'}.contains(path.split('.').last.toLowerCase());
Calon calonMutasi(Mutasi m, String dompet) => Calon(tgl: m.tgl, jam: m.jam, tipe: m.tipe, jml: m.jml, ket: ringkasKet(m.ket), dompet: dompet, keNama: (m.tipe == 'keluar' ? tujuanSendiri(m.ket) : m.tipe == 'masuk' ? asalSendiri(m.ket) : null) ?? '', asal: 'mutasi', asli: m.ket)..ragu = m.ragu;

Future<void> imporMutasi(BuildContext c, {List<String>? berkas, String? dompet}) async {
  var f = berkas;
  if (f == null) {
    final x = await showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Impor mutasi', style: judul(26, c.w.ink)), const SizedBox(height: 8),
      Baris(ikon: Icons.description_outlined, judulnya: 'Berkas dari bank', ket: 'PDF, Excel, atau CSV', onTap: () => Navigator.pop(c, 'berkas')), Baris(ikon: Icons.screenshot_outlined, judulnya: 'Tangkapan layar', ket: 'Halaman riwayat di aplikasi bank atau e-wallet, boleh beberapa sekaligus', onTap: () => Navigator.pop(c, 'layar')), Baris(ikon: Icons.help_outline, biru: true, judulnya: 'Cara mendapatkannya', onTap: () => Navigator.pop(c, 'cara'))]))));
    if (x == null || !c.mounted) return; if (x == 'cara') return bukaBank(c);
    try { f = x == 'layar' ? [for (final a in await ImagePicker().pickMultiImage()) a.path] : [for (final a in await FilePicker.pickFiles()) ?a.path]; } on PlatformException catch (e) { debugPrint('pilih: $e'); return pesan('Berkasnya tidak bisa dibuka. Coba lagi.'); }
  }
  final gambar = [for (final x in f) if (berupaGambar(x)) x], lain = [for (final x in f) if (!berupaGambar(x)) x];
  if (gambar.isNotEmpty && c.mounted) await _dariGambar(c, gambar, dompet); for (final x in lain) { if (!c.mounted) return; await _dariBerkas(c, x, dompet); }
}
Future<void> _dariBerkas(BuildContext c, String path, String? dompet) async {
  String? sandi;
  while (true) {
    if (!c.mounted) return;
    try { final h = await sibukkan(c, 'Membaca mutasi…', () => bacaBerkas(path, hariIni, sandi: sandi)); if (c.mounted) await tinjauMutasi(c, h, dompet: dompet); return; }
    on PerluSandi catch (e) {
      if (!c.mounted) return; final o = await isian(c, 'Berkas ini terkunci', const [F('sandi', 'Kata sandi berkas', t: T.sandi, wajib: true, h: 'Sering kali tanggal lahir Anda. Caranya ada di email dari bank. Harikita tidak menyimpannya.')], tombol: 'Buka', atas: !e.salah ? null : (_) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Kata sandinya belum cocok.', style: tebal.copyWith(color: c.w.aksen))));
      if (o == null || !c.mounted) return; sandi = o.s('sandi');
    } on BerkasDitolak catch (e) { return pesan(e.pesan); } catch (e) { debugPrint('mutasi: $e'); return pesan('Berkas ini tidak bisa dibaca. Coba unduh mutasinya sebagai PDF, atau pakai tangkapan layar.'); }
  }
}
Future<void> _dariGambar(BuildContext c, List<String> g, String? dompet) async {
  final HasilMutasi h; List<String> satu = const [];
  try { h = await sibukkan(c, g.length == 1 ? 'Membaca gambar…' : 'Membaca ${g.length} gambar…', () async { final L = <HasilMutasi>[]; for (final p in g) { final s = await bacaGambar(p); if (g.length == 1) satu = barisGambar(s); L.add(bacaRiwayat(s, hariIni)); } return HasilMutasi(gabungLayar([for (final x in L) x.isi]), bank: L.map((x) => x.bank).firstWhere((b) => b.isNotEmpty, orElse: () => '')); }); } catch (e) { debugPrint('gambar: $e'); return pesan('Gambarnya tidak bisa dibaca. Coba gambar yang lebih jelas.'); }
  if (!c.mounted) return; final b = h.isi.length < 2 && satu.isNotEmpty ? bacaBukti(satu, hariIni) : null; if (b != null) return catatBukti(c, b); await tinjauMutasi(c, h, dompet: dompet);
}
Future<int?> tinjauMutasi(BuildContext c, HasilMutasi h, {String? dompet}) async {
  final L = [for (final m in h.isi) if (m.jml > 0) m]; if (L.isEmpty) { pesan('Tidak ada transaksi yang terbaca. Pastikan berkasnya memuat tanggal dan jumlah.'); return null; } final t = [for (final m in L) m.tgl]..sort(), salah = L.where((m) => m.ragu).length;
  return Navigator.push<int>(c, MaterialPageRoute(builder: (_) => HalamanPeriksa((d) => [for (final m in L) calonMutasi(m, d)], judulnya: 'Periksa mutasi', dariBerkas: true, bank: h.bank, dompet: dompet, saldoAkhir: h.saldoAkhir, tglAkhir: t.last, ket: '${L.length} transaksi, ${t.first == t.last ? tglP(t.first) : '${tglP(t.first)} sampai ${tglP(t.last)}'}.${h.cek > 0 && salah == 0 && h.cocok == h.cek ? ' Semua jumlahnya cocok dengan saldo di berkas.' : ''}', peringatan: salah > 0 ? '$salah transaksi tidak cocok dengan saldo di berkas dan sudah ditandai. Periksa jumlahnya.' : '')));
}

// ---------- Struk, bukti transfer, dan berkas yang dibagikan ----------
Future<void> catatBukti(BuildContext c, Bukti b) async { final ke = b.ke == null ? null : cariDompet(b.ke!); pesan('Periksa hasil bacaannya, lalu simpan.'); if (ke != null && semuaDompet.length > 1) return pindahDana(c, ke: ke, awal: {'jml': b.jml, 'tgl': b.tgl}); await catat(c, awal: {'tipe': b.tipe, 'jml': b.jml, 'tgl': b.tgl, 'cat': b.ket, 'kat': kategoriUntuk(b.ket, b.tipe, db.docs['hafal']?.m('isi') ?? {})}); }
/// Satu gambar struk belanja atau bukti transfer, dibaca lalu diisikan ke formulir.
Future<void> bacaStrukDari(BuildContext c, String path) async {
  List<String> b = const []; try { b = await sibukkan(c, 'Membaca gambar…', () async => barisGambar(await bacaGambar(path))); } catch (e) { debugPrint('struk: $e'); } if (!c.mounted) return;
  final t = bacaBukti(b, hariIni); if (t != null) return catatBukti(c, t); final s = bacaStruk(b); pesan(s.total > 0 ? 'Periksa hasil bacaan struk, lalu simpan.' : 'Struk tidak terbaca. Isi sendiri, atau coba foto yang lebih jelas.');
  final m = mataKini(); if (m.isNotEmpty && s.total > 0) return catat(c, awal: {'tipe': 'keluar', 'asing': {'m': m, 'n': s.total}, 'tgl': s.tgl ?? hariIni, 'cat': s.toko, 'kat': 'Liburan', 'trip': tripKini()?['id']});
  await catat(c, awal: s.total > 0 ? {'tipe': 'keluar', 'jml': s.total, 'tgl': s.tgl ?? hariIni, 'cat': s.toko, 'kat': s.kategori} : {'tipe': 'keluar'});
}
/// Dipanggil saat berkas dibagikan ke Harikita dari aplikasi lain.
Future<void> terimaBagi(BuildContext c) async {
  final List<Kiriman> f; try { f = await sibukkan(c, 'Membuka berkas…', Asli.ambilBagi); } catch (e) { debugPrint('bagi: $e'); return pesan('Berkasnya tidak bisa dibuka.'); } if (!c.mounted) return; if (f.isEmpty) return pesan('Berkasnya tidak bisa dibuka.');
  if (f.length == 1 && f.first.path.endsWith('.zip')) { await terimaAlbum(c, f.first.path); try { await File(f.first.path).delete(); } on FileSystemException { /* sudah tidak ada */ } return; }
  final gambar = f.every((x) => berupaGambar(x.path, x.mime)), jalur = [for (final x in f) x.path], w = c.w;
  final x = await showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Mau diapakan?', style: judul(26, w.ink)), if (f.length == 1 && f.first.nama.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(f.first.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: w.redup))) else if (f.length > 1) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${f.length} berkas', style: TextStyle(color: w.redup))), const SizedBox(height: 8),
    if (gambar && f.length == 1) Baris(ikon: Icons.receipt_long_outlined, judulnya: 'Catat struk atau bukti transfer', ket: 'Jumlah dan tanggal terisi sendiri', onTap: () => Navigator.pop(c, 'struk')),
    Baris(ikon: Icons.account_balance_outlined, judulnya: gambar ? 'Baca riwayat transaksi' : 'Masukkan sebagai mutasi bank', ket: gambar ? 'Tangkapan layar riwayat bank atau e-wallet' : 'Semua transaksinya terbaca sekaligus', onTap: () => Navigator.pop(c, 'mutasi')),
    if (gambar) Baris(ikon: Icons.photo_library_outlined, biru: true, judulnya: 'Tambah ke foto liburan', onTap: () => Navigator.pop(c, 'foto')),
    if (f.every((x) => berupaGambar(x.path, x.mime) || berupaPdf(x.path))) Baris(ikon: Icons.folder_special_outlined, biru: true, judulnya: 'Simpan di Dokumen', ket: 'Tiket, garansi, paspor, dan surat penting', onTap: () => Navigator.pop(c, 'dok'))]))));
  if (x == null || !c.mounted) return; if (x == 'struk') return bacaStrukDari(c, jalur.first); if (x == 'mutasi') return imporMutasi(c, berkas: jalur); if (x == 'dok') return isiDok(c, berkas: jalur); if (x == 'foto') { if (impor.jalan) return pesan('Tunggu, foto sebelumnya masih diproses.'); await impor.berkas(jalur); }
}

// ---------- Halaman bank ----------
Future<void> bukaBank(BuildContext c) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const HalamanBank()));
/// Baris hubungan bank, untuk tab Dompet dan halaman satu dompet.
List<Widget> barisBank(BuildContext c, Doc? d) {
  final K = db.all('kotak').where((k) => d == null || k['dompet'] == d['id']).toList(); if (d != null && !const {'bank', 'ewallet'}.contains(d['jenis'])) return const [];
  return [const SizedBox(height: 8), if (d == null) const Kepala('Bank dan e-wallet', kecil: true), Grup([if (K.isNotEmpty) Baris(ikon: Icons.mark_email_unread_outlined, judulnya: '${K.length} transaksi menunggu diperiksa', ket: 'Terbaca dari notifikasi', onTap: () => bukaKotak(c)),
    Baris(ikon: Icons.download_outlined, judulnya: d == null ? 'Impor mutasi' : 'Impor mutasi ${d['nama']}', ket: 'Dari PDF, Excel, CSV, atau tangkapan layar', onTap: () => imporMutasi(c, dompet: d?.s('id'))),
    if (d == null) ValueListenableBuilder(valueListenable: Bank.keadaan, builder: (c, k, _) => Baris(ikon: Icons.link_rounded, biru: true, judulnya: 'Hubungkan bank dan e-wallet', ket: Bank.jalan ? 'Aktif untuk ${Bank.pasangan.values.toSet().length} dompet' : k.ada ? 'Catat sendiri dari notifikasi bank' : 'Cara memasukkan transaksi bank dengan cepat', onTap: () => bukaBank(c)))])];
}
class HalamanBank extends StatefulWidget { const HalamanBank({super.key}); @override State<HalamanBank> createState() => _HalamanBankState(); }
class _HalamanBankState extends State<HalamanBank> with WidgetsBindingObserver {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); Bank.segarkan(); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.resumed) Bank.segarkan(); }
  Future<void> _sambung(String app, bool ya) async {
    if (!ya) return Bank.pilih(app, null); final a = aplikasiUang[app]!; var d = cariDompet(a.nama);
    if (d == null) { final o = await isian(context, 'Hubungkan ${a.nama}', [F('awal', 'Isi ${a.nama} sekarang', t: T.uang, h: 'Saldonya akan mengikuti transaksi yang terbaca.')], tombol: 'Hubungkan'); if (o == null) return; d = await db.put({'k': 'dompet', 'nama': a.nama, 'jenis': a.jenis, 'awal': o.n('awal'), 'sejak': iso(DateTime.now())}); }
    await Bank.pilih(app, d); if (!Bank.keadaan.value.izin) await _izin();
  }
  Future<void> _izin() async {
    final x = await showModalBottomSheet<String>(context: context, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Izinkan membaca notifikasi', style: judul(26, c.w.ink)), const SizedBox(height: 10),
      const Text('Android akan memperingatkan bahwa aplikasi bisa membaca semua notifikasi. Harikita hanya menyimpan notifikasi dari bank dan e-wallet yang Anda pilih, tidak menyimpan kode OTP, dan tidak mengirim apa pun ke internet.', style: TextStyle(height: 1.45)), const SizedBox(height: 14), const _Langkah(1, 'Tekan Buka pengaturan.'), const _Langkah(2, 'Nyalakan izin untuk Harikita, lalu setujui.'), const _Langkah(3, 'Kembali ke Harikita.'), const SizedBox(height: 16), Tombol('Buka pengaturan', () => Navigator.pop(c, 'izin'), penuh: true), const SizedBox(height: 18),
      Text('Tombolnya abu-abu?', style: tebal.copyWith(color: c.w.ink)), const SizedBox(height: 4), const Text('Buka info aplikasi, tekan titik tiga di kanan atas, pilih Izinkan setelan terbatas, lalu ulangi langkah di atas.', style: TextStyle(height: 1.45)), const SizedBox(height: 10), Tombol('Buka info aplikasi', () => Navigator.pop(c, 'info'), gaya: Gaya.lembut)]))));
    if (x == 'izin') await Asli.bukaIzinNotif(); if (x == 'info') await Asli.infoAplikasi();
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Bank dan e-wallet')), body: ListenableBuilder(listenable: Listenable.merge([db, Bank.keadaan]), builder: (context, _) {
    final w = context.w, k = Bank.keadaan.value, P = Bank.pasangan, K = db.all('kotak'), kecil = TextStyle(color: w.redup, height: 1.45), app = {...k.aplikasi, ...P.keys}.toList();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Panel(biru: true, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.verified_user_outlined, color: w.biru), const SizedBox(width: 12), const Expanded(child: Text('Harikita tidak pernah meminta PIN, kata sandi, atau OTP bank Anda. Semuanya dibaca di HP ini dan tidak dikirim ke mana pun.', style: TextStyle(height: 1.45)))])),
      if (K.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: panelKotak(context)),
      const Kepala('Riwayat yang sudah lewat', kecil: true), const _Langkah(1, 'Di aplikasi bank, buka mutasi atau e-statement, lalu unduh atau bagikan.'), const _Langkah(2, 'Pilih Harikita saat membagikan, atau tekan Impor mutasi di bawah.'), const _Langkah(3, 'Periksa sebentar, lalu simpan. Yang sudah tercatat tidak dihitung dua kali.'), const SizedBox(height: 8),
      Text('E-wallet biasanya tidak punya unduhan mutasi. Ambil tangkapan layar halaman riwayatnya, boleh beberapa sekaligus.', style: kecil), const SizedBox(height: 14), Tombol('Impor mutasi', () => imporMutasi(context), ikon: Icons.download_outlined, penuh: true),
      const Kepala('Transaksi baru', kecil: true), if (!k.ada) ...[Text('Supaya transaksi baru terbaca sendiri dari notifikasi bank, pasang Harikita versi notifikasi bank lewat kabel USB dari komputer. Di Indonesia, Google menolak pemasangan versi itu dari berkas biasa. Catatan dan foto Anda tetap ada.', style: kecil)]
      else ...[Text('Setiap ada notifikasi transaksi, Harikita menyiapkan catatannya. Pilih yang mau dihubungkan.', style: kecil), const SizedBox(height: 6),
        if (P.isNotEmpty && !k.izin) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Satu langkah lagi', style: judul(20, w.ink)), const SizedBox(height: 6), const Text('Izinkan Harikita membaca notifikasi supaya transaksi baru terbaca.'), const SizedBox(height: 12), Tombol('Izinkan', _izin)]))),
        if (app.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Tidak menemukan aplikasi bank atau e-wallet yang dikenal di HP ini.', style: kecil)),
        for (final a in app) SwitchListTile(contentPadding: EdgeInsets.zero, value: P.containsKey(a), activeThumbColor: Colors.white, activeTrackColor: merah, title: Text(namaAplikasi[a] ?? aplikasiUang[a]!.nama, style: tebal), subtitle: Text(P.containsKey(a) ? 'Masuk ke dompet ${namaDompet(P[a])}' : aplikasiUang[a]!.jenis == 'bank' ? 'Rekening bank' : 'E-wallet', style: TextStyle(fontSize: 14, color: w.redup)), onChanged: (x) => _sambung(a, x)),
        if (P.isNotEmpty) SwitchListTile(contentPadding: EdgeInsets.zero, value: Bank.langsung, activeThumbColor: Colors.white, activeTrackColor: merah, title: const Text('Catat langsung', style: tebal), subtitle: Text('Yang jelas dicatat tanpa diperiksa. Yang meragukan tetap ditanyakan', style: TextStyle(fontSize: 14, color: w.redup)), onChanged: (x) => db.setelLokal({'notifLangsung': x}))],
      const Kepala('Satu transaksi saja', kecil: true), Text('Setelah transfer atau membayar QRIS, tekan Bagikan di bukti pembayarannya lalu pilih Harikita. Jumlah, tanggal, dan nama terisi sendiri.', style: kecil),
    ]);
  }));
}
class _Langkah extends StatelessWidget { const _Langkah(this.n, this.t); final int n; final String t; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: context.w.tint, shape: BoxShape.circle), child: Text('$n', style: judul(15, context.w.aksen))), const SizedBox(width: 12), Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(t, style: const TextStyle(height: 1.4))))])); }
