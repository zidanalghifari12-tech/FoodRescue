@extends('layout')

@section('title', 'Katalog Pakan Surplus - FoodRescue')

@section('content')
@php
    $products = [
        [
            'nama' => 'Wortel',
            'kategori' => 'Sayur & Buah',
            'sisa' => 'Sisa 5 kg',
            'lokasi' => 'Warung Mbah Pijan',
            'harga' => 'Rp2.000',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 18:00',
            'gambar' => 'wortel.jpeg'
        ],
        [
            'nama' => 'Sawi Putih Layu',
            'kategori' => 'Sayur & Buah',
            'sisa' => 'Sisa 5 kg',
            'lokasi' => 'Warung Mbah Pijan',
            'harga' => 'Rp1.500',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 18:00',
            'gambar' => 'sawi.jpg'
        ],
        [
            'nama' => 'Kangkung Layu',
            'kategori' => 'Sayur & Buah',
            'sisa' => 'Sisa 4 kg',
            'lokasi' => 'Warung Santi',
            'harga' => 'Rp1.500',
            'satuan' => '',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 17:30',
            'gambar' => 'kangkung.jpg'
        ],
        [
            'nama' => 'Pepaya',
            'kategori' => 'Sayur & Buah',
            'sisa' => 'Sisa 10 kg',
            'lokasi' => 'Toko Buah Akbar',
            'harga' => 'Rp3.000',
            'satuan' => '/kg',
            'harga_coret' => 'Rp5.000',
            'batas' => 'Ambil s/d 22:00',
            'gambar' => 'pepaya.jpg'
        ],
        [
            'nama' => 'Ampas Tahu Segar',
            'kategori' => 'Ampas & HO',
            'sisa' => 'Sisa 15 kg',
            'lokasi' => 'Kedai Tahu Yunita',
            'harga' => 'Rp2.000',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 16:00',
            'gambar' => 'ampas-tahu.jpg'
        ],
        [
            'nama' => 'Nasi Brsih Blm',
            'kategori' => 'Nasi & Sisa Dapur',
            'sisa' => 'Sisa 8 kg',
            'lokasi' => 'Warung Pojok Cak Lontong',
            'harga' => 'Rp2.500',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 15:30',
            'gambar' => 'nasi.jpg'
        ],
        [
            'nama' => 'Potongan Sayur Dapur',
            'kategori' => 'Nasi & Sisa Dapur',
            'sisa' => 'Sisa 6 kg',
            'lokasi' => 'Resto Warung Padang',
            'harga' => 'Rp1.000',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 19:30',
            'gambar' => 'potongan-sayur.jpg'
        ],
        [
            'nama' => 'Roti Sisa',
            'kategori' => 'Roti & Bakery',
            'sisa' => 'Sisa 4 kg',
            'lokasi' => 'Hollan Bakery',
            'harga' => 'Rp3.000',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 20:00',
            'gambar' => 'roti.jpg'
        ],
        [
            'nama' => 'Dedak Padu',
            'kategori' => 'Ampas & HO',
            'sisa' => 'Sisa 1 kg',
            'lokasi' => 'Daily Bread Cilandak',
            'harga' => 'Rp1.000',
            'satuan' => '/kg',
            'harga_coret' => '',
            'batas' => 'Ambil s/d 21:00',
            'gambar' => 'dedak.jpg'
        ],
        [
            'nama' => 'Pepaya Mentah Afkir',
            'kategori' => 'Sayur & Buah Afkir',
            'sisa' => 'Sisa 4 kg',
            'lokasi' => 'Ladang Amir',
            'harga' => 'Rp2.000',
            'satuan' => '/kg',
            'harga_coret' => 'Rp4.000',
            'batas' => 'Ambil s/d 20:00',
            'gambar' => 'pepaya-mentah.jpg'
        ],
    ];
@endphp

