const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res) => {
  try {
    // Ringkasan stats (per pesanan agar konsisten dengan tab Lunas / Cicilan Aktif)
    const [rsRows] = await db.query(`
      SELECT
        (SELECT COALESCE(SUM(total), 0) FROM pesanan) AS ditagih,
        (SELECT COALESCE(SUM(jumlah), 0) FROM pembayaran WHERE id_state <> 8) AS diterima,
        (SELECT COUNT(*) FROM (
          SELECT p.id_pesanan
          FROM pesanan p
          LEFT JOIN pembayaran b ON b.id_pesanan = p.id_pesanan AND b.id_state <> 8
          GROUP BY p.id_pesanan, p.total
          HAVING p.total > 0 AND COALESCE(SUM(b.jumlah), 0) >= p.total
        ) t_lunas) AS lunas,
        (SELECT COUNT(*) FROM (
          SELECT p.id_pesanan
          FROM pesanan p
          LEFT JOIN pembayaran b ON b.id_pesanan = p.id_pesanan AND b.id_state <> 8
          GROUP BY p.id_pesanan, p.total
          HAVING COALESCE(SUM(b.jumlah), 0) < p.total
        ) t_cicil) AS sebagian,
        (SELECT COUNT(*) FROM pembayaran WHERE id_state = 8) AS batal
    `);
    const ringkasan = rsRows[0] || { ditagih: 0, diterima: 0, lunas: 0, sebagian: 0, batal: 0 };

    // Belum lunas (pakai SQL view v_pesanan_belum_lunas)
    const [belum] = await db.query(`
      SELECT id_pesanan, nama, tgl_masuk, total, dibayar
      FROM v_pesanan_belum_lunas
      ORDER BY tgl_masuk ASC
    `);

    // Cicilan aktif: hanya dari pesanan yang BELUM lunas (sisa > 0)
    const [cicilanAktif] = await db.query(`
      SELECT b.id_pembayaran, b.id_pesanan, b.cicilan_ke, pl.nama, b.metode, b.jumlah, b.tgl_bayar,
             p.total, (p.total - paid.sudah_dibayar) AS sisa
      FROM pembayaran b
      JOIN pesanan p ON p.id_pesanan = b.id_pesanan
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      JOIN state s ON s.id_state = b.id_state
      JOIN (
        SELECT id_pesanan, COALESCE(SUM(CASE WHEN id_state <> 8 THEN jumlah ELSE 0 END), 0) AS sudah_dibayar
        FROM pembayaran
        GROUP BY id_pesanan
      ) paid ON paid.id_pesanan = p.id_pesanan
      WHERE s.kode <> 'batal' AND paid.sudah_dibayar < p.total
      ORDER BY b.tgl_bayar DESC, b.cicilan_ke DESC
    `);

    // Pesanan lunas (ringkasan untuk tab Lunas)
    const [lunasList] = await db.query(`
      SELECT p.id_pesanan, pl.nama, p.tgl_masuk, p.total,
             COALESCE(SUM(CASE WHEN b.id_state <> 8 THEN b.jumlah ELSE 0 END), 0) AS dibayar,
             MAX(CASE WHEN b.id_state <> 8 THEN b.tgl_bayar ELSE NULL END) AS tgl_lunas
      FROM pesanan p
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      LEFT JOIN pembayaran b ON b.id_pesanan = p.id_pesanan
      GROUP BY p.id_pesanan, pl.nama, p.tgl_masuk, p.total
      HAVING p.total > 0 AND dibayar >= p.total
      ORDER BY tgl_lunas DESC
    `);

    // Trash Bin: pembayaran yang dibatalkan
    const [dibatalkan] = await db.query(`
      SELECT b.id_pembayaran, b.id_pesanan, b.cicilan_ke, pl.nama, b.metode, b.jumlah, b.tgl_bayar
      FROM pembayaran b
      JOIN pesanan p ON p.id_pesanan = b.id_pesanan
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      JOIN state s ON s.id_state = b.id_state
      WHERE s.kode = 'batal'
      ORDER BY b.tgl_bayar DESC, b.cicilan_ke DESC
    `);

    res.render('pembayaran/daftar_pembayaran', {
      ringkasan, belum, cicilanAktif, lunasList, dibatalkan,
      err: req.query.err || null, ok: req.query.ok || null
    });
  } catch (err) {
    console.error('Pembayaran list error:', err);
    res.render('pembayaran/daftar_pembayaran', {
      ringkasan: { ditagih: 0, diterima: 0, lunas: 0, sebagian: 0, batal: 0 },
      belum: [], cicilanAktif: [], lunasList: [], dibatalkan: [], err: err.message, ok: null
    });
  }
});

router.post('/', async (req, res) => {
  const { id_pesanan, jumlah, metode } = req.body;
  try {
    await db.query('CALL catat_pembayaran(?, ?, ?)', [id_pesanan, jumlah, metode]);
    res.redirect('/pembayaran?ok=' + encodeURIComponent(`Pembayaran pesanan #${id_pesanan} berhasil dicatat`));
  } catch (err) {
    res.redirect('/pembayaran?err=' + encodeURIComponent(err.message));
  }
});

router.post('/:id_pembayaran/batal', async (req, res) => {
  try {
    await db.query('CALL batalkan_pembayaran(?, ?)', [req.params.id_pembayaran, 'Dibatalkan melalui menu pembayaran']);
    res.redirect('/pembayaran?ok=' + encodeURIComponent('Cicilan dipindahkan ke Trash Bin (Dibatalkan)'));
  } catch (err) {
    res.redirect('/pembayaran?err=' + encodeURIComponent(err.message));
  }
});

module.exports = router;
