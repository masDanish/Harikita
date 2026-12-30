# AGENTS.md

Petunjuk utama untuk siapa pun, manusia atau agen AI, yang mengerjakan repo ini.

## Proyek

- **Nama:** Harikita
- **Isi:** aplikasi Android berbahasa Indonesia untuk uang, liburan, dan jadwal
- **Teknologi:** Flutter (Dart), sedikit Kotlin, SQLite di HP
- **Versi sekarang:** 1.5.0

## Baca dulu

| Dokumen | Isi |
| --- | --- |
| [docs/PRD.md](docs/PRD.md) | Masalah, pengguna, fitur, dan batasan |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Susunan kode dan alur data |
| [docs/PLAN.md](docs/PLAN.md) | Tahapan dan rencana berikutnya |
| [docs/PROGRESS.md](docs/PROGRESS.md) | Yang sudah selesai dan yang belum |

## Alur kerja

1. Baca `docs/PROGRESS.md` untuk tahu keadaan terakhir.
2. Ambil satu tugas dari `docs/PLAN.md`.
3. Kerjakan, lalu tambah atau perbarui ujinya di `test/`.
4. Jalankan `flutter analyze` dan `flutter test`.
5. Perbarui `docs/PROGRESS.md`, lalu commit dengan pesan singkat berbahasa Indonesia.

## Perintah

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --flavor biasa --target-platform android-arm,android-arm64
```

Rakitan rilis membutuhkan kunci tanda tangan. Caranya ada di [README.md](README.md).

## Aturan kode

- Nama berkas, fungsi, dan variabel memakai bahasa Indonesia.
- Perhitungan ditaruh terpisah dari tampilan supaya mudah diuji.
- Pakai warna dan komponen dari `lib/tema.dart`, dan periksa mode terang serta gelap.
- Semua panggilan ke Android lewat `lib/asli.dart`.
- Data lama harus tetap terbaca oleh versi baru.

## Aturan tulisan di aplikasi

- Bahasa Indonesia sederhana, huruf kapital hanya di awal kalimat.
- Tanpa emoji dan tanpa tanda seru.
- Pesan galat menjelaskan apa yang bisa dilakukan pengguna.

## Jangan

- Mengunggah `android/kunci/`, kata sandi, atau data pribadi.
- Mengganti `applicationId` atau kunci tanda tangan, karena pembaruan jadi tidak bisa dipasang.
- Meminta atau menyimpan PIN, kata sandi, atau OTP bank.
- Mengirim data ke internet tanpa pilihan jelas dari pengguna.
