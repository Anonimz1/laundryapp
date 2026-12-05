# Clean Up Laundry Web App (`laundry-app`)

Aplikasi web operasional untuk sistem manajemen laundry **Clean Up Laundry** berbasis Node.js, Express.js, EJS, dan MySQL (`mysql2/promise`).

## Fitur Utama

- **Pesanan & Pelacakan**: Pembuatan nota multi-layanan dan produk, penjadwalan jemput saat buat pesanan, penjadwalan antar setelah pembayaran terkonfirmasi, serta pelacakan status via nomor HP (`lacak_pesanan`).
- **Master Data (CRUD)**: Pengelolaan data `pelanggan`, `layanan`, `produk` (beserta indikator stok menipis dan riwayat harga `v_riwayat_harga`), serta `pengeluaran`.
- **Pembayaran**: Pencatatan cicilan (`catat_pembayaran`), status belum lunas/lunas, dan pembatalan cicilan (`batalkan_pembayaran`).
- **Dashboard & Laporan Keuangan**: Ringkasan KPI, peringatan keterlambatan, tren omzet, laba bulanan (`v_laba_bulanan`), dan rekap periode (`laporan_omzet`).

## Struktur Direktori

- `app.js` : Titik masuk aplikasi Express (`http://localhost:3000`).
- `src/db.js` : Konfigurasi pool koneksi `mysql2/promise`.
- `src/routes/` : Modul route (`dashboard`, `pesanan`, `pelanggan`, `layanan`, `produk`, `pembayaran`, `pengeluaran`, `laporan`).
- `views/` : Template tampilan EJS.
- `public/` : Aset statis dan stylesheet (`style.css`).

## Cara Menjalankan

1. Pastikan skema `laundry_db` sudah di-import ke MySQL 8.0+ dari `../step basis data/4. project sql.sql`.
2. Instal dependensi:
   ```bash
   npm install
   ```
3. Salin `.env.example` menjadi `.env` dan sesuaikan `DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME=laundry_db`, `PORT=3000`.
4. Jalankan server:
   ```bash
   node app.js
   ```
5. Buka `http://localhost:3000` di browser.
