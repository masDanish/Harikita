import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef Kiriman = ({String path, String mime, String nama});

/// Jembatan ke kode Android. Di luar Android semua fungsi diam saja.
class Asli {
  static const kanal = MethodChannel('danish/asli');
  static bool get ada => Platform.isAndroid;
  static final aksi = ValueNotifier<String?>(null);
  static final kemajuan = ValueNotifier<int>(0);
  /// Bertambah setiap ada kabar dari Android: 'notif' atau 'kalender'.
  static final kabar = <String, ValueNotifier<int>>{'notif': ValueNotifier(0), 'kalender': ValueNotifier(0), 'rekamPenuh': ValueNotifier(0), 'suaraSelesai': ValueNotifier(0), 'driveUsai': ValueNotifier(0)};
  /// Kuatnya HP digoyang, 0 sampai 1.
  static final goyangan = StreamController<double>.broadcast();
  /// Kemajuan cadangan Google Drive: selesai, total, kirim, besar, nama.
  static final drive = ValueNotifier<Map<Object?, Object?>?>(null);

  static Future<T?> _diam<T>(String m, [Object? a]) async { try { return await kanal.invokeMethod<T>(m, a); } on MissingPluginException { return null; } on PlatformException catch (e) { debugPrint('$m: $e'); return null; } }
  static Future<void> mulai() async {
    kanal.setMethodCallHandler((c) async { if (c.method == 'aksi') await _ambil(); if (c.method == 'kemajuan') kemajuan.value = c.arguments as int; if (c.method == 'goyang') goyangan.add((c.arguments as num).toDouble()); if (c.method == 'drive') { final m = c.arguments as Map<Object?, Object?>?; drive.value = m?['usai'] == true ? null : m; if (m?['usai'] == true) kabar['driveUsai']!.value++; } kabar[c.method]?.value++; });
    await _ambil();
  }
  static Future<void> _ambil() async { final a = await _diam<String>('ambilAksi'); if (a != null) aksi.value = a; }

  /// Membuka pendengar suara bawaan HP dan mengembalikan beberapa kemungkinan kalimat. Null bila dibatalkan; melempar bila HP tidak punya.
  static Future<List<String>?> ucapkan(String ajakan) => kanal.invokeListMethod<String>('ucapkan', ajakan);
  /// Berkas yang dibagikan dari aplikasi lain, sudah disalin ke tempat sementara.
  static Future<List<Kiriman>> ambilBagi() async => [for (final x in await kanal.invokeListMethod<Map<Object?, Object?>>('ambilBagi') ?? const <Map<Object?, Object?>>[]) (path: '${x['path']}', mime: '${x['mime']}', nama: '${x['nama']}')];

  /// [ada] versi ini punya pembaca notifikasi, [izin] sudah diizinkan di pengaturan HP.
  static Future<({bool ada, bool izin, List<String> aplikasi})> pendengar(List<String> kenal) async { final r = await _diam<Map<Object?, Object?>>('pendengar', kenal) ?? const {}; return (ada: r['ada'] == true, izin: r['izin'] == true, aplikasi: [for (final x in r['aplikasi'] as List? ?? const []) '$x']); }
  // ---------- Kalender HP (disinkronkan akun Google di HP) ----------
  static Future<bool> izinKalender({bool minta = false}) async => await _diam<bool>('izinKalender', minta) ?? false;
  static Future<List<Map<Object?, Object?>>> _peta(String m, [Object? a]) async => [for (final x in await kanal.invokeListMethod<Object?>(m, a) ?? const []) x! as Map<Object?, Object?>];
  static Future<List<Map<Object?, Object?>>> kalender() => _peta('kalender');
  static Future<List<Map<Object?, Object?>>> acara(String dari, String sampai, List<int> kal) => _peta('acara', {'dari': dari, 'sampai': sampai, 'kal': kal});
  static Future<int?> ingatAcara(int id) => _diam<int>('ingatAcara', id);
  static Future<int> simpanAcara(Map<String, Object?> a) async => (await kanal.invokeMethod<int>('simpanAcara', a))!;
  static Future<void> hapusAcara(int id, int begin, bool satu) => kanal.invokeMethod('hapusAcara', {'id': id, 'begin': begin, 'satu': satu});
  static Future<List<Map<Object?, Object?>>> acaraBertanda(int kal, String tanda) => _peta('acaraBertanda', {'kal': kal, 'tanda': tanda});
  static Future<void> sinkronKalender() => _diam('sinkronKalender');
  static Future<bool> bukaAcara(int id, int begin) async => await _diam<bool>('bukaAcara', {'id': id, 'begin': begin}) ?? false;
  static Future<bool> bukaAkun() async => await _diam<bool>('bukaAkun') ?? false;
  static Future<bool> peta(String cari) async => await _diam<bool>('peta', cari) ?? false;