<section class="katalog-section">
    <div class="container">
        
        <!-- Breadcrumb -->
        <div class="katalog-breadcrumb">
            <a href="{{ url('/') }}">🏠 Beranda</a>
            <span>›</span>
            <span class="current">Katalog Pakan</span>
        </div>

        <!-- Header & Urutkan -->
        <div class="katalog-header">
            <div>
                <h1 class="katalog-title">Katalog Pakan Surplus</h1>
                <p class="katalog-subtitle">Menampilkan <strong id="shown-count">{{ count($products) }}</strong> dari <strong>{{ count($products) }}</strong> produk pakan ternak</p>
            </div>
            <div class="katalog-sort">
                <span>⇅ Urutkan:</span>
                <select class="sort-select" id="sort-select">
                    <option value="newest">Terbaru Diunggah</option>
                    <option value="asc">Harga Termurah</option>
                    <option value="desc">Harga Termahal</option>
                </select>
            </div>
        </div>

        <!-- Filter Aktif Bar -->
        <div class="active-filter-bar" id="active-filter-bar" style="display:none">
            <div class="active-filter-tags">
                <span class="filter-label">FILTER AKTIF:</span>
                <span id="filter-chips" style="display:contents"></span>
            </div>
            <button type="button" class="clear-filter-btn" id="clear-filter-btn">🗑 Hapus Semua Filter</button>
        </div>

        <!-- Layout Grid: Sidebar Kiri + Produk Kanan -->
        <div class="katalog-layout">
            
            <!-- SIDEBAR FILTER -->
            <aside class="katalog-sidebar">
                <div class="sidebar-head">
                    <div>
                        <h3>Filter Pakan &amp; Radius</h3>
                        <p>Sesuaikan pencarian dengan kebutuhan ternak Anda</p>
                    </div>
                    <button type="button" class="reset-link" id="reset-link">Reset</button>
                </div>

                <!-- Kategori Pakan -->
                <div class="filter-group">
                    <div class="filter-group-title">
                        <span>❖ Kategori Pakan</span>
                        <span class="badge-count" id="cat-badge" style="display:none">0 Dipilih</span>
                    </div>
                    <div class="pill-group" id="cat-pills">
                        <button type="button" class="pill">Ampas Tahu</button>
                        <button type="button" class="pill">Sayur &amp; Buah</button>
                        <button type="button" class="pill">Roti Kering</button>
                        <button type="button" class="pill">Nasi &amp; Dapur</button>
                        <button type="button" class="pill">Ampas Kelapa</button>
                    </div>
                </div>

                <!-- Radius Jarak -->
                <div class="filter-group">
                    <div class="filter-group-title">
                        <span>◎ Radius Jarak Maksimal</span>
                    </div>
                    <p class="filter-helper" id="radius-helper">Pilih radius dari lokasi Anda (Bandar Lampung)</p>
                    <div class="pill-grid-3" id="radius-pills">
                        <button type="button" class="pill" data-radius="lt2">&lt; 2 km</button>
                        <button type="button" class="pill" data-radius="5">5 km</button>
                        <button type="button" class="pill" data-radius="10">10 km</button>
                        <button type="button" class="pill" data-radius="15">15 km</button>
                        <button type="button" class="pill" data-radius="gt20">&gt; 20 km</button>
                    </div>
                </div>

                <!-- Tipe Biaya -->
                <div class="filter-group">
                    <div class="filter-group-title">
                        <span>🏷 Tipe Biaya / Status Pakan</span>
                    </div>
                    <div class="pill-group">
                        <button type="button" class="pill active">Semua</button>
                        <button type="button" class="pill">Murah</button>
                        <button type="button" class="pill">Donasi Gratis</button>
                    </div>
                </div>

                <!-- Waktu Siap Ambil -->
                <div class="filter-group">
                    <div class="filter-group-title">
                        <span>🕒 Waktu Siap Ambil</span>
                    </div>
                    <div class="pill-grid-3">
                        <button type="button" class="pill active">Semua</button>
                        <button type="button" class="pill">Pagi</button>
                        <button type="button" class="pill">Sore</button>
                    </div>
                </div>

                <button type="button" class="btn-apply-filter" id="apply-filter">
                    ☰ Terapkan Filter ({{ count($products) }} Hasil Ditemukan)
                </button>
            </aside>

            <!-- GRID KARTU PRODUK -->
            <div class="katalog-main">
                <div class="product-grid" id="product-grid">
                    @foreach ($products as $product)
                        <article class="product-card" data-index="{{ $loop->index }}">
                            <div class="product-thumb">
                                <img 
                                    src="{{ asset('images/' . $product['gambar']) }}" 
                                    alt="{{ $product['nama'] }}"
                                    onerror="this.src='https://placehold.co/400x300/e2e8f0/475569?text={{ urlencode($product['nama']) }}'"
                                >
                                <span class="time-badge">{{ $product['batas'] }}</span>
                            </div>

                            <div class="product-body">
                                <div class="product-meta">
                                    <span class="product-cat">{{ $product['kategori'] }}</span>
                                    <span class="product-stock">● {{ $product['sisa'] }}</span>
                                </div>

                                <h3 class="product-name">{{ $product['nama'] }}</h3>
                                <p class="product-vendor">🏪 {{ $product['lokasi'] }}</p>

                                <div class="product-price-row">
                                    <span class="product-price">{{ $product['harga'] }}</span>
                                    @if ($product['satuan'])
                                        <span class="product-unit">{{ $product['satuan'] }}</span>
                                    @endif
                                    @if ($product['harga_coret'])
                                        <span class="product-old-price">{{ $product['harga_coret'] }}</span>
                                    @endif
                                </div>

                                <a href="#" class="btn-detail" data-index="{{ $loop->index }}">Detail →</a>
                            </div>
                        </article>
                    @endforeach
                </div>
                <p id="empty-state" style="display:none;text-align:center;padding:40px 0;color:#64748b">Tidak ada produk yang cocok dengan filter/pencarian Anda.</p>

                <!-- Pagination -->
                <div class="katalog-pagination">
                    <p>Menampilkan halaman <strong>1</strong> dari <strong>5</strong></p>
                    <div class="page-buttons">
                        <button type="button" class="page-btn">‹</button>
                        <button type="button" class="page-btn active">1</button>
                        <button type="button" class="page-btn">2</button>
                        <button type="button" class="page-btn">3</button>
                        <button type="button" class="page-btn">›</button>
                    </div>
                </div>
            </div>

        </div>
    </div>
