import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/home/models/feed_product_model.dart';
import 'package:foodrescue/features/seller/data/seller_product_manager.dart';
import 'package:foodrescue/features/seller/data/seller_profile_manager.dart';

class AddEditProductPage extends StatefulWidget {
  final FeedProduct? product;

  const AddEditProductPage({
    super.key,
    this.product,
  });

  @override
  State<AddEditProductPage> createState() => _AddEditProductPageState();
}

class _AddEditProductPageState extends State<AddEditProductPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _pickupStartController;
  late final TextEditingController _pickupEndController;

  late String _selectedCategory;
  late int _stockKg;
  late bool _publishDirectly;
  late String _packagingInstruction;

  final List<String> _categories = const [
    'Sayuran',
    'Sayur & Buah',
    'Ampas Tahu',
    'Roti & Bakery',
    'Sisa Nasi & Dapur',
    'Ampas Kelapa',
    'Olahan & Lainnya',
  ];

  bool get _isEditMode => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    _nameController = TextEditingController(text: p?.name ?? '');
    _descriptionController = TextEditingController(
      text: p?.description ??
          (p?.condition ?? 'Sayuran sisa untuk diberikan ke ternak'),
    );
    _priceController = TextEditingController(
      text: p != null ? p.price.toString() : '1000',
    );
    _pickupStartController = TextEditingController(
      text: '05:00 PM',
    );
    _pickupEndController = TextEditingController(
      text: '09:00 PM',
    );

    _selectedCategory = p?.category ?? _categories.first;
    _stockKg = p?.maxStockKg ?? 5;
    _publishDirectly = p == null || p.status != 'Nonaktif';
    _packagingInstruction = 'Kemasan Disediakan Toko';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _pickupStartController.dispose();
    _pickupEndController.dispose();
    super.dispose();
  }

  void _handleSave({bool asDraft = false}) {
    if (!asDraft && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final nameText = _nameController.text.trim();
    if (asDraft && nameText.isEmpty) {
      Navigator.of(context).pop(false);
      return;
    }

    final cleanedPrice = _priceController.text.replaceAll('.', '').trim();
    final priceInt = int.tryParse(cleanedPrice) ?? 0;

    if (!asDraft && _publishDirectly && _stockKg <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Stok masih 0 Kg. Tambah stok atau matikan publikasi langsung.',
          ),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    String calculatedStatus;
    if (asDraft || !_publishDirectly) {
      calculatedStatus = 'Nonaktif';
    } else if (_stockKg <= 0) {
      calculatedStatus = 'Stok Habis';
    } else if (_stockKg <= 2) {
      calculatedStatus = 'Hampir habis';
    } else {
      calculatedStatus = 'Tersedia';
    }

    final stockString = _stockKg <= 0 ? 'Habis' : 'Sisa $_stockKg Kg';
    final operatingHoursText =
        '${_pickupStartController.text} – ${_pickupEndController.text} WIB';

    if (_isEditMode) {
      final updated = widget.product!.copyWith(
        name: nameText.isEmpty ? widget.product!.name : nameText,
        category: _selectedCategory,
        price: priceInt,
        maxStockKg: _stockKg,
        stock: stockString,
        status: calculatedStatus,
        operatingHours: operatingHoursText,
        description: _descriptionController.text.trim(),
        condition: _descriptionController.text.trim(),
      );
      SellerProductManager().updateProduct(updated);
    } else {
      final profile = SellerProfileManager().profile;
      final storeName = profile.storeName.trim().isNotEmpty
          ? profile.storeName.trim()
          : 'Toko Mitra';
      final storeAddress = profile.storeAddress.trim().isNotEmpty
          ? profile.storeAddress.trim()
          : 'Bandar Lampung';
      final newId = 'prod_${DateTime.now().millisecondsSinceEpoch}';
      final newProduct = FeedProduct(
        id: newId,
        sellerName: storeName,
        name: nameText.isEmpty ? 'Produk Surplus Draf' : nameText,
        category: _selectedCategory,
        price: priceInt,
        priceUnit: '/Kg',
        distanceKm: 0.0,
        stock: stockString,
        maxStockKg: _stockKg,
        status: calculatedStatus,
        placeholderIcon: Icons.eco_rounded,
        placeholderColor: const Color(0xFFDCFCE7),
        operatingHours: operatingHoursText,
        remainingTime: 'Sisa 4 Jam lagi',
        condition: _descriptionController.text.trim(),
        description: _descriptionController.text.trim(),
        locationAddress: storeAddress,
        pickupShift: 'Ambil di Tempat',
      );
      SellerProductManager().addProduct(newProduct);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          asDraft
              ? 'Produk berhasil disimpan sebagai draf.'
              : (_isEditMode
                  ? 'Produk "$nameText" berhasil diperbarui!'
                  : 'Produk surplus "$nameText" berhasil dipublikasikan!'),
          style: const TextStyle(fontFamily: AppTheme.bodyFontFamily),
        ),
        backgroundColor:
            asDraft ? const Color(0xFF64748B) : const Color(0xFF047857),
        behavior: SnackBarBehavior.floating,
      ),
    );

    Navigator.of(context).pop(true);
  }

  void _showChangePhotoModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pilih Foto Produk',
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF047857),
                ),
              ),
              title: const Text(
                'Pilih dari Galeri',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulasi: Foto pakan dipilih dari galeri'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  color: Color(0xFFD97706),
                ),
              ),
              title: const Text(
                'Ambil Foto dengan Kamera',
                style: TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulasi: Foto diambil lewat kamera'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectTime(TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 17, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF047857),
              onPrimary: Colors.white,
              onSurface: AppTheme.neutralColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final hour = picked.hourOfPeriod.toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');
      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
      setState(() {
        controller.text = '$hour:$minute $period';
      });
    }
  }

  Widget _buildFieldLabel(String label, {String? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.neutralColor,
                ),
              ),
              const Text(
                ' *',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (trailing != null)
            Text(
              trailing,
              style: const TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardWrapper({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.neutralColor,
          ),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Text(
          _isEditMode ? 'Edit Produk' : 'Tambah Produk',
          style: const TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF047857),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. SECTION: Foto Produk Surplus (Maks. 3 foto)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Foto Produk Surplus',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        Text(
                          ' *',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Maks. 3 foto',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Big Upload Box (Ambil Foto atau Pilih Galeri)
                InkWell(
                  onTap: _showChangePhotoModal,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDCFCE7)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: Color(0xFFDCFCE7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_a_photo_outlined,
                            color: Color(0xFF047857),
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Ambil Foto atau Pilih Galeri',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Foto makanan asli surplus dalam kondisi Sebenarnya agar dipercaya pembeli',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Thumbnails Row: [Foto 1 (Utama)], [Foto 2], [+ Tambah]
                Row(
                  children: [
                    // Thumbnail 1: Utama
                    Expanded(
                      child: Container(
                        height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Icon(
                                Icons.eco_rounded,
                                color: const Color(0xFF047857)
                                    .withValues(alpha: 0.6),
                                size: 32,
                              ),
                            ),
                            Positioned(
                              left: 4,
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF047857),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Utama',
                                  style: TextStyle(
                                    fontFamily: AppTheme.headingFontFamily,
                                    fontSize: 9,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: Color(0x99000000),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Thumbnail 2
                    Expanded(
                      child: Container(
                        height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Icon(
                                Icons.grass_rounded,
                                color: const Color(0xFF047857)
                                    .withValues(alpha: 0.6),
                                size: 32,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: Color(0x99000000),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Slot 3: + Tambah
                    Expanded(
                      child: InkWell(
                        onTap: _showChangePhotoModal,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 72,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.add_rounded,
                                size: 20,
                                color: Color(0xFF64748B),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Tambah',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. CARD: Informasi Produk (Nama, Kategori, Deskripsi)
                _buildCardWrapper(
                  children: [
                    // Nama Produk
                    _buildFieldLabel('Nama Produk'),
                    TextFormField(
                      controller: _nameController,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13.5,
                        color: AppTheme.neutralColor,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.inventory_2_outlined,
                          color: Color(0xFF64748B),
                          size: 18,
                        ),
                        hintText: 'Sayuran Hijau & Kol bersih tanpa plastik',
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF047857),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Nama produk wajib diisi';
                        }
                        if (trimmed.length < 3) {
                          return 'Nama produk minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // Kategori Surplus
                    _buildFieldLabel('Kategori Surplus'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.category_outlined,
                            color: Color(0xFF64748B),
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedCategory,
                                isExpanded: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF64748B),
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 13.5,
                                  color: AppTheme.neutralColor,
                                ),
                                items: _categories.map((cat) {
                                  return DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedCategory = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Deskripsi
                    AnimatedBuilder(
                      animation: _descriptionController,
                      builder: (context, _) {
                        return _buildFieldLabel(
                          'Deskripsi',
                          trailing:
                              '${_descriptionController.text.length}/200',
                        );
                      },
                    ),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      maxLength: 200,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13.5,
                        color: AppTheme.neutralColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Sayuran sisa untuk diberikan ke ternak',
                        counterText: '',
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF047857),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Deskripsi produk wajib diisi';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. CARD: Harga Produk
                _buildCardWrapper(
                  children: [
                    const Text(
                      'Harga Produk',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Masukan Harga untuk produk(per-kilo) yang akan dijual',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildFieldLabel('Harga Surplus (Rp)'),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                      ),
                      decoration: InputDecoration(
                        prefixText: 'Rp ',
                        prefixStyle: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                        hintText: '1000',
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF047857),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Harga produk wajib diisi';
                        }
                        if (trimmed.contains('-')) {
                          return 'Harga tidak boleh bernilai negatif';
                        }
                        final cleaned = trimmed.replaceAll('.', '');
                        if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
                          return 'Masukkan harga menggunakan angka yang valid';
                        }
                        final parsed = int.tryParse(cleaned);
                        if (parsed == null || parsed < 0) {
                          return 'Masukkan harga menggunakan angka yang valid';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4. CARD: Stok & Jadwal Pengambilan Toko
                _buildCardWrapper(
                  children: [
                    // Stepper Jumlah Stok Tersedia (kg)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Text(
                                    'Jumlah Stok Tersedia(kg)',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.neutralColor,
                                    ),
                                  ),
                                  Text(
                                    ' *',
                                    style: TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Stok bahan siap disediakan hari ini',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            // Minus Button
                            InkWell(
                              onTap: () {
                                if (_stockKg > 0) {
                                  setState(() {
                                    _stockKg--;
                                  });
                                }
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: const Color(0xFFCBD5E1)),
                                ),
                                child: const Icon(
                                  Icons.remove_rounded,
                                  size: 18,
                                  color: AppTheme.neutralColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '$_stockKg',
                              style: const TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Plus Button
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _stockKg++;
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF047857),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(color: Color(0xFFF1F5F9), height: 24),

                    // Jadwal Pengambilan Toko
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Text(
                              'Jadwal Pengambilan Toko',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.neutralColor,
                              ),
                            ),
                            Text(
                              ' *',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          'WIB',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        // Box Mulai
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectTime(_pickupStartController),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Text(
                                    'Mulai',
                                    style: TextStyle(
                                      fontFamily: AppTheme.bodyFontFamily,
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _pickupStartController.text,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.neutralColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Box Selesai
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectTime(_pickupEndController),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Text(
                                    'Selesai',
                                    style: TextStyle(
                                      fontFamily: AppTheme.bodyFontFamily,
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _pickupEndController.text,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.neutralColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 5. CARD: Instruksi Kemasan
                _buildCardWrapper(
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Instruksi Kemasan',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                        Text(
                          ' *',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Pilih kebijakan ramah lingkungan gerai Anda',
                      style: TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        // Opsi 1: Kemasan Disediakan Toko
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _packagingInstruction =
                                    'Kemasan Disediakan Toko';
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _packagingInstruction ==
                                        'Kemasan Disediakan Toko'
                                    ? const Color(0xFF064E3B)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.storefront_rounded,
                                    size: 22,
                                    color: _packagingInstruction ==
                                            'Kemasan Disediakan Toko'
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Kemasan\nDisediakan Toko',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _packagingInstruction ==
                                              'Kemasan Disediakan Toko'
                                          ? Colors.white
                                          : AppTheme.neutralColor,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Opsi 2: Bawa Wadah Sendiri
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _packagingInstruction = 'Bawa Wadah Sendiri';
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _packagingInstruction ==
                                        'Bawa Wadah Sendiri'
                                    ? const Color(0xFF064E3B)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.shopping_bag_outlined,
                                    size: 22,
                                    color: _packagingInstruction ==
                                            'Bawa Wadah Sendiri'
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Bawa Wadah\nSendiri',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _packagingInstruction ==
                                              'Bawa Wadah Sendiri'
                                          ? Colors.white
                                          : AppTheme.neutralColor,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 6. CARD: Langsung Tayangkan ke Pembeli
                _buildCardWrapper(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFFDCFCE7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.visibility_outlined,
                            color: Color(0xFF047857),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Langsung Tayangkan ke Pembeli',
                                style: TextStyle(
                                  fontFamily: AppTheme.headingFontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.neutralColor,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Muncul di radius 5km aplikasi pembeli',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFontFamily,
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _publishDirectly,
                          activeThumbColor: const Color(0xFF047857),
                          onChanged: (val) {
                            setState(() {
                              _publishDirectly = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 7. TOMBOL AKSI UTAMA & SEKUNDER
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => _handleSave(asDraft: false),
                    icon: Icon(
                      _isEditMode
                          ? Icons.check_circle_outline_rounded
                          : Icons.cloud_upload_outlined,
                      size: 20,
                    ),
                    label: Text(
                      _isEditMode
                          ? 'Simpan Perubahan'
                          : 'Simpan & Publikasikan Produk Surplus',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF064E3B),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () {
                      if (_isEditMode) {
                        Navigator.of(context).pop(false);
                      } else {
                        _handleSave(asDraft: true);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      _isEditMode ? 'Batal' : 'Batal dan Simpan sebagai Draf',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
