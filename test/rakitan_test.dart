import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Uji lain memakai komponen tiruan, jadi komponen Android yang lupa didaftarkan baru ketahuan di HP. Di sini daftarnya diperiksa langsung.
void main() {
  test('semua komponen Android terdaftar', () {
    final daftar = File('android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java').readAsStringSync(), d = jsonDecode(File('.flutter-plugins-dependencies').readAsStringSync()) as Map<String, dynamic>, android = ((d['plugins'] as Map)['android'] as List).cast<Map<String, dynamic>>().where((x) => x['native_build'] == true && x['dev_dependency'] != true);
    expect(android.length, greaterThan(12)); for (final x in android) { expect(daftar, contains('Error registering plugin ${x['name']},'), reason: '${x['name']} belum terdaftar. Jalankan flutter pub get di folder ini.'); }
  });
  test('kunci paket tidak menunjuk ke folder di komputer', () { expect(File('pubspec.lock').readAsStringSync(), isNot(contains('source: path'))); });
}
