const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(`
      SELECT pl.*,
             COUNT(DISTINCT p.id_pesanan) AS jumlah_nota,
             COALESCE(SUM(p.total), 0) AS total_belanja,
             COALESCE(ROUND(AVG(kg.kg_nota), 2), 0) AS rata_kg
      FROM pelanggan pl
      LEFT JOIN pesanan p ON p.id_pelanggan = pl.id_pelanggan
      LEFT JOIN (
        SELECT dl.id_pesanan, SUM(dl.jumlah) AS kg_nota
        FROM detail_layanan dl
        JOIN layanan l ON l.id_layanan = dl.id_layanan
        WHERE l.satuan = 'kg'
        GROUP BY dl.id_pesanan
      ) kg ON kg.id_pesanan = p.id_pesanan
      GROUP BY pl.id_pelanggan, pl.nama, pl.no_hp, pl.alamat, pl.created_at
      ORDER BY total_belanja DESC, pl.nama
    `);
    res.render('pelanggan/daftar_pelanggan', {
      rows, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    res.render('pelanggan/daftar_pelanggan', { rows: [], error: err.message, success: null });
  }
});

router.get('/tambah', (req, res) => {
  res.render('pelanggan/form_pelanggan', { pelanggan: null, action: 'tambah', error: null });
});

router.post('/', async (req, res) => {
  const { nama, no_hp, alamat } = req.body;
  try {
    await db.query('INSERT INTO pelanggan (nama, no_hp, alamat) VALUES (?, ?, ?)', [nama, no_hp, alamat]);
    res.redirect('/pelanggan');
  } catch (err) {
    res.render('pelanggan/form_pelanggan', { pelanggan: null, action: 'tambah', error: err.message });
  }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM pelanggan WHERE id_pelanggan=?', [req.params.id]);
    if (!rows.length) return res.redirect('/pelanggan');
    res.render('pelanggan/form_pelanggan', { pelanggan: rows[0], action: 'edit', error: null });
  } catch (err) {
    res.redirect('/pelanggan');
  }
});

router.post('/:id', async (req, res) => {
  const { nama, no_hp, alamat } = req.body;
  try {
    await db.query('UPDATE pelanggan SET nama=?, no_hp=?, alamat=? WHERE id_pelanggan=?', [nama, no_hp, alamat, req.params.id]);
    res.redirect('/pelanggan');
  } catch (err) {
    const [rows] = await db.query('SELECT * FROM pelanggan WHERE id_pelanggan=?', [req.params.id]);
    res.render('pelanggan/form_pelanggan', { pelanggan: rows[0] || null, action: 'edit', error: err.message });
  }
});

router.post('/:id/hapus', async (req, res) => {
  try {
    await db.query('DELETE FROM pelanggan WHERE id_pelanggan=?', [req.params.id]);
    res.redirect('/pelanggan?ok=' + encodeURIComponent('Pelanggan berhasil dihapus'));
  } catch (err) {
    console.error('Hapus pelanggan error:', err.message);
    res.redirect('/pelanggan?err=' + encodeURIComponent('Tidak dapat menghapus pelanggan yang masih memiliki pesanan.'));
  }
});

module.exports = router;