  static Future<void> bukaIzinNotif() => _diam('bukaIzinNotif');
  static Future<void> infoAplikasi() => _diam('infoAplikasi');
  /// Membuka alamat web di peramban HP.
  static Future<void> tautan(String url) => _diam('tautan', url);
  static Future<void> aturNotif(List<String> paket) => _diam('aturNotif', paket);
  static Future<List<Map<Object?, Object?>>> ambilNotif() async => await _diam<List<Object?>>('ambilNotif').then((x) => [for (final a in x ?? const []) a as Map<Object?, Object?>]);
  /// Dipanggil setelah isi antrean tersimpan.
  static Future<void> selesaiNotif() => _diam('selesaiNotif');

  static Future<void> sembunyikan(bool x) => _diam('sembunyikan', x);
  static Future<void> widget(Map<String, Object?> isi) => _diam('widget', isi);
  static Future<bool> pasangWidget([String jenis = 'catat']) async => await _diam<bool>('pasangWidget', jenis) ?? false;

  static Future<({String uri, String nama})?> pilihFolder() async { final r = await kanal.invokeMapMethod<String, String>('pilihFolder'); return r == null ? null : (uri: r['uri']!, nama: r['nama']!); }
  static Future<Map<String, int>> daftar(String uri, String sub) async => await kanal.invokeMapMethod<String, int>('daftar', {'uri': uri, 'sub': sub}) ?? {};
  static Future<void> simpan(String uri, String sub, Map<String, String> berkas) => kanal.invokeMethod('simpan', {'uri': uri, 'sub': sub, 'berkas': berkas});
  static Future<List<String>> ambil(String uri, String sub, Map<String, String> berkas) async => await kanal.invokeListMethod<String>('ambil', {'uri': uri, 'sub': sub, 'berkas': berkas}) ?? [];
  static Future<void> hapus(String uri, String sub, List<String> nama) => kanal.invokeMethod('hapus', {'uri': uri, 'sub': sub, 'nama': nama});

  /// Menyalin foto sebagai JPEG tegak dengan sisi terpanjang [sisi]. False bila HP ini tidak bisa membacanya.
  static Future<bool> perkecil(String dari, String ke, int sisi) async => await _diam<bool>('perkecil', {'dari': dari, 'ke': ke, 'sisi': sisi}) ?? false;
  /// Membuka layar cetak bawaan HP.
  static Future<bool> cetak(String jalur, String nama) async => await _diam<bool>('cetak', {'jalur': jalur, 'nama': nama}) ?? false;
  /// Membuat gambar kecil dari video dan mengembalikan lamanya (milidetik).
  static Future<int> bingkai(String dari, String ke) async => await kanal.invokeMethod<int>('bingkai', {'dari': dari, 'ke': ke}) ?? 0;
  static Future<void> buatVideo(Map<String, Object?> a) => kanal.invokeMethod('buatVideo', a);
  static Future<void> batalVideo() => _diam('batalVideo');

