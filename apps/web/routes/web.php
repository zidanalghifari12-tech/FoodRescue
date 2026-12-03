<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('beranda');
});

Route::get('/katalog', function () {
    return view('katalog');
});

Route::get('/admin/dashboard', function () {
    return view('admin.dashboard');
});

Route::get('/admin/transaksi', function () {
    return view('admin.transaksi');
});

Route::get('/admin/laporan', function () {
    return view('admin.laporan');
});