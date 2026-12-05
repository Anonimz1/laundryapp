const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /
router.get('/', async (req, res) => {
  try {
    const [terlaris] = await db.query(`
      SELECT l.nama_layanan, l.satuan, l.estimasi_hari,
             COUNT(*) AS jml, SUM(dl.jumlah) AS total_kg, SUM(dl.subtotal) AS omzet
      FROM detail_layanan dl
      INNER JOIN layanan l ON l.id_layanan = dl.id_layanan
      GROUP BY l.id_layanan, l.nama_layanan, l.satuan, l.estimasi_hari
      ORDER BY omzet DESC LIMIT 5
    `);

    const [terbaru] = await db.query(`
      SELECT p.id_pesanan, pl.nama, s.nama_state AS status_cucian, p.tgl_masuk, p.total
      FROM pesanan p
      JOIN pelanggan pl ON p.id_pelanggan = pl.id_pelanggan
      JOIN state s ON s.id_state = p.id_state
      ORDER BY p.tgl_masuk DESC LIMIT 5
    `);

    const [bayar] = await db.query(`
      SELECT id_pesanan, nama, total, dibayar
      FROM v_pesanan_belum_lunas
      ORDER BY tgl_masuk DESC LIMIT 5
    `);

    const [stok] = await db.query(`
      SELECT nama_produk, stok FROM v_stok_menipis LIMIT 10
    `);

    const [omzetLayanan] = await db.query(`
      SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m') as bulan, SUM(dl.subtotal) as omzet
      FROM pesanan p
      JOIN detail_layanan dl ON dl.id_pesanan = p.id_pesanan
      WHERE p.tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY bulan ORDER BY bulan
    `);

    const [omzetProduk] = await db.query(`
      SELECT DATE_FORMAT(p.tgl_masuk, '%Y-%m') as bulan, COALESCE(SUM(dp.subtotal), 0) as omzet
      FROM pesanan p
      LEFT JOIN detail_produk dp ON p.id_pesanan = dp.id_pesanan
      WHERE p.tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY bulan ORDER BY bulan
    `);

    const series = [
      { key: 'layanan', label: 'Layanan', data: omzetLayanan.map(r => ({ bulan: r.bulan, nilai: Number(r.omzet) })) },
      { key: 'produk', label: 'Produk', data: omzetProduk.map(r => ({ bulan: r.bulan, nilai: Number(r.omzet) })) }
    ];

    res.render('dashboard', { terlaris, terbaru, bayar, stok, series });
  } catch (err) {
    console.error('Dashboard error:', err);
    res.render('dashboard', { terlaris: [], terbaru: [], bayar: [], stok: [], series: [] });
  }
});

module.exports = router;
