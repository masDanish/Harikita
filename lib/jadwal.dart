import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'agenda.dart';
import 'asli.dart';
import 'bahasa.dart';
import 'cari.dart';
import 'dokumen.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'kalender.dart';
import 'liburan.dart' show bukaTrip;
import 'notif.dart';
import 'suara.dart' show dengar;
import 'tema.dart';

typedef Pindah = void Function(int, [String?]);
/// Bagian Jadwal yang terbuka: agenda, tugas, atau dokumen.
final tabJadwal = ValueNotifier('agenda');
/// Tanggal yang diminta tampil di agenda, misalnya setelah acara baru tersimpan.
final hariJadwal = ValueNotifier<String?>(null);
String judulHari(String t) => switch (hariKe(t)) { 0 => 'Hari ini', 1 => 'Besok', -1 => 'Kemarin', _ => tglHari(t) };
Color warnaAcara(Warna w, Acara a) => a.warna != null ? Color(a.warna!) : switch (a.asal) { 'danish' => w.aksen, 'liburan' || 'rencana' => w.batangBiru, 'tugas' => w.g ? emas : const Color(0xFFC98A0C), 'dok' => const Color(0xFF8A6BB8), _ => w.redup };

// ---------- Menambah dan mengubah ----------
Future<void> ucapkanJadwal(BuildContext c) async { final s = await dengar('Misalnya: rapat besok jam 2 siang'); if (s.isEmpty || !c.mounted) return; await isiAcara(c, kalimat: s.firstWhere((x) => adaJadwal(x), orElse: () => s.first)); }
/// Kalimatnya menyebut tanggal, jam, atau pengulangan.
bool adaJadwal(String s) { final r = bacaJadwal(s, hariIni); return r.jam.isNotEmpty || r.ulang.isNotEmpty || r.tgl != hariIni || RegExp(r'hari ini|sekarang|nanti', caseSensitive: false).hasMatch(s); }
/// "Hanya tanggal ini" atau semuanya, untuk acara yang berulang. Null bila batal.
Future<bool?> _satuSaja(BuildContext c, String t) => showDialog<bool>(context: c, builder: (c) => AlertDialog(title: Text('Acara ini berulang', style: judul(22, c.w.ink)), content: Text('$t hanya pada tanggal ini, atau semua kejadiannya?'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text('Batal', style: TextStyle(color: c.w.ink))), TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Semua', style: TextStyle(color: c.w.aksen))), TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Tanggal ini', style: TextStyle(color: c.w.aksen)))]));

