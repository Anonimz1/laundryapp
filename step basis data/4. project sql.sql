-- =====================================================================
-- PROYEK BASIS DATA: Clean Up Laundry (laundry online + jual produk)
-- DBMS : MySQL 8.0+ (InnoDB)
-- Versi : v3, mengikuti ERD revisi 2 (13 tabel)
--   Perubahan dari v2:
--   (1) KATEGORI dihapus. Jenis pengeluaran menjadi kolom ENUM pada PENGELUARAN.
--   (2) Tabel STATE (daftar state per proses) dan STATUS_TRANSAKSI (riwayat
--       status) untuk PESANAN, PEMBAYARAN (cicilan), dan PENGIRIMAN.
--   (3) PEMBAYARAN memuat cicilan_ke; satu pesanan boleh dibayar berkali-kali,
--       termasuk beberapa kali pada tanggal yang sama.
--   (4) PENGIRIMAN memuat jarak_km; batas layanan antar-jemput 2 km.
--   (5) RIWAYAT_HARGA_LAYANAN dan RIWAYAT_HARGA_PRODUK menyimpan tanggal
--       berlaku setiap perubahan harga.
--   (6) Pengantaran (jenis 'antar') hanya boleh dijadwalkan setelah ada minimal
--       satu cicilan yang tidak dibatalkan. Penjemputan boleh lebih dulu karena
--       terjadi sebelum cucian dikerjakan.
-- Re-executable: aman dijalankan berulang (DROP IF EXISTS)
-- Semua data = DUMMY. Jalankan sebagai root lewat klien mysql / Workbench:
--     mysql -u root -p < project_database.sql
-- =====================================================================

DROP DATABASE IF EXISTS laundry_db;
CREATE DATABASE laundry_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE laundry_db;

-- ---------- 1. PELANGGAN ----------
CREATE TABLE pelanggan (
  id_pelanggan INT AUTO_INCREMENT PRIMARY KEY,
  nama         VARCHAR(100) NOT NULL,
  no_hp        VARCHAR(15)  NOT NULL,
  alamat       VARCHAR(255) NOT NULL,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_pelanggan_no_hp UNIQUE (no_hp),
  INDEX idx_pelanggan_nama (nama)
) ENGINE=InnoDB;

-- ---------- 2. LAYANAN (harga = harga saat ini; riwayatnya di tabel 4) ----------
CREATE TABLE layanan (
  id_layanan    INT AUTO_INCREMENT PRIMARY KEY,
  nama_layanan  VARCHAR(100) NOT NULL,
  harga         DECIMAL(10,2) NOT NULL,
  satuan        ENUM('kg','pcs') NOT NULL,
  estimasi_hari TINYINT NOT NULL DEFAULT 2,
  CONSTRAINT ck_layanan_harga    CHECK (harga > 0),
  CONSTRAINT ck_layanan_estimasi CHECK (estimasi_hari > 0)
) ENGINE=InnoDB;

-- ---------- 3. PRODUK ----------
CREATE TABLE produk (
  id_produk   INT AUTO_INCREMENT PRIMARY KEY,
  nama_produk VARCHAR(100) NOT NULL,
  harga       DECIMAL(10,2) NOT NULL,
  stok        INT NOT NULL DEFAULT 0,
  CONSTRAINT ck_produk_harga CHECK (harga > 0),
  CONSTRAINT ck_produk_stok  CHECK (stok >= 0),
  INDEX idx_produk_stok (stok)
) ENGINE=InnoDB;

-- ---------- 4. RIWAYAT_HARGA_LAYANAN (tanggal berlaku tiap harga) ----------
-- Tanggal diletakkan di sini, bukan di LAYANAN (hanya menyimpan harga terkini)
-- dan bukan di DETAIL_LAYANAN (tanggalnya sudah ada pada PESANAN.tgl_masuk).
CREATE TABLE riwayat_harga_layanan (
  id_layanan  INT  NOT NULL,
  tgl_berlaku DATE NOT NULL,
  harga       DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_layanan, tgl_berlaku),
  CONSTRAINT ck_rhl_harga CHECK (harga > 0),
  CONSTRAINT fk_rhl_layanan FOREIGN KEY (id_layanan)
    REFERENCES layanan(id_layanan) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- 5. RIWAYAT_HARGA_PRODUK ----------
