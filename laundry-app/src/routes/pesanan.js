const express = require('express');
const router = express.Router();
const db = require('../db');

// List & lacak status by no_hp
router.get('/', async (req, res) => {
  const no_hp = (req.query.no_hp || '').trim();
  try {
    const [rows] = await db.query(`
      SELECT p.id_pesanan, pl.nama AS nama_pelanggan, pl.no_hp,
             s.nama_state AS status_cucian, s.kode AS kode_state,
             p.tgl_masuk, p.total,
             (p.total - sisa_tagihan(p.id_pesanan)) AS dibayar
      FROM pesanan p
      JOIN pelanggan pl ON p.id_pelanggan = pl.id_pelanggan
      JOIN state s ON s.id_state = p.id_state
      ${no_hp ? 'WHERE pl.no_hp = ?' : ''}
      ORDER BY p.tgl_masuk DESC
    `, no_hp ? [no_hp] : []);

    let lacak = [];
    if (no_hp) {
      const [spRes] = await db.query('CALL lacak_pesanan(?)', [no_hp]);
      lacak = spRes[0] || [];
    }

    res.render('pesanan/daftar_pesanan', {
      rows, no_hp, lacak, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    res.render('pesanan/daftar_pesanan', { rows: [], no_hp, lacak: [], error: err.message, success: null });
  }
});

// Form tambah
router.get('/tambah', async (req, res) => {
  try {
    const [pelanggan] = await db.query('SELECT * FROM pelanggan ORDER BY nama');
    const [layanan] = await db.query('SELECT * FROM layanan ORDER BY nama_layanan');
    const [produk] = await db.query('SELECT * FROM produk WHERE stok > 0 ORDER BY nama_produk');
    res.render('pesanan/buat_pesanan', { pelanggan, layanan, produk, error: null });
  } catch (err) {
    res.render('pesanan/buat_pesanan', { pelanggan: [], layanan: [], produk: [], error: err.message });
  }
});

// Create pesanan
router.post('/', async (req, res) => {
  const {
    id_pelanggan,
    perlu_jemput, alamat_jemput, jarak_jemput, biaya_jemput,
    perlu_antar, alamat_antar, jarak_antar, biaya_antar
  } = req.body;
  let layanan_ids = req.body.layanan_ids || [];
  let layanan_jumlah = req.body.layanan_jumlah || [];
  let produk_ids = req.body.produk_ids || [];
  let produk_qty = req.body.produk_qty || [];

  if (!Array.isArray(layanan_ids)) layanan_ids = [layanan_ids];
  if (!Array.isArray(layanan_jumlah)) layanan_jumlah = [layanan_jumlah];
  if (!Array.isArray(produk_ids)) produk_ids = [produk_ids];
  if (!Array.isArray(produk_qty)) produk_qty = [produk_qty];

  const hasLayanan = layanan_ids.some((id, i) => id && Number(layanan_jumlah[i]) > 0);
  if (!hasLayanan) {
    const [pelanggan] = await db.query('SELECT * FROM pelanggan ORDER BY nama');
    const [layanan] = await db.query('SELECT * FROM layanan ORDER BY nama_layanan');
    const [produk] = await db.query('SELECT * FROM produk WHERE stok > 0 ORDER BY nama_produk');
    return res.render('pesanan/buat_pesanan', {
      pelanggan, layanan, produk,
      error: 'Pilih minimal 1 layanan dan isi jumlahnya (kg/pcs) sebelum membuat pesanan.'
    });
  }

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    await conn.query('CALL buat_pesanan(?, @p_id)', [id_pelanggan]);
    const [[{ id: newId }]] = await conn.query('SELECT @p_id as id');

    for (let i = 0; i < layanan_ids.length; i++) {
      if (layanan_ids[i] && layanan_jumlah[i]) {
        await conn.query('CALL tambah_layanan(?, ?, ?)', [newId, layanan_ids[i], layanan_jumlah[i]]);
      }
    }

    for (let i = 0; i < produk_ids.length; i++) {
      if (produk_ids[i] && produk_qty[i]) {
        await conn.query('CALL tambah_produk(?, ?, ?)', [newId, produk_ids[i], produk_qty[i]]);
      }
    }

    if (perlu_jemput === 'ya' && alamat_jemput) {
      await conn.query('CALL tambah_pengiriman(?, ?, ?, ?, ?)', [
        newId, 'jemput', alamat_jemput, Number(jarak_jemput || 1.0), Number(biaya_jemput ?? 5000)
      ]);
    }

    if (perlu_antar === 'ya' && alamat_antar) {
      await conn.query('CALL tambah_pengiriman(?, ?, ?, ?, ?)', [
        newId, 'antar', alamat_antar, Number(jarak_antar || 1.0), Number(biaya_antar ?? 5000)
      ]);
    }

    await conn.commit();
    conn.release();
    res.redirect('/pesanan/' + newId);
  } catch (err) {
    await conn.rollback();
    conn.release();
    const [pelanggan] = await db.query('SELECT * FROM pelanggan ORDER BY nama');
    const [layanan] = await db.query('SELECT * FROM layanan ORDER BY nama_layanan');
    const [produk] = await db.query('SELECT * FROM produk WHERE stok > 0 ORDER BY nama_produk');
    res.render('pesanan/buat_pesanan', { pelanggan, layanan, produk, error: err.message });
  }
});

// Detail
router.get('/:id', async (req, res) => {
  const id = req.params.id;
  try {
    const [pesananRows] = await db.query(`
      SELECT p.*, pl.nama AS nama_pelanggan, pl.no_hp, pl.alamat AS alamat_pelanggan,
             s.nama_state AS status_cucian, s.kode AS kode_state,
             sisa_tagihan(p.id_pesanan) AS sisa,
             (p.total - sisa_tagihan(p.id_pesanan)) AS total_dibayar
      FROM pesanan p
      JOIN pelanggan pl ON p.id_pelanggan = pl.id_pelanggan
      JOIN state s ON s.id_state = p.id_state
      WHERE p.id_pesanan=?
    `, [id]);

    if (!pesananRows.length) return res.redirect('/pesanan');
    const pesanan = pesananRows[0];

    const [detail_layanan] = await db.query(`
      SELECT dl.*, l.nama_layanan, l.satuan FROM detail_layanan dl
      JOIN layanan l ON l.id_layanan = dl.id_layanan WHERE dl.id_pesanan=?
    `, [id]);

    const [detail_produk] = await db.query(`
      SELECT dp.*, pr.nama_produk FROM detail_produk dp
      JOIN produk pr ON pr.id_produk = dp.id_produk WHERE dp.id_pesanan=?
    `, [id]);

    const [pembayaran] = await db.query(`
      SELECT b.id_pembayaran, vc.cicilan_ke, vc.tgl_bayar, vc.metode, vc.jumlah,
             vc.status_cicilan AS status, vc.sisa_setelah_cicilan
      FROM v_cicilan vc
      JOIN pembayaran b ON b.id_pesanan = vc.id_pesanan AND b.cicilan_ke = vc.cicilan_ke
      WHERE vc.id_pesanan=? ORDER BY vc.cicilan_ke
    `, [id]);

    const [pengiriman] = await db.query(`
      SELECT pg.*, s.kode AS status, s.nama_state FROM pengiriman pg
      JOIN state s ON s.id_state = pg.id_state WHERE pg.id_pesanan=?
    `, [id]);

    const [riwayat_status] = await db.query(`
      SELECT proses, referensi, waktu, nama_state, keterangan
      FROM v_lacak_status WHERE id_pesanan=? ORDER BY waktu, id_status
    `, [id]);

    const total_dibayar = Number(pesanan.total_dibayar || 0);
    const sisa = Number(pesanan.sisa || 0);

    res.render('pesanan/detail_pesanan', {
      pesanan, detail_layanan, detail_produk, pembayaran, pengiriman, riwayat_status,
      total_dibayar, sisa, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    console.error('Detail pesanan error:', err);
    res.redirect('/pesanan');
  }
});

// Update status
router.post('/:id/status', async (req, res) => {
  const kode = req.body.kode || req.body.status_cucian;
  try {
    await db.query('CALL ubah_status_cucian(?, ?, NULL)', [req.params.id, kode]);
    res.redirect('/pesanan/' + req.params.id + '?ok=Status+cucian+diperbarui');
  } catch (err) {
    console.error('Status update error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

// Tambah pengiriman (antar/jemput) pada pesanan
router.post('/:id/pengiriman', async (req, res) => {
  const { jenis, alamat, jarak_km, biaya } = req.body;
  try {
    await db.query('CALL tambah_pengiriman(?, ?, ?, ?, ?)', [
      req.params.id, jenis || 'antar', alamat, Number(jarak_km || 1.0), Number(biaya ?? 5000)
    ]);
    res.redirect('/pesanan/' + req.params.id + '?ok=Jadwal+pengiriman+ditambahkan');
  } catch (err) {
    console.error('Tambah pengiriman error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

// Update status pengiriman
router.post('/:id/pengiriman/:id_pengiriman/status', async (req, res) => {
  const { kode, keterangan } = req.body;
  const ket = keterangan && keterangan.trim() ? keterangan.trim() : null;
  try {
    await db.query('CALL ubah_status_pengiriman(?, ?, ?)', [req.params.id_pengiriman, kode, ket]);
    res.redirect('/pesanan/' + req.params.id + '?ok=Status+pengiriman+diperbarui');
  } catch (err) {
    console.error('Pengiriman update error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

// Bayar
router.post('/:id/bayar', async (req, res) => {
  const { jumlah, metode } = req.body;
  try {
    await db.query('CALL catat_pembayaran(?, ?, ?)', [req.params.id, jumlah, metode]);
    res.redirect('/pesanan/' + req.params.id + '?ok=Pembayaran+dicatat');
  } catch (err) {
    console.error('Pembayaran error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

// Batalkan cicilan
router.post('/:id/bayar/:id_pembayaran/batal', async (req, res) => {
  try {
    await db.query('CALL batalkan_pembayaran(?, ?)', [req.params.id_pembayaran, 'Dibatalkan melalui kasir']);
    res.redirect('/pesanan/' + req.params.id + '?ok=Cicilan+dibatalkan');
  } catch (err) {
    console.error('Batalkan pembayaran error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

// Hapus
router.post('/:id/hapus', async (req, res) => {
  try {
    await db.query('DELETE FROM pesanan WHERE id_pesanan=?', [req.params.id]);
    res.redirect('/pesanan?ok=' + encodeURIComponent(`Pesanan #${req.params.id} berhasil dihapus`));
  } catch (err) {
    console.error('Hapus pesanan error:', err.message);
    res.redirect('/pesanan/' + req.params.id + '?err=' + encodeURIComponent(err.message));
  }
});

module.exports = router;