/// Akhir acara ikut bergeser saat mulainya diubah, supaya lamanya tetap.
Doc geserAkhir(String n, String lama, Doc v) {
  final t = v.s('tgl'), jam = v.s('jam'), s = v.s('sampai'), z = v.s('tglAkhir'); if (lama.isEmpty) return const {}; if (n == 'tgl') { if (z.isEmpty) return const {}; final d = tg(z); return {'tglAkhir': ymd(DateTime(d.year, d.month, d.day + selisih(lama, t)))}; }
  if (n != 'jam' || jam.isEmpty || s.isEmpty) return const {}; DateTime w(String a, String b) => DateTime.parse('${a}T$b:00Z'); final awal = w(t, lama); var x = w(z.isEmpty ? t : z, s); if (z.isEmpty && x.isBefore(awal)) x = x.add(const Duration(days: 1));
  x = x.add(w(t, jam).difference(awal)); final akhir = ymd(x); return {'sampai': '${p2(x.hour)}:${p2(x.minute)}', 'tglAkhir': z.isEmpty || akhir == t ? '' : akhir};
}
/// Formulir acara. [lama] satu kejadian di agenda, [kalimat] diuraikan menjadi isian.
Future<void> isiAcara(BuildContext c, {Acara? lama, String? kalimat, String? tgl}) async {
  final google = lama?.asal == 'google', u = kalimat == null ? null : bacaJadwal(kalimat, hariIni), dasar = lama == null || google ? null : db.get(lama.id), penuh = lama?.penuh ?? false; if (lama != null && !google && dasar == null) return;
  var satu = false; if (lama != null && lama.ulang.isNotEmpty) { final x = await _satuSaja(c, 'Ubah'); if (x == null || !c.mounted) return; satu = x; }
  final ulangLama = lama == null ? '' : google ? ulangDari(lama.ulang, lama.tgl) : lama.ulang, menit = google ? await Asli.ingatAcara(int.parse(lama!.id)) : null, ingatLama = google ? ingatDari(menit, penuh) : dasar?.s('ingat') ?? ''; if (!c.mounted) return;
  final tulis = Kalender.aktif && lama == null ? Kalender.bisaTulis : const <Kal>[], bawaan = db.lokal['ingatAcara'] is String ? db.lokal.s('ingatAcara') : '30', jalan = lama == null ? null : tautanAcara(lama);
  final o = await isian(c, lama == null ? 'Acara baru' : 'Ubah acara', [
    const F('judul', 'Nama acara', wajib: true), F('tgl', 'Tanggal', t: T.tanggal, wajib: true, def: tgl ?? hariIni), const F('jam', 'Jam mulai', t: T.jam, h: 'Kosongkan untuk acara seharian'), const F('sampai', 'Jam selesai', t: T.jam), const F('tglAkhir', 'Sampai tanggal', t: T.tanggal, h: 'Diisi kalau lebih dari satu hari'),
    if (!satu) F('ulang', 'Pengulangan', t: T.pilih, o: {...pengulangan, if (ulangLama == 'lain') 'lain': 'Biarkan seperti di Google Calendar'}), F('ingat', 'Pengingat', t: T.pilih, h: 'Acara seharian diingatkan sehari sebelumnya, pukul 18:00', o: {...pilihanIngat, if (ingatLama.isNotEmpty && !pilihanIngat.containsKey(ingatLama)) ingatLama: '$ingatLama menit sebelumnya'}, def: bawaan), const F('lokasi', 'Tempat'), const F('ket', 'Catatan', t: T.area),
    if (tulis.isNotEmpty) F('kal', 'Simpan di', t: T.pilih, o: {for (final k in tulis) '${k.id}': k.nama, '': 'Harikita saja'}, def: '${Kalender.utama?.id ?? ''}'),
  ], nilai: lama != null ? {'judul': lama.judul, 'tgl': lama.tgl, 'jam': lama.jam, 'sampai': penuh || lama.akhir == lama.mulai ? '' : lama.akhir.substring(11, 16), 'tglAkhir': lama.tglAkhir == lama.tgl ? '' : lama.tglAkhir, 'ulang': ulangLama, 'ingat': ingatLama, 'lokasi': lama.lokasi, 'ket': lama.ket} : u == null ? null : {'judul': u.judul, 'tgl': u.tgl, 'jam': u.jam, 'sampai': u.sampai, 'lokasi': u.lokasi, 'ulang': u.ulang},
    hapus: lama != null, ikut: geserAkhir, atas: kalimat == null ? (jalan == null ? null : (_) => jalan) : (_) => Row(children: [Icon(Icons.notes_rounded, size: 20, color: c.w.aksen), const SizedBox(width: 8), Expanded(child: Text('"$kalimat"', style: TextStyle(color: c.w.redup)))]),
    cek: (o) => o.s('tglAkhir').isNotEmpty && o.s('tglAkhir').compareTo(o.s('tgl')) < 0 ? 'Tanggal selesainya lebih awal dari tanggal mulai.' : o.s('jam').isEmpty && o.s('sampai').isNotEmpty ? 'Isi jam mulainya juga.' : null);
  if (o == null || !c.mounted) return; if (o['__hapus'] == true) return _hapusAcara(c, lama!, satu);
  if (o['tglAkhir'] == o['tgl']) o['tglAkhir'] = ''; final k = o.remove('kal') as String?; if (lama == null) await db.setelLokal({'ingatAcara': o['ingat']});
  try {
    if (google || (k ?? '').isNotEmpty) { await Kalender.simpan(o, lama: lama, satu: satu, kal: k == null ? null : int.parse(k), ingatTetap: google && penuh && o.s('jam').isEmpty && o['ingat'] == ingatLama); pesan('${o['judul']} tersimpan di Google Calendar'); }
    else if (lama == null) { await db.put({...o, 'k': 'acara'}); pesan('${o['judul']}, ${kapan(o.s('tgl'))}'); }
    else if (satu) { await db.putBanyak({lama.id: {...dasar!, 'kecuali': [...dasar.l<String>('kecuali'), lama.tgl]}, db.baru(): {...o, 'ulang': '', 'k': 'acara'}}); }
    else { final n = selisih(lama.tgl, o.s('tgl')), d = tg(dasar!.s('tgl')), z = o.s('tglAkhir').isEmpty ? 0 : selisih(o.s('tgl'), o.s('tglAkhir')); await db.put({...dasar, ...o, if (lama.ulang.isNotEmpty) ...{'tgl': ymd(DateTime(d.year, d.month, d.day + n)), 'tglAkhir': z == 0 ? '' : ymd(DateTime(d.year, d.month, d.day + n + z)), if (n != 0) 'kecuali': <String>[]}}); }
    if (lama == null || !satu && lama.ulang.isEmpty) hariJadwal.value = o.s('tgl'); if (!google && (k ?? '').isEmpty && o.s('ingat').isNotEmpty) await Notif.minta();
  } catch (e) {
    debugPrint('acara: $e'); if (lama != null) return pesan('Perubahannya belum tersimpan. Coba lagi.');
    await db.put({...o, 'k': 'acara'}); pesan('Google Calendar belum bisa menyimpan, jadi ${o['judul']} disimpan di Harikita dulu.');
  }
}
Future<void> _hapusAcara(BuildContext c, Acara a, bool satu) async {
  if (a.asal != 'google') { final d = db.get(a.id)!; satu ? await db.put({...d, 'kecuali': [...d.l<String>('kecuali'), a.tgl]}) : await db.buang([a.id]); pesan('${a.judul} dihapus', urung: () => db.put(d)); return; }
  if (!await yakin(c, 'Hapus ${a.judul}?', satu ? 'Kejadian tanggal ${tglPendek(a.tgl)} dihapus juga dari Google Calendar.' : a.ulang.isEmpty ? 'Acaranya dihapus juga dari Google Calendar.' : 'Semua kejadiannya dihapus juga dari Google Calendar.', 'Hapus')) return;
  try { await Kalender.hapus(a, satu: satu); pesan('${a.judul} dihapus'); } catch (e) { debugPrint('hapus acara: $e'); pesan('Acaranya belum terhapus. Coba lagi.'); }
}
Future<void> isiTugas(BuildContext c, {Doc? lama, String? kalimat}) async {
  final u = kalimat == null ? null : bacaJadwal(kalimat, hariIni);
  final o = await isian(c, lama == null ? 'Tugas baru' : 'Ubah tugas', [const F('judul', 'Yang perlu dikerjakan', wajib: true), const F('tgl', 'Tanggal', t: T.tanggal), const F('jam', 'Jam', t: T.jam, h: 'Tanpa jam, diingatkan pukul 08:00'), const F('ulang', 'Pengulangan', t: T.pilih, o: pengulangan), const F('cat', 'Catatan')], nilai: lama ?? (u == null ? null : {'judul': u.judul, 'tgl': adaJadwal(kalimat!) ? u.tgl : '', 'jam': u.jam, 'ulang': u.ulang}), hapus: lama != null, cek: (o) => o.s('tgl').isEmpty && (o.s('jam').isNotEmpty || o.s('ulang').isNotEmpty) ? 'Pilih tanggalnya dulu.' : null);
  if (o == null) return; if (o['__hapus'] == true) { await db.buang([lama!.s('id')]); pesan('${lama['judul']} dihapus', urung: () => db.put(lama)); return; }
  await db.put({'selesai': false, 'beres': '', ...?lama, ...o, 'hari': o.s('tgl').isEmpty ? 0 : int.parse(o.s('tgl').substring(8, 10)), 'k': 'tugas'}); if (o.s('tgl').isNotEmpty) await Notif.minta();
}

