import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:danish/berkas.dart';
import 'package:danish/mutasi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/src/pdf/format/name.dart';
import 'package:pdf/src/pdf/format/num.dart';
import 'package:pdf/src/pdf/format/object_base.dart';
import 'package:pdf/src/pdf/format/string.dart';
import 'package:pdfrx/pdfrx.dart' show Pdfrx;

const kini = '2026-12-28';
/// Mengunci PDF dengan kata sandi seperti e-statement bank (RC4 40 bit, cukup untuk uji).
class Kunci extends PdfEncryption {
  Kunci(super.d, String sandi) { Uint8List pad(String s) => Uint8List.fromList([...latin1.encode(s), ..._pad].take(32).toList()); final o = rc4(md5.convert(pad(sandi)).bytes.sublist(0, 5), pad(sandi)); kunci = md5.convert([...pad(sandi), ...o, 0xfc, 0xff, 0xff, 0xff, ...pdfDocument.documentID]).bytes.sublist(0, 5); params['/Filter'] = const PdfName('/Standard'); params['/V'] = const PdfNum(1); params['/R'] = const PdfNum(2); params['/P'] = const PdfNum(-4); params['/O'] = PdfString(o, format: PdfStringFormat.binary, encrypted: false); params['/U'] = PdfString(rc4(kunci, Uint8List.fromList(_pad)), format: PdfStringFormat.binary, encrypted: false); }
  static const _pad = [0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A];
  late final List<int> kunci;
  static Uint8List rc4(List<int> k, List<int> d) { final s = List.generate(256, (i) => i); var j = 0; for (var i = 0; i < 256; i++) { j = (j + s[i] + k[i % k.length]) & 255; final t = s[i]; s[i] = s[j]; s[j] = t; } var a = 0; j = 0; return Uint8List.fromList([for (final x in d) () { a = (a + 1) & 255; j = (j + s[a]) & 255; final t = s[a]; s[a] = s[j]; s[j] = t; return x ^ s[(s[a] + s[j]) & 255]; }()]); }
  @override Uint8List encrypt(Uint8List input, PdfObjectBase object) { final n = object.objser, k = md5.convert([...kunci, n & 255, n >> 8 & 255, n >> 16 & 255, 0, 0]).bytes.sublist(0, 10); return rc4(k, input); }
}
/// Setiap baris: (x, teks) atau (-xKanan, teks) untuk rata kanan.
Future<File> pdf(String nama, List<List<List<(double, String)>>> hal, {double huruf = 8, double jarak = 12, String? sandi}) async {
  final d = PdfDocument(); if (sandi != null) d.encryption = Kunci(d, sandi); final f = PdfFont.helvetica(d);
  for (final h in hal) { final g = PdfPage(d, pageFormat: PdfPageFormat.a4).getGraphics(); for (final (i, b) in h.indexed) { for (final (x, t) in b) { final l = f.stringMetrics(t).advanceWidth * huruf; g.drawString(f, huruf, t, x < 0 ? -x - l : x, 800 - i * jarak); } } }
  return File('${Directory.systemTemp.path}/$nama')..writeAsBytesSync(await d.save());
}
List<(String, String, String?, int)> isi(HasilMutasi h) => [for (final m in h.isi) (m.tgl, m.jam, m.tipe, m.jml)];

