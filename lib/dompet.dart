import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'bank.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'jadwal.dart' show judulHari;
import 'saldo.dart';
import 'tema.dart';
import 'uang.dart';
import 'ukiran.dart';

const jenisDompet = {'tunai': 'Uang tunai', 'bank': 'Rekening bank', 'ewallet': 'E-wallet', 'tabungan': 'Tabungan, tidak untuk belanja'};
const ikonDompet = {'tunai': Icons.payments_outlined, 'bank': Icons.account_balance_outlined, 'ewallet': Icons.phone_android_outlined, 'tabungan': Icons.savings_outlined};
const _warnaDompet = {'tunai': [Color(0xFF6B4300), Color(0xFF966207)], 'bank': [Color(0xFF0D3A5A), Color(0xFF1B6EA3)], 'ewallet': [tua, merah], 'tabungan': [Color(0xFF3A0E1F), Color(0xFF6B2340)]};
const _saranDompet = {'tunai': ['Uang tunai'], 'bank': ['BCA', 'Mandiri', 'BRI', 'BNI', 'BSI', 'Jago', 'SeaBank', 'CIMB Niaga', 'Permata', 'Jenius', 'blu', 'BTN', 'neobank'], 'ewallet': ['GoPay', 'OVO', 'DANA', 'ShopeePay', 'LinkAja']};

List<Doc> get semuaDompet => db.hitung('dompet', () => [...db.all('dompet')]..sort((a, b) { final u = jenisDompet.keys.toList(), c = u.indexOf(a.s('jenis')).compareTo(u.indexOf(b.s('jenis'))); return c != 0 ? c : a.s('nama').toLowerCase().compareTo(b.s('nama').toLowerCase()); }));
Map<String, num> get saldo => db.hitung('saldo$hariIni', () => hitungSaldo(db.all('dompet'), db.all('tx'), db.all('pindah'), hariIni));
bool _ada(Object? id) => db.docs[id]?['k'] == 'dompet';
String namaDompet(Object? id) => _ada(id) ? db.docs[id]!.s('nama') : '';
/// Dompet yang dipilihkan: dompet utama, lalu yang terakhir dipakai, lalu yang pertama.
String get dompetBawaan { if (_ada(db.setelan['dompet'])) return db.setelan.s('dompet'); for (final t in db.tx.take(40)) { if (_ada(t['dompet']) && t['asal'] == null && t['rutin'] == null && !t.b('wajib')) return t.s('dompet'); } return semuaDompet.where((d) => d['jenis'] != 'tabungan').firstOrNull?.s('id') ?? ''; }
/// Dompet untuk catatan otomatis. Tanda '-' berarti sengaja tidak dihitung.
String dompetUntuk(Object? pilihan) => _ada(pilihan) || pilihan == '-' ? '$pilihan' : dompetBawaan;
List<F> kolomDompet(String label, {bool ringkas = false}) => semuaDompet.isEmpty ? const [] : [F('dompet', label, t: T.pilih, def: dompetBawaan, o: {for (final d in semuaDompet) d.s('id'): ringkas ? d.s('nama') : '${d['nama']}, ${rp(saldo[d['id']] ?? 0)}', '-': 'Tidak dihitung ke dompet'})];
/// Waktu catatan. Catatan yang tanggalnya tidak diubah tetap memakai waktu semula.
String saatTx(Doc? lama, String tgl) => lama != null && lama['tgl'] == tgl ? lama.s('w') : tgl == hariIni ? iso(DateTime.now()) : '';
Doc txBaru(String tipe, num jml, String kat, String cat, {Object? dompet, bool wajib = false}) => {'k': 'tx', 'tipe': tipe, 'jml': jml, 'kat': kat, 'tgl': hariIni, 'w': iso(DateTime.now()), 'cat': cat, 'dompet': dompetUntuk(dompet), if (wajib) 'wajib': true};

Aman? amanHariIni() => db.hitung('aman$hariIni', () => hitungAman(hariIni, dompet: db.all('dompet'), tx: db.all('tx'), pindah: db.all('pindah'), bill: db.all('bill'), sub: db.all('sub'), debt: db.all('debt'), rutin: db.all('rutin'), setelan: db.setelan));
/// Dibulatkan ke bawah supaya mudah diingat dan tidak pernah melebihi jatah.
num bulatAman(num n) => n <= 0 ? 0 : n >= 10000 ? (n / 1000).floor() * 1000 : (n / 100).floor() * 100;

