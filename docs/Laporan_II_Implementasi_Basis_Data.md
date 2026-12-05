# Laporan Implementasi Basis Data Clean Up Laundry (Report II)

> **Implementasi DBMS, Struktur 13 Tabel, Kueri Analitik & DML, Aplikasi Web Operasional, Pengujian Sistem, dan Perbaikan Pasca-Pengujian**  
> **Disusun oleh:** Dewa Komang Andrew Kenny Raditya (2515101062), Komang Romeo Bimala Partha (2515101057), Mugetuah Kenkite Lendiko (2515101117)  
> **Dosen Pengampu:** I Made Putrama, S.T., M.Tech · **Mata Kuliah:** Basis Data · **UNDIKSHA 2026**

---

## Ringkasan Eksekutif

Dokumen ini merupakan **Laporan Tahap II (Implementation Documentation)** yang mendokumentasikan implementasi fisik rancangan basis data **Clean Up Laundry** (`laundry_db`) dari Laporan Tahap I ke dalam **MySQL 8.0.46 (InnoDB, `utf8mb4_unicode_ci`)** berdasarkan skrip resmi `step basis data/4. project sql.sql` dan `step basis data/5. query.sql`, integrasi ke aplikasi web operasional berbasis **Node.js + Express + EJS + `mysql2`** (`laundry-app`), eksekusi seluruh kueri analitik dan DML (`A1–A20` serta `B1–B8`), hasil pengujian fungsional, integritas data (PK, FK, CHECK, Trigger), keamanan RBAC/SQL injection, uji CRUD & end-to-end aplikasi, serta perbaikan pasca-pengujian (**Tahap 8**).

| Komponen Sistem | Spesifikasi & Jumlah Terverifikasi |
|---|---|
| DBMS & Engine | MySQL Community Server 8.0.46 (`InnoDB`, `utf8mb4_unicode_ci`) |
| Skema Basis Data | `laundry_db` — **13 Base Tables** dan **11 Views** (kunci utama `INT AUTO_INCREMENT`, `pesanan` mulai `101`) |
| Logika di Sisi DB | **9 Stored Functions**, **14 Stored Procedures**, **31 Triggers**, 2 Generated Columns (`subtotal`) |
| Keamanan & RBAC | 3 Role (`role_kasir`, `role_laporan`, `role_pemilik`) & 3 Akun (`app_kasir`, `app_laporan`, `app_pemilik`) |
| Aplikasi Web | `laundry-app` (Express.js, EJS, `mysql2/promise` pool, 8 modul route, berjalan di `http://localhost:3000`) |
| Cakupan Pengujian | 16 Uji DB (`T1–T16`), 5 Uji RBAC (`RBAC-1–RBAC-5`), 19 Uji Integrasi & CRUD Aplikasi (100% PASS) |

---

## Pembagian Tugas Anggota, Tautan GitHub, & Cara Replikasi

### Pembagian Tugas Anggota

| No | Nama Anggota | NIM | Kontribusi Spesifik |
|---|---|---|---|
| 1 | **Dewa Komang Andrew Kenny Raditya** | `2515101062` | Pengembangan aplikasi web (`laundry-app`), pencarian sumber referensi, penyusunan Tahap 1 (Analisis Kasus), Tahap 2 (Perancangan ERD), Tahap 4 (Implementasi SQL `4. project sql.sql`), Tahap 5 (Kueri `5. query.sql`), Tahap 6 (Integrasi Aplikasi & RBAC), Tahap 7 (Pengujian Sistem), Tahap 8 (Perbaikan Pasca-Pengujian), serta penyusunan utama Laporan II. |
| 2 | **Komang Romeo Bimala Partha** | `2515101057` | Penyusunan Tahap 3 (Normalisasi Basis Data `3.Normalisasi.docx`: UNF, 1NF–5NF, ketergantungan fungsional), penyusunan draf Laporan I (bagian skema relasional & keterlacakan data), serta pemeriksaan kesesuaian kamus data. |
| 3 | **Mugetuah Kenkite Lendiko** | `2515101117` | Penyusunan dokumentasi studi kasus & aturan bisnis pada Laporan I, penyusunan tabel uji & bagian pelengkap Laporan II, serta verifikasi akhir, pengecekan konsistensi nomor gambar/tabel, dan *proofreading*. |

### Tautan GitHub Berkas Proyek (A–D)

Seluruh berkas sumber proyek diunggah ke repositori GitHub: **`https://github.com/Anonimz1/laundryapp`** (`https://github.com/Anonimz1/laundryapp.git`).

