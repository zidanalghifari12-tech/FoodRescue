<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Riwayat Transaksi - FoodRescue</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
    <style>
        .stats-4 { display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; margin-bottom: 20px; }
        .tab-bar { display: flex; gap: 8px; margin: 16px 0; flex-wrap: wrap; }
        .tab-btn { background: transparent; border: none; padding: 7px 14px; border-radius: 8px; font-size: 13px; font-weight: 600; color: #64748b; cursor: pointer; }
        .tab-btn.active { background: #dcfce7; color: #15803d; }
        .status.batal { background: #fee2e2; color: #dc2626; }
        .table-pager { display: flex; justify-content: space-between; align-items: center; margin-top: 18px; font-size: 13px; color: #64748b; }
        .pager-group { display: flex; gap: 6px; }
        .pager-btn { background: #fff; border: 1px solid #e2e8f0; padding: 6px 12px; border-radius: 8px; font-size: 12px; font-weight: 600; cursor: pointer; }
        .pager-btn.active { background: #0b4f2c; color: #fff; border-color: #0b4f2c; }
        @media (max-width: 960px) { .stats-4 { grid-template-columns: repeat(2, 1fr); } }
    </style>
</head>
<body class="admin-body">
@php
    $kpi = [
        ['label' => 'Total transaksi hari ini', 'value' => '54', 'sub' => '↑ 8,4% dibanding kemarin', 'color' => ''],
        ['label' => 'Nilai transaksi', 'value' => 'Rp 32.000', 'sub' => '↑ 1,2% bulan ini', 'color' => ''],
        ['label' => 'Menunggu diproses', 'value' => '8', 'sub' => 'Perlu tindak lanjut', 'color' => 'color:#d97706'],
        ['label' => 'Pembatalan hari ini', 'value' => '3', 'sub' => '2,4% dari pesanan', 'color' => ''],
    ];
    $transaksi = [
        ['id' => 'FR-20481', 'nama' => 'Nadia Putri', 'item' => 'Sayur Hijau', 'mitra' => 'Warung Pak Juki', 'total' => 'Rp 2.000', 'status' => 'Selesai', 'cls' => 'selesai', 'waktu' => '10:42'],
        ['id' => 'FR-20480', 'nama' => 'Rizky Mahendra', 'item' => 'Nasi MBG', 'mitra' => 'Dapur MBG Rajabasa', 'total' => 'Rp 7.000', 'status' => 'Menunggu', 'cls' => 'menunggu', 'waktu' => '10:36'],
        ['id' => 'FR-20479', 'nama' => 'Salsa Anindya', 'item' => 'Buah Terlalu Matang', 'mitra' => 'Toko Buah pak Somad', 'total' => 'Rp 10.000', 'status' => 'Selesai', 'cls' => 'selesai', 'waktu' => '10:21'],
        ['id' => 'FR-20478', 'nama' => 'Dimas Pratama', 'item' => 'Ampas Tahu Pabrik', 'mitra' => 'Pabrik Tahu Risky', 'total' => 'Rp 12.000', 'status' => 'Siap diambil', 'cls' => 'siap', 'waktu' => '09:58'],
        ['id' => 'FR-20477', 'nama' => 'Maya Lestari', 'item' => 'Sisa campuran resto', 'mitra' => 'RM Berkah Lestari', 'total' => 'Rp 21.000', 'status' => 'Dibatalkan', 'cls' => 'batal', 'waktu' => '09:41'],
    ];
@endphp

<div class="admin-shell">
    <!-- SIDEBAR -->
    <aside class="admin-sidebar">
        <a href="{{ url('/') }}" class="admin-brand" style="text-decoration:none; color:inherit;">
            <div class="admin-logo">🍃</div>
            <div><strong>FoodRescue</strong><small>Admin dashboard</small></div>
        </a>

        <div class="admin-nav-label">MENU UTAMA</div>
        <nav class="admin-nav">
            <a href="{{ url('/admin/dashboard') }}">▦ Ringkasan</a>
            <a href="#">▣ Manajemen Produk</a>
            <a href="{{ url('/admin/transaksi') }}" class="active">$ Riwayat Transaksi <span class="nav-badge">8</span></a>
        </nav>

        <div class="admin-nav-label">PENGELOLAAN</div>
        <nav class="admin-nav">
            <a href="{{ url('/admin/laporan') }}">📊 Laporan &amp; Analitik</a>
        </nav>

        <div class="admin-user">
            <div class="admin-avatar">AD</div>
            <div><strong>Admin FoodRescue</strong><small>Administrator</small></div>
            <span class="chev">⇅</span>
        </div>
    </aside>

    <!-- MAIN -->
    <main class="admin-main">
        <div class="admin-topbar">
            <div>
                <div class="admin-crumb">FoodRescue / Aktivitas</div>
                <h1 class="admin-title">Riwayat transaksi</h1>
            </div>
            <div class="admin-top-actions">
                <span class="admin-date">📅 12 Nov 2026 ⌄</span>
                <button type="button" onclick="window.print()" class="btn-solid" style="padding:10px 16px;">⬇ Ekspor laporan</button>
            </div>
        </div>

        <div class="stats-4">
            @foreach ($kpi as $k)
                <div class="admin-card">
                    <div class="stat-top"><span>{{ $k['label'] }}</span></div>
                    <div class="stat-body" style="flex-direction:column; align-items:flex-start; gap:6px; margin-top:8px;">
                        <span class="stat-value" style="{{ $k['color'] }}">{{ $k['value'] }}</span>
                        <span class="stat-trend">{{ $k['sub'] }}</span>
                    </div>
                </div>
            @endforeach
        </div>

        <section class="admin-card">
            <div class="card-head">
                <div>
                    <h2>Semua transaksi</h2>
                    <p>Pantau status pembayaran dan pesanan dari aplikasi.</p>
                </div>
                <div style="display:flex; gap:10px;">
                    <label class="admin-search" style="width:230px;">
                        🔍 <input type="text" id="search-trx" placeholder="Cari ID atau pelanggan">
                    </label>
                    <button type="button" class="btn-outline" style="padding:8px 14px;">🎛 Filter</button>
                </div>
            </div>

            <div class="tab-bar">
                <button type="button" class="tab-btn active" onclick="filterTrx('semua', this)">Semua pesanan 124</button>
                <button type="button" class="tab-btn" onclick="filterTrx('Menunggu', this)">Menunggu 8</button>
                <button type="button" class="tab-btn" onclick="filterTrx('Siap diambil', this)">Siap diambil</button>
                <button type="button" class="tab-btn" onclick="filterTrx('Selesai', this)">Selesai</button>
                <button type="button" class="tab-btn" onclick="filterTrx('Dibatalkan', this)">Dibatalkan</button>
            </div>

            <table class="trx-table" id="all-trx-table">
                <thead>
                    <tr>
                        <th>ID PESANAN</th>
                        <th>PELANGGAN &amp; PRODUK</th>
                        <th>MITRA TOKO</th>
                        <th>TOTAL</th>
                        <th>STATUS</th>
                        <th>WAKTU</th>
                        <th></th>
                    </tr>
                </thead>
                <tbody>
                    @foreach ($transaksi as $t)
                        <tr data-status="{{ $t['status'] }}">
                            <td class="trx-id">{{ $t['id'] }}</td>
                            <td class="trx-name"><strong>{{ $t['nama'] }}</strong><small>{{ $t['item'] }}</small></td>
                            <td style="color:#475569;">{{ $t['mitra'] }}</td>
                            <td><strong>{{ $t['total'] }}</strong></td>
                            <td><span class="status {{ $t['cls'] }}">{{ $t['status'] }}</span></td>
                            <td class="trx-time">{{ $t['waktu'] }}</td>
                            <td style="color:#94a3b8; font-weight:700;">•••</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>

            <div class="table-pager">
                <span>Menampilkan 1–5 dari 124 transaksi</span>
                <div class="pager-group">
                    <button type="button" class="pager-btn">Sebelumnya</button>
                    <button type="button" class="pager-btn active">1</button>
                    <button type="button" class="pager-btn">2</button>
                    <button type="button" class="pager-btn">3</button>
                    <button type="button" class="pager-btn">Berikutnya</button>
                </div>
            </div>
        </section>
    </main>
</div>

<script>
    function filterTrx(status, btn) {
        document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        document.querySelectorAll('#all-trx-table tbody tr').forEach(tr => {
            tr.style.display = (status === 'semua' || tr.dataset.status === status) ? '' : 'none';
        });
    }
    document.getElementById('search-trx').addEventListener('input', function (e) {
        const q = e.target.value.trim().toLowerCase();
        document.querySelectorAll('#all-trx-table tbody tr').forEach(tr => {
            tr.style.display = tr.textContent.toLowerCase().includes(q) ? '' : 'none';
        });
    });
</script>
</body>
</html>