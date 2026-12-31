# Litmatch Algoritma

Aplikasi web statis untuk mencatat hasil simbol pada roda Litmatch, menghitung frekuensi, melihat riwayat, dan menampilkan tiga kandidat berbasis heuristik statistik.

## Fitur
- Input manual 8 simbol dari tampilan yang dicontohkan.
- Penyimpanan otomatis di `localStorage` browser.
- Hitung frekuensi total dan tampilkan 3 kandidat berikutnya.
- Bobot analisis: frekuensi berbobot recency (55%), transisi setelah hasil terakhir (30%), dan frekuensi keseluruhan (15%). Jika belum ada transisi, komponen transisi menggunakan frekuensi total.
- Hapus hasil individual atau seluruh riwayat.
- Ekspor dan impor cadangan JSON.
- Responsif untuk ponsel dan desktop; tanpa dependensi eksternal.

## Menjalankan
Buka `index.html` di browser, atau jalankan server statis lokal:

```bash
python -m http.server 8000
```

Lalu buka `http://localhost:8000`.

## Catatan penting
Ini bukan integrasi ke server Litmatch dan tidak membaca hasil secara otomatis dari aplikasi Litmatch. Hasil perlu dimasukkan manual. Kandidat adalah peringkat heuristik dari riwayat yang dimasukkan, bukan prediksi pasti dan bukan akses ke algoritma internal Litmatch. Data tersimpan hanya di browser/perangkat yang digunakan; gunakan Ekspor JSON untuk cadangan atau pemindahan.

## GitHub Pages
Setelah mengunggah isi folder ke repository GitHub, buka **Settings → Pages**, pilih **Deploy from a branch**, pilih `main` dan folder `/ (root)`, lalu simpan.
