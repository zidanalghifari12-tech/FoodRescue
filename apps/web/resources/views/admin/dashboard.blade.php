<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Dashboard Admin - FoodRescue</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
</head>
<body class="admin-body">
@php
    $stats = [
        ['label' => 'Total produk aktif', 'value' => '86', 'trend' => '↑ 12% bulan ini', 'icon' => '📦', 'cls' => ''],
        ['label' => 'Transaksi hari ini', 'value' => '124', 'trend' => '↑ 8,4% kemarin', 'icon' => '🛍️', 'cls' => 'blue'],
        ['label' => 'Nilai transaksi', 'value' => 'Rp8,42 jt', 'trend' => '↑ 16,2%', 'icon' => '👛', 'cls' => ''],
    ];
    $transaksi = [
        ['id' => 'FR-20481', 'nama' => 'Nadia Putri', 'item' => 'Sayur Hijau', 'total' => 'Rp 2.000', 'status' => 'Selesai', 'cls' => 'selesai', 'waktu' => '10:42'],
        ['id' => 'FR-20480', 'nama' => 'Rizky Mahendra', 'item' => 'Nasi MBG', 'total' => 'Rp 7.000', 'status' => 'Menunggu', 'cls' => 'menunggu', 'waktu' => '10:36'],
        ['id' => 'FR-20479', 'nama' => 'Salsa Anindya', 'item' => 'Buah terlalu matang', 'total' => 'Rp 10.000', 'status' => 'Selesai', 'cls' => 'selesai', 'waktu' => '10:21'],
        ['id' => 'FR-20478', 'nama' => 'Dimas Pratama', 'item' => 'Ampas tahu Pabrik', 'total' => 'Rp 12.000', 'status' => 'Siap diambil', 'cls' => 'siap', 'waktu' => '09:58'],
    ];
    $aktif = 86;
    $total = 102;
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
            <a href="{{ url('/admin/dashboard') }}" class="active">▦ Ringkasan</a>
            <a href="#">▣ Manajemen Produk</a>
            <a href="{{ url('/admin/transaksi') }}">$ Riwayat Transaksi <span class="nav-badge">8</span></a>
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
                <div class="admin-crumb">FoodRescue / Dashboard</div>
                <h1 class="admin-title">Selamat pagi, Admin 👋</h1>
            </div>
            <div class="admin-top-actions">
                <label class="admin-search">
                    🔍 <input type="text" id="admin-search" placeholder="Cari produk atau transaksi...">
                    <kbd>⌘ K</kbd>
                </label>
                <button type="button" class="admin-bell" aria-label="Notifikasi">🔔</button>
            </div>
        </div>

        <div class="admin-sub">
            <span>Pantau aktivitas katalog dan pesanan aplikasi hari ini.</span>
            <span class="admin-date">📅 12 Nov 2026 ⌄</span>
        </div>

        <div class="admin-stats">
            @foreach ($stats as $s)
                <div class="admin-card">
                    <div class="stat-top"><span>{{ $s['label'] }}</span><span class="stat-icon {{ $s['cls'] }}">{{ $s['icon'] }}</span></div>
                    <div class="stat-body">
                        <span class="stat-value">{{ $s['value'] }}</span>
                        <span class="stat-trend">{{ $s['trend'] }}</span>
                    </div>
                </div>
            @endforeach
        </div>

        <div class="admin-grid">
            <!-- Transaksi terbaru -->
            <section class="admin-card">
                <div class="card-head">
                    <div>
                        <h2>Transaksi terbaru</h2>
                        <p>Aktivitas pesanan dari aplikasi</p>
                    </div>
                    <a href="{{ url('/admin/transaksi') }}" class="btn-outline">Lihat semua →</a>
                </div>
                <table class="trx-table" id="trx-table">
                    <thead>
                        <tr><th>ID PESANAN</th><th>PELANGGAN</th><th>TOTAL</th><th>STATUS</th><th>WAKTU</th></tr>
                    </thead>
                    <tbody>
                        @foreach ($transaksi as $t)
                            <tr>
                                <td class="trx-id">{{ $t['id'] }}</td>
                                <td class="trx-name"><strong>{{ $t['nama'] }}</strong><small>{{ $t['item'] }}</small></td>
                                <td>{{ $t['total'] }}</td>
                                <td><span class="status {{ $t['cls'] }}">{{ $t['status'] }}</span></td>
                                <td class="trx-time">{{ $t['waktu'] }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </section>

            <!-- Katalog produk -->
            <section class="admin-card">
                <div class="card-head">
                    <div>
                        <h2>Katalog produk</h2>
                        <p>Kelola ketersediaan menu</p>
                    </div>
                    <span style="color:var(--a-muted)">•••</span>
                </div>

                <div class="cat-progress">
                    <div class="cat-progress-row"><span>Produk aktif</span><strong>{{ $aktif }} / {{ $total }}</strong></div>
                    <div class="progress-track"><div class="progress-fill" style="width: {{ round($aktif / $total * 100) }}%"></div></div>
                    <small>{{ $total - $aktif }} produk sedang dinonaktifkan</small>
                </div>

                <div class="cat-item">
                    <span class="cat-ico">✅</span>
                    <div><strong>Tersedia</strong><small>Produk tayang di aplikasi</small></div>
                    <span class="cat-num">86</span>
                </div>
                <div class="cat-item">
                    <span class="cat-ico warn">⚠️</span>
                    <div><strong>Stok menipis</strong><small>Sisa kurang dari 5 item</small></div>
                    <span class="cat-num">12</span>
                </div>
                <div class="cat-item">
                    <span class="cat-ico off">🚫</span>
                    <div><strong>Tidak tayang</strong><small>Produk disembunyikan</small></div>
                    <span class="cat-num">16</span>
                </div>

                <div class="card-actions">
                    <button type="button" class="btn-solid">+ Tambah produk baru</button>
                    <a href="#" class="btn-outline" style="padding:12px">✎ Kelola semua produk</a>
                </div>
            </section>
        </div>

        <div class="admin-bottom">
            <div class="impact">
                <span class="ico">🍃</span>
                <div>
                    <strong>Dampak penyelamatan terus bertumbuh</strong>
                    <small>Hari ini, 32 kg makanan berhasil diselamatkan dari potensi terbuang.</small>
                </div>
                <a href="{{ url('/admin/laporan') }}">Lihat laporan →</a>
            </div>
            <div class="sync">
                <span class="ico">🔄</span>
                <div><strong>Sinkronisasi katalog</strong><small>Terakhir diperbarui 2 menit lalu</small></div>
            </div>
        </div>
    </main>
</div>

<script>
    document.getElementById('admin-search').addEventListener('input', function (e) {
        const q = e.target.value.trim().toLowerCase();
        document.querySelectorAll('#trx-table tbody tr').forEach(function (tr) {
            tr.style.display = tr.textContent.toLowerCase().includes(q) ? '' : 'none';
        });
    });
</script>
</body>
</html>