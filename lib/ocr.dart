import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'hitung.dart';
import 'mutasi.dart';

/// Membaca tulisan di gambar. Seluruhnya dikerjakan di HP, tidak dikirim ke mana pun.
Future<List<Sel>> Function(String path) bacaGambar = (path) async { final r = TextRecognizer(); try { final h = await r.processImage(InputImage.fromFilePath(path)); return [for (final b in h.blocks) for (final l in b.lines) (t: l.text, x: l.boundingBox.left, z: l.boundingBox.right, y: l.boundingBox.center.dy, h: l.boundingBox.height)]; } finally { await r.close(); } };
List<String> barisGambar(List<Sel> s) => susunBaris([for (final x in s) (teks: x.t, x: x.x, y: x.y, t: x.h)]);