  // ---------- Buku tempel ----------
  /// Menyimpan titik warna RGBA sebagai JPEG. False bila tidak ada kode Android, misalnya saat diuji.
  static Future<bool> jpeg(Uint8List titik, int lebar, int tinggi, String ke, {int mutu = 90}) async => await _diam<bool>('jpeg', {'titik': titik, 'lebar': lebar, 'tinggi': tinggi, 'ke': ke, 'mutu': mutu}) ?? false;
  /// Menyalin hasil ke album Harikita di galeri HP.
  static Future<bool> keGaleri(String jalur, String nama, String mime) async => await _diam<bool>('keGaleri', {'jalur': jalur, 'nama': nama, 'mime': mime}) ?? false;
  /// Memisahkan orang dari latarnya. Jawabannya 'ya', 'kosong', atau 'unduh' selama komponennya masih disiapkan HP.
  static Future<String> gunting(String dari, String ke) async => await kanal.invokeMethod<String>('gunting', {'dari': dari, 'ke': ke}) ?? 'kosong';
  static Future<bool> izinSuara() async => await _diam<bool>('izinSuara') ?? false;
  static Future<bool> rekam(String ke) async => await _diam<bool>('rekam', ke) ?? false;
  static Future<int> keras() async => await _diam<int>('keras') ?? 0;
  static Future<bool> rekamSelesai() async => await _diam<bool>('rekamSelesai') ?? false;
  static Future<bool> putarSuara(String jalur) async => await _diam<bool>('putarSuara', jalur) ?? false;
  static Future<void> hentiSuara() => _diam('hentiSuara');
  /// Bunyi pendek: kertas, jepret, cap, kapsul, hitung, cetak, sobek. Bisa dimatikan di pengaturan buku.
  static bool bunyiNyala = true;
  static void bunyi(String nama) { if (bunyiNyala) unawaited(_diam('bunyi', nama)); }
  static Future<void> terang(bool x) => _diam('terang', x);
  /// Mulai atau berhenti mendengarkan goyangan. False bila HP tidak punya sensornya.
  static Future<bool> goyang(bool x) async => await _diam<bool>('goyang', x) ?? false;

  // ---------- Google Drive ----------
  /// Nama paket dan sidik jari aplikasi ini, untuk didaftarkan di Google.
  static Future<Map<Object?, Object?>> sidik() async => await _diam<Map<Object?, Object?>>('sidik') ?? const {};
  /// Membuka layar masuk Google. Melempar PlatformException dengan `details` berisi sebabnya.
  static Future<Map<Object?, Object?>> driveMasuk() async => await kanal.invokeMethod<Map<Object?, Object?>>('driveMasuk') ?? const {};
  static Future<Map<Object?, Object?>> driveKeadaan() async => await _diam<Map<Object?, Object?>>('driveKeadaan') ?? const {};
  static Future<void> driveJadwal({required bool hidup, required bool seluler}) => _diam('driveJadwal', {'hidup': hidup, 'seluler': seluler});
  /// Mengirim yang belum ada di Drive. Bila [seluler] false, berhenti begitu HP lepas dari Wi-Fi.
  static Future<Map<Object?, Object?>> driveCadangkan({required bool seluler}) async => await kanal.invokeMethod<Map<Object?, Object?>>('driveCadangkan', {'seluler': seluler}) ?? const {};
  static Future<void> driveHenti() => _diam('driveHenti');
  /// Harikita ditinggal: sisa kirimannya diteruskan tugas belakang layar.
  static Future<void> driveLanjut({required bool seluler}) => _diam('driveLanjut', {'seluler': seluler});
  static Future<List<Map<Object?, Object?>>> driveIsi() async => [for (final x in await kanal.invokeListMethod<Object?>('driveIsi') ?? const []) x! as Map<Object?, Object?>];
  static Future<void> driveUnduh(String id, String ke) => kanal.invokeMethod('driveUnduh', {'id': id, 'ke': ke});
  static Future<void> driveKeluar() => _diam('driveKeluar');
}
