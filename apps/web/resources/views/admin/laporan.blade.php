<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Laporan &amp; Analitik - FoodRescue</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
    <style>
        .stats-4 { display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; margin-bottom: 20px; }
        .chart-wrap { display: flex; align-items: flex-end; justify-content: space-between; height: 210px; gap: 12px; padding-top: 20px; }
        .chart-col { flex: 1; height: 100%; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; }
        .chart-bar { width: 100%; max-width: 28px; border-radius: 8px 8px 4px 4px; }
        .chart-lbl { font-size: 11px; color: #64748b; margin-top: 8px; }
        .status-row { margin-bottom: 16px; }
        .status-row-head { display: flex; justify-content: space-between; font-size: 13px; font-weight: 600; margin-bottom: 6px; }
        .insight-box { background: #ecfdf5; color: #15803d; padding: 12px 14px; border-radius: 10px; font-size: 12px; font-weight: 600; margin-top: 18px; }
        @media (max-width: 960px) { .stats-4 { grid-template-columns: repeat(2, 1fr); } }
    </style>
</head>
<body class="admin-body">
@php
    $kpi = [
        ['label' => 'Total transaksi', 'value' => '103', 'sub' => '↑ 12,8% dari bulan lalu'],
        ['label' => 'Total pendapatan', 'value' => 'Rp 528.000', 'sub' => '↑ 9,4% dari bulan lalu'],
        ['label' => 'Produk terselamatkan', 'value' => '140 Kg', 'sub' => '↑ 18,2% dari bulan lalu'],
        ['label' => 'Mitra aktif', 'value' => '54', 'sub' => '↑ 6 mitra bulan ini'],
    ];
    $bars = [
        ['tgl' => '1 Nov', 'h' => '42%', 'bg' => '#a7f3d0'],
        ['tgl' => '5 Nov', 'h' => '58%', 'bg' => '#a7f3d0'],
        ['tgl' => '9 Nov', 'h' => '48%', 'bg' => '#a7f3d0'],
        ['tgl' => '13 Nov', 'h' => '75%', 'bg' => '#34d399'],
        ['tgl' => '17 Nov', 'h' => '64%', 'bg' => '#a7f3d0'],
        ['tgl' => '21 Nov', 'h' => '90%', 'bg' => '#34d399'],
        ['tgl' => '25 Nov', 'h' => '78%', 'bg' => '#a7f3d0'],
        ['tgl' => '30 Nov', 'h' => '100%', 'bg' => '#0b4f2c'],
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
            <a href="{{ url('/admin/transaksi') }}">$ Riwayat Transaksi <span class="nav-badge">8</span></a>
        </nav>

        <div class="admin-nav-label">PENGELOLAAN</div>
        <nav class="admin-nav">
            <a href="{{ url('/admin/laporan') }}" class="active">📊 Laporan &amp; Analitik</a>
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
                <div class="admin-crumb">FoodRescue / Pengelolaan</div>
                <h1 class="admin-title">Laporan &amp; Analitik</h1>
            </div>
            <div class="admin-top-actions">
                <span class="admin-date">📅 1–30 Nov 2026 ⌄</span>
                <button type="button" onclick="window.print()" class="btn-solid" style="padding:10px 16px;">⬇ Unduh laporan</button>
            </div>
        </div>

        <div class="stats-4">
            @foreach ($kpi as $k)
                <div class="admin-card">
                    <div class="stat-top"><span>{{ $k['label'] }}</span></div>
                    <div class="stat-body" style="flex-direction:column; align-items:flex-start; gap:6px; margin-top:8px;">
                        <span class="stat-value">{{ $k['value'] }}</span>
                        <span class="stat-trend">{{ $k['sub'] }}</span>
                    </div>
                </div>
            @endforeach
        </div>

        <div class="admin-grid" style="margin-bottom:20px;">
            <!-- Tren transaksi -->
            <section class="admin-card">
                <div class="card-head">
                    <div>
                        <h2>Tren transaksi</h2>
                        <p>Aktivitas pesanan selama November</p>
                    </div>
                    <span class="admin-date">30 hari terakhir ⌄</span>
                </div>
                <div class="chart-wrap">
                    @foreach ($bars as $b)
                        <div class="chart-col">
                            <div class="chart-bar" style="height:{{ $b['h'] }}; background:{{ $b['bg'] }};"></div>
                            <span class="chart-lbl">{{ $b['tgl'] }}</span>
                        </div>
                    @endforeach
                </div>
            </section>

            <!-- Status pesanan -->
            <section class="admin-card">
                <div class="card-head">
                    <div>
                        <h2>Status pesanan</h2>
                        <p>Ringkasan semua transaksi</p>
                    </div>
                </div>

                <div class="status-row">
                    <div class="status-row-head"><span>Selesai</span><span>267 · 81%</span></div>
                    <div class="progress-track"><div class="progress-fill" style="width:81%; background:#15803d;"></div></div>
                </div>
                <div class="status-row">
                    <div class="status-row-head"><span>Menunggu</span><span>58 · 12%</span></div>
                    <div class="progress-track"><div class="progress-fill" style="width:12%; background:#eab308;"></div></div>
                </div>
                <div class="status-row">
                    <div class="status-row-head"><span>Dibatalkan</span><span>13 · 7%</span></div>
                    <div class="progress-track"><div class="progress-fill" style="width:7%; background:#ef4444;"></div></div>
                </div>

                <div class="insight-box">📈 Pesanan selesai meningkat 8,4% bulan ini</div>
            </section>
        </div>

        <!-- Produk paling diminati -->
        <section class="admin-card">
            <div class="card-head">
                <div>
                    <h2>Produk paling diminati</h2>
                    <p>Berdasarkan jumlah terjual bulan ini</p>
                </div>
                <a href="{{ url('/katalog') }}" class="btn-outline">Lihat semua →</a>
            </div>
            <table class="trx-table">
                <thead>
                    <tr><th>PRODUK</th><th>KATEGORI</th><th>TERJUAL</th><th>PENDAPATAN</th></tr>
                </thead>
                <tbody>
                    <tr><td><strong>Nasi campur MBG</strong></td><td>Sisa Nasi &amp; dapur</td><td>40 Kg</td><td><strong>Rp 40.000</strong></td></tr>
                    <tr><td><strong>Sayuran sayur Hijau</strong></td><td>Sayur &amp; Buah</td><td>13 Kg</td><td><strong>Rp 32.000</strong></td></tr>
                    <tr><td><strong>Ampas Tahu Pabrik</strong></td><td>Ampas tahu</td><td>5 Kg</td><td><strong>Rp 10.000</strong></td></tr>
                </tbody>
            </table>
        </section>
    </main>
</div>
</body>
</html>