const express = require('express');
const router = express.Router();
const db = require('../db');

const jenisOptions = ['Listrik','Air','Konsumsi','Sewa','Deterjen','Gaji','Lainnya'];
const metodeOptions = ['tunai','QRIS','transfer'];

router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM pengeluaran ORDER BY tgl_pengeluaran DESC');
    res.render('pengeluaran/daftar_pengeluaran', {
      rows, jenisOptions, error: req.query.err || null, success: req.query.ok || null
    });
  } catch (err) {
    res.render('pengeluaran/daftar_pengeluaran', { rows: [], jenisOptions, error: err.message, success: null });
  }
});

router.get('/tambah', (req, res) => {
  res.render('pengeluaran/form_pengeluaran', { pengeluaran: null, action: 'tambah', jenisOptions, metodeOptions, error: null });
});

router.post('/', async (req, res) => {
  const { jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode } = req.body;
  try {
    await db.query('CALL catat_pengeluaran(?, ?, ?, ?, ?)',
      [jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode]);
    res.redirect('/pengeluaran');
  } catch (err) {
    res.render('pengeluaran/form_pengeluaran', { pengeluaran: null, action: 'tambah', jenisOptions, metodeOptions, error: err.message });
  }
});

router.get('/:id/edit', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM pengeluaran WHERE id_pengeluaran=?', [req.params.id]);
    if (!rows.length) return res.redirect('/pengeluaran');
    res.render('pengeluaran/form_pengeluaran', { pengeluaran: rows[0], action: 'edit', jenisOptions, metodeOptions, error: null });
  } catch (err) {
    res.redirect('/pengeluaran');
  }
});

router.post('/:id', async (req, res) => {
  const { jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode } = req.body;
  try {
    await db.query(
      'UPDATE pengeluaran SET jenis_pengeluaran=?, tgl_pengeluaran=?, keterangan=?, jumlah=?, metode=? WHERE id_pengeluaran=?',
      [jenis_pengeluaran, tgl_pengeluaran, keterangan, jumlah, metode, req.params.id]
    );
    res.redirect('/pengeluaran');
  } catch (err) {
    const [rows] = await db.query('SELECT * FROM pengeluaran WHERE id_pengeluaran=?', [req.params.id]);
    res.render('pengeluaran/form_pengeluaran', { pengeluaran: rows[0] || null, action: 'edit', jenisOptions, metodeOptions, error: err.message });
  }
});

router.post('/:id/hapus', async (req, res) => {
  try {
    await db.query('DELETE FROM pengeluaran WHERE id_pengeluaran=?', [req.params.id]);
    res.redirect('/pengeluaran?ok=' + encodeURIComponent('Pengeluaran berhasil dihapus'));
  } catch (err) {
    console.error('Hapus pengeluaran error:', err.message);
    res.redirect('/pengeluaran?err=' + encodeURIComponent(err.message));
  }
});

module.exports = router;
