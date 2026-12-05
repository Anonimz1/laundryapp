const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM produk ORDER BY nama_produk');
    const [riwayat] = await db.query(`
      SELECT nama, tgl_berlaku, harga
      FROM v_riwayat_harga
      WHERE tipe = 'PRODUK'
      ORDER BY nama, tgl_berlaku DESC
    `);
    res.render('produk/daftar_produk', {
      rows, riwayat, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    res.render('produk/daftar_produk', { rows: [], riwayat: [], error: err.message, success: null });
  }
});

router.get('/tambah', (req, res) => {
  res.render('produk/form_produk', { produk: null, action: 'tambah', error: null });
});

router.post('/', async (req, res) => {
  const { nama_produk, harga, stok } = req.body;
  try {
    await db.query('INSERT INTO produk (nama_produk, harga, stok) VALUES (?,?,?)', [nama_produk, harga, stok]);
    res.redirect('/produk');
  } catch (err) {
    res.render('produk/form_produk', { produk: null, action: 'tambah', error: err.message });
  }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM produk WHERE id_produk=?', [req.params.id]);
    if (!rows.length) return res.redirect('/produk');
    res.render('produk/form_produk', { produk: rows[0], action: 'edit', error: null });
  } catch (err) {
    res.redirect('/produk');
  }
});

router.post('/:id', async (req, res) => {
  const { nama_produk, harga, stok } = req.body;
  try {
    await db.query('UPDATE produk SET nama_produk=?, harga=?, stok=? WHERE id_produk=?',
      [nama_produk, harga, stok, req.params.id]);
    res.redirect('/produk');
  } catch (err) {
    const [rows] = await db.query('SELECT * FROM produk WHERE id_produk=?', [req.params.id]);
    res.render('produk/form_produk', { produk: rows[0] || null, action: 'edit', error: err.message });
  }
});

router.post('/:id/hapus', async (req, res) => {
  try {
    await db.query('DELETE FROM produk WHERE id_produk=?', [req.params.id]);
    res.redirect('/produk?ok=' + encodeURIComponent('Produk berhasil dihapus'));
  } catch (err) {
    console.error('Hapus produk error:', err.message);
    res.redirect('/produk?err=' + encodeURIComponent('Tidak dapat menghapus produk yang sudah tercatat pada pesanan.'));
  }
});

module.exports = router;
