const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM layanan ORDER BY nama_layanan');
    const [riwayat] = await db.query(`
      SELECT nama, tgl_berlaku, harga
      FROM v_riwayat_harga
      WHERE tipe = 'LAYANAN'
      ORDER BY nama, tgl_berlaku DESC
    `);
    res.render('layanan/daftar_layanan', {
      rows, riwayat, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    res.render('layanan/daftar_layanan', { rows: [], riwayat: [], error: err.message, success: null });
  }
});

router.get('/tambah', (req, res) => {
  res.render('layanan/form_layanan', { layanan: null, action: 'tambah', error: null });
});

router.post('/', async (req, res) => {
  const { nama_layanan, harga, satuan, estimasi_hari } = req.body;
  try {
    await db.query('INSERT INTO layanan (nama_layanan, harga, satuan, estimasi_hari) VALUES (?,?,?,?)',
      [nama_layanan, harga, satuan, estimasi_hari]);
    res.redirect('/layanan');
  } catch (err) {
    res.render('layanan/form_layanan', { layanan: null, action: 'tambah', error: err.message });
  }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM layanan WHERE id_layanan=?', [req.params.id]);
    if (!rows.length) return res.redirect('/layanan');
    res.render('layanan/form_layanan', { layanan: rows[0], action: 'edit', error: null });
  } catch (err) {
    res.redirect('/layanan');
  }
});

router.post('/:id', async (req, res) => {
  const { nama_layanan, harga, satuan, estimasi_hari } = req.body;
  try {
    await db.query('UPDATE layanan SET nama_layanan=?, harga=?, satuan=?, estimasi_hari=? WHERE id_layanan=?',
      [nama_layanan, harga, satuan, estimasi_hari, req.params.id]);
    res.redirect('/layanan');
  } catch (err) {
    const [rows] = await db.query('SELECT * FROM layanan WHERE id_layanan=?', [req.params.id]);
    res.render('layanan/form_layanan', { layanan: rows[0] || null, action: 'edit', error: err.message });
  }
});

router.post('/:id/hapus', async (req, res) => {
  try {
    await db.query('DELETE FROM layanan WHERE id_layanan=?', [req.params.id]);
    res.redirect('/layanan?ok=' + encodeURIComponent('Layanan berhasil dihapus'));
  } catch (err) {
    console.error('Hapus layanan error:', err.message);
    res.redirect('/layanan?err=' + encodeURIComponent('Tidak dapat menghapus layanan yang sudah dipakai pada pesanan.'));
  }
});

module.exports = router;