// ---------- Mengatur dompet ----------
Future<void> tambahDompet(BuildContext c) async {
  final pakai = {for (final d in db.all('dompet')) d.s('nama').toLowerCase()}, pilih = <String>{};
  final r = await showModalBottomSheet<String>(context: c, isScrollControlled: true, useSafeArea: true, showDragHandle: true, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Uang Anda ada di mana?', style: judul(26, c.w.ink)), const SizedBox(height: 6), Text('Pilih semua yang Anda pakai.', style: TextStyle(color: c.w.redup)),
    for (final g in _saranDompet.entries) ...[const SizedBox(height: 18), Text(jenisDompet[g.key]!, style: tebal), const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: [for (final n in g.value) if (!pakai.contains(n.toLowerCase())) Cip(n, () => set(() => pilih.contains(n) ? pilih.remove(n) : pilih.add(n)), aktif: pilih.contains(n))])],
    const SizedBox(height: 22), Row(children: [Tombol('Nama lain', () => Navigator.pop(c, 'lain'), gaya: Gaya.lembut), const SizedBox(width: 10), Expanded(child: Tombol(pilih.isEmpty ? 'Pilih dulu' : 'Lanjut', pilih.isEmpty ? null : () => Navigator.pop(c, 'ya'), penuh: true))]),
  ])))));
  if (r == null || !c.mounted) return; if (r == 'lain') return ubahDompet(c);
  final urut = [for (final g in _saranDompet.entries) for (final n in g.value) if (pilih.contains(n)) (n, g.key)], o = await isian(c, 'Berapa isinya sekarang?', [for (final x in urut) F(x.$1, x.$1, t: T.uang)], tombol: 'Selesai'); if (o == null) return; final w = iso(DateTime.now());
  await db.putBanyak({for (final (i, x) in urut.indexed) '${db.baru()}$i': {'k': 'dompet', 'nama': x.$1, 'jenis': x.$2, 'awal': o.n(x.$1), 'sejak': w}}); HapticFeedback.mediumImpact(); pesan('${urut.length == 1 ? urut.first.$1 : '${urut.length} dompet'} siap. Mulai sekarang saldonya mengikuti catatan Anda.');
}
Future<void> ubahDompet(BuildContext c, [Doc? d]) async {
  final o = await isian(c, d == null ? 'Dompet baru' : 'Ubah ${d['nama']}', [const F('nama', 'Nama', wajib: true), const F('jenis', 'Jenis', t: T.pilih, o: jenisDompet), if (d == null) const F('awal', 'Isinya sekarang', t: T.uang), F('utama', 'Dompet utama', t: T.pilih, o: const {'': 'Bukan', 'ya': 'Ya, dipilihkan lebih dulu saat mencatat'})], nilai: {...?d, 'utama': d != null && db.setelan['dompet'] == d['id'] ? 'ya' : ''}, hapus: d != null, cek: (o) => semuaDompet.any((x) => x['id'] != d?['id'] && x.s('nama').toLowerCase() == o.s('nama').toLowerCase()) ? 'Nama ini sudah dipakai.' : null);
  if (o == null) return;
  if (o['__hapus'] == true) { if (!c.mounted || !await yakin(c, 'Hapus dompet ${d!['nama']}?', 'Catatan transaksinya tetap ada, hanya saldonya tidak dihitung lagi.', 'Hapus')) return; hapusDoc(d.s('id'), d.s('nama')); if (c.mounted) Navigator.maybePop(c); return; }
  final utama = o.remove('utama') == 'ya', id = await db.put({if (d == null) 'sejak': iso(DateTime.now()), ...?d, ...o, 'k': 'dompet'}); if (utama) { await db.setel({'dompet': id}); } else if (db.setelan['dompet'] == id) { await db.setel({'dompet': ''}); }
}
Future<void> samakanSaldo(BuildContext c, Doc d) async {
  final s = saldo[d['id']] ?? 0, o = await isian(c, 'Samakan saldo ${d['nama']}', [F('awal', 'Saldo sebenarnya sekarang', t: T.uang, h: 'Menurut catatan ${rp(s)}'), const F('catat', 'Kalau ada selisih', t: T.pilih, o: {'tidak': 'Samakan saja', 'ya': 'Catat selisihnya sebagai transaksi'})], nilai: {'awal': s}); if (o == null) return;
  final kini = DateTime.now(), beda = o.n('awal') - s; await db.putBanyak({d.s('id'): {...d, 'awal': o['awal'], 'sejak': iso(kini)}, if (o['catat'] == 'ya' && beda.abs() >= 1) db.baru(): {...txBaru(beda > 0 ? 'masuk' : 'keluar', beda.abs(), 'Lainnya', 'Penyesuaian ${d['nama']}', dompet: d['id']), 'w': iso(kini.subtract(const Duration(seconds: 1)))}});
  pesan(beda == 0 ? 'Saldo ${d['nama']} sudah cocok' : 'Saldo ${d['nama']} sekarang ${rp(o.n('awal'))}', urung: () => db.put(d));
}