// ---------- Baris agenda ----------
void bukaAcara(BuildContext c, Acara a, Pindah pindah) { switch (a.asal) { case 'google': a.ubah ? isiAcara(c, lama: a) : _lihatAcara(c, a); case 'danish': isiAcara(c, lama: a); case 'tugas': isiTugas(c, lama: db.get(a.id)); case 'liburan' || 'rencana': bukaTrip(c, a.id); case 'dok': bukaDok(c, a.id); default: pindah(1, a.asal); } }
Future<void> _lihatAcara(BuildContext c, Acara a) => showModalBottomSheet<void>(context: c, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
  Text(a.judul, style: judul(26, c.w.ink)), const SizedBox(height: 10), Text(a.tglAkhir == a.tgl ? tglHari(a.tgl) : '${tglHari(a.tgl)} sampai ${tglHari(a.tglAkhir)}', style: tebal), if (!a.penuh) Text(a.akhir == a.mulai ? a.jam : '${a.jam} sampai ${a.akhir.substring(11, 16)}'), if (a.lokasi.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(a.lokasi)), if (a.ket.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(polos(a.ket))), if (tautanAcara(a) case final t?) Padding(padding: const EdgeInsets.only(top: 14), child: t), const SizedBox(height: 8), Text('${Kalender.dari(a.kal)?.nama ?? 'Google Calendar'}, hanya bisa dilihat', style: TextStyle(fontSize: 14, color: c.w.redup)), const SizedBox(height: 16), Tombol('Buka di aplikasi kalender', () async { Navigator.pop(c); if (!await Asli.bukaAcara(int.parse(a.id), a.begin)) pesan('Aplikasi kalender tidak ditemukan.'); }, gaya: Gaya.lembut, penuh: true)]))));
