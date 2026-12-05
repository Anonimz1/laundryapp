# Clean Up Laundry - Proyek Basis Data

Sistem manajemen operasional laundry berbasis MySQL 8.0 (`laundry_db`) dan aplikasi web Node.js (`laundry-app`).

## Struktur Folder

- `step basis data/` : Analisis kasus, perancangan ERD, normalisasi, skrip DDL/DML/Rutin (`4. project sql.sql`), dan kueri analitik/DML (`5. query.sql`).
- `laundry-app/` : Aplikasi web operasional (Express.js, EJS, `mysql2`).
- `docs/` : Laporan II Implementasi Basis Data (`.md`, `.docx`) dan tangkapan layar bukti pengujian (`docs/screenshots/`).

## Cara Menjalankan

1. Import basis data ke MySQL 8.0+:
   ```bash
   mysql -u root -p < "step basis data/4. project sql.sql"
   ```
2. (Opsional) Jalankan kueri analitik dan DML:
   ```bash
   mysql -u root -p laundry_db < "step basis data/5. query.sql"
   ```
3. Masuk ke folder aplikasi dan instal dependensi:
   ```bash
   cd laundry-app
   npm install
   ```
4. Salin `.env.example` menjadi `.env` dan sesuaikan kredensial MySQL (`DB_HOST`, `DB_USER`, `DB_PASSWORD`, `DB_NAME=laundry_db`, `PORT=3000`).
5. Jalankan aplikasi:
   ```bash
   node app.js
   ```
   Buka `http://localhost:3000` di browser.