// ---------- Pindah dana ----------
Future<void> pindahDana(BuildContext c, {Doc? lama, String? dari, String? ke, Doc? awal}) async {
  final D = {for (final d in semuaDompet) d.s('id'): '${d['nama']}, ${rp(saldo[d['id']] ?? 0)}'}; if (D.length < 2) { pesan('Buat minimal dua dompet dulu.'); return tambahDompet(c); }
  dari ??= ke == null ? dompetBawaan : D.keys.firstWhere((x) => x != ke && db.docs[x]!['jenis'] == 'bank', orElse: () => D.keys.firstWhere((x) => x != ke)); ke ??= D.keys.firstWhere((x) => x != dari); final adm = lama == null ? null : db.docs['adm_${lama['id']}'];
  final o = await isian(c, lama == null ? 'Pindah dana' : 'Ubah pindah dana', [const F('jml', 'Jumlah', t: T.uang, wajib: true), F('dari', 'Dari', t: T.pilih, o: D), F('ke', 'Ke', t: T.pilih, o: D), const F('biaya', 'Biaya admin (opsional)', t: T.uang), F('tgl', 'Tanggal', t: T.tanggal, wajib: true, def: hariIni)], nilai: {'dari': dari, 'ke': ke, ...?awal, ...?lama, 'biaya': adm?['jml']}, hapus: lama != null, cek: (o) => o['dari'] == o['ke'] ? 'Pilih dua dompet yang berbeda.' : null); if (o == null) return;
  if (o['__hapus'] == true) return hapusPindah(lama!);
  final id = lama?.s('id') ?? db.baru(), biaya = o.remove('biaya') as num? ?? 0, w = saatTx(lama, o.s('tgl')); HapticFeedback.lightImpact();
  await db.putBanyak({id: {...?lama, ...o, 'k': 'pindah', 'w': w}, if (biaya > 0) 'adm_$id': {'k': 'tx', 'tipe': 'keluar', 'jml': biaya, 'kat': 'Lainnya', 'tgl': o['tgl'], 'w': w, 'cat': 'Biaya admin', 'dompet': o['dari'], 'wajib': true}}); if (biaya == 0 && adm != null) await db.buang(['adm_$id']);
  if (lama == null) pesan('${rp(o.n('jml'))} pindah ke ${namaDompet(o['ke'])}', urung: () => db.buang([id, 'adm_$id']));
}
void hapusPindah(Doc p) { final id = p.s('id'), a = db.docs['adm_$id']; db.buang([id, if (a != null) 'adm_$id']); pesan('Pindah dana dihapus', urung: () => db.putBanyak({id: p, 'adm_$id': ?a})); }
Widget barisPindah(BuildContext c, Doc p, {Object? dari}) { final keluar = dari != null && p['dari'] == dari, masuk = dari != null && p['ke'] == dari; return Baris(ikon: Icons.swap_horiz_rounded, biru: true, judulnya: keluar ? 'Ke ${_n(p['ke'])}' : masuk ? 'Dari ${_n(p['dari'])}' : '${_n(p['dari'])} ke ${_n(p['ke'])}', ket: p.s('cat').isEmpty ? 'Pindah dana' : p.s('cat'), jumlah: '${keluar ? '−' : masuk ? '+' : ''}${rp(p.n('jml'))}', warnaJumlah: masuk ? c.w.biru : dari == null ? c.w.redup : null, onTap: () => pindahDana(c, lama: p)); }
String _n(Object? id) { final n = namaDompet(id); return n.isEmpty ? 'dompet lain' : n; }

