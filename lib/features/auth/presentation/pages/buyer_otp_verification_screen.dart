import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/auth/data/mock_otp_service.dart';
import 'package:foodrescue/features/auth/models/auth_user_model.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';

class BuyerOtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const BuyerOtpVerificationScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  State<BuyerOtpVerificationScreen> createState() =>
      _BuyerOtpVerificationScreenState();
}

class _BuyerOtpVerificationScreenState
    extends State<BuyerOtpVerificationScreen> {
  static const int _otpLength = 6;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _countdownTimer;
  int _secondsRemaining = 47;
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

    // Beri nilai awal 3 digit pertama ('7', '4', '2') konsisten dengan alur simulasi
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

  String _formatMaskedPhone(String raw) {
    if (raw.length <= 6) return raw;
    // Samarkan bagian tengah nomor: +62 812-****-7890
    final parts = raw.split(' ');
    if (parts.length >= 2) {
      final prefix = parts[0];
      final number = parts.sublist(1).join();
      if (number.length >= 8) {
        final start = number.substring(0, 3);
        final end = number.substring(number.length - 4);
        return '$prefix $start-****-$end';
      }
    }
    return raw;
  }

  void _onOtpChanged(String value, int index) {
    setState(() {
      _errorMessage = null;
    });

    if (value.isNotEmpty) {
      if (value.length > 1) {
        _controllers[index].text = value.substring(value.length - 1);
        _controllers[index].selection = TextSelection.collapsed(
          offset: _controllers[index].text.length,
        );
      }

      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _errorMessage != null
                  ? const Color(0xFFEF4444)
                  : isFocused
                      ? const Color(0xFF047857)
                      : isFilled
                          ? const Color(0xFF10B981)
                          : const Color(0xFFE2E8F0),
              width: isFocused || _errorMessage != null ? 2 : 1.5,
            ),
            boxShadow: isFocused
                ? [
                    BoxShadow(
                      color: const Color(0xFF047857).withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: TextFormField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            style: const TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.neutralColor,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              counterText: '',
            ),
            onChanged: (val) => _onOtpChanged(val, index),
          ),
        );
      },
    );
  }

  Future<void> _handleVerify() async {
    final otp = _currentOtp;
    if (otp.length != _otpLength) {
      setState(() {
        _errorMessage = 'Harap masukkan 6 digit kode OTP';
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

    if (isValid) {
      // Validasi dan simpan sesi sebagai Buyer
      final authResult = await AuthManager().loginWithWhatsApp(
        phoneNumber: widget.phoneNumber,
        expectedRole: UserRole.buyer,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (authResult.success) {
        // Navigasi khusus dan eksklusif ke Home Pembeli
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const BuyerHomeScreen()),
          (route) => false,
        );
      } else {
        setState(() {
          _errorMessage = authResult.errorMessage ?? 'Gagal memverifikasi akun pembeli';
        });
      }
    } else {
      setState(() {
        _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    final maskedPhone = _formatMaskedPhone(widget.phoneNumber);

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
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Verifikasi Akun Pembeli',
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
              // Icon Ilustrasi WhatsApp Bulat
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      color: Color(0xFF047857),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Judul Halaman
              const Center(
                child: Text(
                  'Verifikasi Nomor WhatsApp',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.headingFontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.neutralColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Deskripsi Nomor Tersamarkan
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      text: 'Kode verifikasi telah dikirimkan ke nomor WhatsApp Anda di ',
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 13,
                        color: Color(0xFF64748B),
                        height: 1.45,
                      ),
                      children: [
                        TextSpan(
                          text: maskedPhone,
                          style: const TextStyle(
                            fontFamily: AppTheme.headingFontFamily,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.neutralColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Baris Kotak Input OTP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_otpLength, (index) => _buildOtpBox(index)),
              ),

              // Error Message jika ada
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 15,
                      color: Color(0xFFEF4444),
                    ),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontFamily: AppTheme.bodyFontFamily,
                        fontSize: 12,
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              // Countdown & Kirim Ulang
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Tidak menerima kode? ',
                    style: TextStyle(
                      fontFamily: AppTheme.bodyFontFamily,
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  if (_secondsRemaining > 0)
                    Text(
                      'Kirim ulang (${_secondsRemaining.toString().padLeft(2, '0')}s)',
                      style: const TextStyle(
                        fontFamily: AppTheme.headingFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF94A3B8),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: _handleResend,
                      child: const Text(
                        'Kirim Ulang Kode',
                        style: TextStyle(
                          fontFamily: AppTheme.headingFontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 28),

              // Tombol Verifikasi Utama
              SizedBox(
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
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              'Verifikasi & Masuk',
                              style: TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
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