</section>

<div class="fr-modal" id="detail-modal" style="display:none" aria-hidden="true">
    <div class="fr-modal-box" role="dialog" aria-modal="true">
        <button type="button" class="fr-modal-close" id="modal-close" aria-label="Tutup">×</button>
        <img id="modal-img" alt="">
        <div class="fr-modal-body">
            <span class="product-cat" id="modal-cat"></span>
            <h3 class="product-name" id="modal-name"></h3>
            <p class="product-vendor" id="modal-loc"></p>
            <div class="product-price-row"><span class="product-price" id="modal-price"></span><span class="product-unit" id="modal-unit"></span><span class="product-old-price" id="modal-old"></span></div>
            <p class="product-stock" id="modal-stock"></p>
            <p id="modal-time" style="margin-top:6px"></p>
        </div>
    </div>
</div>

<style>
.fr-modal{position:fixed;inset:0;background:rgba(15,23,42,.6);z-index:1000;align-items:center;justify-content:center;padding:16px}
.fr-modal-box{background:#fff;border-radius:16px;max-width:440px;width:100%;overflow:hidden;position:relative;max-height:90vh;overflow-y:auto}
.fr-modal-box img{width:100%;height:240px;object-fit:cover;display:block}
.fr-modal-body{padding:20px;display:flex;flex-direction:column;gap:8px}
.fr-modal-close{position:absolute;top:10px;right:10px;width:34px;height:34px;border:0;border-radius:50%;background:rgba(255,255,255,.9);font-size:22px;cursor:pointer;line-height:1}
</style>

<script>
(function () {
    const products = @json($products);
    const imgBase = @json(asset('images')) + '/';
    const catMap = {
        'Ampas Tahu': p => p.nama.toLowerCase().includes('ampas tahu'),
        'Sayur & Buah': p => p.kategori.startsWith('Sayur & Buah'),
        'Roti Kering': p => p.kategori.startsWith('Roti'),
        'Nasi & Dapur': p => p.kategori.startsWith('Nasi'),
        'Ampas Kelapa': p => p.nama.toLowerCase().includes('kelapa') || p.kategori.toLowerCase().includes('kelapa')
    };
    // Jarak simulasi (km) per penjual, karena data produk belum punya jarak.
    const jarak = {
        'Warung Mbah Pijan': 1.2, 'Warung Santi': 3.5, 'Toko Buah Akbar': 4.8,
        'Kedai Tahu Yunita': 7, 'Warung Pojok Cak Lontong': 9, 'Resto Warung Padang': 12,
        'Hollan Bakery': 14, 'Daily Bread Cilandak': 18, 'Ladang Amir': 24
    };
    const radiusDefs = {
        lt2:  { label: 'Radius < 2 km',  ok: d => d < 2 },
        '5':  { label: 'Radius 5 km',    ok: d => d <= 5 },
        '10': { label: 'Radius 10 km',   ok: d => d <= 10 },
        '15': { label: 'Radius 15 km',   ok: d => d <= 15 },
        gt20: { label: 'Radius > 20 km', ok: d => d > 20 }
    };
    let radius = null;
    const selected = new Set();
    let query = '', sort = 'newest';

    const $ = id => document.getElementById(id);
    const grid = $('product-grid');
    const cards = Array.from(grid.querySelectorAll('.product-card'));
    const pills = Array.from($('cat-pills').querySelectorAll('.pill'));
    const searchInput = document.querySelector('input[name="q"]');
    const price = p => parseInt(String(p.harga).replace(/\D/g, ''), 10) || 0;
    const pillName = b => b.textContent.replace('✓', '').trim();

    function render() {
        let list = products.map((p, i) => ({ p, i })).filter(({ p }) => {
            if (selected.size && ![...selected].some(c => catMap[c](p))) return false;
            if (radius && !radiusDefs[radius].ok(jarak[p.lokasi] ?? Infinity)) return false;
            if (query) {
                const hay = (p.nama + ' ' + p.kategori + ' ' + p.lokasi).toLowerCase();
                if (!hay.includes(query)) return false;
            }
            return true;
        });
        if (sort === 'asc') list.sort((a, b) => price(a.p) - price(b.p));
        else if (sort === 'desc') list.sort((a, b) => price(b.p) - price(a.p));
        else list.sort((a, b) => a.i - b.i);

        const visible = new Set(list.map(x => x.i));
        cards.forEach(c => { c.style.display = visible.has(+c.dataset.index) ? '' : 'none'; });
        list.forEach(({ i }) => grid.appendChild(cards[i]));

        $('shown-count').textContent = list.length;
        $('empty-state').style.display = list.length ? 'none' : 'block';
        $('apply-filter').textContent = '☰ Terapkan Filter (' + list.length + ' Hasil Ditemukan)';

        pills.forEach(b => {
            const on = selected.has(pillName(b));
            b.classList.toggle('active', on);
            b.textContent = (on ? '✓ ' : '') + pillName(b);
        });
        const badge = $('cat-badge');
        badge.style.display = selected.size ? '' : 'none';
        badge.textContent = selected.size + ' Dipilih';

        const chips = $('filter-chips');
        chips.innerHTML = '';
        selected.forEach(c => {
            const chip = document.createElement('span');
            chip.className = 'filter-chip';
            chip.append(c + ' ');
            const x = document.createElement('button');
            x.type = 'button'; x.textContent = '×';
            x.addEventListener('click', () => { selected.delete(c); render(); });
            chip.appendChild(x);
            chips.appendChild(chip);
        });
        if (radius) {
            const chip = document.createElement('span');
            chip.className = 'filter-chip';
            chip.append(radiusDefs[radius].label + ' ');
            const x = document.createElement('button');
            x.type = 'button'; x.textContent = '×';
            x.addEventListener('click', () => { radius = null; render(); });
            chip.appendChild(x);
            chips.appendChild(chip);
        }
        rpills.forEach(b => {
            const on = b.dataset.radius === radius;
            b.classList.toggle('active', on);
            b.textContent = (on ? '✓ ' : '') + b.textContent.replace('✓', '').trim();
        });
        $('active-filter-bar').style.display = (selected.size || radius) ? '' : 'none';
    }

    function resetAll() { selected.clear(); radius = null; render(); }
    const rpills = Array.from($('radius-pills').querySelectorAll('.pill'));
    rpills.forEach(b => b.addEventListener('click', () => {
        radius = (radius === b.dataset.radius) ? null : b.dataset.radius;
        render();
    }));

    pills.forEach(b => b.addEventListener('click', () => {
        const n = pillName(b);
        selected.has(n) ? selected.delete(n) : selected.add(n);
        render();
    }));
    $('reset-link').addEventListener('click', resetAll);
    $('clear-filter-btn').addEventListener('click', resetAll);
    $('apply-filter').addEventListener('click', () => grid.scrollIntoView({ behavior: 'smooth' }));
    $('sort-select').addEventListener('change', e => { sort = e.target.value; render(); });
    if (searchInput) {
        searchInput.addEventListener('input', e => { query = e.target.value.trim().toLowerCase(); render(); });
        const form = searchInput.closest('form');
        if (form) form.addEventListener('submit', e => e.preventDefault());
    }

    const modal = $('detail-modal');
    const closeModal = () => { modal.style.display = 'none'; modal.setAttribute('aria-hidden', 'true'); };
    grid.addEventListener('click', e => {
        const a = e.target.closest('.btn-detail');
        if (!a) return;
        e.preventDefault();
        const p = products[+a.dataset.index];
        const img = $('modal-img');
        img.src = imgBase + p.gambar;
        img.onerror = () => { img.onerror = null; img.src = 'https://placehold.co/400x300/e2e8f0/475569?text=' + encodeURIComponent(p.nama); };
        img.alt = p.nama;
        $('modal-cat').textContent = p.kategori;
        $('modal-name').textContent = p.nama;
        $('modal-loc').textContent = '🏪 ' + p.lokasi;
        $('modal-price').textContent = p.harga;
        $('modal-unit').textContent = p.satuan || '';
        $('modal-old').textContent = p.harga_coret || '';
        $('modal-stock').textContent = '● ' + p.sisa;
        $('modal-time').textContent = '🕒 ' + p.batas;
        modal.style.display = 'flex';
        modal.setAttribute('aria-hidden', 'false');
    });
    $('modal-close').addEventListener('click', closeModal);
    modal.addEventListener('click', e => { if (e.target === modal) closeModal(); });
    document.addEventListener('keydown', e => { if (e.key === 'Escape') closeModal(); });

    render();
})();
</script>
@endsection