| Kode Berkas | Cakupan Berkas | Lokasi di Repositori & Tautan |
|---|---|---|
| **Berkas A** | Analisis Kasus, Perancangan ERD, Normalisasi, & Laporan I | [`step basis data/`](https://github.com/Anonimz1/laundryapp/tree/main/step%20basis%20data) (`1. Analisis Kasus.docx`, `2_Perancangan ERD.docx`, `3.Normalisasi.docx`, `Laporan pertama basis data.docx`) |
| **Berkas B** | Skrip Implementasi DDL, Data Seed, Functions, Procedures, Triggers, Views, & RBAC | [`step basis data/4. project sql.sql`](https://github.com/Anonimz1/laundryapp/blob/main/step%20basis%20data/4.%20project%20sql.sql) |
| **Berkas C** | Skrip Kueri Analitik (`A1–A20`) & DML (`B1–B8`, serta uji negatif `B9–B10`) | [`step basis data/5. query.sql`](https://github.com/Anonimz1/laundryapp/blob/main/step%20basis%20data/5.%20query.sql) |
| **Berkas D** | Aplikasi Web Operasional (`laundry-app`) & Laporan II (`docs/`) | [`laundry-app/`](https://github.com/Anonimz1/laundryapp/tree/main/laundry-app) dan [`docs/`](https://github.com/Anonimz1/laundryapp/tree/main/docs) |

### Cara Menjalankan & Replikasi Sistem

Proyek ini dirancang agar mudah direplikasi ulang pada lingkungan **MySQL 8.0+** dan **Node.js 18+**:

1. **Import Skema & Data Awal:** Jalankan `mysql -u root -p < "step basis data/4. project sql.sql"`. Skrip bersifat idempoten (`DROP DATABASE IF EXISTS laundry_db; CREATE DATABASE laundry_db;`) sehingga aman dijalankan ulang dari awal kapan saja.
2. **Verifikasi Kueri Analitik & DML:** Jalankan `mysql -u root -p laundry_db < "step basis data/5. query.sql"` (seluruh DML `B1–B8` dibungkus `START TRANSACTION ... ROLLBACK` agar data seed tetap bersih).
3. **Instalasi Dependensi Aplikasi Web:** Masuk ke direktori `laundry-app/` lalu jalankan `npm install`.
4. **Konfigurasi Lingkungan (`.env`):** Salin `laundry-app/.env.example` menjadi `laundry-app/.env` dan sesuaikan `DB_HOST=localhost`, `DB_USER`, `DB_PASSWORD`, `DB_NAME=laundry_db`, dan `PORT=3000`.
5. **Jalankan Aplikasi:** Jalankan `node app.js` (atau `npm start`), lalu buka `http://localhost:3000` di browser.

---

## 1. Bukti Implementasi Basis Data

Skema `laundry_db` diimplementasikan menggunakan mesin penyimpanan **InnoDB** untuk mendukung transaksi ACID dan integritas referensial (`FOREIGN KEY` dengan kebijakan `ON UPDATE CASCADE`, `ON DELETE RESTRICT`, dan `ON DELETE CASCADE` sesuai aturan bisnis). Seluruh aturan bisnis kritis—seperti penomoran cicilan otomatis, pembaruan `pesanan.total` (disimpan dan dijaga otomatis oleh trigger `refresh_total` demi performa agregasi dashboard/laporan serta konsistensi riwayat nota historis), pengurangan/pengembalian stok produk, pencatatan riwayat harga, batas jarak pengiriman 2 km, syarat pembayaran terkonfirmasi sebelum pengantaran (`antar`), dan jejak audit `status_transaksi` yang *append-only*—ditegakkan langsung di level basis data melalui **Stored Functions**, **Stored Procedures**, dan **Triggers**.

![Gambar 1. Bukti database `laundry_db`, daftar 13 base table dan 11 view, serta metadata InnoDB utf8mb4_unicode_ci.](screenshots/01_db_schema_objects.png)
*Gambar 1. Bukti database `laundry_db`, daftar 13 base table dan 11 view, serta metadata InnoDB utf8mb4_unicode_ci.*

### 1.1 Daftar Stored Functions & Stored Procedures

| Tipe | Nama Rutin | Fungsi / Tanggung Jawab |
|---|---|---|
| FUNCTION | `fn_state(p_jenis, p_kode)` | Mengambil `id_state` (`INT`) dari kode proses; error jika tidak dikenal |
| FUNCTION | `ket_state(p_state)` | Mengambil catatan status kustom (`@ket_status`) atau deskripsi default state |
| FUNCTION | `sisa_tagihan(p_id)` | Menghitung `total - SUM(cicilan aktif)` per pesanan |
| FUNCTION | `hitung_total_pesanan(p_id)` | Menjumlahkan subtotal layanan, subtotal produk, dan ongkos kirim |
| FUNCTION | `harga_layanan_pada(p_id, p_tgl)` | Mengembalikan harga layanan yang berlaku pada tanggal tertentu |
| FUNCTION | `harga_produk_pada(p_id, p_tgl)` | Mengembalikan harga produk yang berlaku pada tanggal tertentu |
| FUNCTION | `omzet_periode(p_dari, p_sampai)` | Total omzet pesanan dalam rentang tanggal (kueri sargable) |
| FUNCTION | `pengeluaran_periode(p_dari, p_sampai)` | Total pengeluaran operasional dalam rentang tanggal |
| FUNCTION | `laba_periode(p_dari, p_sampai)` | Selisih `omzet_periode - pengeluaran_periode` |
| PROCEDURE | `buat_pesanan(p_pelanggan, OUT p_id)` | Membuat nota baru dengan state awal `diterima` dan mengembalikan `id_pesanan` |
| PROCEDURE | `tambah_layanan(p_pesanan, p_layanan, p_jumlah)` | Menyalin harga terkini ke `detail_layanan`; total nota diperbarui trigger |
| PROCEDURE | `tambah_produk(p_pesanan, p_produk, p_qty)` | Menambah item produk; trigger memvalidasi & mengurangi stok otomatis |
| PROCEDURE | `tambah_pengiriman(p_pesanan, ...)` | Menambah jadwal jemput/antar (maks 2 km; `antar` wajib setelah cicilan terkonfirmasi) |
| PROCEDURE | `ubah_status_cucian(p_pesanan, p_kode, p_ket)` | Memajukan status cucian dan mencatat riwayat ke `status_transaksi` |
| PROCEDURE | `ubah_status_pengiriman(p_pengiriman, p_kode, p_ket)` | Memajukan status pengiriman dan mencatat riwayat ke `status_transaksi` |
| PROCEDURE | `catat_pembayaran(p_pesanan, p_jumlah, p_metode)` | Transaksi ACID (`FOR UPDATE`) mencatat cicilan dan menandai `lunas` bila pas |
| PROCEDURE | `batalkan_pembayaran(p_id_pembayaran, p_ket)` | Soft-cancel cicilan menjadi state `batal` tanpa menghapus jejak audit |
| PROCEDURE | `catat_pengeluaran(...)` | Mencatat biaya operasional ke tabel `pengeluaran` |
| PROCEDURE | `laporan_omzet(p_dari, p_sampai)` | Mengembalikan jumlah pesanan, omzet, pengeluaran, dan laba periode |
| PROCEDURE | `cari_pelanggan(p_kata)` | Pencarian pelanggan berparameter aman dari SQL injection |
| PROCEDURE | `lacak_pesanan(p_no_hp)` | Melacak jejak status cucian, cicilan, dan pengiriman pelanggan via no HP |
| PROCEDURE | `refresh_total(p_id) & cek_state(...)` | Prosedur internal pemeliharaan total nota & validasi jenis proses state |

![Gambar 2. Keluaran terminal asli `mysql` yang membuktikan 9 stored functions, 14 stored procedures, dan 31 active triggers pada `information_schema`.](screenshots/02_db_routines_triggers.png)
*Gambar 2. Keluaran terminal asli `mysql` yang membuktikan 9 stored functions, 14 stored procedures, dan 31 active triggers pada `information_schema`.*

### 1.2 Implementasi Keamanan Role-Based Access Control (RBAC)

Aplikasi dan pelaporan menerapkan prinsip *least privilege* melalui 3 role MySQL:
- **`app_kasir` (`role_kasir`)**: membaca view operasional (`v_nota`, `v_pesanan_belum_lunas`, `v_stok_menipis`, `v_rincian_pesanan`, `v_item_jual`, `v_cicilan`, `v_lacak_status`), tabel `state` & `pelanggan`, serta menjalankan prosedur transaksi kasir (`buat_pesanan`, `tambah_layanan`, `tambah_produk`, `tambah_pengiriman`, `ubah_status_cucian`, `ubah_status_pengiriman`, `catat_pembayaran`, `cari_pelanggan`, `lacak_pesanan`).
- **`app_laporan` (`role_laporan`)**: hanya membaca ringkasan analitik (`v_omzet_bulanan`, `v_laba_bulanan`, `v_stok_menipis`, `v_riwayat_harga`) dan `v_pelanggan_samar` (nomor HP disamarkan `0812****801`), tanpa akses ke tabel `pelanggan` asli maupun tabel transaksi mentah.
- **`app_pemilik` (`role_pemilik`)**: mewarisi `role_kasir` dan `role_laporan`, membaca seluruh tabel `laundry_db.*`, mengubah harga master (`UPDATE (harga)` pada `layanan` dan `produk`), serta menjalankan `catat_pengeluaran`, `batalkan_pembayaran`, dan `laporan_omzet`.

![Gambar 3. Bukti konfigurasi akun dan hak akses minimum (`app_kasir`, `app_laporan`, `app_pemilik`).](screenshots/03_db_rbac_users.png)
*Gambar 3. Bukti konfigurasi akun dan hak akses minimum (`app_kasir`, `app_laporan`, `app_pemilik`).*

---

## 2. Bukti Struktur dan Isi 13 Tabel

Seluruh 13 tabel hasil normalisasi Laporan Tahap I telah terisi data transaksi.

> **Catatan Kesesuaian Data Operasional vs Skrip Seed:** Database `laundry_db` yang aktif saat pengambilan tangkapan layar memuat **data operasional lanjutan** dari penggunaan aplikasi web pada Desember 2026 (total **12 pesanan** dan **81 baris `status_transaksi`**, serta nota `#103` yang telah berstatus `Selesai` dan `Lunas` pada `1/12/2026` sementara pengiriman `antar`-nya masih `Dijadwalkan`). Apabila hanya menjalankan skrip awal `step basis data/4. project sql.sql` secara bersih tanpa transaksi operasional tambahan, tabel `pesanan` berisi **9 baris** seed awal (`#101–#109`) dengan nota `#103` masih berstatus `Dicuci` dan baru terbayar cicilan pertama `Rp30.000`.

| No | Nama Tabel | Peran & Batasan Kunci | Jumlah Baris Saat Pengujian (Live DB) |
|---|---|---|---|
| 1 | `pelanggan` | Master data pelanggan terdaftar (`no_hp` UNIQUE, index `idx_pelanggan_nama`) | 6 |
| 2 | `layanan` | Master jenis layanan laundry dan harga terkini (`CHECK harga > 0`, `estimasi_hari > 0`) | 3 |
| 3 | `produk` | Master produk terjual beserta stok terkini (`CHECK harga > 0`, `stok >= 0`) | 3 |
| 4 | `riwayat_harga_layanan` | Log perubahan harga layanan bertanggal (`PK (id_layanan, tgl_berlaku)`) | 4 |
| 5 | `riwayat_harga_produk` | Log perubahan harga produk bertanggal (`PK (id_produk, tgl_berlaku)`) | 3 |
| 6 | `state` | Tabel lookup state valid untuk `PESANAN`, `PEMBAYARAN`, `PENGIRIMAN` | 11 |
| 7 | `pesanan` | Header transaksi/nota (`AUTO_INCREMENT=101`, `total`, `id_state` default 1) | 12 |
| 8 | `detail_layanan` | Entitas asosiatif `PESANAN–LAYANAN` (`subtotal` GENERATED STORED) | 14 |
| 9 | `detail_produk` | Entitas asosiatif `PESANAN–PRODUK` (`subtotal` GENERATED STORED) | 7 |
| 10 | `pembayaran` | Cicilan per pesanan (`cicilan_ke` otomatis via trigger, `UNIQUE (id_pesanan, cicilan_ke)`) | 17 |
| 11 | `pengiriman` | Jadwal jemput/antar (`CHECK jarak_km > 0 AND <= 2.0`, `UNIQUE (id_pesanan, jenis)`) | 6 |
| 12 | `status_transaksi` | Jejak audit perubahan status (`CHECK` tepat satu FK objek aktif) | 81 |
| 13 | `pengeluaran` | Biaya operasional mandiri (`ENUM` jenis & metode pembayaran) | 6 |

![Gambar 4. Struktur (`DESCRIBE`) dan isi aktual tabel master `pelanggan`, `layanan`, dan `produk`.](screenshots/04_tbl_master_pelanggan_layanan_produk.png)
*Gambar 4. Struktur (`DESCRIBE`) dan isi aktual tabel master `pelanggan`, `layanan`, dan `produk`.*

![Gambar 5. Struktur dan isi tabel `riwayat_harga_layanan`, `riwayat_harga_produk`, dan `state`.](screenshots/05_tbl_riwayat_harga_state.png)
*Gambar 5. Struktur dan isi tabel `riwayat_harga_layanan`, `riwayat_harga_produk`, dan `state`.*

![Gambar 6. Struktur dan isi tabel `pesanan`, `detail_layanan`, dan `detail_produk` beserta generated column `subtotal`.](screenshots/06_tbl_transaksi_pesanan_detail.png)
*Gambar 6. Struktur dan isi tabel `pesanan`, `detail_layanan`, dan `detail_produk` beserta generated column `subtotal`.*

![Gambar 7. Struktur dan isi tabel `pembayaran`, `pengiriman`, dan `pengeluaran`.](screenshots/07_tbl_pembayaran_pengiriman_pengeluaran.png)
*Gambar 7. Struktur dan isi tabel `pembayaran`, `pengiriman`, dan `pengeluaran`.*

![Gambar 8. Struktur dan sampel 15 baris terbaru tabel audit `status_transaksi` (total 81 baris).](screenshots/08_tbl_status_transaksi_audit.png)
*Gambar 8. Struktur dan sampel 15 baris terbaru tabel audit `status_transaksi` (total 81 baris).*

---

## 3. Bukti Eksekusi Kueri Analitik (`A1–A20`) dan DML (`B1–B8`, Uji Negatif `B9–B10`)

Kueri pada `step basis data/5. query.sql` dijalankan langsung pada `laundry_db` untuk menjawab 14 kebutuhan informasi pemilik, kasir, dan pelanggan dari Analisis Studi Kasus Tahap 1.

| Kode | Kebutuhan / Tujuan | Teknik SQL yang Digunakan | Ringkasan Hasil Aktual |
|---|---|---|---|
| **A1** | Kebutuhan 1: Layanan terlaris | INNER JOIN, SUM, COUNT, GROUP BY, LIMIT | Cuci Setrika Express teratas (7 nota, 21.80 kg, Rp327.000) |
| **A2** | Masalah 5: Produk terlaris | INNER JOIN, SUM, GROUP BY, ORDER BY | Deterjen Bubuk teratas (4 unit, Rp48.000) |
| **A3** | Kebutuhan 5 & 6: Stok menipis / belum terjual | LEFT JOIN, COALESCE, CASE | Pelembut stok 3 -> 'SEGERA ISI ULANG'; seluruh produk tercatat |
| **A4** | Kebutuhan 4: Pesanan belum lunas | INNER + LEFT JOIN, HAVING | Nota #113 (Kadek Rina) belum lunas sisa Rp20.000 |
| **A5** | Kebutuhan 7: Selesai / berjalan lewat estimasi | Multi INNER JOIN, TIMESTAMPDIFF, HAVING | 6 nota tercatat melewati estimasi hari layanan terlama |
| **A6** | Masalah 1 & 6: Rekap omzet per bulan | COUNT, SUM, AVG, MIN, MAX, DATE_FORMAT | Sep Rp235.000 (4 nota), Okt Rp289.000 (5 nota), Des Rp169.000 (3 nota) |
| **A7** | Kebutuhan 11: Laba bulanan | UNION ALL subkueri, GROUP BY | Laba Sep Rp70.000, Okt Rp64.000, Des Rp169.000 |
| **A8** | Kebutuhan 3: Pelanggan belanja > Rp100.000 | INNER JOIN, HAVING SUM(total) > 100000 | 4 pelanggan (tertinggi Gede Arta Rp148.000) |
| **A9** | Revisi ERD: Pengeluaran per jenis | ENUM grouping, SUM, COUNT | Listrik Rp180.000, Konsumsi Rp120.000, Deterjen Rp60.000, Air Rp30.000 |
| **A10** | Komposisi pembayaran tunai vs QRIS | WHERE id_state <> batal, AVG, SUM | Tunai 9x (Rp340.000), QRIS 7x (Rp333.000) |
| **A11** | Kebutuhan 9 (operator): Pesanan berjalan | INNER JOIN state, WHERE <> selesai | Pesanan #113 (Kadek Rina) status Diterima |
| **A12** | Perencanaan rute antar-jemput | DISTINCT, INNER JOIN pengiriman | 3 pelanggan unik: Ni Made Sari (jemput, antar), Kadek Rina (jemput), Putu Leonk (jemput, antar) |
| **A13** | Metode bayar aktif terpakai | DISTINCT, WHERE <> batal | 2 metode aktif: `tunai` dan `QRIS` |
| **A14** | Kebutuhan 2: Omzet layanan vs produk/bulan | UNION ALL, ROUND persentase | Porsi produk: Sep 13.6%, Okt 14.6%, Des 18.8% |
| **A15** | Kebutuhan 8: Rata-rata berat kiloan/pelanggan | Subkueri kg per nota, AVG/MIN/MAX | Tertinggi Putu Wirawan 8.00 kg/nota, Komang Ayu 5.50 kg/nota |
| **A16** | Kebutuhan 10: Pengeluaran bulanan per jenis | GROUP BY bulan + jenis_pengeluaran | Rincian biaya Sep & Okt per jenis pengeluaran |
| **A17** | Kebutuhan 9 (pelanggan): Tahap cucian via HP | Parameterized WHERE no_hp | Menampilkan status nota #103 & #101 milik Ni Made Sari |
| **A18** | Kebutuhan 12: Jejak status lengkap pelanggan | View v_lacak_status (UNION ALL 3 proses) | Kronologi Cucian, Cicilan, dan Pengiriman pelanggan |
| **A19** | Kebutuhan 13: Cicilan ke-n & sisa tagihan | Window function SUM() OVER (...) | Riwayat cicilan terurut tanpa menghitung cicilan batal |
| **A20** | Kebutuhan 14: Riwayat perubahan harga | View v_riwayat_harga + harga_layanan_pada() | Bukti nota #101 tetap memakai harga lama Rp7.000 setelah naik jadi Rp8.000 |

![Gambar 9. Eksekusi dan hasil kueri analitik A1 hingga A5.](screenshots/09_qry_A1_to_A5.png)
*Gambar 9. Eksekusi dan hasil kueri analitik A1 hingga A5.*

![Gambar 10. Eksekusi dan hasil kueri analitik A6 hingga A10.](screenshots/10_qry_A6_to_A10.png)
*Gambar 10. Eksekusi dan hasil kueri analitik A6 hingga A10.*

![Gambar 11. Eksekusi dan hasil kueri analitik A11 hingga A16.](screenshots/11_qry_A11_to_A16.png)
*Gambar 11. Eksekusi dan hasil kueri analitik A11 hingga A16.*

![Gambar 12. Eksekusi dan hasil kueri analitik A17 hingga A20.](screenshots/12_qry_A17_to_A20.png)
*Gambar 12. Eksekusi dan hasil kueri analitik A17 hingga A20.*

![Gambar 13. Eksekusi kueri DML Bagian B (B1–B8; serta uji negatif B9–B10 pada skrip) di dalam transaksi `START TRANSACTION ... ROLLBACK`.](screenshots/13_qry_B1_to_B8_dml.png)
*Gambar 13. Eksekusi kueri DML Bagian B (B1–B8; serta uji negatif B9–B10 pada skrip) di dalam transaksi `START TRANSACTION ... ROLLBACK`.*

> **Catatan Kueri Bagian B:** Seluruh kueri DML aktif (`B1–B8`) dijalankan di dalam blok `START TRANSACTION ... ROLLBACK` sehingga efek `INSERT`, `UPDATE`, `CALL ubah_status_cucian`, dan `DELETE` terverifikasi penuh tanpa mengubah data produksi, sedangkan `B9–B10` merupakan uji negatif berkomentar yang diverifikasi pada Tahap 7 (`T4` dan `T15`).

---

## 4. Bukti Implementasi Aplikasi Web (`laundry-app`)

Aplikasi web Clean Up Laundry dibangun dengan **Express.js** dan template engine **EJS** menggunakan driver **`mysql2/promise`** (`connectionLimit: 10`, *parameterized queries* `?` di seluruh route). Setiap aksi bisnis di aplikasi memanggil stored procedure dan view basis data secara langsung.

| Endpoint / Modul | Berkas Sumber | Integrasi Basis Data (SP / View / Tabel) |
|---|---|---|
| `GET /` | `src/routes/dashboard.js` | Ringkasan KPI, pengingat keterlambatan global, layanan terlaris, pesanan terbaru, tagihan, stok menipis, grafik 6 bulan |
| `GET /pesanan` | `src/routes/pesanan.js` | Daftar pesanan + filter/pelacakan pelanggan melalui `CALL lacak_pesanan(?)` |
| `GET /pesanan/tambah & POST /pesanan` | `src/routes/pesanan.js` | Transaksi atomic (`beginTransaction`) memanggil `buat_pesanan`, `tambah_layanan`, `tambah_produk`, dan `tambah_pengiriman` (`jemput`) |
| `GET /pesanan/:id & POST aksi` | `src/routes/pesanan.js` | Detail nota, `sisa_tagihan()`, `v_cicilan`, `v_lacak_status`, serta aksi `ubah_status_cucian`, `tambah_pengiriman` (`antar`), `ubah_status_pengiriman`, `catat_pembayaran`, `batalkan_pembayaran` |
| `GET /pelanggan & CRUD` | `src/routes/pelanggan.js` | Master pelanggan dengan agregasi jumlah nota, total belanja, rata-rata berat kg, dan proteksi FK hapus |
| `GET /layanan & CRUD` | `src/routes/layanan.js` | Master layanan + tampilan riwayat harga dari `v_riwayat_harga` |
| `GET /produk & CRUD` | `src/routes/produk.js` | Master produk + indikator stok menipis + riwayat harga dari `v_riwayat_harga` |
| `GET /pembayaran & POST` | `src/routes/pembayaran.js` | Ringkasan piutang, tab Belum Lunas (`v_pesanan_belum_lunas`), Cicilan Aktif, Lunas, dan Trash Bin (Batal) |
| `GET /pengeluaran & CRUD` | `src/routes/pengeluaran.js` | Pencatatan biaya operasional via `CALL catat_pengeluaran(...)` |
| `GET /laporan` | `src/routes/laporan.js` | Analitik komprehensif: KPI, tren 30 hari, metode bayar, komposisi omzet, `v_laba_bulanan`, A5 terlambat, A16 pengeluaran, `CALL laporan_omzet` |

![Gambar 14. Tampilan Dashboard Utama aplikasi web Clean Up Laundry (`GET /`).](screenshots/14_app_dashboard.png)
*Gambar 14. Tampilan Dashboard Utama aplikasi web Clean Up Laundry (`GET /`).*

![Gambar 15. Halaman Daftar Pesanan beserta fitur pelacakan pelanggan (`CALL lacak_pesanan`).](screenshots/15_app_pesanan_daftar_lacak.png)
*Gambar 15. Halaman Daftar Pesanan beserta fitur pelacakan pelanggan (`CALL lacak_pesanan`).*

![Gambar 16. Form Buat Pesanan Baru multi-layanan, produk, serta opsi jemput maks 2 km.](screenshots/16_app_pesanan_buat.png)
*Gambar 16. Form Buat Pesanan Baru multi-layanan, produk, serta opsi jemput maks 2 km.*

![Gambar 17. Halaman Detail Pesanan #103 lengkap dengan rincian biaya, cicilan, dan timeline `v_lacak_status`.](screenshots/17_app_pesanan_detail.png)
*Gambar 17. Halaman Detail Pesanan #103 lengkap dengan rincian biaya, cicilan, dan timeline `v_lacak_status`.*

![Gambar 18. Halaman Daftar Pelanggan dengan agregasi jumlah nota, total belanja, dan rata-rata berat kg.](screenshots/18_app_pelanggan.png)
*Gambar 18. Halaman Daftar Pelanggan dengan agregasi jumlah nota, total belanja, dan rata-rata berat kg.*

![Gambar 19. Halaman Daftar Layanan dan tabel riwayat perubahan harga layanan (`v_riwayat_harga`).](screenshots/19_app_layanan.png)
*Gambar 19. Halaman Daftar Layanan dan tabel riwayat perubahan harga layanan (`v_riwayat_harga`).*

![Gambar 20. Halaman Daftar Produk dengan indikator stok menipis (`Pelembut: 3`) dan riwayat harga produk.](screenshots/20_app_produk.png)
*Gambar 20. Halaman Daftar Produk dengan indikator stok menipis (`Pelembut: 3`) dan riwayat harga produk.*

![Gambar 21. Halaman Pembayaran dengan tab Belum Lunas, Cicilan Aktif, Lunas, dan Trash Bin.](screenshots/21_app_pembayaran.png)
*Gambar 21. Halaman Pembayaran dengan tab Belum Lunas, Cicilan Aktif, Lunas, dan Trash Bin.*

![Gambar 22. Halaman Pencatatan dan Daftar Pengeluaran Operasional.](screenshots/22_app_pengeluaran.png)
*Gambar 22. Halaman Pencatatan dan Daftar Pengeluaran Operasional.*

![Gambar 23. Halaman Laporan Keuangan lengkap: KPI, grafik tren, laba bulanan, keterlambatan, dan rekap pengeluaran.](screenshots/23_app_laporan_keuangan.png)
*Gambar 23. Halaman Laporan Keuangan lengkap: KPI, grafik tren, laba bulanan, keterlambatan, dan rekap pengeluaran.*

---

## 5. Pengujian Sistem (Tahap 7: Database, Keamanan, dan Aplikasi Web)

### 5.1 Pengujian Fungsional, Integritas (PK, FK, CHECK, Trigger), dan Keamanan RBAC/SQLi

| ID Uji | Skenario Pengujian | Input | Expected | Actual | Status |
|---|---|---|---|---|---|
| **T1** | Uji Stored Functions perhitungan | `sisa_tagihan(113)`, `hitung_total_pesanan(101)`, `harga_layanan_pada(1, '2026-10-05')` vs `'2026-10-19'`, `laba_periode('2026-10-01','2026-10-31')` | `20000`, `52000`, `7000` vs `8000`, `64000` | `sisa_tagihan(113)=20000`, `total_101=52000`, `7000` vs `8000`, `laba_okt=64000` | **PASS** |
| **T2** | Uji 5 Views utama pelaporan | `SELECT` pada `v_nota`, `v_pesanan_belum_lunas`, `v_stok_menipis`, `v_laba_bulanan`, `v_pelanggan_samar` | Mengembalikan data ringkasan konsisten & nomor HP tersamar | Seluruh 5 view mengembalikan data sesuai isi tabel dasar | **PASS** |
| **T3** | Uji Alur Order + Stok + Rollback | `START TRANSACTION; CALL tambah_produk(101, 1, 2); ... ROLLBACK;` | Stok produk #1 turun 40 -> 38 lalu kembali 40 setelah `ROLLBACK` | Stok turun 40 -> 38, total & sisa terupdate, kembali 40 pasca `ROLLBACK` | **PASS** |
| **T4** | Uji Negatif: Jarak kirim > 2.0 km | `CALL tambah_pengiriman(109, 'antar', 'Jl. Jauh', 3.5, 15000)` | Ditolak trigger `trg_kirim_bi` (`ERROR 1644`) | `ERROR 1644 (45000): Jarak melebihi 2 km: antar-jemput tidak tersedia, pelanggan mengambil sendiri` | **PASS (Rejected)** |
| **T5** | Uji Negatif: Status cucian mundur | `CALL ubah_status_cucian(101, 'dicuci', NULL)` pada nota `selesai` | Ditolak trigger `trg_pesanan_bu` (`ERROR 1644`) | `ERROR 1644 (45000): Status cucian tidak boleh mundur` | **PASS (Rejected)** |
| **T6** | Uji Negatif: Stok produk tidak cukup | `CALL tambah_produk(101, 2, 999)` | Ditolak trigger `trg_dp_bi` (`ERROR 1644`) | `ERROR 1644 (45000): Stok produk tidak cukup` | **PASS (Rejected)** |
| **T7** | Uji Negatif: Pembayaran > sisa tagihan | `CALL catat_pembayaran(113, 999999, 'tunai')` | Ditolak trigger `trg_bayar_bi` (`ERROR 1644`) | `ERROR 1644 (45000): Pembayaran melebihi sisa tagihan` | **PASS (Rejected)** |
| **T8** | Uji Negatif: Hapus pelanggan berpesanan | `DELETE FROM pelanggan WHERE id_pelanggan = 1` | Ditolak `ON DELETE RESTRICT` (`ERROR 1451`) | `ERROR 1451 (23000): Cannot delete or update a parent row` | **PASS (Rejected)** |
| **T9** | Uji Negatif: Hapus baris pembayaran | `DELETE FROM pembayaran WHERE id_pembayaran = 1` | Ditolak trigger `trg_bayar_bd` (`ERROR 1644`) | `ERROR 1644 (45000): Pembayaran tidak boleh dihapus; gunakan pembatalan` | **PASS (Rejected)** |
| **T10** | Uji Negatif: Ubah log `status_transaksi` | `UPDATE status_transaksi SET keterangan = 'Ubah' WHERE id_status = 1` | Ditolak trigger `trg_status_bu` (`ERROR 1644`) | `ERROR 1644 (45000): Riwayat status tidak boleh diubah; catat status baru` | **PASS (Rejected)** |
| **T11** | Uji SQL Injection pada `cari_pelanggan` | `CALL cari_pelanggan("' OR '1'='1")` | Diperlakukan sebagai literal string (0 baris, tidak bocor) | Mengembalikan 0 baris secara aman | **PASS** |
| **T12** | Uji Negatif: **PK Duplikat** | `INSERT INTO pelanggan (id_pelanggan, nama, no_hp, alamat) VALUES (1, 'Duplikat PK', '089999990001', 'Jl. Uji PK')` | Ditolak `PRIMARY KEY` (`ERROR 1062`) | `ERROR 1062 (23000): Duplicate entry '1' for key 'pelanggan.PRIMARY'` | **PASS (Rejected)** |
| **T13** | Uji Negatif: **FK Tidak Valid** | `INSERT INTO pesanan (id_pelanggan, id_state) VALUES (9999, 1)` | Ditolak `FOREIGN KEY` (`ERROR 1452`) | `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (fk_pesanan_pelanggan)` | **PASS (Rejected)** |
| **T14** | Uji Negatif: **CHECK Constraint** | `INSERT INTO layanan (nama_layanan, satuan, harga, estimasi_hari) VALUES ('Layanan Negatif', 'kg', -5000, 1)` | Ditolak `CHECK` (`ERROR 3819`) | `ERROR 3819 (HY000): Check constraint 'ck_layanan_harga' is violated.` | **PASS (Rejected)** |
| **T15** | Uji Negatif: Pengantaran sebelum bayar | `CALL buat_pesanan(1, @id); CALL tambah_layanan(@id, 1, 2.0); CALL tambah_pengiriman(@id, 'antar', 'Jl. Uji Antar 1', 1.2, 5000);` | Ditolak trigger `trg_kirim_bi` (`ERROR 1644`) | `ERROR 1644 (45000): Pengantaran hanya setelah pembayaran terkonfirmasi (minimal satu cicilan tidak dibatalkan)` | **PASS (Rejected)** |
| **T16** | Uji **Input Valid** Alur Lengkap | `CALL buat_pesanan(1, @id); CALL tambah_layanan(@id, 1, 2.0); CALL catat_pembayaran(@id, 16000, 'tunai'); CALL tambah_pengiriman(@id, 'antar', 'Jl. Ahmad Yani 12 Singaraja', 1.2, 5000);` | Pesanan terbentuk, total `21000.00`, sisa `5000.00`, status `Diterima` | `id_pesanan=127`, `total=21000.00`, `sisa=5000.00`, `status_cucian='Diterima'` (lalu `ROLLBACK`) | **PASS** |
| **RBAC-1** | `app_kasir` baca `v_nota` | `SELECT * FROM v_nota LIMIT 3` sebagai `app_kasir` | Berhasil membaca ringkasan nota | Berhasil membaca ringkasan nota | **PASS** |
| **RBAC-2** | `app_kasir` baca `pengeluaran` | `SELECT * FROM pengeluaran` sebagai `app_kasir` | Ditolak `ERROR 1142` | `ERROR 1142 (42000): SELECT command denied to user 'app_kasir'@'localhost' for table 'pengeluaran'` | **PASS (Denied)** |
| **RBAC-3** | `app_laporan` baca `v_pelanggan_samar` | `SELECT * FROM v_pelanggan_samar` sebagai `app_laporan` | Berhasil membaca HP tersamar (`0812****801`) | Berhasil membaca data tersamar & laba bulanan | **PASS** |
| **RBAC-4** | `app_laporan` baca `pelanggan.no_hp` | `SELECT no_hp FROM pelanggan` sebagai `app_laporan` | Ditolak `ERROR 1142` | `ERROR 1142 (42000): SELECT command denied to user 'app_laporan'@'localhost' for table 'pelanggan'` | **PASS (Denied)** |
| **RBAC-5** | `app_pemilik` eksekusi `laporan_omzet` | `CALL laporan_omzet('2026-10-01', '2026-10-31')` sebagai `app_pemilik` | Berhasil mengembalikan rekap omzet Oktober 2026 | Berhasil mengembalikan rekap omzet Oktober 2026 | **PASS** |

![Gambar 24. Hasil uji fungsional T1–T3 (stored functions, views, transaksi order + stok + rollback).](screenshots/24_test_db_functions_views_workflow.png)
*Gambar 24. Hasil uji fungsional T1–T3 (stored functions, views, transaksi order + stok + rollback).*

![Gambar 25. Hasil uji negatif T4–T10: seluruh pelanggaran aturan bisnis ditolak oleh trigger, CHECK, dan FK.](screenshots/25_test_db_negative_constraints.png)
*Gambar 25. Hasil uji negatif T4–T10: seluruh pelanggaran aturan bisnis ditolak oleh trigger, CHECK, dan FK.*

![Gambar 26. Hasil uji keamanan T11 (SQL Injection) dan pengujian hak akses RBAC per peran.](screenshots/26_test_security_rbac_sqli.png)
*Gambar 26. Hasil uji keamanan T11 (SQL Injection) dan pengujian hak akses RBAC per peran.*

![Gambar 27. Keluaran terminal asli `mysql` untuk uji T12 (PK duplikat), T13 (FK tidak valid), T14 (CHECK constraint), T15 (antar sebelum bayar), dan T16 (input valid).](screenshots/29_test_db_pk_fk_check_valid.png)
*Gambar 27. Keluaran terminal asli `mysql` untuk uji T12 (PK duplikat), T13 (FK tidak valid), T14 (CHECK constraint), T15 (antar sebelum bayar), dan T16 (input valid).*

### 5.2 Pengujian Integrasi HTTP, Validasi UI, dan CRUD Lewat Aplikasi Web

Pengujian otomatis dijalankan melalui skrip Node.js (`run_app_tests.js`) terhadap server Express di `http://localhost:3000` (mencakup seluruh 11 halaman utama, penanganan 404, validasi pembayaran berlebih pada `/pesanan/113`, serta **operasi CRUD lengkap Create–Read–Update–Delete pada dua modul: `/pelanggan` dan `/layanan`**).

| ID Uji | Skenario Pengujian | Input | Expected | Actual | Status |
|---|---|---|---|---|---|
| **APP-1..11** | Akses 11 halaman utama aplikasi | `GET /`, `/pesanan`, `/pesanan?no_hp=081234567801`, `/pesanan/tambah`, `/pesanan/103`, `/pelanggan`, `/layanan`, `/produk`, `/pembayaran`, `/pengeluaran`, `/laporan` | Seluruhnya merespons `HTTP 200` | Seluruh 11 rute merespons `HTTP 200` | **PASS** |
| **APP-12** | Penanganan rute tidak ditemukan | `GET /halaman-tidak-ada` | Respons `HTTP 404` | `HTTP 404` | **PASS** |
| **APP-13** | Validasi pembayaran melebihi sisa | `POST /pesanan/113/bayar` (`jumlah=999999`, `metode=tunai`) | Ditolak SP & redirect membawa pesan error sisa tagihan | `HTTP 302 -> /pesanan/113?err=Jumlah melebihi sisa tagihan` | **PASS** |
| **APP-14** | **CRUD Create + Read** `/pelanggan` | `POST /pelanggan` (`nama='Uji CRUD App'`, `no_hp='089988776655'`), lalu `GET /pelanggan` | Data pelanggan baru tersimpan dan tampil pada daftar | `HTTP 302`, data muncul dengan `ID=12` | **PASS** |
| **APP-15** | **CRUD Update** `/pelanggan` | `POST /pelanggan/12` (`nama='Uji CRUD Updated'`), lalu `GET /pelanggan` | Nama pelanggan `ID=12` berubah menjadi `Uji CRUD Updated` | `HTTP 302`, `found=true` di halaman daftar | **PASS** |
| **APP-16** | **CRUD Delete** `/pelanggan` | `POST /pelanggan/12/hapus`, lalu `GET /pelanggan` | Baris uji `ID=12` terhapus dari tabel `pelanggan` | `HTTP 302`, `stillExists=false` | **PASS** |
| **APP-17** | **CRUD Create + Read** `/layanan` | `POST /layanan` (`nama_layanan='Uji Layanan CRUD'`, `harga=12000`, `satuan='kg'`), lalu `GET /layanan` | Data layanan baru tersimpan dan tampil pada daftar | `HTTP 302`, data muncul dengan `ID=4` | **PASS** |
| **APP-18** | **CRUD Update** `/layanan` | `POST /layanan/4` (`nama_layanan='Uji Layanan Updated'`, `harga=15000`), lalu `GET /layanan` | Layanan `ID=4` berubah menjadi `Uji Layanan Updated` | `HTTP 302`, `found=true` di halaman daftar | **PASS** |
| **APP-19** | **CRUD Delete** `/layanan` | `POST /layanan/4/hapus`, lalu `GET /layanan` | Baris uji `ID=4` terhapus dari tabel `layanan` | `HTTP 302`, `stillExists=false` | **PASS** |

![Gambar 28. Bukti uji validasi UI pada `/pesanan/113` saat input pembayaran melebihi sisa tagihan.](screenshots/27_test_app_ui_validation.png)
*Gambar 28. Bukti uji validasi UI pada `/pesanan/113` saat input pembayaran melebihi sisa tagihan.*

![Gambar 29. Keluaran terminal asli `node run_app_tests.js` yang membuktikan 19/19 skenario integrasi HTTP, validasi, dan CRUD pada `/pelanggan` serta `/layanan` PASS.](screenshots/28_test_app_integration_summary.png)
*Gambar 29. Keluaran terminal asli `node run_app_tests.js` yang membuktikan 19/19 skenario integrasi HTTP, validasi, dan CRUD pada `/pelanggan` serta `/layanan` PASS.*

---

## 6. Perbaikan Setelah Pengujian (Tahap 8)

Setelah seluruh pengujian Tahap 7 dijalankan, ditemukan beberapa ketidaksesuaian yang langsung diperbaiki dan diverifikasi ulang dengan bukti sebelum dan sesudah:

1. **Sinkronisasi Aturan Pengantaran (`antar`) antara Database Live, Skrip SQL, dan Form Aplikasi**
   - **Masalah (Sebelum Perbaikan):** Pada instans `laundry_db` versi awal (11 November 2026), trigger `trg_kirim_bi` hanya memeriksa batas jarak 2 km dan belum memeriksa syarat pembayaran terkonfirmasi sebelum pengantaran (`antar`). Akibatnya, form `GET /pesanan/tambah` pada `laundry-app` masih menyediakan checkbox `perlu_antar` bersamaan dengan pembuatan pesanan baru (yang belum memiliki cicilan). Ketika disandingkan dengan skrip final `step basis data/4. project sql.sql` (19 November 2026), kombinasi tersebut bentrok karena `trg_kirim_bi` mewajibkan minimal satu cicilan terkonfirmasi sebelum `antar` dibuat.
   - **Perbaikan:**
     1. Menyinkronkan trigger `trg_kirim_bi`, `trg_kirim_bu`, dan `trg_bayar_bu` di `laundry_db` agar identik dengan `step basis data/4. project sql.sql`.
     2. Memperbarui `laundry-app/views/pesanan/buat_pesanan.ejs` sehingga form pesanan baru hanya menerima opsi `jemput` (`perlu_jemput`), sedangkan jadwal `antar` dipindahkan ke halaman **Detail Pesanan** (`laundry-app/views/pesanan/detail_pesanan.ejs`) melalui rute baru `POST /pesanan/:id/pengiriman` pada `laundry-app/src/routes/pesanan.js`.
   - **Hasil & Bukti (Sesudah Perbaikan):**
     - **Sebelum pembayaran:** Percobaan `antar` ditolak langsung oleh `trg_kirim_bi` dengan `ERROR 1644 (45000): Pengantaran hanya setelah pembayaran terkonfirmasi` (lihat bukti terminal `=== t15_antar ===` pada **Gambar 27**).
     - **Sesudah pembayaran & pembaruan UI:** Penjadwalan `antar` setelah cicilan terkonfirmasi berhasil dieksekusi (`=== t16_valid ===` pada **Gambar 27**), dan tampilan form Buat Pesanan Baru sudah tidak memuat checkbox `antar` (**Gambar 16**).

2. **Penggantian Bukti Non-Terminal, Penghapusan Kebocoran Kredensial, & Perluasan Uji Tahap 7**
   - **Masalah (Sebelum Perbaikan):** Gambar 1, 2, 3, dan 29 pada draf awal menggunakan panel ringkasan visual non-terminal (dengan `AUTO_INCREMENT` versi lama dan 5 role MySQL), sempat terjadi kebocoran argumen `-p` pada log error PowerShell di Gambar 2, tabel uji belum memakai format `Input / Expected / Actual`, serta belum memuat uji PK duplikat, FK tidak valid, CHECK constraint, input valid, dan CRUD aplikasi pada lebih dari satu modul.
   - **Perbaikan:** Menjalankan langsung perintah `mysql` (`check_schema.sql`, `check_routines.sql`, `check_rbac.sql`, `t12_to_t16_tests.sql`) menggunakan variabel lingkungan `MYSQL_PWD` (tanpa argumen kata sandi di CLI) serta `node run_app_tests.js` dengan tambahan CRUD `/layanan`, lalu merender keluaran terminal teks polos ke **Gambar 1, 2, 3, 27, dan 29**.
   - **Hasil (Sesudah Perbaikan):** Seluruh gambar bukti terminal bebas dari kata sandi, `AUTO_INCREMENT` pada **Gambar 1** (`pelanggan=12`, `layanan=4`, `pesanan=128`) konsisten dengan log uji `APP-14`, `APP-17`, dan `T16`, **Gambar 3** hanya menampilkan 3 role dan 3 akun proyek, serta seluruh 16 uji DB (`T1–T16`), 5 uji RBAC (`RBAC-1–RBAC-5`), dan 19 uji integrasi & CRUD aplikasi (`APP-1–APP-19`) berstatus **100% PASS**.

---

## 7. Kesimpulan

1. **Kesesuaian Rancangan ke Fisik:** Seluruh 13 tabel, kunci primer/tamu (`INT AUTO_INCREMENT`), batasan `CHECK` & `UNIQUE`, 11 views, 9 stored functions, 14 stored procedures, dan 31 triggers pada `step basis data/4. project sql.sql` berhasil diimplementasikan dan diverifikasi pada MySQL 8.0.46 (`laundry_db`).
2. **Integritas & Audit Terjamin:** Uji negatif membuktikan bahwa database secara aktif menolak duplikasi PK (`ERROR 1062`), FK tidak valid (`ERROR 1452`), pelanggaran `CHECK` (`ERROR 3819`), jarak antar-jemput > 2 km, penjadwalan `antar` sebelum pembayaran terkonfirmasi, status mundur, stok kurang, pembayaran berlebih, penghapusan pelanggan yang memiliki pesanan, penghapusan pembayaran, dan modifikasi log `status_transaksi`.
3. **Keterhubungan Aplikasi Penuh & CRUD Terverifikasi:** Aplikasi web `laundry-app` telah terintegrasi penuh ke stored procedures, stored functions, dan views dengan 19/19 uji integrasi HTTP, validasi, dan CRUD pada modul `/pelanggan` serta `/layanan` berstatus PASS.
4. **Konsistensi Aturan Pengantaran Pasca-Tahap 8:** Setelah perbaikan Tahap 8, baik DBMS (`trg_kirim_bi`) maupun aplikasi web (`laundry-app`) menegakkan aturan yang sama: penjemputan (`jemput`) dapat dijadwalkan saat pembuatan nota baru, sedangkan pengantaran (`antar`) hanya dapat dijadwalkan melalui halaman Detail Pesanan setelah ada minimal satu pembayaran terkonfirmasi.


---

## Lampiran: Kode Kueri SQL (A1–A20 dan B1–B10)

Berikut adalah kode SQL lengkap dari berkas step basis data/5. query.sql yang dieksekusi pada Bagian 3:

\\sql
-- =====================================================================
-- STAGE 5: SQL IMPLEMENTATION - Clean Up Laundry
-- DBMS: MySQL 8.0+. Jalankan SETELAH project_database.sql:
--     mysql -u root -p laundry_db < stage5_query_sql.sql
-- Tiap kueri diberi kode (A1..A17) dan kebutuhan informasi yang dijawabnya
-- (nomor masalah mengikuti tabel keterlacakan Laporan (I) Tahap 3).
--
-- Skema yang dipakai: v3 (13 tabel; tanpa KATEGORI; ada STATE, STATUS_TRANSAKSI,
-- RIWAYAT_HARGA_LAYANAN/PRODUK, cicilan_ke pada PEMBAYARAN, jarak_km pada PENGIRIMAN).
--
-- Keterlacakan ke 14 kebutuhan informasi Tahap 1 (Bagian 8 Analisis Studi Kasus):
--   Kebutuhan 1  layanan terlaris ................ A1
--   Kebutuhan 2  omzet layanan vs produk/bulan ... A14
--   Kebutuhan 3  pelanggan belanja terbesar ...... A8
--   Kebutuhan 4  pesanan belum lunas ............. A4
--   Kebutuhan 5  stok menipis .................... A3
--   Kebutuhan 6  produk belum pernah terjual ..... A3 (kolom unit_terjual = 0)
--   Kebutuhan 7  selesai melewati estimasi ....... A5
--   Kebutuhan 8  rata-rata berat per pelanggan ... A15
--   Kebutuhan 9  tahap cucian seorang pelanggan .. A17 (A11 = semua pesanan berjalan)
--   Kebutuhan 10 pengeluaran per bulan per jenis . A16
--   Kebutuhan 11 selisih omzet dan pengeluaran ... A7
--   Kebutuhan 12 riwayat status seorang pelanggan  A18
--   Kebutuhan 13 cicilan ke-n dan sisa tagihan ... A19
--   Kebutuhan 14 riwayat perubahan harga ......... A20
-- =====================================================================
USE laundry_db;

-- =====================================================================
-- BAGIAN A. KUERI ANALITIK (menjawab kebutuhan informasi pemilik)
-- =====================================================================

-- A1. Lima layanan terlaris. [Masalah 8: tidak ada info layanan terlaris]
--     INNER JOIN, SUM, COUNT, GROUP BY, ORDER BY, LIMIT
SELECT l.nama_layanan,
       COUNT(*)         AS jumlah_nota,
       SUM(dl.jumlah)   AS total_kg,
       SUM(dl.subtotal) AS omzet
FROM detail_layanan dl
INNER JOIN layanan l ON l.id_layanan = dl.id_layanan
GROUP BY l.id_layanan, l.nama_layanan
ORDER BY omzet DESC
LIMIT 5;

-- A2. Lima produk terlaris (jumlah terjual dan omzet). [Masalah 5: stok/penjualan produk]
--     INNER JOIN, SUM, GROUP BY, ORDER BY, LIMIT
SELECT pr.nama_produk,
       SUM(dp.qty)      AS unit_terjual,
       SUM(dp.subtotal) AS omzet
FROM detail_produk dp
INNER JOIN produk pr ON pr.id_produk = dp.id_produk
GROUP BY pr.id_produk, pr.nama_produk
ORDER BY unit_terjual DESC, omzet DESC
LIMIT 5;

-- A3. Posisi stok semua produk dan penanda stok menipis. [Masalah 5: stok tidak terpantau]
--     Produk yang belum pernah terjual tetap tampil; stok menipis = kurang dari 5.
--     LEFT JOIN (OUTER), COALESCE, SUM, GROUP BY, ORDER BY
SELECT pr.nama_produk,
       pr.stok,
       COALESCE(SUM(dp.qty), 0) AS unit_terjual,
       CASE WHEN pr.stok < 5 THEN 'SEGERA ISI ULANG' ELSE 'aman' END AS keterangan
FROM produk pr
LEFT JOIN detail_produk dp ON dp.id_produk = pr.id_produk
GROUP BY pr.id_produk, pr.nama_produk, pr.stok
ORDER BY pr.stok ASC;

-- A4. Pesanan yang belum lunas beserta sisa tagihannya. [Masalah 4: pembayaran sebagian]
--     Cicilan yang dibatalkan tidak dihitung sebagai pembayaran.
--     INNER JOIN + LEFT JOIN (OUTER), SUM, GROUP BY, HAVING, ORDER BY
--     LEFT JOIN: pesanan yang belum punya pembayaran sama sekali tetap tampil.
SELECT p.id_pesanan,
       pl.nama,
       pl.no_hp,
       p.total,
       COALESCE(SUM(b.jumlah), 0)           AS sudah_dibayar,
       p.total - COALESCE(SUM(b.jumlah), 0) AS sisa_tagihan
FROM pesanan p
INNER JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
LEFT JOIN  pembayaran b ON b.id_pesanan = p.id_pesanan AND b.id_state <> fn_state('PEMBAYARAN', 'batal')
GROUP BY p.id_pesanan, pl.nama, pl.no_hp, p.total
HAVING p.total - COALESCE(SUM(b.jumlah), 0) > 0
ORDER BY sisa_tagihan DESC;

-- A5. Pesanan yang melewati estimasi layanan terlama. [Masalah 3: melewati estimasi]
--     Nota selesai dihitung sampai tgl_selesai, nota belum selesai sampai sekarang.
--     Multi INNER JOIN (termasuk tabel state), MAX, GROUP BY, HAVING (nota berjalan ikut terbaca)
--     CATATAN: kueri ini memakai NOW() untuk nota yang belum selesai, sehingga
--     hasilnya BERUBAH setiap hari (jam_terlambat nota berjalan terus bertambah).
--     Nota selesai tidak berubah karena dihitung sampai tgl_selesai.
SELECT p.id_pesanan,
       pl.nama,
       s.nama_state AS status_cucian,
       MAX(l.estimasi_hari) AS estimasi_hari,
       TIMESTAMPDIFF(HOUR, p.tgl_masuk, COALESCE(p.tgl_selesai, NOW())) AS jam_berjalan,
       TIMESTAMPDIFF(HOUR, p.tgl_masuk, COALESCE(p.tgl_selesai, NOW())) - MAX(l.estimasi_hari) * 24 AS jam_terlambat
FROM pesanan p
INNER JOIN pelanggan pl     ON pl.id_pelanggan = p.id_pelanggan
INNER JOIN detail_layanan dl ON dl.id_pesanan  = p.id_pesanan
INNER JOIN layanan l         ON l.id_layanan   = dl.id_layanan
INNER JOIN state s           ON s.id_state     = p.id_state
GROUP BY p.id_pesanan, pl.nama, s.nama_state, p.tgl_masuk, p.tgl_selesai
HAVING TIMESTAMPDIFF(HOUR, p.tgl_masuk, COALESCE(p.tgl_selesai, NOW())) > MAX(l.estimasi_hari) * 24
ORDER BY jam_terlambat DESC;

-- A6. Rekap omzet per bulan. [Masalah 1 dan 6: rekap omzet manual, nominal dihitung manual]
--     Memuat jumlah nota, omzet, rata-rata, nota terkecil dan terbesar.
--     COUNT, SUM, AVG, MIN, MAX, GROUP BY, ORDER BY
SELECT DATE_FORMAT(tgl_masuk, '%Y-%m') AS bulan,
       COUNT(*)              AS jumlah_nota,
       SUM(total)            AS omzet,
       ROUND(AVG(total), 0)  AS rata_rata_nota,
       MIN(total)            AS nota_terkecil,
       MAX(total)            AS nota_terbesar
FROM pesanan
GROUP BY DATE_FORMAT(tgl_masuk, '%Y-%m')
ORDER BY bulan;

-- A7. Laba bulanan = omzet dikurangi pengeluaran operasional. [Revisi ERD: PENGELUARAN]
--     UNION ALL pada subkueri, SUM, GROUP BY, ORDER BY
SELECT bulan,
       SUM(omzet)               AS omzet,
       SUM(biaya)               AS pengeluaran,
       SUM(omzet) - SUM(biaya)  AS laba
FROM (
      SELECT DATE_FORMAT(tgl_masuk, '%Y-%m') AS bulan, total AS omzet, 0 AS biaya
        FROM pesanan
      UNION ALL
      SELECT DATE_FORMAT(tgl_pengeluaran, '%Y-%m'), 0, jumlah
        FROM pengeluaran
     ) t
GROUP BY bulan
ORDER BY bulan;

-- A8. Pelanggan dengan belanja di atas Rp100.000. [Masalah 7: data pelanggan tersebar]
--     INNER JOIN, COUNT, SUM, MAX, GROUP BY, HAVING, ORDER BY
SELECT pl.nama,
       pl.no_hp,
       COUNT(p.id_pesanan) AS jumlah_nota,
       SUM(p.total)        AS total_belanja,
       MAX(p.tgl_masuk)    AS nota_terakhir
FROM pelanggan pl
INNER JOIN pesanan p ON p.id_pelanggan = pl.id_pelanggan
GROUP BY pl.id_pelanggan, pl.nama, pl.no_hp
HAVING SUM(p.total) > 100000
ORDER BY total_belanja DESC;

-- A9. Pengeluaran per jenis. [Revisi ERD: PENGELUARAN; KATEGORI dihapus]
--     Jenis pengeluaran kini kolom ENUM pada PENGELUARAN, jadi tidak ada JOIN lagi.
--     COUNT, SUM, GROUP BY, ORDER BY
SELECT jenis_pengeluaran,
       COUNT(*)    AS jumlah_catatan,
       SUM(jumlah) AS total_pengeluaran
FROM pengeluaran
GROUP BY jenis_pengeluaran
ORDER BY total_pengeluaran DESC;

-- A10. Komposisi pembayaran per metode (tunai vs QRIS). [Catatan kas dan pembayaran QRIS]
--      Cicilan yang dibatalkan tidak dihitung.
--      WHERE, COUNT, SUM, AVG, GROUP BY, ORDER BY
SELECT metode,
       COUNT(*)            AS jumlah_transaksi,
       SUM(jumlah)         AS total_diterima,
       ROUND(AVG(jumlah),0) AS rata_rata
FROM pembayaran
WHERE id_state <> fn_state('PEMBAYARAN', 'batal')
GROUP BY metode
ORDER BY total_diterima DESC;

-- A11. Pesanan yang masih dalam pengerjaan. [Masalah 2: status cucian tidak terpantau]
--      Tampilan untuk kasir/operator (semua pelanggan); per pelanggan lihat A17.
--      Diurutkan dari yang paling lama menunggu.
--      INNER JOIN, WHERE, ORDER BY
SELECT p.id_pesanan, pl.nama, s.nama_state AS status_cucian, p.tgl_masuk
FROM pesanan p
INNER JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
INNER JOIN state s      ON s.id_state      = p.id_state
WHERE p.id_state <> fn_state('PESANAN', 'selesai')
ORDER BY p.tgl_masuk ASC;

-- A12. Pelanggan yang memakai layanan antar-jemput. [Perencanaan rute antar-jemput]
--      Tiap pelanggan muncul satu kali.
--      DISTINCT, INNER JOIN, WHERE, ORDER BY
SELECT DISTINCT pl.nama, pl.alamat
FROM pelanggan pl
INNER JOIN pesanan p     ON p.id_pelanggan = pl.id_pelanggan
INNER JOIN pengiriman pg ON pg.id_pesanan  = p.id_pesanan
ORDER BY pl.nama;

-- A13. Metode pembayaran yang pernah dipakai pelanggan (nilai unik).
--      DISTINCT, WHERE, ORDER BY
SELECT DISTINCT metode FROM pembayaran WHERE id_state <> fn_state('PEMBAYARAN', 'batal') ORDER BY metode;

-- A14. Omzet layanan dibanding produk tiap bulan. [Kebutuhan informasi 2]
--      Ongkir tidak ikut dihitung; persen_produk = porsi produk dari omzet layanan + produk.
--      INNER JOIN, UNION ALL pada subkueri, SUM, ROUND, GROUP BY, ORDER BY
SELECT bulan,
       SUM(omzet_layanan)                                   AS omzet_layanan,
       SUM(omzet_produk)                                    AS omzet_produk,
       SUM(omzet_layanan) + SUM(omzet_produk)               AS omzet_gabungan,
       ROUND(100 * SUM(omzet_produk) /
             (SUM(omzet_layanan) + SUM(omzet_produk)), 1)   AS persen_produk
FROM (
      SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m') AS bulan, dl.subtotal AS omzet_layanan, 0 AS omzet_produk
        FROM detail_layanan dl
       INNER JOIN pesanan p ON p.id_pesanan = dl.id_pesanan
      UNION ALL
      SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m'), 0, dp.subtotal
        FROM detail_produk dp
       INNER JOIN pesanan p ON p.id_pesanan = dp.id_pesanan
     ) t
GROUP BY bulan
ORDER BY bulan;

-- A15. Rata-rata berat cucian kiloan per pelanggan. [Kebutuhan informasi 8]
--      Berat dijumlahkan per nota dulu (hanya layanan satuan kg), lalu dirata-ratakan per pelanggan.
--      Subkueri di FROM, INNER JOIN, SUM, AVG, MIN, MAX, COUNT, GROUP BY, ORDER BY
SELECT pl.nama,
       COUNT(*)              AS jumlah_nota,
       SUM(n.kg_nota)        AS total_kg,
       ROUND(AVG(n.kg_nota), 2) AS rata_rata_kg_per_nota,
       MIN(n.kg_nota)        AS nota_teringan,
       MAX(n.kg_nota)        AS nota_terberat
FROM (
      SELECT p.id_pesanan, p.id_pelanggan, SUM(dl.jumlah) AS kg_nota
        FROM pesanan p
       INNER JOIN detail_layanan dl ON dl.id_pesanan = p.id_pesanan
       INNER JOIN layanan l         ON l.id_layanan  = dl.id_layanan
       WHERE l.satuan = 'kg'
       GROUP BY p.id_pesanan, p.id_pelanggan
     ) n
INNER JOIN pelanggan pl ON pl.id_pelanggan = n.id_pelanggan
GROUP BY pl.id_pelanggan, pl.nama
ORDER BY rata_rata_kg_per_nota DESC;

-- A16. Pengeluaran tiap bulan untuk setiap jenis. [Kebutuhan informasi 10]
--      COUNT, SUM, GROUP BY (bulan + jenis), ORDER BY
SELECT DATE_FORMAT(tgl_pengeluaran, '%Y-%m') AS bulan,
       jenis_pengeluaran,
       COUNT(*)    AS jumlah_catatan,
       SUM(jumlah) AS total_pengeluaran
FROM pengeluaran
GROUP BY DATE_FORMAT(tgl_pengeluaran, '%Y-%m'), jenis_pengeluaran
ORDER BY bulan, total_pengeluaran DESC;

-- A17. Sampai tahap mana cucian seorang pelanggan. [Kebutuhan informasi 9; Masalah 2]
--      Ganti nomor HP di bawah dengan nomor pelanggan yang bertanya. Di aplikasi nomor HP
--      dikirim sebagai parameter (PreparedStatement), bukan disambung ke teks SQL.
--      INNER JOIN (pelanggan, pesanan, state), WHERE, ORDER BY
SELECT pl.nama, p.id_pesanan, s.nama_state AS status_cucian, s.deskripsi AS arti_status,
       p.tgl_masuk, p.tgl_selesai
FROM pelanggan pl
INNER JOIN pesanan p ON p.id_pelanggan = pl.id_pelanggan
INNER JOIN state s   ON s.id_state     = p.id_state
WHERE pl.no_hp = '081234567801'
ORDER BY p.tgl_masuk DESC;

-- A18. Riwayat status lengkap (cucian, cicilan, pengiriman) seorang pelanggan.
--      [Kebutuhan informasi 12; Masalah 2 dan 4; R12: dapat dilacak pelanggan dan pemilik]
--      Memakai view v_lacak_status (UNION ALL tiga jenis proses + join ke state).
--      Setara dengan: CALL lacak_pesanan('081234567801');
SELECT id_pesanan, proses, referensi, waktu, nama_state, keterangan
FROM v_lacak_status
WHERE no_hp = '081234567801'
ORDER BY id_pesanan, waktu, id_status;

-- A19. Cicilan ke berapa dan sisa tagihan setelah tiap cicilan. [Kebutuhan informasi 13; R10]
--      Beberapa cicilan pada tanggal yang sama tampil sebagai nomor cicilan berbeda.
--      Window function SUM() OVER (PARTITION BY ... ORDER BY cicilan_ke), cicilan batal tidak dihitung.
SELECT id_pesanan, cicilan_ke, tgl_bayar, metode, jumlah, status_cicilan, sisa_setelah_cicilan
FROM v_cicilan
ORDER BY id_pesanan, cicilan_ke;

-- A20. Riwayat perubahan harga layanan dan produk beserta tanggal berlaku. [Kebutuhan informasi 14; R9]
--      Perubahan harga tidak mengubah nota lama; kolom harga_di_nota_101 menunjukkan buktinya.
--      UNION ALL (lewat view), INNER JOIN, ORDER BY
SELECT r.tipe, r.nama, r.tgl_berlaku, r.harga
FROM v_riwayat_harga r
ORDER BY r.tipe, r.nama, r.tgl_berlaku;

SELECT harga_layanan_pada(1, DATE(p.tgl_masuk)) AS harga_menurut_riwayat,
       dl.harga_satuan                         AS harga_di_nota_101
FROM pesanan p
INNER JOIN detail_layanan dl ON dl.id_pesanan = p.id_pesanan AND dl.id_layanan = 1
WHERE p.id_pesanan = 101;

-- =====================================================================
-- BAGIAN B. INSERT, UPDATE, DELETE
-- Dibungkus transaksi dan di-ROLLBACK di akhir supaya data contoh tetap utuh.
-- Ganti ROLLBACK dengan COMMIT bila ingin menyimpan perubahan.
-- =====================================================================
START TRANSACTION;

-- B1. INSERT: pelanggan baru
INSERT INTO pelanggan (nama, no_hp, alamat)
VALUES ('Nyoman Tes', '081234567899', 'Jl. Contoh 1 Singaraja');

-- B2. INSERT: pengeluaran sewa bulan Oktober (jenis_pengeluaran = 'Sewa')
INSERT INTO pengeluaran (jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode)
VALUES ('Sewa', '2026-10-29', 'Sewa tempat Oktober', 500000, 'transfer');

-- B3. UPDATE: pelanggan pindah alamat
UPDATE pelanggan
   SET alamat = 'Jl. Contoh 2 Singaraja'
 WHERE no_hp = '081234567899';

-- B4. UPDATE: harga cuci setrika reguler naik. Nota lama tidak berubah karena
--     harga_satuan sudah disalin ke detail_layanan, dan trigger mencatat harga baru
--     beserta tanggal berlakunya di riwayat_harga_layanan.
UPDATE layanan SET harga = 9000 WHERE id_layanan = 1;
SELECT l.harga AS harga_layanan_sekarang, dl.harga_satuan AS harga_pada_nota_101
  FROM layanan l
  JOIN detail_layanan dl ON dl.id_layanan = l.id_layanan AND dl.id_pesanan = 101
 WHERE l.id_layanan = 1;
SELECT id_layanan, tgl_berlaku, harga FROM riwayat_harga_layanan
 WHERE id_layanan = 1 ORDER BY tgl_berlaku;

-- B5. UPDATE: menutup pesanan lewat procedure. tgl_selesai terisi otomatis oleh trigger
--     dan satu baris baru masuk ke status_transaksi.
CALL ubah_status_cucian(108, 'selesai', 'Diambil sendiri oleh pelanggan');
SELECT p.id_pesanan, s.nama_state AS status_cucian, p.tgl_selesai IS NOT NULL AS tgl_selesai_terisi
  FROM pesanan p JOIN state s ON s.id_state = p.id_state WHERE p.id_pesanan = 108;
SELECT waktu, nama_state, keterangan FROM v_lacak_status
 WHERE id_pesanan = 108 AND proses = 'PESANAN' ORDER BY waktu, id_status;

-- B6. DELETE: hapus pelanggan uji (boleh, karena belum punya pesanan)
DELETE FROM pelanggan WHERE no_hp = '081234567899';

-- B7. DELETE yang SENGAJA ditolak: pelanggan yang masih punya pesanan (ON DELETE RESTRICT).
--     Hapus tanda komentar untuk mencoba; MySQL akan menolaknya.
-- DELETE FROM pelanggan WHERE id_pelanggan = 1;

-- B8. INSERT cicilan baru pada pesanan 109: cicilan_ke diisi otomatis menjadi 2 karena
--     cicilan ke-1 (yang dibatalkan) tidak dipakai ulang. Memakai INSERT langsung, bukan
--     CALL catat_pembayaran, karena procedure itu membuka transaksinya sendiri dan akan
--     meng-COMMIT transaksi di atas.
INSERT INTO pembayaran (id_pesanan, metode, jumlah, id_state)
VALUES (109, 'tunai', 10000, fn_state('PEMBAYARAN', 'sebagian'));
SELECT id_pesanan, cicilan_ke, jumlah, status_cicilan, sisa_setelah_cicilan
  FROM v_cicilan WHERE id_pesanan = 109 ORDER BY cicilan_ke;

-- B9. INSERT yang SENGAJA ditolak: jarak antar-jemput lebih dari 2 km. Hapus tanda komentar
--     untuk mencoba; trigger menolak dengan pesan bahwa pelanggan mengambil sendiri.
-- INSERT INTO pengiriman (id_pesanan, jenis, alamat, jarak_km, biaya)
-- VALUES (109, 'antar', 'Jl. Jauh Singaraja', 3.5, 15000);

-- B10. INSERT yang SENGAJA ditolak: pengantaran sebelum ada cicilan terkonfirmasi. Pesanan 109
--      belum punya cicilan aktif (satu-satunya cicilannya dibatalkan), jadi trigger menolak
--      jenis 'antar'. Jenis 'jemput' tetap diterima karena terjadi sebelum cucian dikerjakan.
-- INSERT INTO pengiriman (id_pesanan, jenis, alamat, jarak_km, biaya)
-- VALUES (109, 'antar', 'Jl. Batas Singaraja', 1.5, 5000);

ROLLBACK;
\\n