// ---------- Tampilan ----------
class KartuDompet extends StatelessWidget {
  const KartuDompet(this.d, {super.key, this.lebar, this.besar = false, this.onTap}); final Doc d; final double? lebar; final bool besar; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final w = _warnaDompet[d['jenis']] ?? _warnaDompet['bank']!, s = saldo[d['id']] ?? 0;
    return Tekan(onTap: onTap, label: '${d['nama']}, saldo ${rp(s)}', child: ExcludeSemantics(child: SizedBox(width: lebar ?? double.infinity, child: LatarUkir(warna: w, r: 20, padding: EdgeInsets.all(besar ? 20 : 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [Icon(ikonDompet[d['jenis']] ?? Icons.account_balance_wallet_outlined, color: Colors.white, size: 20), const SizedBox(width: 8), Expanded(child: Text(besar ? jenisDompet[d['jenis']] ?? '' : d.s('nama'), maxLines: 1, overflow: TextOverflow.ellipsis, style: tebal.copyWith(color: Colors.white, fontSize: 15)))]),
      SizedBox(height: besar ? 24 : 12), AngkaNaik(s, judul(besar ? 40 : 22, Colors.white)),
    ])))));
  }
}
/// Deretan dompet yang bisa digeser, untuk beranda.
class DeretDompet extends StatelessWidget {
  const DeretDompet({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) { final L = semuaDompet; return SizedBox(height: MediaQuery.textScalerOf(context).scale(15) + MediaQuery.textScalerOf(context).scale(22) + 64, child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: L.length + 1, separatorBuilder: (_, _) => const SizedBox(width: 12), itemBuilder: (c, i) => i == L.length ? Tekan(label: 'Tambah dompet', onTap: () => tambahDompet(c), child: Container(width: 64, decoration: BoxDecoration(color: c.w.tint, borderRadius: BorderRadius.circular(20)), child: Icon(Icons.add_rounded, color: c.w.ink))) : KartuDompet(L[i], lebar: 176, onTap: () => bukaDompet(c, L[i])))); });
}
void bukaDompet(BuildContext c, Doc d) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => HalamanDompet(d.s('id'))));

List<Widget> dompet(BuildContext c) {
  final L = semuaDompet, w = c.w; if (L.isEmpty) return [const SizedBox(height: 12), Kosong('Tahu uang Anda ada di mana', 'Masukkan rekening, e-wallet, dan uang tunai beserta isinya. Setelah itu setiap catatan menambah atau mengurangi saldonya sendiri.', ikon: Icons.account_balance_wallet_outlined, aksi: Tombol('Buat dompet', () => tambahDompet(c))), ...barisBank(c, null)];
  final belanja = L.where((d) => d['jenis'] != 'tabungan').fold<num>(0, (a, d) => a + (saldo[d['id']] ?? 0)), semua = L.fold<num>(0, (a, d) => a + (saldo[d['id']] ?? 0));
  return [const SizedBox(height: 12), Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Semua uang Anda', style: TextStyle(color: w.redup)), AngkaNaik(semua, judul(40, w.ink)), if (semua != belanja) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${rp(belanja)} bisa dipakai, ${rp(semua - belanja)} tabungan', style: TextStyle(color: w.redup))), const SizedBox(height: 16), Row(children: [Expanded(child: Tombol('Tambah', () => tambahDompet(c), gaya: Gaya.lembut, penuh: true)), if (L.length > 1) ...[const SizedBox(width: 12), Expanded(child: Tombol('Pindah dana', () => pindahDana(c), gaya: Gaya.lembut, penuh: true))]])])), const SizedBox(height: 16),
    for (final (n, d) in L.indexed) Muncul(ke: n, Padding(padding: const EdgeInsets.only(bottom: 12), child: KartuDompet(d, onTap: () => bukaDompet(c, d)))),
    ...barisBank(c, null)];
}
class HalamanDompet extends StatefulWidget { const HalamanDompet(this.id, {super.key}); final String id; @override State<HalamanDompet> createState() => _HalamanDompetState(); }
class _HalamanDompetState extends State<HalamanDompet> {
  int batas = 120;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: db, builder: (context, _) {
    final d = db.get(widget.id), w = context.w; if (d == null) return const Scaffold(); final id = widget.id;
    final L = [...db.all('tx').where((t) => t['dompet'] == id), ...db.all('pindah').where((p) => p['dari'] == id || p['ke'] == id)]..sort(urutTx); final hari = <String, List<Doc>>{}; for (final t in L.take(batas)) { (hari[t.s('tgl')] ??= []).add(t); }
    return Scaffold(appBar: AppBar(title: Text(d.s('nama')), actions: [IconButton(tooltip: 'Ubah dompet', onPressed: () => ubahDompet(context, d), icon: const Icon(Icons.edit_outlined))]), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      KartuDompet(d, besar: true, onTap: () => samakanSaldo(context, d)), const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [Cip('Catat', () => catat(context, awal: {'tipe': 'keluar', 'dompet': id}), ikon: Icons.add), if (semuaDompet.length > 1) Cip('Pindah dana', () => pindahDana(context, dari: id), ikon: Icons.swap_horiz_rounded), Cip('Samakan saldo', () => samakanSaldo(context, d), ikon: Icons.balance_outlined)]),
      ...barisBank(context, d), const Kepala('Riwayat', kecil: true), if (hari.isEmpty) Text('Belum ada catatan dari dompet ini.', style: TextStyle(color: w.redup)), for (final (n, e) in hari.entries.indexed) ...[Padding(padding: EdgeInsets.only(top: n > 0 ? 20 : 0, bottom: 8), child: Text(e.key.startsWith(hariIni.substring(0, 4)) ? judulHari(e.key) : tglP(e.key), style: tebal.copyWith(fontSize: 14, color: w.redup))), Grup([for (final t in e.value) t['k'] == 'pindah' ? barisPindah(context, t, dari: id) : barisTx(context, t)])],
      if (L.length > batas) Padding(padding: const EdgeInsets.only(top: 14), child: Tombol('Tampilkan lebih banyak', () => setState(() => batas += 200), gaya: Gaya.lembut, penuh: true)),
    ]));
  });
}

