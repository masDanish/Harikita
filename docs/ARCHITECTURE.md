# Arsitektur Harikita

## Gambaran

```mermaid
flowchart TD
    A[Layar Flutter] --> B[Perhitungan Dart]
    A --> C[Gudang data]
    C --> D[(SQLite)]
    C --> E[Berkas foto]
    A --> F[Jembatan asli.dart]
    F --> G[Kode Kotlin]
    G --> H[Widget, kalender, video, Google Drive]
```

## Teknologi

- **Tampilan dan logika:** Flutter, Dart
- **Penyimpanan:** SQLite lewat `sqflite`, foto sebagai berkas
- **Fitur Android:** Kotlin lewat `MethodChannel`

## Bagian utama

| Bagian | Berkas di `lib/` |
| --- | --- |
| Awal aplikasi | `main.dart`, `beranda.dart`, `panduan.dart` |
| Data | `gudang.dart`, `cadangan.dart`, `drive.dart` |
| Perhitungan | `hitung.dart`, `saldo.dart`, `bahasa.dart`, `mutasi.dart` |
| Uang | `uang.dart`, `dompet.dart`, `bank.dart`, `pekan.dart` |
| Liburan | `liburan.dart`, `kenangan.dart`, `paspor.dart`, `album.dart` |
| Buku liburan | `perancang.dart`, `halaman_buku.dart`, `tata.dart`, `seni.dart`, `photobooth.dart` |
| Jadwal | `jadwal.dart`, `agenda.dart`, `kalender.dart`, `dokumen.dart` |
| Tampilan bersama | `tema.dart`, `lukisan.dart`, `ukiran.dart` |
| Jembatan Android | `asli.dart` |

## Data

- Satu tabel `docs` dengan kolom `id`, `k` (jenis), dan `d` (isi JSON).
- Contoh jenis: `tx` transaksi, `dompet`, `trip` liburan, `photo` foto, `buku`, `acara`, `tugas`.
- Isian baru cukup ditambahkan di JSON, jadi data lama tetap terbaca.

## Alur mencatat pengeluaran

1. Pengguna mengetik, berbicara, atau memotret struk.
2. `bahasa.dart` mengenali jumlah, kategori, dan tanggal.
3. `gudang.dart` menyimpan ke SQLite dan memberi kabar ke layar.
4. Beranda dan widget menampilkan angka terbaru.

## Dua versi aplikasi

- `biasa`: untuk dipasang dari halaman rilis.
- `notif`: bisa membaca notifikasi aplikasi bank yang dipilih pengguna.

## Keputusan penting

- **Data di HP:** menjaga privasi dan tetap berjalan tanpa internet.
- **Tabel dokumen JSON:** fitur baru tidak perlu mengubah susunan tabel.
- **Bank lewat mutasi dan notifikasi:** API bank tidak tersedia untuk aplikasi pribadi.
- **Kalender lewat Android:** Google Calendar tersambung tanpa masuk akun di Harikita.
