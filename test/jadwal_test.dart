import 'package:danish/agenda.dart';
import 'package:danish/gudang.dart';
import 'package:danish/hitung.dart';
import 'package:danish/jadwal.dart';
import 'package:danish/kalender.dart';
import 'package:danish/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'alat.dart';

String _hari(int n) => ymd(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + n));
int _ms(String s) => s.length == 10 ? DateTime.utc(tg(s).year, tg(s).month, tg(s).day).millisecondsSinceEpoch : DateTime.parse(s).millisecondsSinceEpoch;
/// Google Calendar tiruan: menyimpan acara sekali jalan dan mencatat semua perintah.
final _isi = <int, Map<Object?, Object?>>{};
void _google({bool izin = true, bool gagal = false}) {
  _isi.clear(); var no = 100, boleh = false;
  asli.addAll({
    'izinKalender': (a) => boleh = boleh || a == true && izin, 'kalender': (_) => [{'id': 3, 'nama': 'Kalender saya', 'akun': 'a@contoh.id', 'google': true, 'warna': 0x1A73E8, 'tulis': true, 'utama': true, 'sinkron': true}, {'id': 4, 'nama': 'Hari Libur di Indonesia', 'akun': 'a@contoh.id', 'google': true, 'warna': 0x0B8043, 'tulis': false, 'utama': false, 'sinkron': true}],
    'acara': (a) => [for (final x in _isi.values) if (((a as Map)['kal'] as List).contains(x['kal'])) {...x, 'begin': _ms('${x['mulai']}'), 'warna': x['kal'] == 3 ? 0x1A73E8 : 0x0B8043, 'ubah': x['kal'] == 3}],
    'simpanAcara': (a) { if (gagal) throw Exception('gagal'); final m = Map<Object?, Object?>.of(a as Map), id = m['id'] as int? ?? no++; _isi[id] = {...?_isi[id], ...m, 'id': id, if (m['ulang'] == null) 'ulang': _isi[id]?['ulang'] ?? ''}; return id; },
    'hapusAcara': (a) { _isi.remove((a as Map)['id']); return null; }, 'ingatAcara': (_) => 45, 'acaraBertanda': (_) => <Object?>[], 'sinkronKalender': (_) => null, 'bukaAcara': (_) => true,
  });
}
Widget _app() => MaterialApp(scaffoldMessengerKey: pesanKey, theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), debugShowCheckedModeBanner: false, locale: const Locale('id'), supportedLocales: const [Locale('id')], localizationsDelegates: GlobalMaterialLocalizations.delegates, home: Scaffold(body: HalamanJadwal((_, [_]) {})));
Finder _kolom(String n) => find.byKey(ValueKey('f-$n'));
Finder _hariKe(String t) => find.descendant(of: find.byType(PetakBulan), matching: find.bySemanticsLabel(RegExp('^${RegExp.escape(tglHari(t))}')));
/// Mengetik lalu menunggu layar selesai bergeser mengikuti kursornya.
Future<void> _ketik(WidgetTester t, String n, String x) async { await t.enterText(_kolom(n), x); await t.pumpAndSettle(); }