/// Tombol peta untuk tempatnya dan tombol tautan untuk rapat daring. Nama situsnya ditulis supaya jelas mau dibuka ke mana.
Widget? tautanAcara(Acara a) {
  final url = RegExp(r'https://[^\s<>"]+').firstMatch('${a.lokasi} ${a.ket}')?[0]?.replaceAll('&amp;', '&'), situs = url == null ? '' : Uri.tryParse(url)?.host ?? '', tempat = a.lokasi.replaceAll(RegExp(r'https?://\S+'), '').trim();
  if (situs.isEmpty && tempat.isEmpty) return null;
  return Wrap(spacing: 10, runSpacing: 10, children: [if (situs.isNotEmpty) Tombol('Buka $situs', () => Asli.tautan(url!), gaya: Gaya.lembut, ikon: Icons.open_in_new_rounded), if (tempat.isNotEmpty) Tombol('Buka di peta', () async { if (!await Asli.peta(tempat)) pesan('Aplikasi peta tidak ditemukan.'); }, gaya: Gaya.lembut, ikon: Icons.place_outlined)]);
}
/// Keterangan acara Google kadang berupa HTML.
String polos(String s) => s.replaceAll(RegExp(r'<br\s*/?>|</p>|</li>', caseSensitive: false), '\n').replaceAll(RegExp(r'</?[a-zA-Z][^>]{0,400}>'), '').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
Future<void> centang(BuildContext c, Doc t) async { HapticFeedback.mediumImpact(); final u = await selesaikanTugas(t); if (!t.b('selesai')) pesan(t.s('ulang').isEmpty || t.s('tgl').isEmpty ? '${t['judul']} selesai' : '${t['judul']} selesai, berikutnya ${tglPendek(db.get(t.s('id'))!.s('tgl'))}', urung: u); }
class BarisAcara extends StatelessWidget {
  const BarisAcara(this.a, this.tgl, this.pindah, {super.key}); final Acara a; final String tgl; final Pindah pindah;
  @override
  Widget build(BuildContext context) {
    final w = context.w, j = kataJam(a, tgl), kal = a.asal == 'google' ? Kalender.dari(a.kal)?.nama ?? '' : '', asal = switch (a.asal) { 'tugas' => 'Tugas', 'tagihan' => a.selesai ? 'Tagihan, sudah lunas' : 'Tagihan', 'langganan' => 'Langganan', 'liburan' => 'Liburan', 'dok' => 'Dokumen', _ => '' }, t = a.asal == 'tugas' ? db.get(a.id) : null, grup = Grup.di(context);
    final ket = [if (j.isNotEmpty) j, if (a.lokasi.isNotEmpty) a.lokasi, if (asal.isNotEmpty) asal, if (const {'tagihan', 'langganan', 'utang', 'rencana'}.contains(a.asal) || a.asal == 'liburan' && a.ket.isNotEmpty && a.ket != a.judul) a.ket, if (kal.isNotEmpty && kal != Kalender.utama?.nama && !kal.contains('@')) kal].join('. ');
    return InkWell(onTap: () => bukaAcara(context, a, pindah), borderRadius: grup ? null : BorderRadius.circular(12), child: Container(constraints: const BoxConstraints(minHeight: 60), padding: EdgeInsets.fromLTRB(grup ? (t != null ? 8 : 16) : 0, 10, grup ? 16 : 0, 10), decoration: grup ? null : BoxDecoration(border: Border(bottom: BorderSide(color: w.garis))), child: Row(children: [
      if (t != null) Checkbox(value: a.selesai, activeColor: merah, semanticLabel: 'Selesai ${a.judul}', onChanged: (_) => centang(context, t)) else Container(width: 4, height: 36, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: warnaAcara(w, a), borderRadius: BorderRadius.circular(3))),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.judul, style: tebal.copyWith(fontSize: 16, color: a.selesai ? w.redup : null, decoration: a.selesai && t != null ? TextDecoration.lineThrough : null)), if (ket.isNotEmpty) Text(ket, style: TextStyle(fontSize: 14, color: w.redup))])), if (a.ulang.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 8), child: Icon(Icons.repeat_rounded, size: 17, color: w.redup, semanticLabel: 'Berulang')),
    ])));
  }
}