// ---------- Aman dibelanjakan ----------
String kataAman(Aman a) => a.bebas < 0 ? 'Kurang ${rp(-a.bebas)} untuk kewajiban sampai ${tglPendek(a.sampai)}' : a.aman < 0 ? 'Lewat ${rp(-a.aman)} dari jatah hari ini' : a.hari == 1 ? 'Hari terakhir sebelum ${tglPendek(a.sampai)}' : 'Jatah ${rp(bulatAman(a.jatah))} per hari sampai ${tglPendek(a.sampai)}';
Future<void> aturGajian(BuildContext c) async { final o = await isian(c, 'Tanggal gajian', const [F('gajian', 'Gajian tiap tanggal', t: T.angka, min: 1, maks: 31, wajib: true, h: 'Kalau tidak tetap, pilih tanggal saat uang biasanya masuk.')], nilai: {'gajian': int.parse((amanHariIni()?.sampai ?? '$hariIni-01').substring(8, 10))}); if (o != null) await db.setel({'gajian': o.n('gajian').round()}); }
Future<void> rincianAman(BuildContext c) => showModalBottomSheet<void>(context: c, isScrollControlled: true, useSafeArea: true, showDragHandle: true, builder: (_) => ListenableBuilder(listenable: db, builder: (c, _) {
  final a = amanHariIni(), w = c.w; if (a == null) return const SizedBox(height: 80);
  return SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Dari mana angkanya', style: judul(26, w.ink)), const SizedBox(height: 10),
    Kv(a.dompet ? 'Uang di dompet' : 'Sisa uang sejak gajian', rp(a.tersedia)), if (a.belanja > 0) Kv('Belanja hari ini, dihitung kembali', '+${rp(a.belanja)}'), if (a.totalWajib > 0) Kv('Harus dibayar sampai ${tglPendek(a.sampai)}', '−${rp(a.totalWajib)}'), if (a.sisih > 0) Kv('Jatah tabungan yang belum disisihkan', '−${rp(a.sisih)}'),
    Divider(color: w.garis), Kv('Uang bebas', rp(a.bebas), besar: true), Kv('Dibagi ${a.hari} hari', '${rp(a.jatah)} per hari'), if (a.belanja > 0) Kv('Sudah belanja hari ini', '−${rp(a.belanja)}'), const SizedBox(height: 6),
    Panel(biru: a.aman >= 0, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.aman >= 0 ? 'Aman dibelanjakan hari ini' : 'Sudah melewati jatah hari ini'), AngkaNaik(a.aman.abs(), judul(36, a.aman >= 0 ? w.biru : w.aksen))])),
    if (a.wajib.isNotEmpty) ...[const Kepala('Yang harus dibayar', kecil: true), for (final x in a.wajib) Kv('${x.nama}, ${tglPendek(x.tgl)}', rp(x.jml))],
    const SizedBox(height: 18), Wrap(spacing: 10, runSpacing: 10, children: [Tombol('Ubah tanggal gajian', () => aturGajian(c), gaya: Gaya.lembut), if (!a.dompet) Tombol('Buat dompet', () => tambahDompet(c), gaya: Gaya.lembut)]),
    if (!a.dompet) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Dengan dompet, angkanya mengikuti saldo Anda yang sebenarnya.', style: TextStyle(fontSize: 14, color: w.redup))),
  ])));
}));
