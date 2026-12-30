import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dompet.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'mutasi.dart';
import 'tema.dart';

/// Nama bank atau e-wallet yang tertulis dicocokkan ke dompet yang ada.
String? cariDompet(String nama) { if (nama.isEmpty) return null; if (nama == 'Tunai') return semuaDompet.where((d) => d['jenis'] == 'tunai').firstOrNull?.s('id'); final n = nama.toLowerCase(); return (semuaDompet.where((d) => d.s('nama').toLowerCase() == n).firstOrNull ?? semuaDompet.where((d) => d.s('nama').toLowerCase().split(RegExp(r'\s+')).contains(n)).firstOrNull)?.s('id'); }
/// Melengkapi calon: pindah dana, kategori, yang sudah tercatat, dan tagihan yang terbayar.
List<Calon> siapkan(List<Calon> c, {int hari = 3}) {
  final L = pasangkan(c, dompet: cariDompet), hafal = db.docs['hafal']?.m('isi') ?? {};
  for (final x in L) { final d = x.tipe == 'keluar' || x.tipe == 'masuk' ? cariDompet(x.keNama) : null; if (d != null && d != x.dompet && x.dompet.isNotEmpty) { if (x.tipe == 'keluar') { x.ke = d; } else { x..ke = x.dompet..dompet = d; } x.tipe = 'pindah'; } if (x.kat.isEmpty) x.kat = x.katAsal = kategoriUntuk(x.ket, x.tipe, hafal); }
  tandaiGanda(L, db.all('tx'), db.all('pindah'), hari: hari); for (final x in L) { x.tagihan = x.ganda ? '' : cocokTagihan(x, db.all('bill'), db.all('sub')); } return L;
}
/// Menyimpan sekaligus. Tagihan yang cocok ikut lunas, dan kategori yang diubah diingat untuk toko yang sama.
Future<void> simpanCalon(List<Calon> L, {Map<String, Doc> lain = const {}, Iterable<String> buang = const [], String? kabar}) async {
  final m = <String, Doc>{...lain}, hapus = {...buang}, hafal = {...db.docs['hafal']?.m('isi') ?? {}}; var belajar = false;
  for (final (i, x) in L.indexed) {
    final id = '${db.baru()}$i', d = x.jadi(), b = x.tagihan.isEmpty ? null : m[x.tagihan] ?? db.get(x.tagihan); hapus.addAll([x.id, ...x.ikut]);
    if (b != null) { d['wajib'] = true; m[x.tagihan] = b['k'] == 'bill' ? {...b, 'lunas': {...b.m('lunas'), x.tgl.substring(0, 7): id}} : {...b, 'tgl': subBerikut(b)}; }
    m[id] = d; if (x.tipe == 'pindah' && x.biaya > 0) m['adm_$id'] = {'k': 'tx', 'tipe': 'keluar', 'jml': x.biaya, 'kat': 'Lainnya', 'tgl': x.tgl, 'w': x.w, 'cat': 'Biaya admin', 'dompet': x.dompet, 'wajib': true, 'asal': x.asal};
    final k = kunciKet(x.ket); if (x.tipe != 'pindah' && x.kat != x.katAsal && k.isNotEmpty) { hafal[k] = x.kat; belajar = true; }
  }
  if (belajar) m['hafal'] = {'k': 'hafal', 'isi': hafal}; hapus.removeWhere((i) => !db.docs.containsKey(i)); final lama = {for (final i in {...m.keys, ...hapus}) i: db.get(i)};
  await db.putBanyak(m); await db.buang(hapus); if (L.isEmpty) return; HapticFeedback.mediumImpact();
  pesan(kabar ?? '${L.length} transaksi tercatat', urung: () async { await db.buang([for (final e in lama.entries) if (e.value == null) e.key]); await db.putBanyak({for (final e in lama.entries) e.key: ?e.value}); });
}
Future<String?> pilihKategori(BuildContext c, String tipe, String kini) => showModalBottomSheet<String>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Kategori', style: judul(26, c.w.ink)), const SizedBox(height: 14), Wrap(spacing: 8, runSpacing: 8, children: [for (final k in tipe == 'masuk' ? kategoriMasuk : kategori.keys) Cip(k, () => Navigator.pop(c, k), aktif: k == kini)])]))));