void main() {
  siapkan('danish_jadwal');
  setUp(() async { tabJadwal.value = 'agenda'; Kalender.izin = false; Kalender.isi = const []; Kalender.daftar = const []; await db.setelLokal({'kalender': <String, dynamic>{}, 'tanpaKalender': false, 'ingatAcara': '30'}); });

  test('akhir acara ikut bergeser dengan awalnya', () {
    Doc g(String n, String lama, String tgl, String jam, String sampai, [String z = '']) => geserAkhir(n, lama, {'tgl': tgl, 'jam': jam, 'sampai': sampai, 'tglAkhir': z});
    expect(g('jam', '07:00', '2027-01-04', '08:30', '08:00'), {'sampai': '09:30', 'tglAkhir': ''}); expect(g('jam', '14:00', '2027-01-04', '13:15', '16:00'), {'sampai': '15:15', 'tglAkhir': ''});
    expect(g('jam', '22:00', '2027-01-04', '23:30', '23:00'), {'sampai': '00:30', 'tglAkhir': ''}, reason: 'lewat tengah malam'); expect(g('jam', '23:00', '2027-01-04', '21:00', '01:00'), {'sampai': '23:00', 'tglAkhir': ''}, reason: 'kembali ke hari yang sama');
    expect(g('jam', '22:00', '2027-01-04', '23:00', '23:30', '2027-01-06'), {'sampai': '00:30', 'tglAkhir': '2027-01-07'}); expect(g('jam', '23:00', '2027-01-31', '20:00', '01:00', '2027-02-01'), {'sampai': '22:00', 'tglAkhir': ''});
    expect(g('tgl', '2027-01-04', '2027-01-30', '', '', '2027-01-06'), {'tglAkhir': '2027-02-01'}); for (final x in [g('tgl', '2027-01-04', '2027-01-30', '08:00', '09:00'), g('jam', '', '2027-01-04', '08:00', '09:00'), g('jam', '08:00', '2027-01-04', '09:00', ''), g('sampai', '08:00', '2027-01-04', '07:00', '09:00')]) { expect(x, isEmpty); }
  });
  testWidgets('menulis kalimat menjadi acara, lalu mengubah dan menghapusnya', (t) async {
    layar(t); await t.runAsync(() => db.setelLokal({'tanpaKalender': true})); await t.pumpWidget(_app()); await t.pumpAndSettle(); expect(find.text('Tidak ada acara.'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'rapat besok jam 2 siang di kantor'); await t.testTextInput.receiveAction(TextInputAction.done); await t.pumpAndSettle();
    expect(find.text('Acara baru'), findsOneWidget); expect(find.text('Rapat'), findsOneWidget); expect(find.text(tglP(_hari(1))), findsOneWidget); expect(find.text('14:00'), findsOneWidget); expect(find.text('Kantor'), findsOneWidget); await jepret(t, 'jadwal-form');
    await simpan(t, find.text('Simpan')); final a = db.all('acara').single; expect((a['judul'], a['tgl'], a['jam'], a['lokasi'], a['ingat']), ('Rapat', _hari(1), '14:00', 'Kantor', '30')); expect(a.containsKey('kal'), isFalse); expect(find.textContaining('14:00. Kantor'), findsOneWidget); await habiskanPesan(t);
    await tekan(t, find.text('Rapat').first); expect(find.text('Ubah acara'), findsOneWidget); await _ketik(t, 'judul', 'Rapat besar'); await tekan(t, find.byTooltip('Kosongkan').first); await simpan(t, find.text('Simpan')); expect((db.all('acara').single['judul'], db.all('acara').single['jam']), ('Rapat besar', '')); await habiskanPesan(t);
    await tekan(t, find.text('Rapat besar').first); await simpan(t, find.text('Hapus')); expect(db.all('acara'), isEmpty); await t.tap(find.text('Urungkan')); await tunggu(t); expect(db.all('acara').single['judul'], 'Rapat besar'); await habiskanPesan(t);
  });
  testWidgets('acara berulang: ubah satu tanggal saja atau semuanya', (t) async {
    await t.runAsync(() => db.put({'k': 'acara', 'judul': 'Senam', 'tgl': hariIni, 'jam': '06:00', 'sampai': '07:00', 'tglAkhir': '', 'ulang': 'hari', 'ingat': '', 'lokasi': '', 'ket': ''}, 'a'));
    layar(t); await t.pumpWidget(_app()); await t.pumpAndSettle(); await tekan(t, _hariKe(_hari(0))); await tekan(t, find.text('Senam').first); expect(find.text('Acara ini berulang'), findsOneWidget); await t.tap(find.text('Tanggal ini')); await t.pumpAndSettle(); expect(find.text('Pengulangan'), findsNothing);
    await _ketik(t, 'judul', 'Senam pagi'); await simpan(t, find.text('Simpan')); expect(db.get('a')!['kecuali'], [hariIni]); final b = db.all('acara').firstWhere((x) => x['id'] != 'a'); expect((b['judul'], b['tgl'], b['ulang']), ('Senam pagi', hariIni, '')); expect(find.text('Senam pagi'), findsOneWidget); await habiskanPesan(t);
    await tekan(t, find.text('Senam').first); await t.tap(find.text('Semua')); await t.pumpAndSettle(); await _ketik(t, 'judul', 'Yoga'); await simpan(t, find.text('Simpan')); expect((db.get('a')!['judul'], db.get('a')!['tgl'], db.get('a')!['ulang']), ('Yoga', hariIni, 'hari')); await habiskanPesan(t);
    await tekan(t, find.text('Yoga').first); await t.tap(find.text('Tanggal ini')); await t.pumpAndSettle(); await simpan(t, find.text('Hapus')); expect(db.get('a')!['kecuali'], [hariIni, _hari(1)]); await habiskanPesan(t);
  });
  testWidgets('menghubungkan Google Calendar dan menyimpan acara ke sana', (t) async {
    _google(); await t.runAsync(() => db.put({'k': 'acara', 'judul': 'Arisan', 'tgl': _hari(0), 'jam': '19:00', 'sampai': '', 'tglAkhir': '', 'ulang': '', 'ingat': '30', 'lokasi': '', 'ket': ''}));
    layar(t); await t.pumpWidget(_app()); await t.pumpAndSettle(); await jepret(t, 'jadwal-hubungkan'); await tekan(t, find.text('Hubungkan Google Calendar')); await tunggu(t); expect(find.text('Pindahkan 1 acara?'), findsOneWidget); await t.tap(find.text('Pindahkan')); await tunggu(t);
    expect(db.all('acara'), isEmpty); expect(_isi.values.single, containsPair('judul', 'Arisan')); expect((_isi.values.single['mulai'], _isi.values.single['akhir'], _isi.values.single['ingat']), ('${hariIni}T19:00', '${hariIni}T20:00', 30)); expect(find.text('Hubungkan Google Calendar'), findsNothing); expect(find.text('Arisan'), findsOneWidget); await habiskanPesan(t);
    await tekan(t, find.byTooltip('Tambah acara')); await _ketik(t, 'judul', 'Dokter gigi'); expect(find.text('Kalender saya'), findsOneWidget); await simpan(t, find.text('Simpan')); expect(db.all('acara'), isEmpty); final d = _isi.values.firstWhere((x) => x['judul'] == 'Dokter gigi'); expect((d['kal'], d['penuh'], d['mulai'], d['akhir'], d['ingat']), (3, true, hariIni, hariIni, 360)); await t.runAsync(Kalender.segarkan); await t.pumpAndSettle(); expect(find.text('Dokter gigi'), findsOneWidget); await habiskanPesan(t);
    // pengingat 45 menit dari Google tetap ada di pilihan
    await tekan(t, find.text('Arisan')); await tunggu(t); expect(find.text('45 menit sebelumnya'), findsOneWidget); await simpan(t, find.text('Hapus')); expect(find.textContaining('dihapus juga dari Google Calendar'), findsOneWidget); await t.tap(find.widgetWithText(TextButton, 'Hapus')); await tunggu(t); expect(_isi.values.any((x) => x['judul'] == 'Arisan'), isFalse); await habiskanPesan(t);
    // acara seharian: pengingat dari aplikasi lain tidak ikut berubah kalau pilihannya tidak disentuh
    await tekan(t, find.text('Dokter gigi')); await tunggu(t); expect(find.text('Sehari sebelumnya'), findsOneWidget); await _ketik(t, 'judul', 'Dokter gigi anak'); await simpan(t, find.text('Simpan')); expect(_isi.values.firstWhere((x) => x['judul'] == 'Dokter gigi anak')['ingat'], isNull); await habiskanPesan(t);
  });
  testWidgets('izin ditolak dan Google gagal menyimpan tidak menghilangkan acara', (t) async {
    _google(izin: false); layar(t); await t.pumpWidget(_app()); await t.pumpAndSettle(); await tekan(t, find.text('Hubungkan Google Calendar')); await tunggu(t); expect(find.text('Izin kalender belum diberikan'), findsOneWidget); await t.tap(find.text('Batal')); await t.pumpAndSettle(); expect(Kalender.aktif, isFalse);
    _google(gagal: true); await tekan(t, find.text('Hubungkan Google Calendar')); await tunggu(t); await habiskanPesan(t); expect(Kalender.aktif, isTrue); await tekan(t, find.byTooltip('Tambah acara')); await _ketik(t, 'judul', 'Servis AC'); await simpan(t, find.text('Simpan')); expect(db.all('acara').single['judul'], 'Servis AC'); expect(find.textContaining('disimpan di Harikita dulu'), findsOneWidget); await habiskanPesan(t);
  });
  testWidgets('acara yang hanya bisa dilihat, pengaturan kalender', (t) async {
    _google(); _isi[9] = {'id': 9, 'kal': 4, 'judul': 'Tahun Baru', 'mulai': hariIni, 'akhir': hariIni, 'penuh': true, 'lokasi': 'Hotel Mulia', 'ket': '<b>Libur nasional</b> <a href="https://meet.google.com/abc?a=1&amp;b=2">Gabung</a>', 'ulang': ''}; await t.runAsync(Kalender.hubungkan);
    layar(t); await t.pumpWidget(_app()); await t.pumpAndSettle(); expect(find.textContaining('Hari Libur di Indonesia'), findsOneWidget); await tekan(t, find.text('Tahun Baru')); expect(find.text('Libur nasional Gabung'), findsOneWidget); asli['peta'] = (_) => true; await tekan(t, find.text('Buka di peta')); expect((panggilan.last.method, panggilan.last.arguments), ('peta', 'Hotel Mulia')); await tekan(t, find.text('Buka meet.google.com')); expect((panggilan.last.method, panggilan.last.arguments), ('tautan', 'https://meet.google.com/abc?a=1&b=2')); expect(find.textContaining('hanya bisa dilihat'), findsOneWidget); await tekan(t, find.text('Buka di aplikasi kalender')); expect(panggilan.last.method, 'bukaAcara');
    await tekan(t, find.byTooltip('Google Calendar')); await jepret(t, 'jadwal-kalender'); expect(find.text('Terhubung'), findsOneWidget); await simpan(t, find.widgetWithText(SwitchListTile, 'Hari Libur di Indonesia')); expect(Kalender.sembunyi, {4}); expect(Kalender.isi, isEmpty); await simpan(t, find.widgetWithText(SwitchListTile, 'Kirim tagihan dan liburan')); expect(Kalender.kirim, isTrue); await simpan(t, find.text('Putuskan')); await t.tap(find.widgetWithText(TextButton, 'Putuskan')); await tunggu(t); expect(Kalender.aktif, isFalse); expect(find.text('Belum terhubung'), findsOneWidget); await habiskanPesan(t);
  });
  testWidgets('tugas: tulis, centang, urungkan', (t) async {
    layar(t); tabJadwal.value = 'tugas'; await t.pumpWidget(_app()); await t.pumpAndSettle(); expect(find.text('Belum ada tugas'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'bayar pajak besok jam 9 pagi'); await t.testTextInput.receiveAction(TextInputAction.done); await tunggu(t); var a = db.all('tugas').single; expect((a['judul'], a['tgl'], a['jam']), ('Bayar pajak', _hari(1), '09:00')); expect(find.text('Besok, 09:00'), findsOneWidget); await habiskanPesan(t);
    await t.enterText(find.byType(TextField).first, 'beli beras'); await t.testTextInput.receiveAction(TextInputAction.done); await tunggu(t); a = db.all('tugas').firstWhere((x) => x['judul'] == 'Beli beras'); expect(a['tgl'], ''); expect(find.text('Tanpa tanggal'), findsOneWidget); await habiskanPesan(t);
    await simpan(t, find.bySemanticsLabel('Selesai Beli beras')); expect(kelompokTugas().selesai.single['judul'], 'Beli beras'); expect(find.text('Tampilkan 1'), findsOneWidget); await t.tap(find.text('Urungkan')); await tunggu(t); expect(kelompokTugas().selesai, isEmpty); await habiskanPesan(t);
  });
  for (final (b, skala) in suasana) {
    testWidgets('tampilan penuh ${b.name} huruf $skala', (t) async {
      _google(); _isi[9] = {'id': 9, 'kal': 3, 'judul': 'Presentasi ke klien', 'mulai': '${hariIni}T10:00', 'akhir': '${hariIni}T11:30', 'penuh': false, 'lokasi': 'Ruang rapat lantai 5', 'ket': '', 'ulang': ''}; _isi[10] = {'id': 10, 'kal': 4, 'judul': 'Tahun Baru', 'mulai': _hari(4), 'akhir': _hari(4), 'penuh': true, 'lokasi': '', 'ket': '', 'ulang': ''};
      await t.runAsync(() async { await db.putBanyak({'b': {'k': 'bill', 'nama': 'Listrik', 'jml': 350000, 'hari': tg(_hari(2)).day, 'lunas': <String, dynamic>{}}, 't': {'k': 'trip', 'nama': 'Tokyo', 'tujuan': 'Tokyo', 'mulai': _hari(5), 'akhir': _hari(9), 'rencana': <Doc>[], 'bawa': <Doc>[]}, 'g1': {'k': 'tugas', 'judul': 'Perpanjang SIM', 'tgl': _hari(-2), 'jam': '', 'ulang': '', 'selesai': false, 'cat': 'Bawa KTP dan foto'}, 'g2': {'k': 'tugas', 'judul': 'Siram tanaman', 'tgl': hariIni, 'jam': '17:00', 'ulang': 'hari', 'selesai': false, 'cat': ''}, 'g3': {'k': 'tugas', 'judul': 'Beli kado', 'tgl': _hari(3), 'jam': '', 'ulang': '', 'selesai': false, 'cat': ''}, 'g4': {'k': 'tugas', 'judul': 'Cuci sepatu', 'tgl': '', 'jam': '', 'ulang': '', 'selesai': true, 'beres': hariIni, 'cat': ''}, 'a': {'k': 'acara', 'judul': 'Makan malam keluarga besar di rumah nenek', 'tgl': _hari(1), 'jam': '18:30', 'sampai': '21:00', 'tglAkhir': '', 'ulang': 'minggu', 'ingat': '', 'lokasi': '', 'ket': ''}}); await Kalender.hubungkan(); });
      layar(t, b: b, skala: skala); await t.pumpWidget(_app()); await t.pumpAndSettle(); await jepret(t, 'jadwal-agenda-${b.name}'); await geser(t, n: 2); await jepret(t, 'jadwal-agenda2-${b.name}');
      tabJadwal.value = 'tugas'; await t.pumpAndSettle(); await jepret(t, 'jadwal-tugas-${b.name}'); await geser(t, n: 2);
      await t.pumpWidget(MaterialApp(theme: tema(Brightness.light), darkTheme: tema(Brightness.dark), debugShowCheckedModeBanner: false, home: Scaffold(body: Builder(builder: (c) => ListView(padding: const EdgeInsets.all(18), children: [?panelHariIni(c, (_, [_]) {})]))))); await t.pumpAndSettle(); expect(find.text('Perpanjang SIM'), findsOneWidget); await jepret(t, 'jadwal-beranda-${b.name}');
      await t.runAsync(Kalender.putuskan); await habiskanPesan(t);
    });
  }
}