// ---------- Halaman ----------
class HalamanJadwal extends StatefulWidget { const HalamanJadwal(this.pindah, {super.key}); final Pindah pindah; @override State<HalamanJadwal> createState() => _HalamanJadwalState(); }
class _HalamanJadwalState extends State<HalamanJadwal> {
  String pilih = hariIni, ym = hariIni.substring(0, 7); bool semuaSelesai = false; final kalimat = TextEditingController(), tugas = TextEditingController();
  @override
  void initState() { super.initState(); hariJadwal.value = null; hariJadwal.addListener(_ke); _muat(); }
  void _ke() { final t = hariJadwal.value; if (t == null) return; hariJadwal.value = null; if (mounted) { setState(() { pilih = t; ym = t.substring(0, 7); }); _muat(); } }
  @override
  void dispose() { hariJadwal.removeListener(_ke); kalimat.dispose(); tugas.dispose(); super.dispose(); }
  void _muat() => Kalender.muat('${geserBulan(ym, -1)}-20', '${geserBulan(ym, 1)}-28');
  void _bulan(int n) { setState(() { ym = geserBulan(ym, n); pilih = ym == hariIni.substring(0, 7) ? hariIni : '$ym-01'; }); _muat(); }
  void _hari(String t) { HapticFeedback.selectionClick(); setState(() { pilih = t; ym = t.substring(0, 7); }); }
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: ListenableBuilder(listenable: Listenable.merge([db, tabJadwal, Kalender.keadaan]), builder: (context, _) { final t = tabJadwal.value, n = kelompokTugas(), sisa = n.lewat.length + n.kini.length; return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
    Padding(padding: const EdgeInsets.only(top: 12, bottom: 8), child: Row(children: [Expanded(child: Semantics(header: true, child: Text('Jadwal', style: judul(28, context.w.ink)))), IconButton(tooltip: 'Cari', onPressed: () => bukaCari(context, widget.pindah), icon: Icon(Icons.search_rounded, color: context.w.ink)), IconButton(tooltip: 'Google Calendar', onPressed: () => bukaKalender(context), icon: Icon(Kalender.aktif ? Icons.event_available_outlined : Icons.edit_calendar_outlined, color: context.w.ink))])),
    Segmen({'agenda': 'Agenda', 'tugas': sisa > 0 ? 'Tugas ($sisa)' : 'Tugas', 'dokumen': 'Dokumen'}, t, (x) => tabJadwal.value = x), const SizedBox(height: 8),
    ...switch (t) { 'tugas' => _tugas(context, n), 'dokumen' => dokumenku(context), _ => _agenda(context) },
  ]); }));

  Widget _ketik(BuildContext c, TextEditingController t, String ajakan, String label, Future<void> Function(String) f, Future<void> Function() suara) => Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: TextField(controller: t, textCapitalization: TextCapitalization.sentences, textInputAction: TextInputAction.done, onSubmitted: (x) async { if (x.trim().isEmpty) return; t.clear(); await f(x.trim()); }, decoration: InputDecoration(hintText: ajakan, suffixIcon: ListenableBuilder(listenable: t, builder: (_, _) => t.text.trim().isEmpty ? IconButton(tooltip: 'Ucapkan', onPressed: suara, icon: Icon(Icons.mic_none_rounded, color: c.w.aksen)) : IconButton(tooltip: label, onPressed: () async { final x = t.text.trim(); t.clear(); FocusScope.of(c).unfocus(); await f(x); }, icon: Icon(Icons.arrow_circle_up_rounded, color: c.w.aksen))))));

  List<Widget> _agenda(BuildContext c) {
    final w = c.w, awal = '$ym-01', akhir = tglDiBulan(ym, 31), dua = ymd(DateTime(tg(pilih).year, tg(pilih).month, tg(pilih).day + 14)), z = dua.compareTo(akhir) > 0 ? dua : akhir, A = agenda(awal.compareTo(pilih) < 0 ? awal : pilih, z, luar: Kalender.aktif ? Kalender.isi : const []), H = A[pilih] ?? const <Acara>[], lanjut = [for (final t in A.keys) if (t.compareTo(pilih) > 0 && t.compareTo(dua) <= 0 && A[t]!.any((a) => a.tgl == t)) t]..sort();
    return [
      Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), decoration: hiasKartu(c), child: Column(children: [
        Row(children: [const SizedBox(width: 8), Expanded(child: Text(namaBulan(ym), style: judul(20, w.ink))), if (pilih != hariIni) Tautan('Hari ini', () { _hari(hariIni); _muat(); }), IconButton(tooltip: 'Bulan sebelumnya', onPressed: () => _bulan(-1), icon: const Icon(Icons.chevron_left_rounded)), IconButton(tooltip: 'Bulan berikutnya', onPressed: () => _bulan(1), icon: const Icon(Icons.chevron_right_rounded))]),
        GestureDetector(onHorizontalDragEnd: (d) { final v = d.primaryVelocity ?? 0; if (v.abs() > 200) _bulan(v < 0 ? 1 : -1); }, child: AnimatedSwitcher(duration: Duration(milliseconds: c.tenang ? 0 : 240), switchInCurve: kurva, child: PetakBulan(ym, A, pilih, _hari, key: ValueKey(ym)))),
      ])),
      if (!Kalender.aktif && !db.lokal.b('tanpaKalender')) Padding(padding: const EdgeInsets.only(top: 10), child: Material(color: w.tintBiru, borderRadius: BorderRadius.circular(16), child: InkWell(onTap: () => sambungKalender(c), borderRadius: BorderRadius.circular(16), child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 4, 10), child: Row(children: [Icon(Icons.event_available_outlined, color: w.biru), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Hubungkan Google Calendar', style: tebal), Text('Acaranya tampil di sini, dan sebaliknya', style: TextStyle(fontSize: 14, color: w.redup))])), IconButton(tooltip: 'Nanti saja', onPressed: () => db.setelLokal({'tanpaKalender': true}), icon: Icon(Icons.close, size: 20, color: w.ink))]))))),
      if (Kalender.aktif && Kalender.galat) Padding(padding: const EdgeInsets.only(top: 14), child: Panel(child: Row(children: [Icon(Icons.error_outline, color: w.aksen), const SizedBox(width: 10), const Expanded(child: Text('Kalender HP belum bisa dibaca.')), TextButton(onPressed: Kalender.segarkan, child: Text('Coba lagi', style: tebal.copyWith(color: w.aksen)))]))),
      _ketik(c, kalimat, 'Rapat besok jam 2 siang', 'Buat acara', (x) => isiAcara(c, kalimat: x), () => ucapkanJadwal(c)),
      Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [Expanded(child: Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.end, children: [Text(judulHari(pilih), style: judul(21, w.ink)), if (hariKe(pilih).abs() <= 1) Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(tglHari(pilih), style: TextStyle(color: w.redup)))])), IconButton(tooltip: 'Tambah acara', onPressed: () => isiAcara(c, tgl: pilih), icon: Icon(Icons.add_circle_outline, color: w.aksen))])),
      if (H.isNotEmpty) Muncul(key: ValueKey(pilih), Grup([for (final a in H) BarisAcara(a, pilih, widget.pindah)])) else Padding(padding: const EdgeInsets.only(top: 4), child: Text('Tidak ada acara.', style: TextStyle(color: w.redup))),
      for (final t in lanjut.take(8)) ...[Padding(padding: const EdgeInsets.only(top: 20, bottom: 8), child: Text(hariKe(t) == 1 ? 'Besok, ${tglHari(t)}' : tglHari(t), style: tebal.copyWith(fontSize: 14, color: w.redup))), Grup([for (final a in A[t]!) if (a.tgl == t) BarisAcara(a, t, widget.pindah)])],
    ];
  }

  List<Widget> _tugas(BuildContext c, ({List<Doc> lewat, List<Doc> kini, List<Doc> nanti, List<Doc> bebas, List<Doc> selesai}) n) {
    final w = c.w; Widget br(Doc t) => _BarisTugas(t, key: ValueKey(t['id'])); List<Widget> bagian(String j, List<Doc> d) => d.isEmpty ? const [] : [Kepala(j, kecil: true), Grup([for (final t in d) br(t)])]; final kosong = n.lewat.isEmpty && n.kini.isEmpty && n.nanti.isEmpty && n.bebas.isEmpty;
    return [
      _ketik(c, tugas, 'Bayar pajak hari Jumat', 'Tambah tugas', (x) async { final r = bacaJadwal(x, hariIni), ada = adaJadwal(x), id = await db.put({'k': 'tugas', 'judul': r.judul.isEmpty ? x : r.judul, 'tgl': ada ? r.tgl : '', 'jam': r.jam, 'ulang': r.ulang, 'hari': ada ? int.parse(r.tgl.substring(8, 10)) : 0, 'cat': r.lokasi, 'selesai': false, 'beres': ''}); pesan(ada ? '${r.judul.isEmpty ? x : r.judul}, ${kapan(r.tgl)}${r.jam.isEmpty ? '' : ' ${r.jam}'}' : 'Tugas tersimpan', urung: () => db.buang([id])); if (ada) await Notif.minta(); }, () async { final s = await dengar('Misalnya: bayar pajak hari Jumat'); if (s.isNotEmpty && c.mounted) await isiTugas(c, kalimat: s.first); }),
      if (kosong) Kosong('Belum ada tugas', 'Tulis yang perlu dikerjakan di atas. Sebut tanggal atau jamnya, dan Harikita mengingatkan.'),
      ...bagian('Terlewat', n.lewat), ...bagian('Hari ini', n.kini), ...bagian('Berikutnya', n.nanti), ...bagian('Tanpa tanggal', n.bebas),
      if (n.selesai.isNotEmpty) ...[Kepala('Selesai', kecil: true, aksi: TextButton(onPressed: () => setState(() => semuaSelesai = !semuaSelesai), child: Text(semuaSelesai ? 'Sembunyikan' : 'Tampilkan ${n.selesai.length}', style: tebal.copyWith(color: w.aksen)))), if (semuaSelesai) ...[Grup([for (final t in n.selesai.take(60)) br(t)]), const SizedBox(height: 12), Tombol('Hapus yang selesai', () async { final d = [...n.selesai]; await db.buang([for (final t in d) t.s('id')]); pesan('${d.length} tugas selesai dihapus', urung: () => db.putBanyak({for (final t in d) t.s('id'): t})); }, gaya: Gaya.lembut)]],
    ];
  }
}
class _BarisTugas extends StatelessWidget {
  const _BarisTugas(this.t, {super.key}); final Doc t;
  @override
  Widget build(BuildContext context) { final w = context.w, x = t.b('selesai'), lewat = !x && t.s('tgl').isNotEmpty && t.s('tgl').compareTo(hariIni) < 0, ket = [if (x) 'Selesai ${tglPendek(t.s('beres'))}' else if (t.s('tgl').isNotEmpty) '${judulHari(t.s('tgl'))}${t.s('jam').isEmpty ? '' : ', ${t['jam']}'}', if (!x && t.s('ulang').isNotEmpty) pengulangan[t['ulang']] ?? '', if (t.s('cat').isNotEmpty) t.s('cat')].join('. ');
    return InkWell(onTap: () => isiTugas(context, lama: t), child: Container(constraints: const BoxConstraints(minHeight: 60), padding: const EdgeInsets.fromLTRB(8, 8, 16, 8), child: Row(children: [Checkbox(value: x, activeColor: merah, semanticLabel: 'Selesai ${t['judul']}', onChanged: (_) => centang(context, t)), const SizedBox(width: 4), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.s('judul'), style: tebal.copyWith(fontSize: 16, color: x ? w.redup : null, decoration: x ? TextDecoration.lineThrough : null)), if (ket.isNotEmpty) Text(ket, style: TextStyle(fontSize: 14, color: lewat ? w.aksen : w.redup))]))])));
  }
}
/// Kalender satu bulan. Titik di bawah tanggal menandai isinya, latar biru menandai hari liburan.
class PetakBulan extends StatelessWidget {
  const PetakBulan(this.ym, this.isi, this.pilih, this.tekan, {super.key}); final String ym, pilih; final Map<String, List<Acara>> isi; final ValueChanged<String> tekan;
  @override
  Widget build(BuildContext context) {
    final w = context.w, geser = tg('$ym-01').weekday - 1, n = int.parse(tglDiBulan(ym, 31).substring(8)), baris = ((geser + n) / 7).ceil();
    Widget sel(int i) {
      final h = i - geser + 1; if (h < 1 || h > n) return const Expanded(child: SizedBox(height: 46)); final t = '$ym-${p2(h)}', A = isi[t] ?? const <Acara>[], aktif = t == pilih, kini = t == hariIni, libur = A.any((a) => a.asal == 'liburan'), W = <Color>{for (final a in A) if (a.asal != 'liburan' && !a.selesai) warnaAcara(w, a)}.take(3);
      return Expanded(child: Semantics(button: true, selected: aktif, label: '${tglHari(t)}${kini ? ', hari ini' : ''}${A.isEmpty ? '' : ', ${A.length} kegiatan'}', child: ExcludeSemantics(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => tekan(t), child: Container(height: 46, margin: const EdgeInsets.symmetric(vertical: 1), color: libur ? w.tintBiru : null, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 180), width: 32, height: 32, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: aktif ? merah : null, border: kini && !aktif ? Border.all(color: w.aksen, width: 1.6) : null), child: FittedBox(child: Text('$h', style: tebal.copyWith(fontSize: 15, color: aktif ? Colors.white : kini || i % 7 == 6 ? w.aksen : w.ink)))),
        SizedBox(height: 7, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final c in W) Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1.2), decoration: BoxDecoration(color: c, shape: BoxShape.circle))])),
      ]))))));
    }
    return Column(children: [ExcludeSemantics(child: Row(children: [for (final (i, x) in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'].indexed) Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: FittedBox(fit: BoxFit.scaleDown, child: Text(x, style: TextStyle(fontSize: 13, color: i == 6 ? w.aksen : w.redup)))))])), for (var b = 0; b < baris; b++) Row(children: [for (var i = 0; i < 7; i++) sel(b * 7 + i)])]);
  }
}
/// Kegiatan hari ini dan besok di beranda. Null bila tidak ada.
Widget? panelHariIni(BuildContext c, Pindah pindah) {
  final besok = ymd(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1)), A = agenda(hariIni, besok, luar: Kalender.aktif ? Kalender.isi : const []), jam = '${p2(DateTime.now().hour)}:${p2(DateTime.now().minute)}'; bool pilih(Acara a, String t) => const {'google', 'danish', 'tugas', 'rencana'}.contains(a.asal) && !a.selesai && (a.penuh || t != hariIni || a.tglAkhir != a.tgl || a.akhir.substring(11, 16).compareTo(jam) >= 0 || a.asal == 'tugas');
  final kini = [for (final a in A[hariIni] ?? const <Acara>[]) if (pilih(a, hariIni)) a], nanti = [for (final a in A[besok] ?? const <Acara>[]) if (pilih(a, besok) && !kini.contains(a)) a], lewat = kelompokTugas().lewat; if (kini.isEmpty && nanti.isEmpty && lewat.isEmpty) return null;
  void buka([String t = 'agenda']) { tabJadwal.value = t; pindah(3); }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Kepala(kini.isEmpty && lewat.isEmpty && nanti.isNotEmpty ? 'Besok' : 'Hari ini', kecil: true, aksi: Tautan('Jadwal', buka)),
    if (kini.isNotEmpty || lewat.isNotEmpty) Grup([if (lewat.isNotEmpty) Baris(ikon: Icons.assignment_late_outlined, judulnya: lewat.length == 1 ? lewat.first.s('judul') : '${lewat.length} tugas terlewat', ket: lewat.length == 1 ? 'Tugas ini sudah terlewat' : 'Buka untuk menandai selesai', telat: true, onTap: () => buka('tugas')), for (final a in kini.take(5)) BarisAcara(a, hariIni, pindah)]),
    if (nanti.isNotEmpty) ...[if (kini.isNotEmpty || lewat.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text('Besok', style: tebal.copyWith(fontSize: 14, color: c.w.redup))), Grup([for (final a in nanti.take(kini.isEmpty ? 4 : 2)) BarisAcara(a, besok, pindah)])]]);
}

// ---------- Google Calendar ----------
Future<void> sambungKalender(BuildContext c) async {
  if (!await Kalender.hubungkan()) { if (c.mounted && await yakin(c, 'Izin kalender belum diberikan', 'Harikita perlu izin Kalender untuk menampilkan dan menambah acara. Buka pengaturan aplikasi, lalu pilih Izin dan Kalender.', 'Buka pengaturan')) await Asli.infoAplikasi(); return; }
  if (!c.mounted) return; final n = db.all('acara').length, k = Kalender.utama; if (!Kalender.daftar.any((k) => k.google)) { await bukaKalender(c); return; }
  if (n > 0 && k != null && await yakin(c, 'Pindahkan $n acara?', 'Acara yang sudah ada di Harikita dipindahkan ke ${k.nama}, supaya muncul juga di Google Calendar.', 'Pindahkan')) { try { await Kalender.pindahkan(k.id); } catch (e) { debugPrint('pindahkan: $e'); pesan('Sebagian acara belum terpindah.'); } } pesan('Google Calendar terhubung');
}
Future<void> bukaKalender(BuildContext c) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const HalamanKalender()));
class HalamanKalender extends StatefulWidget { const HalamanKalender({super.key}); @override State<HalamanKalender> createState() => _HalamanKalenderState(); }
class _HalamanKalenderState extends State<HalamanKalender> with WidgetsBindingObserver {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.resumed) Kalender.mulai(); }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([db, Kalender.keadaan]), builder: (context, _) {
    final w = context.w, D = Kalender.daftar, google = D.where((k) => k.google).toList(), akun = {for (final k in google) k.akun}, mati = google.where((k) => !k.sinkron && k.utama).toList(), sembunyi = Kalender.sembunyi, u = Kalender.utama; const cara = 'Harikita membaca kalender di HP ini. Yang menyamakannya dengan Google Calendar adalah akun Google di HP, jadi Harikita tidak pernah meminta kata sandi Google.';
    return Scaffold(appBar: AppBar(title: const Text('Google Calendar')), body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      if (!Kalender.aktif) Panel(biru: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Belum terhubung', style: judul(22, w.ink)), const SizedBox(height: 6), const Text('Setelah terhubung, acara dari Google Calendar tampil di Jadwal, dan acara yang dibuat di Harikita muncul di Google Calendar pada semua perangkat Anda.'), const SizedBox(height: 14), Tombol('Hubungkan', () => sambungKalender(context))]))
      else if (google.isEmpty) Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Akun Google belum ada di kalender HP', style: judul(20, w.ink)), const SizedBox(height: 6), const Text('Buka pengaturan akun, pilih akun Google, lalu nyalakan sinkronisasi Kalender. Setelah itu kembali ke sini.'), const SizedBox(height: 14), Wrap(spacing: 10, runSpacing: 10, children: [Tombol('Buka pengaturan akun', () async { if (!await Asli.bukaAkun()) pesan('Buka Pengaturan HP, lalu cari Akun.'); }), Tombol('Periksa lagi', Kalender.segarkan, gaya: Gaya.lembut)])]))
      else ...[
        Panel(biru: true, child: Row(children: [Icon(Icons.event_available_outlined, color: w.biru, size: 28), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Terhubung', style: judul(20, w.ink)), Text(akun.join(', '))]))])),
        if (mati.isNotEmpty) Baris(ikon: Icons.sync_problem_outlined, judulnya: 'Sinkronisasi ${mati.first.nama} mati', ket: 'Nyalakan di pengaturan akun supaya acaranya sampai ke Google', telat: true, onTap: Asli.bukaAkun),
        Baris(ikon: Icons.sync, judulnya: 'Samakan sekarang', ket: 'Meminta HP mengambil perubahan terbaru dari Google', onTap: () async { await Asli.sinkronKalender(); await Kalender.segarkan(); pesan('Perubahan terbaru sedang diambil'); }),
        if (u != null) Baris(ikon: Icons.edit_calendar_outlined, judulnya: 'Acara baru disimpan di', ket: u.nama, onTap: () async { final x = await showModalBottomSheet<int>(context: context, showDragHandle: true, isScrollControlled: true, useSafeArea: true, builder: (c) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [Text('Simpan acara baru di', style: judul(24, c.w.ink)), for (final k in Kalender.bisaTulis) Baris(judulnya: k.nama, ket: k.akun == k.nama ? null : k.akun, aksi: k.id == u.id ? Icon(Icons.check, color: c.w.aksen) : null, onTap: () => Navigator.pop(c, k.id))])); if (x != null && x != u.id) { final kirim = Kalender.kirim; if (kirim) await Kalender.berhentiKirim(); await Kalender.setel({'utama': x, if (kirim) 'kirim': true}); if (kirim) await Kalender.kirimkan(); } }),
        const SizedBox(height: 8), SwitchListTile(contentPadding: EdgeInsets.zero, value: Kalender.kirim, activeThumbColor: Colors.white, activeTrackColor: merah, title: const Text('Kirim tagihan dan liburan', style: tebal), subtitle: Text('Tanggal tagihan, langganan, liburan, dan masa berlaku dokumen ikut tampil di Google Calendar, tanpa jumlah uangnya.', style: TextStyle(fontSize: 14, color: w.redup)), onChanged: (x) async { if (x) { await Kalender.setel({'kirim': true}); await Kalender.kirimkan(); } else { await Kalender.berhentiKirim(); } }),
      ],
      if (Kalender.aktif && D.isNotEmpty) ...[const Kepala('Yang ditampilkan', kecil: true), for (final k in D) SwitchListTile(contentPadding: EdgeInsets.zero, value: !sembunyi.contains(k.id), activeThumbColor: Colors.white, activeTrackColor: merah, secondary: Container(width: 14, height: 14, decoration: BoxDecoration(color: Color(k.warna), shape: BoxShape.circle)), title: Text(k.nama), subtitle: k.akun == k.nama || k.akun.isEmpty ? null : Text(k.akun, style: TextStyle(fontSize: 13, color: w.redup)), onChanged: (x) async { await Kalender.setel({'sembunyi': x ? [for (final i in sembunyi) if (i != k.id) i] : [...sembunyi, k.id]}); await Kalender.segarkan(); }), const SizedBox(height: 14), Tombol('Putuskan', () async { if (await yakin(context, 'Putuskan Google Calendar?', 'Acara di Google Calendar tetap ada, hanya tidak tampil lagi di Harikita.', 'Putuskan')) { if (Kalender.kirim) await Kalender.berhentiKirim(); await Kalender.putuskan(); } }, gaya: Gaya.lembut)],
      const SizedBox(height: 22), Text('$cara Tugas dan acara yang dipilih "Harikita saja" tetap di HP ini.', style: TextStyle(fontSize: 14, color: w.redup)),
    ]));
  });
}