/// Memeriksa hasil bacaan sebelum dicatat. [buat] menyusun ulang daftar setiap kali dompetnya diganti.
class HalamanPeriksa extends StatefulWidget {
  const HalamanPeriksa(this.buat, {super.key, required this.judulnya, this.ket = '', this.peringatan = '', this.bank = '', this.saldoAkhir, this.tglAkhir = '', this.dariBerkas = false, this.dompet, this.hari = 3, this.tanyaSisa = false});
  final List<Calon> Function(String dompet) buat; final String judulnya, ket, peringatan, bank, tglAkhir; final num? saldoAkhir; final bool dariBerkas, tanyaSisa; final String? dompet; final int hari;
  @override
  State<HalamanPeriksa> createState() => _HalamanPeriksaState();
}
class _HalamanPeriksaState extends State<HalamanPeriksa> {
  final idBaru = db.baru(); late String d; late List<Calon> L; bool samakan = true, lihatGanda = false, sibuk = false;
  @override
  void initState() { super.initState(); d = !widget.dariBerkas ? '' : widget.dompet ?? cariDompet(widget.bank) ?? (widget.bank.isNotEmpty || semuaDompet.isEmpty ? idBaru : semuaDompet.length == 1 ? dompetBawaan : ''); _susun(); }
  void _susun() { L = siapkan(widget.buat(d), hari: widget.hari)..sort((a, b) => b.w.compareTo(a.w)); if (pilihDulu) { for (final x in L) { x..ganda = false..pilih = x.siap; } } }
  /// Nama banknya tidak tertulis di berkas atau gambar, jadi ditanyakan daripada salah dompet.
  bool get pilihDulu => widget.dariBerkas && d.isEmpty;
  String get namaBaru => widget.bank.isEmpty ? 'Rekening baru' : widget.bank;
  /// Saldo di berkas hanya dipakai kalau lebih baru daripada saldo yang sudah ada.
  bool get bisaSamakan => widget.dariBerkas && !pilihDulu && widget.saldoAkhir != null && widget.saldoAkhir! >= 0 && (d == idBaru || (db.docs[d]?.s('sejak') ?? '').compareTo('${widget.tglAkhir}T23:59:59') < 0);
  Future<void> _simpan() async {
    if (sibuk || pilihDulu) return; final p = L.where((x) => x.pilih && x.siap).toList(), sisa = widget.tanyaSisa ? L.where((x) => !x.ganda && !(x.pilih && x.siap)).toList() : const <Calon>[]; var buangSisa = false;
    if (sisa.isNotEmpty) { final j = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: Text('${sisa.length} tidak dicentang', style: judul(22, c.w.ink)), content: const Text('Buang dari daftar, atau periksa lain kali?'), actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Buang', style: TextStyle(color: c.w.ink))), TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Lain kali', style: TextStyle(color: c.w.aksen)))])); if (j == null || !mounted) return; buangSisa = j; }
    setState(() => sibuk = true); final baru = d == idBaru && widget.dariBerkas, pakai = bisaSamakan && (samakan || baru), sampai = widget.tglAkhir.compareTo(hariIni) >= 0 ? iso(DateTime.now()) : '${widget.tglAkhir}T23:59:59';
    final dompetnya = baru ? {'k': 'dompet', 'nama': namaBaru, 'jenis': aplikasiUang.values.any((a) => a.nama == widget.bank && a.jenis == 'ewallet') ? 'ewallet' : 'bank', 'awal': pakai ? widget.saldoAkhir : 0, 'sejak': pakai ? sampai : iso(DateTime.now())} : pakai ? {...db.docs[d]!, 'awal': widget.saldoAkhir, 'sejak': sampai} : null; final nav = Navigator.of(context);
    await simpanCalon(p, lain: {d: ?dompetnya}, buang: [for (final x in L) if (x.ganda || buangSisa && sisa.contains(x)) ...[x.id, ...x.ikut]]); if (mounted) nav.pop(p.length); if (baru && !pakai && nav.mounted) await samakanSaldo(nav.context, db.get(d)!);
  }
  Future<void> _ubah(Calon x) async {
    final D = {for (final d in semuaDompet) d.s('id'): d.s('nama'), if (widget.dariBerkas && d == idBaru) idBaru: namaBaru}, punya = D.length > 1;
    final o = await isian(context, 'Ubah transaksi', [F('tipe', 'Jenis', t: T.pilih, o: {if (x.tipe == null) '': 'Pilih dulu', 'keluar': 'Uang keluar', 'masuk': 'Uang masuk', if (punya) 'pindah': 'Pindah ke dompet sendiri'}), const F('jml', 'Jumlah', t: T.uang, wajib: true), const F('cat', 'Catatan'), if (D.isNotEmpty) F('dompet', 'Dompet', t: T.pilih, o: {...D, '-': 'Tidak dihitung ke dompet'}), if (punya) F('ke', 'Kalau pindah, ke mana', t: T.pilih, o: {'': 'Pilih dompet', ...D}), const F('tgl', 'Tanggal', t: T.tanggal, wajib: true)], nilai: {'tipe': x.tipe ?? '', 'jml': x.jml, 'cat': x.ket, 'dompet': x.dompet.isEmpty ? '-' : x.dompet, 'ke': x.ke, 'tgl': x.tgl}, tombol: 'Selesai', atas: x.asli.isEmpty ? null : (_) => Panel(child: Text(x.asli, style: TextStyle(fontSize: 14, color: context.w.redup))), cek: (o) => o['tipe'] == '' ? 'Pilih uang masuk atau keluar.' : o['tipe'] == 'pindah' && (o.s('ke').isEmpty || o['ke'] == o['dompet']) ? 'Pilih dompet tujuan yang berbeda.' : null);
    if (o == null) return; setState(() { final t = x.tipe; x..tipe = o.s('tipe')..jml = o.i('jml')..ket = o.s('cat')..tgl = o.s('tgl')..ragu = false..pilih = true; if (o.containsKey('dompet')) x.dompet = o.s('dompet'); x.ke = x.tipe == 'pindah' ? o.s('ke') : ''; if (t != x.tipe) _kategori(x); });
  }
  void _kategori(Calon x) => x.kat = x.katAsal = kategoriUntuk(x.ket, x.tipe, db.docs['hafal']?.m('isi') ?? {});
  void _arah(Calon x, String t) => setState(() { x..tipe = t..pilih = true; _kategori(x); });
  Widget _baris(Calon x) {
    final w = context.w, masuk = x.tipe == 'masuk', pindah = x.tipe == 'pindah', ada = x.pilih && x.siap; String nama(String id) => id == idBaru ? namaBaru : namaDompet(id);
    return InkWell(onTap: () => _ubah(x), child: Container(decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.garis))), padding: const EdgeInsets.symmetric(vertical: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(checked: ada, label: x.ket, child: InkResponse(onTap: x.siap ? () => setState(() => x.pilih = !x.pilih) : () => _ubah(x), radius: 24, child: Padding(padding: const EdgeInsets.fromLTRB(0, 9, 12, 9), child: AnimatedContainer(duration: const Duration(milliseconds: 160), width: 26, height: 26, decoration: BoxDecoration(color: ada ? merah : Colors.transparent, borderRadius: BorderRadius.circular(8), border: Border.all(color: ada ? merah : w.redup, width: 2)), child: ada ? const Icon(Icons.check, size: 18, color: Colors.white) : null)))),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(pindah ? '${nama(x.dompet)} ke ${nama(x.ke)}' : x.ket, style: tebal.copyWith(fontSize: 16))), const SizedBox(width: 8), Text('${masuk ? '+' : pindah || x.tipe == null ? '' : '−'}${rp(x.jml)}', style: judul(16, masuk ? w.biru : pindah ? w.redup : w.ink))])),
        Row(children: [if (!pindah && x.tipe != null) Flexible(child: Tekan(label: 'Ubah kategori ${x.kat}', onTap: () async { final k = await pilihKategori(context, x.tipe!, x.kat); if (k != null) setState(() => x.kat = k); }, child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Container(padding: const EdgeInsets.fromLTRB(10, 5, 6, 5), decoration: BoxDecoration(color: w.tint, borderRadius: BorderRadius.circular(9)), child: Row(mainAxisSize: MainAxisSize.min, children: [Flexible(child: Text(x.kat, maxLines: 1, overflow: TextOverflow.ellipsis, style: tebal.copyWith(fontSize: 13, color: w.ink))), Icon(Icons.expand_more, size: 16, color: w.redup)]))))) else if (pindah) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(x.biaya > 0 ? 'Pindah dana, biaya ${rp(x.biaya)}' : 'Pindah dana', style: TextStyle(fontSize: 14, color: w.redup))), const SizedBox(width: 8), Text([if (x.jam.isNotEmpty) x.jam, if (!widget.dariBerkas && !pindah && nama(x.dompet).isNotEmpty) nama(x.dompet)].join(', '), style: TextStyle(fontSize: 13, color: w.redup))]),
        if (x.tipe == null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Wrap(spacing: 8, runSpacing: 8, children: [Cip('Uang masuk', () => _arah(x, 'masuk'), ikon: Icons.south_rounded), Cip('Uang keluar', () => _arah(x, 'keluar'), ikon: Icons.north_rounded)])),
        if (x.tagihan.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${db.docs[x.tagihan]?['nama']} ikut ditandai lunas', style: tebal.copyWith(fontSize: 13, color: w.biru))),
        if (x.ragu) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Tidak cocok dengan saldonya, periksa jumlahnya', style: tebal.copyWith(fontSize: 13, color: w.aksen))),
      ])),
    ])));
  }
  @override
  Widget build(BuildContext context) {
    final w = context.w, baru = L.where((x) => !x.ganda).toList(), ganda = L.where((x) => x.ganda).toList(), p = L.where((x) => x.pilih && x.siap).toList(); num j(String t) => p.where((x) => x.tipe == t).fold<num>(0, (a, x) => a + x.jml); final isi = <Widget>[]; var h = '';
    for (final x in baru) { if (x.tgl != h) { h = x.tgl; isi.add(Padding(padding: const EdgeInsets.only(top: 18, bottom: 2), child: Text(h.startsWith(hariIni.substring(0, 4)) ? tglHari(h) : tglP(h), style: tebal.copyWith(fontSize: 14, color: w.redup)))); } isi.add(_baris(x)); }
    final atas = <Widget>[
      if (widget.ket.isNotEmpty) Text(widget.ket, style: TextStyle(color: w.redup, height: 1.4)), if (widget.peringatan.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(widget.peringatan, style: tebal.copyWith(color: w.aksen, height: 1.4))),
      if (widget.dariBerkas) Padding(padding: const EdgeInsets.only(top: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Ini riwayat dari', style: tebal), const SizedBox(height: 6), DropdownButtonFormField<String>(initialValue: pilihDulu ? null : d, hint: const Text('Pilih dompetnya'), isExpanded: true, dropdownColor: w.bg, borderRadius: BorderRadius.circular(14), items: [for (final x in semuaDompet) DropdownMenuItem(value: x.s('id'), child: Text(x.s('nama'), overflow: TextOverflow.ellipsis)), DropdownMenuItem(value: idBaru, child: Text(widget.bank.isEmpty ? 'Dompet baru' : 'Buat dompet $namaBaru', overflow: TextOverflow.ellipsis))], onChanged: (x) => setState(() { d = x!; _susun(); }))])),
      if (bisaSamakan && d != idBaru) SwitchListTile(contentPadding: EdgeInsets.zero, value: samakan, activeThumbColor: Colors.white, activeTrackColor: merah, title: Text('Samakan saldo ${namaDompet(d)}', style: tebal), subtitle: Text('Menjadi ${rp(widget.saldoAkhir!)}, sesuai saldo ${tglP(widget.tglAkhir)}', style: TextStyle(fontSize: 14, color: w.redup)), onChanged: (x) => setState(() => samakan = x)),
      const SizedBox(height: 12), Panel(child: Column(children: [Kv('Masuk', rp(j('masuk')), warna: w.biru), Kv('Keluar', rp(j('keluar'))), if (j('pindah') > 0) Kv('Pindah dana', rp(j('pindah')))])),
      if (baru.isEmpty) Padding(padding: const EdgeInsets.only(top: 20), child: Text('Semuanya sudah tercatat.', style: TextStyle(color: w.redup))),
    ], bawah = <Widget>[if (ganda.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 20), child: Baris(ikon: Icons.done_all_rounded, biru: true, judulnya: '${ganda.length} sudah tercatat', ket: lihatGanda ? 'Centang kalau ternyata berbeda' : 'Tidak akan dicatat dua kali', aksi: Icon(lihatGanda ? Icons.expand_less : Icons.expand_more), onTap: () => setState(() => lihatGanda = !lihatGanda))), if (lihatGanda) for (final x in ganda) _baris(x)];
    final semua = [...atas, ...isi, ...bawah]; final adaTanya = baru.where((x) => x.tipe == null).length;
    return Scaffold(appBar: AppBar(title: Text(widget.judulnya), actions: [if (baru.isNotEmpty) TextButton(onPressed: () => setState(() { final x = baru.any((x) => x.siap && !x.pilih); for (final y in baru) { if (y.siap) y.pilih = x; } }), child: Text(baru.any((x) => x.siap && !x.pilih) ? 'Pilih semua' : 'Lepas semua', style: tebal.copyWith(color: w.aksen)))]),
      body: ListView.builder(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), itemCount: semua.length, itemBuilder: (_, i) => semua[i]),
      bottomNavigationBar: DecoratedBox(decoration: BoxDecoration(color: w.bg, border: Border(top: BorderSide(color: w.garis))), child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [if (adaTanya > 0) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('$adaTanya transaksi belum jelas masuk atau keluar.', style: TextStyle(fontSize: 14, color: w.redup))), Tombol(pilihDulu ? 'Pilih dompetnya dulu' : p.isNotEmpty ? 'Simpan ${p.length} transaksi' : baru.isEmpty || widget.tanyaSisa ? 'Selesai' : 'Belum ada yang dipilih', sibuk || pilihDulu || p.isEmpty && baru.isNotEmpty && !widget.tanyaSisa ? null : _simpan, penuh: true)])))));
  }
}
