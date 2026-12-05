const express = require('express');
const router = express.Router();
const db = require('../db');

router.get('/', async (req, res) => {
  try {
    // KPIs
    const [r1] = await db.query('SELECT COUNT(*) as n FROM pesanan');
    const [r2] = await db.query(`SELECT COUNT(*) as n FROM pesanan WHERE id_state = (SELECT id_state FROM state WHERE jenis_proses='PESANAN' AND kode='selesai')`);
    const [r3] = await db.query('SELECT COALESCE(SUM(total),0) as n FROM pesanan');
    const [r4] = await db.query('SELECT COALESCE(SUM(jumlah),0) as n FROM pembayaran WHERE id_state <> 8');
    const [r5] = await db.query('SELECT COUNT(*) as n FROM pelanggan');
    const [r6] = await db.query('SELECT COUNT(*) as n FROM (SELECT id_pelanggan FROM pesanan GROUP BY id_pelanggan HAVING COUNT(*) > 1) t');
    const [r7] = await db.query('SELECT COUNT(*) as n FROM produk');
    const [r8] = await db.query('SELECT COUNT(*) as n FROM produk WHERE stok < 5');

    const kpi = {
      totalPesanan: r1[0]?.n || 0,
      selesai: r2[0]?.n || 0,
      omzet: Number(r3[0]?.n || 0),
      dibayar: Number(r4[0]?.n || 0),
      pelanggan: r5[0]?.n || 0,
      pelangganUlang: r6[0]?.n || 0,
      produk: r7[0]?.n || 0,
      menipis: r8[0]?.n || 0,
      laporanOmzet: null
    };

    // Harian 30 hari
    const [harian] = await db.query(`
      SELECT DATE_FORMAT(tgl_masuk, '%d/%m') as label, DATE(tgl_masuk) as tgl,
             COUNT(*) as pesanan, SUM(total) as omzet
      FROM pesanan WHERE tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
      GROUP BY DATE(tgl_masuk), label ORDER BY tgl
    `);

    // Metode pembayaran
    const [metode] = await db.query(`
      SELECT metode, COUNT(*) as n, SUM(jumlah) as total
      FROM pembayaran WHERE id_state <> 8
      GROUP BY metode ORDER BY total DESC
    `);

    // Top 8 layanan
    const [layanan] = await db.query(`
      SELECT l.nama_layanan AS nama, COUNT(*) AS jml, SUM(dl.subtotal) AS omzet
      FROM detail_layanan dl
      JOIN layanan l ON l.id_layanan = dl.id_layanan
      GROUP BY l.id_layanan, l.nama_layanan
      ORDER BY omzet DESC LIMIT 8
    `);

    // Komposisi
    const [komposisi] = await db.query(`
      SELECT 'Layanan' AS nama, COALESCE(SUM(subtotal),0) AS omzet FROM detail_layanan
      UNION ALL
      SELECT 'Produk', COALESCE(SUM(subtotal),0) FROM detail_produk
    `);

    // Bulanan 6 bulan - 3 series
    const [blLayanan] = await db.query(`
      SELECT DATE_FORMAT(p.tgl_masuk,'%m/%y') as bulan, SUM(dl.subtotal) as nilai
      FROM detail_layanan dl
      JOIN pesanan p ON p.id_pesanan = dl.id_pesanan
      WHERE p.tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY bulan ORDER BY MIN(p.tgl_masuk)
    `);
    const [blProduk] = await db.query(`
      SELECT DATE_FORMAT(p.tgl_masuk,'%m/%y') as bulan, COALESCE(SUM(dp.subtotal),0) as nilai
      FROM pesanan p
      LEFT JOIN detail_produk dp ON dp.id_pesanan = p.id_pesanan
      WHERE p.tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY bulan ORDER BY MIN(p.tgl_masuk)
    `);
    const [blPengiriman] = await db.query(`
      SELECT DATE_FORMAT(p.tgl_masuk,'%m/%y') as bulan, COALESCE(SUM(pg.biaya),0) as nilai
      FROM pesanan p
      LEFT JOIN pengiriman pg ON pg.id_pesanan = p.id_pesanan
      WHERE p.tgl_masuk >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
      GROUP BY bulan ORDER BY MIN(p.tgl_masuk)
    `);

    const bulanan = [
      { key: 'layanan', label: 'Layanan', data: blLayanan.map(r => ({ bulan: r.bulan, nilai: Number(r.nilai) })) },
      { key: 'produk', label: 'Produk', data: blProduk.map(r => ({ bulan: r.bulan, nilai: Number(r.nilai) })) },
      { key: 'pengiriman', label: 'Pengiriman', data: blPengiriman.map(r => ({ bulan: r.bulan, nilai: Number(r.nilai) })) }
    ];

    // Belum lunas (pakai SQL view v_pesanan_belum_lunas)
    const [belumLunas] = await db.query(`
      SELECT id_pesanan, nama, tgl_masuk, total, dibayar
      FROM v_pesanan_belum_lunas
      ORDER BY tgl_masuk ASC
    `);

    // Pesanan Lunas
    const [pesananLunas] = await db.query(`
      SELECT p.id_pesanan, pl.nama, p.tgl_masuk, p.total,
             COALESCE(SUM(CASE WHEN b.id_state<>8 THEN b.jumlah ELSE 0 END),0) AS dibayar,
             MAX(CASE WHEN b.id_state<>8 THEN b.tgl_bayar ELSE NULL END) AS tgl_lunas
      FROM pesanan p
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      LEFT JOIN pembayaran b ON b.id_pesanan = p.id_pesanan
      GROUP BY p.id_pesanan, pl.nama, p.tgl_masuk, p.total
      HAVING p.total > 0 AND dibayar >= p.total
      ORDER BY tgl_lunas DESC
    `);

    // A5: Pesanan melewati estimasi
    const [terlambat] = await db.query(`
      SELECT p.id_pesanan, pl.nama, s.nama_state AS status_cucian,
             MAX(l.estimasi_hari) AS estimasi_hari,
             TIMESTAMPDIFF(HOUR, p.tgl_masuk, COALESCE(p.tgl_selesai, NOW())) - MAX(l.estimasi_hari) * 24 AS jam_terlambat
      FROM pesanan p
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      JOIN detail_layanan dl ON dl.id_pesanan = p.id_pesanan
      JOIN layanan l ON l.id_layanan = dl.id_layanan
      JOIN state s ON s.id_state = p.id_state
      GROUP BY p.id_pesanan, pl.nama, s.nama_state, p.tgl_masuk, p.tgl_selesai
      HAVING TIMESTAMPDIFF(HOUR, p.tgl_masuk, COALESCE(p.tgl_selesai, NOW())) > MAX(l.estimasi_hari) * 24
      ORDER BY jam_terlambat DESC
    `);

    // A7: Laba bulanan (omzet - pengeluaran)
    const [labaBulanan] = await db.query(`
      SELECT bulan, omzet, pengeluaran, laba FROM v_laba_bulanan ORDER BY bulan DESC
    `);

    // A16: Rekap pengeluaran per bulan & jenis
    const [rekapPengeluaran] = await db.query(`
      SELECT DATE_FORMAT(tgl_pengeluaran, '%Y-%m') AS bulan,
             jenis_pengeluaran, COUNT(*) AS jumlah_catatan, SUM(jumlah) AS total_pengeluaran
      FROM pengeluaran
      GROUP BY DATE_FORMAT(tgl_pengeluaran, '%Y-%m'), jenis_pengeluaran
      ORDER BY bulan DESC, total_pengeluaran DESC
    `);

    // Laporan omzet stored procedure
    try {
      const today = new Date();
      const yr = today.getFullYear();
      const mo = String(today.getMonth() + 1).padStart(2, '0');
      const dari = `${yr}-${mo}-01`;
      const sampai = `${yr}-${mo}-${new Date(yr, today.getMonth() + 1, 0).getDate()}`;
      const [loRows] = await db.query('CALL laporan_omzet(?, ?)', [dari, sampai]);
      kpi.laporanOmzet = loRows[0] || [];
    } catch (e) {
      kpi.laporanOmzet = [];
    }

    res.render('laporan/laporan_keuangan', {
      kpi, harian, metode, layanan, komposisi, bulanan, belumLunas, pesananLunas,
      terlambat, labaBulanan, rekapPengeluaran
    });
  } catch (err) {
    console.error('Laporan error:', err);
    res.render('laporan/laporan_keuangan', {
      kpi: {}, harian: [], metode: [], layanan: [], komposisi: [], bulanan: [],
      belumLunas: [], pesananLunas: [], terlambat: [], labaBulanan: [], rekapPengeluaran: []
    });
  }
});

module.exports = router;