CREATE TABLE riwayat_harga_produk (
  id_produk   INT  NOT NULL,
  tgl_berlaku DATE NOT NULL,
  harga       DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (id_produk, tgl_berlaku),
  CONSTRAINT ck_rhp_harga CHECK (harga > 0),
  CONSTRAINT fk_rhp_produk FOREIGN KEY (id_produk)
    REFERENCES produk(id_produk) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- 6. STATE (daftar state yang sah untuk tiap proses) ----------
-- urutan = urutan maju dalam satu proses; deskripsi = arti state bagi pelanggan
CREATE TABLE state (
  id_state     INT AUTO_INCREMENT PRIMARY KEY,
  jenis_proses ENUM('PESANAN','PEMBAYARAN','PENGIRIMAN') NOT NULL,
  kode         VARCHAR(20)  NOT NULL,
  nama_state   VARCHAR(50)  NOT NULL,
  urutan       TINYINT      NOT NULL,
  deskripsi    VARCHAR(150) NOT NULL,
  CONSTRAINT uq_state_jenis_kode   UNIQUE (jenis_proses, kode),
  CONSTRAINT uq_state_jenis_urutan UNIQUE (jenis_proses, urutan),
  CONSTRAINT ck_state_urutan CHECK (urutan > 0)
) ENGINE=InnoDB;

-- id_state diisi tetap supaya nilai DEFAULT pada tabel transaksi (1, 6, 9) pasti benar
INSERT INTO state (id_state, jenis_proses, kode, nama_state, urutan, deskripsi) VALUES
(1,  'PESANAN',    'diterima',         'Diterima',         1, 'Cucian sudah diterima dan ditimbang di outlet'),
(2,  'PESANAN',    'dicuci',           'Dicuci',           2, 'Cucian sedang dicuci'),
(3,  'PESANAN',    'disetrika',        'Disetrika',        3, 'Cucian sedang disetrika'),
(4,  'PESANAN',    'siap',             'Siap',             4, 'Cucian sudah siap diambil atau diantar'),
(5,  'PESANAN',    'selesai',          'Selesai',          5, 'Cucian sudah diserahkan kepada pelanggan'),
(6,  'PEMBAYARAN', 'sebagian',         'Cicilan sebagian', 1, 'Pembayaran diterima, tagihan masih memiliki sisa'),
(7,  'PEMBAYARAN', 'lunas',            'Lunas',            2, 'Pembayaran ini melunasi seluruh tagihan'),
(8,  'PEMBAYARAN', 'batal',            'Dibatalkan',       3, 'Pembayaran dibatalkan dan tidak dihitung'),
(9,  'PENGIRIMAN', 'dijadwalkan',      'Dijadwalkan',      1, 'Penjemputan atau pengantaran sudah dijadwalkan'),
(10, 'PENGIRIMAN', 'dalam_perjalanan', 'Dalam perjalanan', 2, 'Kurir sedang dalam perjalanan'),
(11, 'PENGIRIMAN', 'selesai',          'Selesai',          3, 'Penjemputan atau pengantaran selesai');

-- ---------- 7. PESANAN (nomor nota) ----------
-- id_state = state PESANAN saat ini; riwayatnya ada di STATUS_TRANSAKSI
CREATE TABLE pesanan (
  id_pesanan   INT AUTO_INCREMENT PRIMARY KEY,
  id_pelanggan INT NOT NULL,
  tgl_masuk    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  tgl_selesai  DATETIME NULL,
  id_state     INT NOT NULL DEFAULT 1,
  total        DECIMAL(12,2) NOT NULL DEFAULT 0,
  CONSTRAINT ck_pesanan_total CHECK (total >= 0),
  CONSTRAINT fk_pesanan_pelanggan FOREIGN KEY (id_pelanggan)
    REFERENCES pelanggan(id_pelanggan) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pesanan_state FOREIGN KEY (id_state)
    REFERENCES state(id_state) ON UPDATE CASCADE ON DELETE RESTRICT,
  INDEX idx_pesanan_tgl        (tgl_masuk),
  INDEX idx_pesanan_state_tgl  (id_state, tgl_masuk),
  INDEX idx_pesanan_pel_tgl    (id_pelanggan, tgl_masuk)
) ENGINE=InnoDB AUTO_INCREMENT=101;

-- ---------- 8. DETAIL_LAYANAN (entitas asosiatif PESANAN - LAYANAN) ----------
CREATE TABLE detail_layanan (
  id_pesanan   INT NOT NULL,
  id_layanan   INT NOT NULL,
  jumlah       DECIMAL(6,2)  NOT NULL,
  harga_satuan DECIMAL(10,2) NOT NULL,
  subtotal     DECIMAL(12,2) AS (jumlah * harga_satuan) STORED,
  PRIMARY KEY (id_pesanan, id_layanan),
  CONSTRAINT ck_dl_jumlah CHECK (jumlah > 0),
  CONSTRAINT ck_dl_harga  CHECK (harga_satuan > 0),
  CONSTRAINT fk_dl_pesanan FOREIGN KEY (id_pesanan)
    REFERENCES pesanan(id_pesanan) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dl_layanan FOREIGN KEY (id_layanan)
    REFERENCES layanan(id_layanan) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- 9. DETAIL_PRODUK (entitas asosiatif PESANAN - PRODUK) ----------
CREATE TABLE detail_produk (
  id_pesanan   INT NOT NULL,
  id_produk    INT NOT NULL,
  qty          INT NOT NULL,
  harga_satuan DECIMAL(10,2) NOT NULL,
  subtotal     DECIMAL(12,2) AS (qty * harga_satuan) STORED,
  PRIMARY KEY (id_pesanan, id_produk),
  CONSTRAINT ck_dp_qty   CHECK (qty > 0),
  CONSTRAINT ck_dp_harga CHECK (harga_satuan > 0),
  CONSTRAINT fk_dp_pesanan FOREIGN KEY (id_pesanan)
    REFERENCES pesanan(id_pesanan) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dp_produk FOREIGN KEY (id_produk)
    REFERENCES produk(id_produk) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- 10. PEMBAYARAN (cicilan; 1:N dari pesanan) ----------
-- cicilan_ke = nomor urut 1, 2, 3, ... per pesanan, diisi otomatis oleh trigger.
-- Nomor tidak dipakai ulang walau cicilan dibatalkan. tgl_bayar TIDAK unik:
-- beberapa cicilan pada tanggal yang sama diperbolehkan.
CREATE TABLE pembayaran (
  id_pembayaran INT AUTO_INCREMENT PRIMARY KEY,
  id_pesanan    INT NOT NULL,
  cicilan_ke    INT NOT NULL DEFAULT 0,
  metode        ENUM('tunai','QRIS') NOT NULL,
  jumlah        DECIMAL(12,2) NOT NULL,
  tgl_bayar     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_state      INT NOT NULL DEFAULT 6,
  CONSTRAINT ck_bayar_jumlah CHECK (jumlah > 0),
  CONSTRAINT ck_bayar_cicilan CHECK (cicilan_ke > 0),
  CONSTRAINT uq_pembayaran_pesanan_cicilan UNIQUE (id_pesanan, cicilan_ke),
  CONSTRAINT fk_bayar_pesanan FOREIGN KEY (id_pesanan)
    REFERENCES pesanan(id_pesanan) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_bayar_state FOREIGN KEY (id_state)
    REFERENCES state(id_state) ON UPDATE CASCADE ON DELETE RESTRICT,
  INDEX idx_bayar_pesanan_state (id_pesanan, id_state),
  INDEX idx_bayar_tgl (tgl_bayar)
) ENGINE=InnoDB;

-- ---------- 11. PENGIRIMAN (jemput/antar, paling banyak satu per jenis) ----------
-- jarak_km dibatasi 2 km. Pesanan tanpa baris pengiriman = pelanggan memilih
-- mengambil/menitipkan sendiri (opsi tidak memakai antar-jemput).
CREATE TABLE pengiriman (
  id_pengiriman INT AUTO_INCREMENT PRIMARY KEY,
  id_pesanan    INT NOT NULL,
  jenis         ENUM('jemput','antar') NOT NULL,
  alamat        VARCHAR(255) NOT NULL,
  jarak_km      DECIMAL(3,1) NOT NULL,
  biaya         DECIMAL(10,2) NOT NULL DEFAULT 0,
  id_state      INT NOT NULL DEFAULT 9,
  CONSTRAINT ck_kirim_biaya CHECK (biaya >= 0),
  CONSTRAINT ck_kirim_jarak CHECK (jarak_km > 0 AND jarak_km <= 2.0),
  CONSTRAINT uq_pengiriman_pesanan_jenis UNIQUE (id_pesanan, jenis),
  CONSTRAINT fk_kirim_pesanan FOREIGN KEY (id_pesanan)
    REFERENCES pesanan(id_pesanan) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_kirim_state FOREIGN KEY (id_state)
    REFERENCES state(id_state) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- 12. STATUS_TRANSAKSI (riwayat status; bisa dilacak pelanggan dan pemilik) ----------
-- Satu baris = satu perubahan state pada TEPAT SATU objek (pesanan, pembayaran,
-- atau pengiriman). "Tepat satu" dijaga CHECK; "state sesuai proses" dijaga trigger.
-- MySQL melarang CHECK pada kolom kunci tamu yang memakai ON UPDATE CASCADE
-- (ON DELETE CASCADE boleh), maka tiga FK objek tidak memakai ON UPDATE CASCADE;
-- id AUTO_INCREMENT memang tidak pernah diubah.
CREATE TABLE status_transaksi (
  id_status     INT AUTO_INCREMENT PRIMARY KEY,
  id_state      INT NOT NULL,
  id_pesanan    INT NULL,
  id_pembayaran INT NULL,
  id_pengiriman INT NULL,
  waktu         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  keterangan    VARCHAR(255) NOT NULL,
  CONSTRAINT fk_st_state FOREIGN KEY (id_state)
    REFERENCES state(id_state) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_status_satu_objek CHECK
    ((id_pesanan IS NOT NULL) + (id_pembayaran IS NOT NULL) + (id_pengiriman IS NOT NULL) = 1),
  CONSTRAINT fk_st_pesanan FOREIGN KEY (id_pesanan)
    REFERENCES pesanan(id_pesanan) ON DELETE CASCADE,
  CONSTRAINT fk_st_pembayaran FOREIGN KEY (id_pembayaran)
    REFERENCES pembayaran(id_pembayaran) ON DELETE RESTRICT,
  CONSTRAINT fk_st_pengiriman FOREIGN KEY (id_pengiriman)
    REFERENCES pengiriman(id_pengiriman) ON DELETE CASCADE,
  INDEX idx_st_pesanan    (id_pesanan, waktu),
  INDEX idx_st_pembayaran (id_pembayaran, waktu),
  INDEX idx_st_pengiriman (id_pengiriman, waktu)
) ENGINE=InnoDB;

-- ---------- 13. PENGELUARAN (biaya operasional, berdiri sendiri) ----------
CREATE TABLE pengeluaran (
  id_pengeluaran    INT AUTO_INCREMENT PRIMARY KEY,
  jenis_pengeluaran ENUM('Listrik','Air','Konsumsi','Sewa','Deterjen','Gaji','Lainnya') NOT NULL,
  tgl_pengeluaran   DATE NOT NULL,
  keterangan        VARCHAR(255) NOT NULL,
  jumlah            DECIMAL(12,2) NOT NULL,
  metode            ENUM('tunai','QRIS','transfer') NOT NULL,
  CONSTRAINT ck_pengeluaran_jumlah CHECK (jumlah > 0),
  INDEX idx_pengeluaran_tgl (tgl_pengeluaran)
) ENGINE=InnoDB;

-- =====================================================================
-- DATA DUMMY (dimasukkan sebelum trigger dibuat; stok = stok akhir)
-- Nota 101-103 mengikuti contoh pada dokumen normalisasi (Oktober).
-- Nota 104-109 disebar ke dua bulan (September: 104-107, Oktober: 108-109).
-- Harga Cuci Setrika Reguler naik dari 7.000 ke 8.000 pada 2026-10-12, jadi
-- nota sebelum tanggal itu memakai 7.000 dan sesudahnya 8.000.
-- =====================================================================
INSERT INTO pelanggan (nama, no_hp, alamat) VALUES
('Ni Made Sari', '081234567801', 'Jl. Ahmad Yani 12 Singaraja'),
('Gede Arta',    '081234567802', 'Jl. Sahadewa 3 Singaraja'),
('Kadek Rina',   '081234567803', 'Jl. Gajah Mada 21 Singaraja'),
('Putu Wirawan', '081234567804', 'Jl. Veteran 7 Singaraja'),
('Komang Ayu',   '081234567805', 'Jl. Pramuka 15 Singaraja');

INSERT INTO layanan (nama_layanan, harga, satuan, estimasi_hari) VALUES
('Cuci Setrika Reguler', 8000,  'kg', 3),   -- harga terkini setelah naik
('Cuci Setrika Express', 15000, 'kg', 1),
('Setrika Saja',         7000,  'kg', 2);

INSERT INTO produk (nama_produk, harga, stok) VALUES
('Deterjen Bubuk', 12000, 40),
('Pewangi',        8000,  25),
('Pelembut',       9000,  3);

INSERT INTO riwayat_harga_layanan (id_layanan, tgl_berlaku, harga) VALUES
(1, '2026-09-01', 7000),
(1, '2026-10-12', 8000),
(2, '2026-09-01', 15000),
(3, '2026-09-01', 7000);

INSERT INTO riwayat_harga_produk (id_produk, tgl_berlaku, harga) VALUES
(1, '2026-09-01', 12000),
(2, '2026-09-01', 8000),
(3, '2026-09-01', 9000);

INSERT INTO pesanan (id_pesanan, id_pelanggan, tgl_masuk, tgl_selesai, id_state, total) VALUES
(101, 1, '2026-10-05 09:00:00', '2026-10-07 15:00:00', 5, 0),   -- selesai
(102, 2, '2026-10-06 10:00:00', '2026-10-07 16:00:00', 5, 0),
(103, 1, '2026-10-19 08:30:00', NULL,                  2, 0),   -- dicuci
(104, 3, '2026-09-08 11:00:00', '2026-09-09 14:00:00', 5, 0),
(105, 4, '2026-09-15 09:30:00', '2026-09-16 17:00:00', 5, 0),
(106, 2, '2026-09-22 13:00:00', '2026-09-25 15:30:00', 5, 0),
(107, 5, '2026-09-29 10:00:00', '2026-10-02 10:00:00', 5, 0),
(108, 3, '2026-10-24 09:00:00', NULL,                  4, 0),   -- siap
(109, 5, '2026-10-26 15:00:00', NULL,                  1, 0);   -- diterima

INSERT INTO detail_layanan (id_pesanan, id_layanan, jumlah, harga_satuan) VALUES
(101, 1, 5, 7000),    -- harga lama: nota lama tidak berubah saat harga naik
(102, 2, 3, 15000),
(102, 3, 2, 7000),
(103, 1, 4, 8000),
(104, 2, 2, 15000),
(105, 2, 5, 15000),
(105, 1, 3, 7000),
(106, 1, 6, 7000),
(107, 1, 5, 7000),
(108, 2, 4, 15000),
(109, 1, 6, 8000);

INSERT INTO detail_produk (id_pesanan, id_produk, qty, harga_satuan) VALUES
(101, 1, 1, 12000),
(103, 1, 1, 12000),
(103, 2, 2, 8000),
(104, 1, 1, 12000),
(106, 1, 1, 12000),
(106, 2, 1, 8000);

-- jarak_km <= 2; id_state 11 = selesai, 9 = dijadwalkan
INSERT INTO pengiriman (id_pesanan, jenis, alamat, jarak_km, biaya, id_state) VALUES
(101, 'antar',  'Jl. Ahmad Yani 12 Singaraja', 1.2, 5000, 11),
(103, 'jemput', 'Jl. Ahmad Yani 12 Singaraja', 1.2, 5000, 11),
(103, 'antar',  'Jl. Ahmad Yani 12 Singaraja', 1.2, 5000, 9);

-- total pesanan = subtotal layanan + subtotal produk + ongkir (diisi sekali di sini)
UPDATE pesanan p SET p.total =
  COALESCE((SELECT SUM(subtotal) FROM detail_layanan dl WHERE dl.id_pesanan = p.id_pesanan),0)
+ COALESCE((SELECT SUM(subtotal) FROM detail_produk  dp WHERE dp.id_pesanan = p.id_pesanan),0)
+ COALESCE((SELECT SUM(biaya)    FROM pengiriman     pg WHERE pg.id_pesanan = p.id_pesanan),0);

-- cicilan_ke diisi eksplisit; id_state 6 = sebagian, 7 = lunas, 8 = batal
INSERT INTO pembayaran (id_pesanan, cicilan_ke, metode, jumlah, tgl_bayar, id_state) VALUES
(101, 1, 'QRIS',  30000, '2026-10-05 09:10:00', 6),
(101, 2, 'tunai', 22000, '2026-10-07 15:05:00', 7),
(102, 1, 'tunai', 59000, '2026-10-07 16:05:00', 7),
(103, 1, 'QRIS',  30000, '2026-10-19 09:00:00', 6),   -- syarat pengantaran 103: ada cicilan terkonfirmasi
(104, 1, 'tunai', 42000, '2026-09-09 14:05:00', 7),
(105, 1, 'QRIS',  96000, '2026-09-16 17:05:00', 7),
(106, 1, 'tunai', 62000, '2026-09-25 15:35:00', 7),
(107, 1, 'tunai', 35000, '2026-10-02 10:05:00', 7),
(108, 1, 'QRIS',  30000, '2026-10-24 09:10:00', 6),
(108, 2, 'tunai', 10000, '2026-10-24 09:40:00', 6),   -- tanggal sama dengan cicilan 1
(109, 1, 'QRIS',  20000, '2026-10-26 15:10:00', 8);   -- dibatalkan; nomor 1 tidak dipakai ulang
-- pesanan 103 baru dibayar sebagian (sisa 40.000); pesanan 109 belum punya cicilan aktif

INSERT INTO pengeluaran (jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode) VALUES
('Konsumsi', '2026-09-01', 'Uang makan karyawan',        50000, 'tunai'),
('Listrik',  '2026-09-30', 'Tagihan listrik September', 85000, 'transfer'),
('Air',      '2026-09-30', 'Air bulan September',        30000, 'tunai'),
('Konsumsi', '2026-10-01', 'Uang makan karyawan',        70000, 'tunai'),
('Deterjen', '2026-10-02', 'Deterjen curah 10 kg',       60000, 'tunai'),
('Listrik',  '2026-10-27', 'Tagihan listrik Oktober',    95000, 'transfer');

-- ---------- Riwayat status data dummy (trigger belum aktif, jadi diisi di sini) ----------
-- PESANAN: satu baris per state yang sudah dilewati; selesai memakai tgl_selesai
INSERT INTO status_transaksi (id_state, id_pesanan, waktu, keterangan)
SELECT s.id_state, p.id_pesanan,
       CASE WHEN s.kode = 'selesai' THEN p.tgl_selesai
            ELSE p.tgl_masuk + INTERVAL (s.urutan - 1) * 6 HOUR END,
       s.deskripsi
  FROM pesanan p
  JOIN state s ON s.jenis_proses = 'PESANAN'
              AND s.urutan <= (SELECT urutan FROM state WHERE id_state = p.id_state)
 ORDER BY p.id_pesanan, s.urutan;

-- PEMBAYARAN: state saat ini pada waktu bayar (yang batal diisi terpisah di bawah)
INSERT INTO status_transaksi (id_state, id_pembayaran, waktu, keterangan)
SELECT b.id_state, b.id_pembayaran, b.tgl_bayar, CONCAT('Cicilan ke-', b.cicilan_ke, ': ', s.deskripsi)
  FROM pembayaran b JOIN state s ON s.id_state = b.id_state
 WHERE s.kode <> 'batal'
 ORDER BY b.id_pembayaran;

INSERT INTO status_transaksi (id_state, id_pembayaran, waktu, keterangan)
SELECT 6, id_pembayaran, tgl_bayar, 'Cicilan ke-1: QRIS Rp20.000 diterima, menunggu konfirmasi' FROM pembayaran WHERE id_pesanan = 109 AND cicilan_ke = 1
UNION ALL
SELECT 8, id_pembayaran, '2026-10-26 15:30:00', 'Dibatalkan: QRIS gagal terkonfirmasi' FROM pembayaran WHERE id_pesanan = 109 AND cicilan_ke = 1;

-- PENGIRIMAN: dari dijadwalkan sampai state saat ini
INSERT INTO status_transaksi (id_state, id_pengiriman, waktu, keterangan)
SELECT s.id_state, g.id_pengiriman,
       CASE g.jenis
         WHEN 'jemput' THEN p.tgl_masuk - INTERVAL (4 - s.urutan) * 30 MINUTE
         ELSE COALESCE(p.tgl_selesai, p.tgl_masuk + INTERVAL 1 DAY) - INTERVAL (3 - s.urutan) * 30 MINUTE
       END,
       CONCAT(UPPER(LEFT(g.jenis,1)), SUBSTRING(g.jenis,2), ': ', s.deskripsi)
  FROM pengiriman g
  JOIN pesanan p ON p.id_pesanan = g.id_pesanan
  JOIN state s ON s.jenis_proses = 'PENGIRIMAN'
              AND s.urutan <= (SELECT urutan FROM state WHERE id_state = g.id_state)
 ORDER BY g.id_pengiriman, s.urutan;

-- =====================================================================
-- FUNCTION, PROCEDURE, TRIGGER, VIEW
-- Dibuat SETELAH data dummy supaya trigger tidak mengubah data awal.
-- Pembagian tugas: database menjaga aturan bisnis (stok, total, batas
-- pembayaran, urutan status, batas jarak); aplikasi hanya memanggil procedure.
-- =====================================================================
DELIMITER $$

-- ---------- FUNCTION ----------

-- id_state dari pasangan (jenis proses, kode); error bila tidak dikenal
CREATE FUNCTION fn_state(p_jenis VARCHAR(12), p_kode VARCHAR(20)) RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v INT;
  SELECT id_state INTO v FROM state WHERE jenis_proses = p_jenis AND kode = p_kode;
  IF v IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'State tidak dikenal untuk proses tersebut';
  END IF;
  RETURN v;
END$$

-- Keterangan status: catatan dari procedure (@ket_status) bila ada, selain itu deskripsi state
CREATE FUNCTION ket_state(p_state INT) RETURNS VARCHAR(255)
READS SQL DATA
BEGIN
  RETURN COALESCE(@ket_status, (SELECT deskripsi FROM state WHERE id_state = p_state));
END$$

-- Sisa tagihan = total - cicilan yang tidak batal
CREATE FUNCTION sisa_tagihan(p_id INT) RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(12,2);
  DECLARE v_bayar DECIMAL(12,2);
  SELECT total INTO v_total FROM pesanan WHERE id_pesanan = p_id;
  IF v_total IS NULL THEN
    RETURN NULL;
  END IF;
  SELECT COALESCE(SUM(jumlah), 0) INTO v_bayar
    FROM pembayaran
   WHERE id_pesanan = p_id AND id_state <> fn_state('PEMBAYARAN', 'batal');
  RETURN v_total - v_bayar;
END$$

-- Total pesanan = subtotal layanan + subtotal produk + ongkir
CREATE FUNCTION hitung_total_pesanan(p_id INT) RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  RETURN COALESCE((SELECT SUM(subtotal) FROM detail_layanan WHERE id_pesanan = p_id), 0)
       + COALESCE((SELECT SUM(subtotal) FROM detail_produk  WHERE id_pesanan = p_id), 0)
       + COALESCE((SELECT SUM(biaya)    FROM pengiriman     WHERE id_pesanan = p_id), 0);
END$$

-- Harga yang berlaku pada suatu tanggal (dari riwayat harga)
CREATE FUNCTION harga_layanan_pada(p_id INT, p_tgl DATE) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  RETURN (SELECT harga FROM riwayat_harga_layanan
           WHERE id_layanan = p_id AND tgl_berlaku <= p_tgl
           ORDER BY tgl_berlaku DESC LIMIT 1);
END$$

CREATE FUNCTION harga_produk_pada(p_id INT, p_tgl DATE) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  RETURN (SELECT harga FROM riwayat_harga_produk
           WHERE id_produk = p_id AND tgl_berlaku <= p_tgl
           ORDER BY tgl_berlaku DESC LIMIT 1);
END$$

-- Omzet = jumlah total pesanan yang masuk pada rentang tanggal (sargable)
CREATE FUNCTION omzet_periode(p_dari DATE, p_sampai DATE) RETURNS DECIMAL(14,2)
READS SQL DATA
BEGIN
  RETURN COALESCE((SELECT SUM(total) FROM pesanan
                    WHERE tgl_masuk >= p_dari
                      AND tgl_masuk <  DATE_ADD(p_sampai, INTERVAL 1 DAY)), 0);
END$$

CREATE FUNCTION pengeluaran_periode(p_dari DATE, p_sampai DATE) RETURNS DECIMAL(14,2)
READS SQL DATA
BEGIN
  RETURN COALESCE((SELECT SUM(jumlah) FROM pengeluaran
                    WHERE tgl_pengeluaran BETWEEN p_dari AND p_sampai), 0);
END$$

CREATE FUNCTION laba_periode(p_dari DATE, p_sampai DATE) RETURNS DECIMAL(14,2)
READS SQL DATA
BEGIN
  RETURN omzet_periode(p_dari, p_sampai) - pengeluaran_periode(p_dari, p_sampai);
END$$

-- ---------- PROCEDURE ----------

-- Menyegarkan kolom pesanan.total (dipanggil oleh trigger)
CREATE PROCEDURE refresh_total(IN p_id INT)
BEGIN
  UPDATE pesanan SET total = hitung_total_pesanan(p_id) WHERE id_pesanan = p_id;
END$$

-- Memastikan state termasuk proses yang benar (dipanggil oleh trigger)
CREATE PROCEDURE cek_state(IN p_state INT, IN p_jenis VARCHAR(12))
BEGIN
  DECLARE v_j VARCHAR(12);
  SELECT jenis_proses INTO v_j FROM state WHERE id_state = p_state;
  IF v_j IS NULL OR v_j <> p_jenis THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'State tidak sesuai dengan proses yang dicatat';
  END IF;
END$$

-- Membuat pesanan kosong; id baru lewat parameter OUT
CREATE PROCEDURE buat_pesanan(IN p_pelanggan INT, OUT p_id INT)
BEGIN
  INSERT INTO pesanan (id_pelanggan) VALUES (p_pelanggan);
  SET p_id = LAST_INSERT_ID();
END$$

-- Menambah layanan; harga diambil dari tabel layanan lalu disalin
CREATE PROCEDURE tambah_layanan(IN p_pesanan INT, IN p_layanan INT, IN p_jumlah DECIMAL(6,2))
BEGIN
  DECLARE v_harga DECIMAL(10,2);
  SELECT harga INTO v_harga FROM layanan WHERE id_layanan = p_layanan;
  IF v_harga IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Layanan tidak ditemukan';
  END IF;
  INSERT INTO detail_layanan (id_pesanan, id_layanan, jumlah, harga_satuan)
  VALUES (p_pesanan, p_layanan, p_jumlah, v_harga);
END$$

-- Menambah produk; stok dicek dan dikurangi oleh trigger
CREATE PROCEDURE tambah_produk(IN p_pesanan INT, IN p_produk INT, IN p_qty INT)
BEGIN
  DECLARE v_harga DECIMAL(10,2);
  SELECT harga INTO v_harga FROM produk WHERE id_produk = p_produk;
  IF v_harga IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produk tidak ditemukan';
  END IF;
  INSERT INTO detail_produk (id_pesanan, id_produk, qty, harga_satuan)
  VALUES (p_pesanan, p_produk, p_qty, v_harga);
END$$

-- Menambah pengiriman; jarak lebih dari 2 km ditolak (ongkir ikut total lewat trigger)
CREATE PROCEDURE tambah_pengiriman(IN p_pesanan INT, IN p_jenis VARCHAR(10),
                                   IN p_alamat VARCHAR(255), IN p_jarak DECIMAL(3,1),
                                   IN p_biaya DECIMAL(10,2))
BEGIN
  INSERT INTO pengiriman (id_pesanan, jenis, alamat, jarak_km, biaya)
  VALUES (p_pesanan, p_jenis, p_alamat, p_jarak, p_biaya);
END$$

-- Mengubah state pesanan (aturan maju-saja dan tgl_selesai dijaga trigger).
-- p_ket boleh NULL: keterangan otomatis diambil dari deskripsi state.
CREATE PROCEDURE ubah_status_cucian(IN p_pesanan INT, IN p_kode VARCHAR(20), IN p_ket VARCHAR(255))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    SET @ket_status = NULL;
    RESIGNAL;
  END;
  IF NOT EXISTS (SELECT 1 FROM pesanan WHERE id_pesanan = p_pesanan) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan tidak ditemukan';
  END IF;
  SET @ket_status = p_ket;
  UPDATE pesanan SET id_state = fn_state('PESANAN', p_kode) WHERE id_pesanan = p_pesanan;
  SET @ket_status = NULL;
END$$

-- Mengubah state pengiriman
CREATE PROCEDURE ubah_status_pengiriman(IN p_pengiriman INT, IN p_kode VARCHAR(20), IN p_ket VARCHAR(255))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    SET @ket_status = NULL;
    RESIGNAL;
  END;
  IF NOT EXISTS (SELECT 1 FROM pengiriman WHERE id_pengiriman = p_pengiriman) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengiriman tidak ditemukan';
  END IF;
  SET @ket_status = p_ket;
  UPDATE pengiriman SET id_state = fn_state('PENGIRIMAN', p_kode) WHERE id_pengiriman = p_pengiriman;
  SET @ket_status = NULL;
END$$

-- Mencatat cicilan dalam SATU transaksi (ACID); baris pesanan dikunci.
-- cicilan_ke diisi otomatis oleh trigger; state = lunas bila melunasi sisa.
CREATE PROCEDURE catat_pembayaran(IN p_pesanan INT, IN p_jumlah DECIMAL(12,2), IN p_metode VARCHAR(10))
BEGIN
  DECLARE v_total DECIMAL(12,2);
  DECLARE v_sisa  DECIMAL(12,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SELECT total INTO v_total FROM pesanan WHERE id_pesanan = p_pesanan FOR UPDATE;
  IF v_total IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan tidak ditemukan';
  END IF;
  IF p_jumlah <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jumlah pembayaran harus lebih dari 0';
  END IF;
  SET v_sisa = sisa_tagihan(p_pesanan);
  IF v_sisa <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan ini sudah lunas';
  END IF;
  IF p_jumlah > v_sisa THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jumlah melebihi sisa tagihan';
  END IF;
  INSERT INTO pembayaran (id_pesanan, metode, jumlah, id_state)
  VALUES (p_pesanan, p_metode, p_jumlah,
          IF(p_jumlah >= v_sisa, fn_state('PEMBAYARAN','lunas'), fn_state('PEMBAYARAN','sebagian')));
  COMMIT;
END$$

-- Cicilan tidak dihapus/diubah; hanya dibatalkan (jejak audit tetap ada)
CREATE PROCEDURE batalkan_pembayaran(IN p_id_pembayaran INT, IN p_ket VARCHAR(255))
BEGIN
  DECLARE v_pesanan INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    SET @ket_status = NULL;
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  SELECT id_pesanan INTO v_pesanan FROM pembayaran
   WHERE id_pembayaran = p_id_pembayaran AND id_state <> fn_state('PEMBAYARAN','batal') FOR UPDATE;
  IF v_pesanan IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pembayaran tidak ditemukan atau sudah batal';
  END IF;
  SET @ket_status = p_ket;
  UPDATE pembayaran SET id_state = fn_state('PEMBAYARAN','batal') WHERE id_pembayaran = p_id_pembayaran;
  SET @ket_status = NULL;
  COMMIT;
END$$

-- Mencatat pengeluaran operasional
CREATE PROCEDURE catat_pengeluaran(IN p_jenis VARCHAR(20), IN p_tgl DATE, IN p_ket VARCHAR(255),
                                   IN p_jumlah DECIMAL(12,2), IN p_metode VARCHAR(10))
BEGIN
  INSERT INTO pengeluaran (jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode)
  VALUES (p_jenis, p_tgl, p_ket, p_jumlah, p_metode);
END$$

-- Laporan omzet, pengeluaran, dan laba pada rentang tanggal
CREATE PROCEDURE laporan_omzet(IN p_dari DATE, IN p_sampai DATE)
BEGIN
  SELECT
    (SELECT COUNT(*) FROM pesanan
      WHERE tgl_masuk >= p_dari AND tgl_masuk < DATE_ADD(p_sampai, INTERVAL 1 DAY)) AS jumlah_pesanan,
    omzet_periode(p_dari, p_sampai)       AS omzet,
    pengeluaran_periode(p_dari, p_sampai) AS pengeluaran,
    laba_periode(p_dari, p_sampai)        AS laba;
END$$

-- Pencarian pelanggan: kata kunci dikirim sebagai PARAMETER, bukan
-- disambung ke string SQL (contoh pencegahan SQL injection di sisi DB)
CREATE PROCEDURE cari_pelanggan(IN p_kata VARCHAR(100))
BEGIN
  SELECT id_pelanggan, nama, no_hp, alamat
    FROM pelanggan
   WHERE nama LIKE CONCAT('%', p_kata, '%') OR no_hp LIKE CONCAT('%', p_kata, '%')
   ORDER BY nama
   LIMIT 50;
END$$

-- Pelanggan melacak cucian, cicilan, dan pengirimannya lewat nomor HP (parameter)
CREATE PROCEDURE lacak_pesanan(IN p_no_hp VARCHAR(15))
BEGIN
  SELECT id_pesanan, proses, referensi, waktu, nama_state, keterangan
    FROM v_lacak_status
   WHERE no_hp = p_no_hp
   ORDER BY id_pesanan, waktu, id_status;
END$$

-- ---------- TRIGGER ----------

-- layanan dan produk: setiap harga baru dicatat bertanggal pada tabel riwayat
CREATE TRIGGER trg_layanan_ai AFTER INSERT ON layanan FOR EACH ROW
BEGIN
  INSERT INTO riwayat_harga_layanan (id_layanan, tgl_berlaku, harga)
  VALUES (NEW.id_layanan, CURDATE(), NEW.harga)
  ON DUPLICATE KEY UPDATE harga = NEW.harga;
END$$

CREATE TRIGGER trg_layanan_au AFTER UPDATE ON layanan FOR EACH ROW
BEGIN
  IF NEW.harga <> OLD.harga THEN
    INSERT INTO riwayat_harga_layanan (id_layanan, tgl_berlaku, harga)
    VALUES (NEW.id_layanan, CURDATE(), NEW.harga)
    ON DUPLICATE KEY UPDATE harga = NEW.harga;
  END IF;
END$$

CREATE TRIGGER trg_produk_ai AFTER INSERT ON produk FOR EACH ROW
BEGIN
  INSERT INTO riwayat_harga_produk (id_produk, tgl_berlaku, harga)
  VALUES (NEW.id_produk, CURDATE(), NEW.harga)
  ON DUPLICATE KEY UPDATE harga = NEW.harga;
END$$

CREATE TRIGGER trg_produk_au AFTER UPDATE ON produk FOR EACH ROW
BEGIN
  IF NEW.harga <> OLD.harga THEN
    INSERT INTO riwayat_harga_produk (id_produk, tgl_berlaku, harga)
    VALUES (NEW.id_produk, CURDATE(), NEW.harga)
    ON DUPLICATE KEY UPDATE harga = NEW.harga;
  END IF;
END$$

-- detail_layanan: total ikut diperbarui; kunci rincian tidak boleh diubah
CREATE TRIGGER trg_dl_ai AFTER INSERT ON detail_layanan FOR EACH ROW
BEGIN
  CALL refresh_total(NEW.id_pesanan);
END$$

CREATE TRIGGER trg_dl_bu BEFORE UPDATE ON detail_layanan FOR EACH ROW
BEGIN
  IF NEW.id_pesanan <> OLD.id_pesanan OR NEW.id_layanan <> OLD.id_layanan THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kunci rincian tidak boleh diubah; hapus lalu tambah baris baru';
  END IF;
END$$

CREATE TRIGGER trg_dl_au AFTER UPDATE ON detail_layanan FOR EACH ROW
BEGIN
  CALL refresh_total(NEW.id_pesanan);
END$$

CREATE TRIGGER trg_dl_ad AFTER DELETE ON detail_layanan FOR EACH ROW
BEGIN
  CALL refresh_total(OLD.id_pesanan);
END$$

-- detail_produk: cek stok, kurangi stok, perbarui total
CREATE TRIGGER trg_dp_bi BEFORE INSERT ON detail_produk FOR EACH ROW
BEGIN
  DECLARE v_stok INT;
  SELECT stok INTO v_stok FROM produk WHERE id_produk = NEW.id_produk FOR UPDATE;
  IF v_stok IS NULL OR v_stok < NEW.qty THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stok produk tidak cukup';
  END IF;
END$$

CREATE TRIGGER trg_dp_ai AFTER INSERT ON detail_produk FOR EACH ROW
BEGIN
  UPDATE produk SET stok = stok - NEW.qty WHERE id_produk = NEW.id_produk;
  CALL refresh_total(NEW.id_pesanan);
END$$

CREATE TRIGGER trg_dp_bu BEFORE UPDATE ON detail_produk FOR EACH ROW
BEGIN
  DECLARE v_stok INT;
  IF NEW.id_pesanan <> OLD.id_pesanan OR NEW.id_produk <> OLD.id_produk THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kunci rincian tidak boleh diubah; hapus lalu tambah baris baru';
  END IF;
  SELECT stok INTO v_stok FROM produk WHERE id_produk = OLD.id_produk FOR UPDATE;
  IF v_stok + OLD.qty < NEW.qty THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stok produk tidak cukup';
  END IF;
END$$

CREATE TRIGGER trg_dp_au AFTER UPDATE ON detail_produk FOR EACH ROW
BEGIN
  UPDATE produk SET stok = stok + OLD.qty - NEW.qty WHERE id_produk = NEW.id_produk;
  CALL refresh_total(NEW.id_pesanan);
END$$

CREATE TRIGGER trg_dp_ad AFTER DELETE ON detail_produk FOR EACH ROW
BEGIN
  UPDATE produk SET stok = stok + OLD.qty WHERE id_produk = OLD.id_produk;
  CALL refresh_total(OLD.id_pesanan);
END$$

-- pengiriman: state sesuai, jarak <= 2 km, status hanya maju, ongkir ikut total, riwayat status
CREATE TRIGGER trg_kirim_bi BEFORE INSERT ON pengiriman FOR EACH ROW
BEGIN
  CALL cek_state(NEW.id_state, 'PENGIRIMAN');
  IF NEW.jarak_km > 2.0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jarak melebihi 2 km: antar-jemput tidak tersedia, pelanggan mengambil sendiri';
  END IF;
  -- hanya 'antar' menunggu pembayaran; 'jemput' terjadi sebelum cucian dikerjakan
  IF NEW.jenis = 'antar' AND NOT EXISTS (SELECT 1 FROM pembayaran
       WHERE id_pesanan = NEW.id_pesanan AND id_state <> fn_state('PEMBAYARAN','batal')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengantaran hanya setelah pembayaran terkonfirmasi (minimal satu cicilan tidak dibatalkan)';
  END IF;
END$$

CREATE TRIGGER trg_kirim_bu BEFORE UPDATE ON pengiriman FOR EACH ROW
BEGIN
  CALL cek_state(NEW.id_state, 'PENGIRIMAN');
  IF NEW.jarak_km > 2.0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jarak melebihi 2 km: antar-jemput tidak tersedia, pelanggan mengambil sendiri';
  END IF;
  IF NEW.jenis = 'antar' AND NOT EXISTS (SELECT 1 FROM pembayaran
       WHERE id_pesanan = NEW.id_pesanan AND id_state <> fn_state('PEMBAYARAN','batal')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengantaran hanya setelah pembayaran terkonfirmasi (minimal satu cicilan tidak dibatalkan)';
  END IF;
  IF NEW.id_state <> OLD.id_state
     AND (SELECT urutan FROM state WHERE id_state = NEW.id_state)
       < (SELECT urutan FROM state WHERE id_state = OLD.id_state) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status pengiriman tidak boleh mundur';
  END IF;
END$$

CREATE TRIGGER trg_kirim_ai AFTER INSERT ON pengiriman FOR EACH ROW
BEGIN
  CALL refresh_total(NEW.id_pesanan);
  INSERT INTO status_transaksi (id_state, id_pengiriman, waktu, keterangan)
  VALUES (NEW.id_state, NEW.id_pengiriman, NOW(), ket_state(NEW.id_state));
END$$

CREATE TRIGGER trg_kirim_au AFTER UPDATE ON pengiriman FOR EACH ROW
BEGIN
  CALL refresh_total(NEW.id_pesanan);
  IF NEW.id_state <> OLD.id_state THEN
    INSERT INTO status_transaksi (id_state, id_pengiriman, waktu, keterangan)
    VALUES (NEW.id_state, NEW.id_pengiriman, NOW(), ket_state(NEW.id_state));
  END IF;
END$$

CREATE TRIGGER trg_kirim_ad AFTER DELETE ON pengiriman FOR EACH ROW
BEGIN
  CALL refresh_total(OLD.id_pesanan);
END$$

-- pembayaran: nomor cicilan otomatis, tolak melebihi sisa, tidak boleh dihapus,
-- hanya boleh dibatalkan; setiap perubahan state masuk riwayat status
CREATE TRIGGER trg_bayar_bi BEFORE INSERT ON pembayaran FOR EACH ROW
BEGIN
  CALL cek_state(NEW.id_state, 'PEMBAYARAN');
  IF NEW.cicilan_ke IS NULL OR NEW.cicilan_ke = 0 THEN
    SET NEW.cicilan_ke = (SELECT COALESCE(MAX(cicilan_ke), 0) + 1
                            FROM pembayaran WHERE id_pesanan = NEW.id_pesanan);
  END IF;
  IF NEW.id_state <> fn_state('PEMBAYARAN','batal') AND NEW.jumlah > sisa_tagihan(NEW.id_pesanan) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pembayaran melebihi sisa tagihan';
  END IF;
END$$

CREATE TRIGGER trg_bayar_ai AFTER INSERT ON pembayaran FOR EACH ROW
BEGIN
  INSERT INTO status_transaksi (id_state, id_pembayaran, waktu, keterangan)
  VALUES (NEW.id_state, NEW.id_pembayaran, NEW.tgl_bayar,
          CONCAT('Cicilan ke-', NEW.cicilan_ke, ': ', ket_state(NEW.id_state)));
END$$

CREATE TRIGGER trg_bayar_bu BEFORE UPDATE ON pembayaran FOR EACH ROW
BEGIN
  IF NEW.id_pesanan <> OLD.id_pesanan OR NEW.cicilan_ke <> OLD.cicilan_ke
     OR NEW.jumlah <> OLD.jumlah OR NEW.metode <> OLD.metode OR NEW.tgl_bayar <> OLD.tgl_bayar
     OR NOT (OLD.id_state <> fn_state('PEMBAYARAN','batal')
             AND NEW.id_state = fn_state('PEMBAYARAN','batal')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data cicilan tidak boleh diubah; batalkan lalu catat ulang';
  END IF;
  -- cicilan aktif terakhir tidak boleh dibatalkan selama ada pengantaran pada pesanan itu
  IF EXISTS (SELECT 1 FROM pengiriman WHERE id_pesanan = OLD.id_pesanan AND jenis = 'antar')
     AND NOT EXISTS (SELECT 1 FROM pembayaran WHERE id_pesanan = OLD.id_pesanan
                        AND id_pembayaran <> OLD.id_pembayaran
                        AND id_state <> fn_state('PEMBAYARAN','batal')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cicilan terakhir tidak dapat dibatalkan selama ada pengantaran';
  END IF;
END$$

CREATE TRIGGER trg_bayar_au AFTER UPDATE ON pembayaran FOR EACH ROW
BEGIN
  IF NEW.id_state <> OLD.id_state THEN
    INSERT INTO status_transaksi (id_state, id_pembayaran, waktu, keterangan)
    VALUES (NEW.id_state, NEW.id_pembayaran, NOW(),
            CONCAT('Cicilan ke-', NEW.cicilan_ke, ': ', ket_state(NEW.id_state)));
  END IF;
END$$

CREATE TRIGGER trg_bayar_bd BEFORE DELETE ON pembayaran FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pembayaran tidak boleh dihapus; gunakan pembatalan';
END$$

-- pesanan: state hanya maju, tgl_selesai otomatis, minimal satu layanan, riwayat status
CREATE TRIGGER trg_pesanan_bi BEFORE INSERT ON pesanan FOR EACH ROW
BEGIN
  CALL cek_state(NEW.id_state, 'PESANAN');
END$$

CREATE TRIGGER trg_pesanan_ai AFTER INSERT ON pesanan FOR EACH ROW
BEGIN
  INSERT INTO status_transaksi (id_state, id_pesanan, waktu, keterangan)
  VALUES (NEW.id_state, NEW.id_pesanan, NEW.tgl_masuk, ket_state(NEW.id_state));
END$$

CREATE TRIGGER trg_pesanan_bu BEFORE UPDATE ON pesanan FOR EACH ROW
BEGIN
  DECLARE v_lama TINYINT;
  DECLARE v_baru TINYINT;
  DECLARE v_kode VARCHAR(20);
  IF NEW.id_state <> OLD.id_state THEN
    CALL cek_state(NEW.id_state, 'PESANAN');
    SELECT urutan INTO v_lama FROM state WHERE id_state = OLD.id_state;
    SELECT urutan, kode INTO v_baru, v_kode FROM state WHERE id_state = NEW.id_state;
    IF v_baru < v_lama THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status cucian tidak boleh mundur';
    END IF;
    IF OLD.id_state = fn_state('PESANAN','diterima')
       AND NOT EXISTS (SELECT 1 FROM detail_layanan WHERE id_pesanan = OLD.id_pesanan) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pesanan harus memuat minimal satu layanan sebelum diproses';
    END IF;
    IF v_kode = 'selesai' AND NEW.tgl_selesai IS NULL THEN
      SET NEW.tgl_selesai = NOW();
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_pesanan_au AFTER UPDATE ON pesanan FOR EACH ROW
BEGIN
  IF NEW.id_state <> OLD.id_state THEN
    INSERT INTO status_transaksi (id_state, id_pesanan, waktu, keterangan)
    VALUES (NEW.id_state, NEW.id_pesanan, NOW(), ket_state(NEW.id_state));
  END IF;
END$$

-- Hapus pesanan: stok produk dikembalikan. Penting: aksi CASCADE pada foreign
-- key TIDAK mengaktifkan trigger di MySQL, jadi pengembalian stok dilakukan
-- di sini, sebelum baris rincian ikut terhapus oleh CASCADE.
CREATE TRIGGER trg_pesanan_bd BEFORE DELETE ON pesanan FOR EACH ROW
BEGIN
  UPDATE produk pr
    JOIN detail_produk dp ON dp.id_produk = pr.id_produk
     SET pr.stok = pr.stok + dp.qty
   WHERE dp.id_pesanan = OLD.id_pesanan;
END$$

-- status_transaksi: state sesuai proses (tepat satu objek dijaga CHECK), riwayat tidak diubah/dihapus
CREATE TRIGGER trg_status_bi BEFORE INSERT ON status_transaksi FOR EACH ROW
BEGIN
  CALL cek_state(NEW.id_state,
       CASE WHEN NEW.id_pesanan IS NOT NULL THEN 'PESANAN'
            WHEN NEW.id_pembayaran IS NOT NULL THEN 'PEMBAYARAN'
            ELSE 'PENGIRIMAN' END);
END$$

CREATE TRIGGER trg_status_bu BEFORE UPDATE ON status_transaksi FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Riwayat status tidak boleh diubah; catat status baru';
END$$

CREATE TRIGGER trg_status_bd BEFORE DELETE ON status_transaksi FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Riwayat status tidak boleh dihapus';
END$$

DELIMITER ;

-- ---------- VIEW ----------

-- Nota lengkap: estimasi layanan terlama vs durasi sebenarnya
CREATE VIEW v_nota AS
SELECT p.id_pesanan, pl.nama AS pelanggan, p.tgl_masuk, p.tgl_selesai,
       s.nama_state AS status_cucian, p.total,
       (SELECT MAX(l.estimasi_hari) FROM detail_layanan dl
          JOIN layanan l ON l.id_layanan = dl.id_layanan
         WHERE dl.id_pesanan = p.id_pesanan)       AS estimasi_hari,
       DATEDIFF(p.tgl_selesai, p.tgl_masuk)       AS durasi_hari,
       sisa_tagihan(p.id_pesanan)                 AS sisa
  FROM pesanan p
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
  JOIN state s ON s.id_state = p.id_state;

CREATE VIEW v_pesanan_belum_lunas AS
SELECT p.id_pesanan, pl.nama, pl.no_hp, s.nama_state AS status_cucian, p.tgl_masuk, p.total,
       p.total - sisa_tagihan(p.id_pesanan) AS dibayar,
       sisa_tagihan(p.id_pesanan)           AS sisa
  FROM pesanan p
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
  JOIN state s ON s.id_state = p.id_state
 WHERE sisa_tagihan(p.id_pesanan) > 0;

CREATE VIEW v_stok_menipis AS
SELECT id_produk, nama_produk, stok
  FROM produk
 WHERE stok < 5;

CREATE VIEW v_omzet_bulanan AS
SELECT bulan,
       SUM(layanan) AS omzet_layanan,
       SUM(produk)  AS omzet_produk,
       SUM(ongkir)  AS ongkir
  FROM (
        SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m') AS bulan, x.subtotal AS layanan, 0 AS produk, 0 AS ongkir
          FROM detail_layanan x JOIN pesanan p ON p.id_pesanan = x.id_pesanan
        UNION ALL
        SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m'), 0, x.subtotal, 0
          FROM detail_produk x JOIN pesanan p ON p.id_pesanan = x.id_pesanan
        UNION ALL
        SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m'), 0, 0, x.biaya
          FROM pengiriman x JOIN pesanan p ON p.id_pesanan = x.id_pesanan
       ) t
 GROUP BY bulan;

-- Laba bulanan = omzet (total pesanan) - pengeluaran
CREATE VIEW v_laba_bulanan AS
SELECT bulan, SUM(omzet) AS omzet, SUM(biaya) AS pengeluaran, SUM(omzet) - SUM(biaya) AS laba
  FROM (
        SELECT DATE_FORMAT(tgl_masuk, '%Y-%m') AS bulan, total AS omzet, 0 AS biaya FROM pesanan
        UNION ALL
        SELECT DATE_FORMAT(tgl_pengeluaran, '%Y-%m'), 0, jumlah FROM pengeluaran
       ) t
 GROUP BY bulan;

-- GENERALISASI: layanan dan produk dipandang sebagai satu supertipe "item jual"
CREATE VIEW v_item_jual AS
SELECT 'LAYANAN' AS tipe, id_layanan AS id_item, nama_layanan AS nama, harga, satuan FROM layanan
UNION ALL
SELECT 'PRODUK', id_produk, nama_produk, harga, 'pcs' FROM produk;

-- Rincian seluruh isi nota (layanan + produk) dalam satu bentuk
CREATE VIEW v_rincian_pesanan AS
SELECT dl.id_pesanan, 'LAYANAN' AS tipe, l.nama_layanan AS nama,
       dl.jumlah, dl.harga_satuan, dl.subtotal
  FROM detail_layanan dl JOIN layanan l ON l.id_layanan = dl.id_layanan
UNION ALL
SELECT dp.id_pesanan, 'PRODUK', pr.nama_produk, dp.qty, dp.harga_satuan, dp.subtotal
  FROM detail_produk dp JOIN produk pr ON pr.id_produk = dp.id_produk;

-- Data pelanggan dengan nomor HP disamarkan, untuk peran laporan
CREATE VIEW v_pelanggan_samar AS
SELECT id_pelanggan, nama,
       CONCAT(LEFT(no_hp, 4), '****', RIGHT(no_hp, 3)) AS no_hp_samar
  FROM pelanggan;

-- Riwayat harga layanan dan produk bertanggal dalam satu bentuk
CREATE VIEW v_riwayat_harga AS
SELECT 'LAYANAN' AS tipe, l.nama_layanan AS nama, r.tgl_berlaku, r.harga
  FROM riwayat_harga_layanan r JOIN layanan l ON l.id_layanan = r.id_layanan
UNION ALL
SELECT 'PRODUK', pr.nama_produk, r.tgl_berlaku, r.harga
  FROM riwayat_harga_produk r JOIN produk pr ON pr.id_produk = r.id_produk;

-- Cicilan per pesanan beserta sisa tagihan setelah tiap cicilan (cicilan batal tidak dihitung)
CREATE VIEW v_cicilan AS
SELECT b.id_pesanan, b.cicilan_ke, b.tgl_bayar, b.metode, b.jumlah,
       s.nama_state AS status_cicilan,
       p.total - SUM(CASE WHEN s.kode <> 'batal' THEN b.jumlah ELSE 0 END)
                 OVER (PARTITION BY b.id_pesanan ORDER BY b.cicilan_ke) AS sisa_setelah_cicilan
  FROM pembayaran b
  JOIN state s ON s.id_state = b.id_state
  JOIN pesanan p ON p.id_pesanan = b.id_pesanan;

-- Jejak status pesanan, cicilan, dan pengiriman; dipakai pelanggan (lewat kasir) dan pemilik
CREATE VIEW v_lacak_status AS
SELECT st.id_status, p.id_pesanan, pl.nama, pl.no_hp,
       'PESANAN' AS proses, 'Cucian' AS referensi,
       st.waktu, s.nama_state, st.keterangan
  FROM status_transaksi st
  JOIN state s ON s.id_state = st.id_state
  JOIN pesanan p ON p.id_pesanan = st.id_pesanan
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
UNION ALL
SELECT st.id_status, p.id_pesanan, pl.nama, pl.no_hp,
       'PEMBAYARAN', CONCAT('Cicilan ke-', b.cicilan_ke),
       st.waktu, s.nama_state, st.keterangan
  FROM status_transaksi st
  JOIN state s ON s.id_state = st.id_state
  JOIN pembayaran b ON b.id_pembayaran = st.id_pembayaran
  JOIN pesanan p ON p.id_pesanan = b.id_pesanan
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
UNION ALL
SELECT st.id_status, p.id_pesanan, pl.nama, pl.no_hp,
       'PENGIRIMAN', CONCAT(UPPER(LEFT(g.jenis,1)), SUBSTRING(g.jenis,2)),
       st.waktu, s.nama_state, st.keterangan
  FROM status_transaksi st
  JOIN state s ON s.id_state = st.id_state
  JOIN pengiriman g ON g.id_pengiriman = st.id_pengiriman
  JOIN pesanan p ON p.id_pesanan = g.id_pesanan
  JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan;

-- =====================================================================
-- KEAMANAN: peran (role) dan pengguna dengan hak minimum
-- Kata sandi di bawah hanya contoh: GANTI sebelum dipakai sungguhan.
-- Aplikasi TIDAK memakai root; tiap pengguna hanya menerima yang dibutuhkan.
-- =====================================================================
DROP USER IF EXISTS 'app_kasir'@'localhost', 'app_laporan'@'localhost', 'app_pemilik'@'localhost';
DROP ROLE IF EXISTS 'role_kasir', 'role_laporan', 'role_pemilik';
CREATE ROLE 'role_kasir', 'role_laporan', 'role_pemilik';

-- Kasir: melihat nota dan master data, memanggil procedure transaksi
GRANT SELECT ON laundry_db.v_nota                TO 'role_kasir';
GRANT SELECT ON laundry_db.v_pesanan_belum_lunas TO 'role_kasir';
GRANT SELECT ON laundry_db.v_stok_menipis        TO 'role_kasir';
GRANT SELECT ON laundry_db.v_rincian_pesanan     TO 'role_kasir';
GRANT SELECT ON laundry_db.v_item_jual           TO 'role_kasir';
GRANT SELECT ON laundry_db.v_cicilan             TO 'role_kasir';
GRANT SELECT ON laundry_db.v_lacak_status        TO 'role_kasir';
GRANT SELECT ON laundry_db.state                 TO 'role_kasir';
GRANT SELECT, INSERT, UPDATE ON laundry_db.pelanggan TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.buat_pesanan             TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.tambah_layanan           TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.tambah_produk            TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.tambah_pengiriman        TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.ubah_status_cucian       TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.ubah_status_pengiriman   TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.catat_pembayaran         TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.cari_pelanggan           TO 'role_kasir';
GRANT EXECUTE ON PROCEDURE laundry_db.lacak_pesanan            TO 'role_kasir';
GRANT EXECUTE ON FUNCTION  laundry_db.sisa_tagihan             TO 'role_kasir';

-- Laporan: hanya membaca ringkasan; nomor HP disamarkan
GRANT SELECT ON laundry_db.v_omzet_bulanan   TO 'role_laporan';
GRANT SELECT ON laundry_db.v_laba_bulanan    TO 'role_laporan';
GRANT SELECT ON laundry_db.v_pelanggan_samar TO 'role_laporan';
GRANT SELECT ON laundry_db.v_stok_menipis    TO 'role_laporan';
GRANT SELECT ON laundry_db.v_riwayat_harga   TO 'role_laporan';
GRANT EXECUTE ON FUNCTION laundry_db.omzet_periode       TO 'role_laporan';
GRANT EXECUTE ON FUNCTION laundry_db.pengeluaran_periode TO 'role_laporan';
GRANT EXECUTE ON FUNCTION laundry_db.laba_periode        TO 'role_laporan';

-- Pemilik: semua peran di atas + baca semua tabel + kelola pengeluaran, harga, pembatalan
GRANT 'role_kasir', 'role_laporan' TO 'role_pemilik';
GRANT SELECT ON laundry_db.* TO 'role_pemilik';
GRANT UPDATE (harga) ON laundry_db.layanan TO 'role_pemilik';
GRANT UPDATE (harga) ON laundry_db.produk  TO 'role_pemilik';
GRANT EXECUTE ON PROCEDURE laundry_db.catat_pengeluaran    TO 'role_pemilik';
GRANT EXECUTE ON PROCEDURE laundry_db.batalkan_pembayaran  TO 'role_pemilik';
GRANT EXECUTE ON PROCEDURE laundry_db.laporan_omzet        TO 'role_pemilik';

CREATE USER 'app_kasir'@'localhost'   IDENTIFIED BY 'Ganti_Kasir#2026';
CREATE USER 'app_laporan'@'localhost' IDENTIFIED BY 'Ganti_Laporan#2026';
CREATE USER 'app_pemilik'@'localhost' IDENTIFIED BY 'Ganti_Pemilik#2026';
GRANT 'role_kasir'   TO 'app_kasir'@'localhost';
GRANT 'role_laporan' TO 'app_laporan'@'localhost';
GRANT 'role_pemilik' TO 'app_pemilik'@'localhost';
SET DEFAULT ROLE ALL TO 'app_kasir'@'localhost', 'app_laporan'@'localhost', 'app_pemilik'@'localhost';

-- =====================================================================
-- CONTOH PEMAKAIAN
-- =====================================================================
SELECT sisa_tagihan(103) AS sisa_pesanan_103;
SELECT * FROM v_pesanan_belum_lunas;
SELECT * FROM v_stok_menipis;
SELECT * FROM v_laba_bulanan;
CALL laporan_omzet('2026-10-01', '2026-10-31');
CALL lacak_pesanan('081234567801');          -- pelanggan melacak nota 101 dan 103

-- Alur membuat pesanan lengkap (hapus tanda komentar untuk mencoba):
-- CALL buat_pesanan(1, @id);
-- CALL tambah_layanan(@id, 1, 3);                  -- 3 kg cuci setrika reguler
-- CALL tambah_produk(@id, 1, 2);                   -- 2 deterjen (stok berkurang otomatis)
-- CALL tambah_pengiriman(@id, 'jemput', 'Jl. Contoh 1', 1.5, 5000); -- jemput boleh sebelum bayar
-- CALL catat_pembayaran(@id, 20000, 'QRIS');       -- cicilan ke-1 (sebagian), pembayaran terkonfirmasi
-- CALL tambah_pengiriman(@id, 'antar', 'Jl. Contoh 1', 1.5, 5000);   -- antar boleh setelah ada cicilan
-- SELECT * FROM v_rincian_pesanan WHERE id_pesanan = @id;
-- CALL catat_pembayaran(@id, 20000, 'tunai');      -- cicilan ke-2, tanggal yang sama boleh
-- CALL ubah_status_cucian(@id, 'dicuci', 'Mulai dicuci');
-- CALL lacak_pesanan('081234567801');
-- CALL tambah_pengiriman(@id, 'jemput', 'Jl. Jauh', 3.5, 15000);    -- ditolak: lebih dari 2 km
