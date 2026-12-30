import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'agenda.dart';
import 'alat_kamera.dart' show jadiPada;
import 'asli.dart';
import 'dokumen.dart';
import 'gudang.dart';
import 'hitung.dart';
import 'pekan.dart' show judulKabar, kabarPekan;

bool adaIsi() => db.docs.values.any((d) => const {'tx', 'photo', 'trip', 'bill', 'debt', 'goal', 'dok', 'acara', 'tugas', 'impian'}.contains(d['k']));
/// Tanggal cadangan terakhir di luar HP, atau hari pertama memakai aplikasi.
String dasarCadangan([String? kini]) { final c = db.setelan.s('cadangan'), m = db.lokal.s('mulai'); return c.isNotEmpty ? c : m.isNotEmpty ? m : kini ?? hariIni; }
bool get perluCadangan => db.setelan['ingatCadang'] != false && adaIsi() && hariKe(dasarCadangan()) <= -30 && (db.lokal.s('tundaCadang').isEmpty || hariKe(db.lokal.s('tundaCadang')) <= 0);
/// Pengingat acara, tugas, tagihan, langganan, utang, dokumen, dan keberangkatan. Dijadwalkan ulang setiap data berubah.
class Notif {
  static final _p = FlutterLocalNotificationsPlugin(); static Timer? _t; static bool _siap = false;
  static Future<void> mulai() async {
    try {
      await _p.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notif'), iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false)), onDidReceiveNotificationResponse: (x) { if (x.payload == 'pekan') Asli.aksi.value = 'pekan'; });
      final a = await _p.getNotificationAppLaunchDetails(); if (a?.didNotificationLaunchApp == true && a?.notificationResponse?.payload == 'pekan') Asli.aksi.value = 'pekan';
      _siap = true; db.addListener(_nanti); _nanti();
    } catch (e) { debugPrint('notif: $e'); }
  }
  static Future<void> minta() async {
    if (!_siap) return;
    await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
  }
  static void _nanti() { _t?.cancel(); _t = Timer(const Duration(seconds: 2), _jadwal); }

