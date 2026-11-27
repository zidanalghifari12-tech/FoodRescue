import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/data/mock_otp_service.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart';
import 'package:foodrescue/features/seller/presentation/pages/seller_main_screen.dart';

class SellerOtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const SellerOtpVerificationScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  State<SellerOtpVerificationScreen> createState() =>
      _SellerOtpVerificationScreenState();
}

class _SellerOtpVerificationScreenState
    extends State<SellerOtpVerificationScreen> {
  static const int _otpLength = 6;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _countdownTimer;
  int _secondsRemaining = 47; // Sesuai tampilan screenshot (00:47)
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());

    for (int i = 0; i < _otpLength; i++) {
      final index = i;
      _focusNodes[index].onKeyEvent = (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace) {
          if (_controllers[index].text.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
            _controllers[index - 1].clear();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      };
    }

    // Beri nilai awal 3 digit pertama seperti pada screenshot ('7', '4', '2')
    // dan fokuskan otomatis ke kotak ke-4 (index 3) agar sangat identik dengan screenshot!
    _controllers[0].text = '7';
    _controllers[1].text = '4';
    _controllers[2].text = '2';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNodes[3].requestFocus();
      }
    });

    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _currentOtp => _controllers.map((c) => c.text).join();

  void _onOtpChanged(String value, int index) {
    setState(() {
      _errorMessage = null;
    });

    if (value.isNotEmpty) {
      if (value.length > 1) {
        // Ambil karakter terakhir jika pengguna mengetik cepat
        _controllers[index].text = value.substring(value.length - 1);
        _controllers[index].selection = TextSelection.collapsed(
          offset: _controllers[index].text.length,
        );
      }

      // Pindah ke kotak berikutnya jika belum di ujung
      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        // Jika kotak terakhir terisi, unfocus
        _focusNodes[index].unfocus();
      }
    }
  }

  Widget _buildOtpBox(int index) {
    return AnimatedBuilder(
      animation: _focusNodes[index],
      builder: (context, _) {
        final isFocused = _focusNodes[index].hasFocus;
        final isFilled = _controllers[index].text.isNotEmpty;

        return Container(
          width: 44,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isFocused ? Colors.white : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isFocused
                  ? const Color(0xFF047857)
                  : (isFilled
                      ? const Color(0xFFE2E8F0)
                      : Colors.transparent),
              width: isFocused ? 2 : 1,
            ),
          ),
          child: TextField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 1,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: const TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
            onChanged: (val) => _onOtpChanged(val, index),
          ),
        );
      },
    );
  }

  Future<void> _handleVerify() async {
    final otp = _currentOtp;
    if (otp.length < _otpLength) {
      setState(() {
        _errorMessage = 'Harap lengkapi 6 digit kode OTP';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final isValid = await MockOtpService.verifyOtp(
      phoneNumber: widget.phoneNumber,
      otpCode: otp,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (isValid) {
      final authRes = await AuthManager().loginWithWhatsApp(
        phoneNumber: widget.phoneNumber,
        expectedRole: UserRole.seller,
      );

      if (!mounted) return;

      if (!authRes.success) {
        setState(() {
          _errorMessage = authRes.errorMessage ?? 'Gagal masuk sebagai penjual.';
        });
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SellerMainScreen()),
        (route) => false,
      );
    } else {
      setState(() {
        _errorMessage = 'Kode OTP tidak valid atau telah kedaluwarsa';
      });
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Harap tunggu $_secondsRemaining detik sebelum meminta kode baru.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _secondsRemaining = 60;
      _errorMessage = null;
    });
    _startCountdown();

    await MockOtpService.resendOtp(widget.phoneNumber);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode OTP baru telah dikirimkan ke WhatsApp Anda!'),
          backgroundColor: AppTheme.primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showHelpBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bantuan Verifikasi OTP',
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
            const Text(
              '1. Pastikan nomor WhatsApp Anda aktif dan memiliki koneksi internet.\n'
              '2. Kode verifikasi resmi hanya dikirimkan oleh nomor Food Rescue.\n'
              '3. Jangan pernah membagikan kode OTP kepada siapa pun.\n'
              '4. Jika kode tidak masuk setelah 1 menit, gunakan opsi Kirim Ulang Kode.',
              style: TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 12.5,
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Menghubungkan ke Customer Service Food Rescue...'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.headset_mic_outlined, size: 18),
                label: const Text(
                  'Hubungi CS WhatsApp',
                  style: TextStyle(fontFamily: AppTheme.headingFontFamily),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedTime =
        '00:${_secondsRemaining.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.neutralColor,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: const Text(
          'Masuk Penjual',
          style: TextStyle(
            fontFamily: AppTheme.headingFontFamily,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.neutralColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),

              // Two-tone Lingkaran Icon WhatsApp
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE2F5EA),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Color(0xFF047857),
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Judul & Subjudul
              Center(
                child: Text(
                  'Verifikasi WhatsApp',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontFamily: AppTheme.headingFontFamily,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neutralColor,
                        fontSize: 20,
                      ),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Masukkan 6 digit kode OTP yang telah kami kirimkan ke nomor WhatsApp Anda:',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Chip Badge Nomor HP & Tombol Ubah
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.phone_rounded,
                        color: Color(0xFF047857),
                        size: 15,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.phoneNumber,
                        style: const TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.neutralColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Ubah',
                          style: TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // White Card Form OTP
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 22,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Kode Verifikasi (OTP)',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.neutralColor,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 6 OTP Box Inputs
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        _otpLength,
                        (index) => _buildOtpBox(index),
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontFamily: AppTheme.bodyFontFamily,
                          fontSize: 11.5,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Keterangan Aman Berlaku 5 Menit
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: Color(0xFF64748B),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Kode aman berlaku 5 menit',
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Countdown Kirim Ulang
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Kirim ulang kode dalam ',
                          style: const TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          formattedTime,
                          style: const TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Tombol Kirim Ulang Kode WhatsApp
                    GestureDetector(
                      onTap: _handleResend,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sync_rounded,
                            size: 15,
                            color: _secondsRemaining == 0
                                ? const Color(0xFF047857)
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Kirim Ulang Kode WhatsApp',
                            style: TextStyle(
                              fontFamily: AppTheme.headingFontFamily,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _secondsRemaining == 0
                                  ? const Color(0xFF047857)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Tombol: Verifikasi & Masuk ->
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleVerify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF047857),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor:
                                      AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    'Verifikasi & Masuk',
                                    style: TextStyle(
                                      fontFamily: AppTheme.headingFontFamily,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Bantuan Verifikasi Link
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Tidak menerima kode? ',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  GestureDetector(
                    onTap: _showHelpBottomSheet,
                    child: const Text(
                      'Butuh bantuan verifikasi?',
                      style: TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Pill Button: Bantuan CS Siaga 24 Jam
              Center(
                child: InkWell(
                  onTap: _showHelpBottomSheet,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.headset_mic_outlined,
                          size: 14,
                          color: Color(0xFF475569),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Bantuan CS Siaga 24 Jam',
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
