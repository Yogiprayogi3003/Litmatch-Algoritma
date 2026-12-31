# Litmatch Algoritma — Flutter

Aplikasi Android Flutter untuk mencatat hasil simbol secara manual, melihat statistik frekuensi, dan menampilkan tiga kandidat berbasis heuristik.

## Fitur
- Input manual delapan simbol: Putri, Sarung tinju, Balon, Pelampung, Boneka beruang, Kamera, Mahkota, dan Es krim.
- Penyimpanan lokal otomatis menggunakan SharedPreferences.
- Analisis tiga kandidat dengan bobot recency 55%, transisi 30%, dan frekuensi keseluruhan 15%.
- Hapus hasil individual atau seluruh riwayat.
- Ekspor backup melalui menu berbagi dan impor file JSON.
- Antarmuka responsif bergaya gelap dan dapat digunakan offline.

## Jalankan lokal
Pasang Flutter SDK, lalu:

```bash
flutter pub get
flutter run
```

## Build APK otomatis
Workflow GitHub Actions berada di `.github/workflows/build-apk.yml`. Workflow berjalan saat ada push perubahan pada source Flutter atau dapat dijalankan manual melalui **Actions → Build Android APK → Run workflow**.

Setelah workflow selesai, unduh APK dari bagian **Artifacts** pada halaman run. File artifact bernama `litmatch-algoritma-release-apk`.

## Catatan
Aplikasi tidak terhubung ke server Litmatch dan tidak membaca hasil secara otomatis. Kandidat adalah estimasi statistik berdasarkan riwayat input, bukan prediksi pasti atau akses ke algoritma internal Litmatch. Data tersimpan di perangkat; ekspor JSON untuk memindahkan atau mencadangkan data.