  static List<({DateTime w, String j, String i})> susun(DateTime kini) {
    final r = <({DateTime w, String j, String i})>[], h = ymd(kini);
    void ingat(String tgl, String j, String i, List<int> sebelum) { for (final s in sebelum) { final d = tg(tgl), w = DateTime(d.year, d.month, d.day - s, 9); if (w.isAfter(kini)) r.add((w: w, j: j, i: s == 0 ? '$i jatuh tempo hari ini' : s == 1 ? '$i jatuh tempo besok' : i)); } }
    for (final b in db.all('bill')) { final x = infoTagihan(b, h); ingat(x.due, b.s('nama'), rp(b.n('jml')), [1, 0]); if (!x.lunas) ingat(tglDiBulan(geserBulan(x.ym, 1), b.i('hari')), b.s('nama'), rp(b.n('jml')), [1, 0]); }
    for (final s in db.all('sub')) { ingat(s.s('tgl'), s.s('nama'), rp(s.n('jml')), [1]); }
    for (final u in db.all('debt')) { if (u.s('tempo').isNotEmpty && u.n('jml') > u.n('bayar')) ingat(u.s('tempo'), u['arah'] == 'saya' ? 'Utang ke ${u['orang']}' : 'Piutang dari ${u['orang']}', rp(u.n('jml') - u.n('bayar')), [1, 0]); }
    for (final t in db.all('trip')) { final d = tg(t.s('mulai')), w = DateTime(d.year, d.month, d.day - 1, 18), k = t.ld('bawa').where((b) => !b.b('ok')).length; if (w.isAfter(kini)) r.add((w: w, j: 'Besok berangkat: ${t['nama']}', i: k > 0 ? '$k barang bawaan belum disiapkan' : t.ld('bawa').isEmpty ? 'Selamat jalan' : 'Semua bawaan sudah siap')); }
    final cerita = db.setelan['ingatCerita'] != false, halaman = db.setelan['ingatHalaman'] != false;
    if (cerita || halaman) { for (final t in db.all('trip')) {
      final B = halaman ? ([for (final b in db.all('buku')) if (b['trip'] == t['id']) b]..sort((a, b) => b.s('ubah').compareTo(a.s('ubah')))).firstOrNull : null; if (!cerita && B == null) continue;
      final ada = {for (final c in t.ld('cerita')) c.s('tgl')}, jadi = {if (B != null) for (final h in db.all('halaman')) if (h['buku'] == B['id']) h.s('hari')}, a = tg(t.s('mulai').compareTo(h) > 0 ? t.s('mulai') : h);
      for (var n = 0; n < 14; n++) { final w = DateTime(a.year, a.month, a.day + n, 20), x = ymd(w); if (x.compareTo(t.s('akhir')) > 0) break; final tulis = cerita && !ada.contains(x), tempel = B != null && !jadi.contains(x); if (!w.isAfter(kini) || !tulis && !tempel) continue; r.add((w: w, j: tulis ? 'Bagaimana hari ini?' : 'Satu halaman untuk hari ini', i: tulis && tempel ? 'Tulis ceritanya, lalu tempel satu halaman di ${B['nama']}.' : tulis ? 'Tulis cerita ${t['nama']} selagi masih ingat.' : 'Tempel foto hari ini di ${B!['nama']}.')); }
    } }
    // film kamera sekali pakai jadi keesokan paginya
    for (final x in db.all('rol')) { final hari = <DateTime, int>{}; for (final f in x.ld('foto')) { final w = jadiPada(f.s('w')); if (w.isAfter(kini)) hari[w] = (hari[w] ?? 0) + 1; } hari.forEach((w, n) => r.add((w: w, j: 'Filmnya sudah jadi', i: '$n foto dari kamera sekali pakai siap dicuci.'))); }
    for (final d in db.all('dok')) { final j = jenisnya(d); if (d.s('habis').isEmpty) continue; final t = tg(d.s('habis')); for (final s in j.ingat) { final w = DateTime(t.year, t.month, t.day - s, j.sekali ? 18 : 9); if (w.isAfter(kini)) r.add((w: w, j: d.s('nama'), i: j.sekali ? 'Dipakai besok. Berkasnya bisa dibuka di Harikita tanpa internet.' : d['jenis'] == 'paspor' && s > 180 ? 'Habis ${tglP(d.s('habis'))}. Banyak negara meminta paspor masih berlaku 6 bulan.' : '${d['jenis'] == 'garansi' ? 'Garansi habis' : 'Habis'} ${s == 1 ? 'besok' : '$s hari lagi'}, ${tglP(d.s('habis'))}')); } }
    r.addAll(ingatAcara(kini));
    if (db.setelan['ingatCadang'] != false && adaIsi()) { var n = 0; for (var i = 1; i < 400 && n < 3; i++) { final d = tg(dasarCadangan(h)), w = DateTime(d.year, d.month, d.day + 30 * i, 10); if (w.isAfter(kini)) { n++; r.add(db.lokal.b('drive') ? (w: w, j: 'Cek cadangan Harikita', i: 'Sebulan ini belum ada salinan baru di Google Drive. Buka Harikita sebentar supaya jalan lagi.') : (w: w, j: 'Waktunya mencadangkan Harikita', i: 'Simpan salinan catatan dan foto ke Google Drive supaya aman kalau HP hilang.')); } } }
    final ym = h.substring(0, 7); if (db.all('tx').where((t) => t.s('tgl').startsWith(ym)).length >= 5) r.add((w: DateTime(kini.year, kini.month + 1, 1, 8), j: 'Ringkasan ${namaBulan(ym)} siap', i: 'Lihat ke mana uang Anda dan apa yang berubah.'));
    if (db.setelan['kabarPekan'] != false) { if (kabarPekan(kini) case final k?) r.add((w: k.w, j: judulKabar, i: k.i)); }
    r.sort((a, b) => a.w.compareTo(b.w)); return r.take(90).toList();
  }
  static Future<void> _jadwal() async {
    try {
      await _p.cancelAllPendingNotifications(); final pas = await _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.canScheduleExactNotifications() ?? false;
      for (final (n, x) in susun(DateTime.now()).indexed) {
        // nomornya dari waktunya, supaya pengingat yang masih tampil tidak tertimpa yang baru
        await _p.zonedSchedule(id: x.w.millisecondsSinceEpoch ~/ 60000 * 32 + n % 32, scheduledDate: tz.TZDateTime.from(x.w, tz.UTC), title: x.j, body: x.i, payload: x.j == judulKabar ? 'pekan' : null, notificationDetails: const NotificationDetails(android: AndroidNotificationDetails('pengingat', 'Pengingat', channelDescription: 'Acara, tugas, tagihan, dokumen, dan keberangkatan', importance: Importance.high, priority: Priority.high), iOS: DarwinNotificationDetails()), androidScheduleMode: pas ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle);
      }
    } catch (e) { debugPrint('jadwal: $e'); }
  }
}
