<p align="center">
  <img src="docs/gambar/sampul.png" alt="Harikita: beranda dengan jatah belanja harian, dan buku liburan yang sedang dihias">
</p>

<h1 align="center">Harikita</h1>

<p align="center">Catat uang, simpan kenangan liburan, dan atur jadwal di satu aplikasi Android berbahasa Indonesia.<br>Tanpa akun, tanpa iklan, dan semua catatan tersimpan di HP Anda sendiri.</p>

<p align="center">
  <a href="https://github.com/masDanish/Harikita/releases/latest"><img src="https://img.shields.io/github/v/release/masDanish/Harikita?label=versi&color=B01C42" alt="Versi terbaru"></a>
  <img src="https://img.shields.io/badge/Android-8.0%20ke%20atas-F5B93A" alt="Android 8.0 ke atas">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/masDanish/Harikita?label=lisensi&color=2F6FA8" alt="Lisensi MIT"></a>
</p>

<p align="center"><b><a href="https://github.com/masDanish/Harikita/releases/latest/download/Harikita.apk">Unduh Harikita.apk</a></b></p>

## Uang dan jadwal

![Beranda, kabar uang pekan ini, dan kalender](docs/gambar/uang.png)

- **Jatah belanja harian.** Harikita menghitung berapa yang aman dibelanjakan hari ini sampai gajian berikutnya.
- **Catat dengan cepat.** Ketik, ucapkan, foto struknya, atau bagikan bukti transfer dari aplikasi bank.
- **Rekening dan dompet digital.** Riwayat masuk dari berkas mutasi, dan setiap dompet punya saldonya sendiri.
- **Tagihan, langganan, utang, dan target tabungan** dengan pengingat sebelum jatuh tempo.
- **Kabar uang mingguan.** Ringkasan pengeluaran sepekan dan yang akan jatuh tempo.
- **Jadwal** yang tersambung dengan Google Calendar lewat kalender di HP, lengkap dengan tugas dan masa berlaku dokumen.

## Liburan

![Halaman liburan, paspor perjalanan, dan album bersama](docs/gambar/liburan.png)

- **Foto sebanyak yang Anda mau** di setiap liburan, dengan nama tempat dari lokasi fotonya.
- **Cerita harian, rencana, barang bawaan, biaya, dan urunan** bersama teman seperjalanan.
- **Paspor perjalanan** dengan cap untuk setiap kota yang pernah dikunjungi.
- **Album bersama.** Kirim berkas album ke teman, lalu gabungkan foto dari semua yang ikut.
- **Nama tempat bebas diganti,** termasuk pada judul, stiker, cap, peta, dan kartu pos.

## Buku liburan dan photobooth

![Rak buku, pilihan tema, meja rancang, dan strip foto](docs/gambar/buku.png)

- **50 tema buku** yang tersusun otomatis dari foto liburan, lalu bisa dirancang ulang sesuka Anda.
- **Photobooth** dengan hitung mundur, bingkai, dan hiasan kepala. Stripnya bisa langsung ditempel di buku.
- **Simpan sebagai PDF, gambar, atau video** untuk dicetak dan dibagikan.
- **210 stiker,** ditambah kertas, selotip, cap, tiket, kartu, dan huruf hias.

![Lembar 210 stiker](docs/gambar/stiker.png)

<sub>Data di semua gambar hanya contoh, dan fotonya ilustrasi dari aplikasi.</sub>

## Memasang

1. Unduh [Harikita.apk](https://github.com/masDanish/Harikita/releases/latest/download/Harikita.apk) di HP Android.
2. Buka berkasnya. Bila Android bertanya, izinkan peramban memasang aplikasi.
3. Ikuti panduan singkat yang muncul saat Harikita pertama kali dibuka.

Untuk memperbarui, pasang versi baru di atas versi lama tanpa menghapusnya. Catatan dan foto tetap ada.

## Data Anda

Catatan dan foto disimpan di HP. Harikita tidak punya server dan tidak pernah meminta kata sandi bank, PIN, atau OTP.

Internet hanya dipakai untuk hal berikut:

| Fitur | Yang dikirim |
| --- | --- |
| Nama tempat foto | Titik koordinat, ke layanan peta bawaan HP |
| Kurs mata uang asing | Permintaan kurs ke Exchange Rate API |
| Prakiraan cuaca, awalnya mati | Perkiraan titik kota tujuan ke Open-Meteo |
| Cadangan Google Drive, awalnya mati | Foto, buku, dan catatan ke Drive milik Anda sendiri |
| Gunting foto otomatis | Mengunduh komponen Google Play sekali. Fotonya diproses di HP |

Cadangan Google Drive baru bisa dihubungkan setelah aplikasinya didaftarkan di Google Cloud. Sementara itu, cadangan bisa disimpan sebagai berkas lewat Pengaturan.

## Merakit sendiri

<details>
<summary>Langkah untuk pengembang</summary>

Diperlukan [Flutter](https://docs.flutter.dev/get-started/install) 3.50 atau lebih baru dan Android SDK.

**1. Buat kunci tanda tangan.** Kunci rilis tidak ikut di repo ini, jadi pakai kunci Anda sendiri:

```sh
mkdir android/kunci
keytool -genkeypair -v -keystore android/kunci/rilis.keystore -alias rilis -keyalg RSA -keysize 2048 -validity 10000
```

Lalu buat `android/kunci/kunci.properties`:

```properties
berkas=rilis.keystore
alias=rilis
sandiBerkas=sandi keystore Anda
sandiKunci=sandi kunci Anda
```

Folder `android/kunci` sudah dikecualikan dari git. Simpan salinannya, karena tanpa kunci yang sama versi baru tidak bisa dipasang di atas versi lama.

**2. Rakit.**

| Versi | Perintah |
| --- | --- |
| Biasa | `flutter build apk --release --flavor biasa --target-platform android-arm,android-arm64` |
| Notifikasi bank | `flutter build apk --release --flavor notif --target-platform android-arm,android-arm64` |

Versi `notif` bisa mencatat transaksi dari notifikasi aplikasi bank yang Anda pilih. Pasang lewat kabel USB, karena Play Protect dapat menolaknya bila dipasang dari peramban.

**3. Uji** dengan `flutter test`. Di Windows perintah ini membutuhkan Visual Studio dengan komponen C++, karena pustaka PDF merakit satu bagian kecil.

Kalau ingin memakai Google Drive, daftarkan nama paket dan sidik jari SHA-1 kunci Anda sebagai klien Android di Google Cloud, lalu nyalakan Google Drive API.

| Folder | Isi |
| --- | --- |
| `lib` | Layar dan logika aplikasi |
| `android` | Widget, kamera video, dan jembatan ke fitur Android |
| `alat/seni` | Sumber gambar stiker, tema, dan ilustrasi |
| `test` | Uji otomatis |

</details>

## Lisensi

Hak cipta © 2026 [masDanish](https://github.com/masDanish). Kode Harikita berlisensi [MIT](LICENSE): boleh dipakai, diubah, dan dibagikan selama pemberitahuan hak ciptanya tetap disertakan.

Huruf, data peta, dan pustaka dari pihak lain memakai lisensinya sendiri, lihat [PIHAK_KETIGA.md](PIHAK_KETIGA.md).