void main() {
  setUpAll(() => Pdfrx.cacheDirectoryPath = Directory.systemTemp.path);
  final bca = [[
    [(40.0, 'REKENING TAHAPAN')], [(40.0, 'BUDI SANTOSO'), (330.0, 'NO. REKENING'), (420.0, ': 1234567890')], [(330.0, 'PERIODE'), (420.0, ': NOVEMBER 2026')], <(double, String)>[], [(48.0, 'TANGGAL'), (90.0, 'KETERANGAN'), (305.0, 'CBG'), (375.0, 'MUTASI'), (500.0, 'SALDO')],
    [(48.0, '01/11'), (90.0, 'SALDO AWAL'), (-545.0, '1,000,000.00')], [(48.0, '02/11'), (90.0, 'TRSF E-BANKING DB'), (190.0, '0211/FTSCY/WS95051'), (-430.0, '50,000.00'), (436.0, 'DB')], [(190.0, '50000.00')], [(190.0, 'SITI AMINAH')], [(48.0, '03/11'), (90.0, 'TRANSAKSI DEBIT'), (190.0, 'TGL: 03/11'), (-430.0, '32,000.00'), (436.0, 'DB'), (-545.0, '918,000.00')], [(190.0, 'QRC014')], [(190.0, '00000.00KOPI KENANGA')],
  ], [
    [(48.0, 'TANGGAL'), (90.0, 'KETERANGAN'), (305.0, 'CBG'), (375.0, 'MUTASI'), (500.0, 'SALDO')], [(48.0, '25/11'), (90.0, 'KR OTOMATIS'), (190.0, 'PAYROLL PT MAJU JAYA'), (305.0, '0998'), (-430.0, '5,000,000.00'), (-545.0, '5,918,000.00')], <(double, String)>[], [(90.0, 'SALDO AWAL'), (170.0, ':'), (-300.0, '1,000,000.00')], [(90.0, 'MUTASI CR'), (170.0, ':'), (-300.0, '5,000,000.00'), (-330.0, '1')], [(90.0, 'SALDO AKHIR'), (170.0, ':'), (-300.0, '5,918,000.00')],
  ]];
  const harap = [('2026-11-02', '', 'keluar', 50000), ('2026-11-03', '', 'keluar', 32000), ('2026-11-25', '', 'masuk', 5000000)];
  test('PDF mutasi sungguhan', () async {
    final r = await bacaBerkas((await pdf('danish_bca.pdf', bca)).path, kini); expect(isi(r), harap); expect(r.bank, 'BCA'); expect((r.cocok, r.cek), (2, 2)); expect(r.saldoAkhir, 5918000); expect([for (final m in r.isi) ringkasKet(m.ket)], ['Siti Aminah', 'Kopi Kenanga', 'Payroll PT Maju Jaya']);
    final m = await bacaBerkas((await pdf('danish_mandiri.pdf', [[
      [(40.0, 'e-Statement'), (450.0, 'mandiri')], [(40.0, 'Nama/Name : BUDI SANTOSO'), (300.0, 'Periode/Period : 01 Des 2026 - 27 Des 2026')], [(40.0, 'Tabungan Mandiri')], [], [(40.0, 'No'), (70.0, 'Tanggal'), (150.0, 'Keterangan'), (-430.0, 'Nominal (IDR)'), (-545.0, 'Saldo (IDR)')], [(40.0, 'No'), (70.0, 'Date'), (150.0, 'Remarks'), (-430.0, 'Amount (IDR)'), (-545.0, 'Balance (IDR)')], [],
      [(40.0, '1'), (70.0, '01 Des 2026'), (150.0, 'Transfer BI Fast'), (-430.0, '+1.000.000,00'), (-545.0, '2.000.000,00')], [(70.0, '08:13:45 WIB'), (150.0, 'Dari BCA ANDI WIJAYA')], [(150.0, '1234567890')], [], [(40.0, '2'), (70.0, '03 Des 2026'), (150.0, 'Pembayaran QR Ke KOPI TUKU'), (-430.0, '-25.000,00'), (-545.0, '1.975.000,00')], [(70.0, '19:02:11 WIB')], [], [(40.0, '3'), (70.0, '05 Des 2026'), (150.0, 'Top-up OVO 0812345678'), (-430.0, '-100.000,00'), (-545.0, '1.875.000,00')], [(70.0, '20:00:00 WIB')], [], [(40.0, 'PT Bank Mandiri (Persero) Tbk. berizin dan diawasi oleh OJK'), (-545.0, '1 dari 1')],
    ]], jarak: 10)).path, kini);
    expect(isi(m), [('2026-12-01', '08:13', 'masuk', 1000000), ('2026-12-03', '19:02', 'keluar', 25000), ('2026-12-05', '20:00', 'keluar', 100000)]); expect(m.bank, 'Mandiri'); expect((m.cocok, m.cek), (2, 2)); expect(tujuanSendiri(m.isi.last.ket), 'OVO');
  });
  test('PDF berkata sandi meminta kuncinya', () async {
    final f = await pdf('danish_kunci.pdf', bca, sandi: '010190'); await expectLater(bacaBerkas(f.path, kini), throwsA(isA<PerluSandi>().having((e) => e.salah, 'salah', false))); await expectLater(bacaBerkas(f.path, kini, sandi: 'keliru'), throwsA(isA<PerluSandi>().having((e) => e.salah, 'salah', true)));
    expect(isi(await bacaBerkas(f.path, kini, sandi: '010190')), harap);
  });
  test('Excel, HTML berakhiran xls, dan berkas yang tidak didukung', () async {
    final z = Archive()..addFile(ArchiveFile.string('xl/sharedStrings.xml', '<sst xmlns="x"><si><t>Tanggal</t></si><si><t>Keterangan</t></si><si><t>Debit</t></si><si><t>Kredit</t></si><si><r><t>Kopi </t></r><r><t>Tuku</t></r></si></sst>'))
      ..addFile(ArchiveFile.string('xl/worksheets/sheet1.xml', '<worksheet xmlns="x"><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>Riwayat Jago</t></is></c></row><row r="3"><c r="A3" t="s"><v>0</v></c><c r="B3" t="s"><v>1</v></c><c r="C3" t="s"><v>2</v></c><c r="D3" t="s"><v>3</v></c></row><row r="4"><c r="A4"><v>46374.5</v></c><c r="B4" t="s"><v>4</v></c><c r="C4"><v>18000</v></c></row><row r="5"><c r="A5"><v>46375</v></c><c r="B5" t="inlineStr"><is><t>Gaji</t></is></c><c r="D5"><v>2.5E6</v></c></row></sheetData></worksheet>'));
    File tulis(String n, List<int> b) => File('${Directory.systemTemp.path}/$n')..writeAsBytesSync(b); final r = await bacaBerkas(tulis('danish.xlsx', ZipEncoder().encode(z)).path, kini); expect(isi(r), [('2026-12-18', '12:00', 'keluar', 18000), ('2026-12-19', '', 'masuk', 2500000)]); expect(r.isi.first.ket, 'Kopi Tuku');
    expect(isi(await bacaBerkas(tulis('danish.xls', utf8.encode('<html><table><tr><th>Tanggal</th><th>Uraian</th><th>Debet</th><th>Kredit</th><th>Saldo</th></tr><tr><td>01/12/2026</td><td>Beli&nbsp;pulsa</td><td>50.000,00</td><td>0,00</td><td>450.000,00</td></tr></table></html>')).path, kini)), [('2026-12-01', '', 'keluar', 50000)]);
    await expectLater(bacaBerkas(tulis('danish_lama.xls', [0xd0, 0xcf, 0x11, 0xe0, 0xa1, 0xb1]).path, kini), throwsA(isA<BerkasDitolak>())); expect((await bacaBerkas(tulis('danish.txt', utf8.encode('halo')).path, kini)).isi, isEmpty); expect(bacaTeks([0xff, 0xfe, 0x41, 0]), 'A');
  });
}
