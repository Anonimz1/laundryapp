require('dotenv').config();
const express = require('express');
const path = require('path');
const db = require('./src/db');

const app = express();

// View engine
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

// Middleware
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// Global locals
app.use(async (req, res, next) => {
  try {
    const [rows] = await db.query(`
      SELECT COUNT(*) as n FROM pesanan p
      JOIN state s ON s.id_state = p.id_state
      WHERE s.kode <> 'selesai' AND s.jenis_proses = 'PESANAN'
    `);
    res.locals.aktif = rows[0]?.n || 0;

    // Notifikasi harian: pesanan aktif yang mendekati (<=24 jam) atau melewati estimasi
    const [notifRows] = await db.query(`
      SELECT p.id_pesanan, pl.nama, s.nama_state AS status_cucian,
             MAX(l.estimasi_hari) * 24 - TIMESTAMPDIFF(HOUR, p.tgl_masuk, NOW()) AS sisa_jam
      FROM pesanan p
      JOIN pelanggan pl ON pl.id_pelanggan = p.id_pelanggan
      JOIN detail_layanan dl ON dl.id_pesanan = p.id_pesanan
      JOIN layanan l ON l.id_layanan = dl.id_layanan
      JOIN state s ON s.id_state = p.id_state
      WHERE s.kode <> 'selesai' AND s.jenis_proses = 'PESANAN'
      GROUP BY p.id_pesanan, pl.nama, s.nama_state, p.tgl_masuk
      HAVING sisa_jam <= 24
      ORDER BY sisa_jam ASC
      LIMIT 5
    `);
    res.locals.notifKeterlambatan = notifRows;
  } catch (e) {
    res.locals.aktif = 0;
    res.locals.notifKeterlambatan = [];
  }
  res.locals.active = req.path.split('/')[1] || 'dashboard';
  next();
});

// Routes
app.use('/', require('./src/routes/dashboard'));
app.use('/pelanggan', require('./src/routes/pelanggan'));
app.use('/layanan', require('./src/routes/layanan'));
app.use('/produk', require('./src/routes/produk'));
app.use('/pesanan', require('./src/routes/pesanan'));
app.use('/pembayaran', require('./src/routes/pembayaran'));
app.use('/laporan', require('./src/routes/laporan'));
app.use('/pengeluaran', require('./src/routes/pengeluaran'));

// 404
app.use((req, res) => {
  res.status(404).send('Halaman tidak ditemukan');
});

// Error handler
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).send('Server error: ' + err.message);
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Server berjalan di http://localhost:${PORT}`);
});
