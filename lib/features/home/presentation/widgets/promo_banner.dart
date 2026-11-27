import 'dart:async';
import 'package:flutter/material.dart';
import 'package:foodrescue/core/theme/app_theme.dart';

class PromoBannerSlideData {
  final String badgeText;
  final IconData? badgeIcon;
  final bool isAccentBadge;
  final String title;
  final String description;
  final String ctaLabel;
  final IconData ctaIcon;
  final bool showDynamicPrice;

  const PromoBannerSlideData({
    required this.badgeText,
    this.badgeIcon,
    this.isAccentBadge = false,
    required this.title,
    required this.description,
    required this.ctaLabel,
    required this.ctaIcon,
    this.showDynamicPrice = false,
  });
}

class PromoBanner extends StatefulWidget {
  final VoidCallback? onCheckSurplusTap;
  final VoidCallback? onExploreSurplusTap;
  final VoidCallback? onViewCategoriesTap;
  final VoidCallback? onStartNowTap;
  final int? lowestPricePerKg;
  final bool isActive;
  final bool enableAutoSlide;
  final Duration autoSlideInterval;

  const PromoBanner({
    super.key,
    this.onCheckSurplusTap,
    this.onExploreSurplusTap,
    this.onViewCategoriesTap,
    this.onStartNowTap,
    this.lowestPricePerKg,
    this.isActive = true,
    this.enableAutoSlide = true,
    this.autoSlideInterval = const Duration(seconds: 4),
  });

  static const List<PromoBannerSlideData> slides = [
    PromoBannerSlideData(
      badgeText: 'Hemat s.d 70%',
      isAccentBadge: true,
      title: 'Halo, Peternakan Berkah 🌾',
      description:
          'Dapatkan surplus pakan cepat dari pasar dan resto lokal sekitar Bandar Lampung.',
      ctaLabel: 'Cek Surplus Hari Ini',
      ctaIcon: Icons.local_shipping_outlined,
      showDynamicPrice: true,
    ),
    PromoBannerSlideData(
      badgeText: 'Surplus Tersedia',
      badgeIcon: Icons.inventory_2_outlined,
      title: 'Temukan Surplus Pakan Hari Ini',
      description:
          'Berbagai pilihan surplus pangan untuk kebutuhan pakan ternak tersedia dari penjual lokal.',
      ctaLabel: 'Jelajahi Surplus',
      ctaIcon: Icons.explore_outlined,
    ),
    PromoBannerSlideData(
      badgeText: 'Food Rescue',
      badgeIcon: Icons.eco_outlined,
      title: 'Selamatkan Pangan, Beri Manfaat 🌱',
      description:
          'Manfaatkan surplus pangan yang masih layak untuk menjadi sumber pakan ternak.',
      ctaLabel: 'Lihat Kategori',
      ctaIcon: Icons.category_outlined,
    ),
    PromoBannerSlideData(
      badgeText: 'Mudah & Praktis',
      badgeIcon: Icons.flash_on_outlined,
      title: 'Cari, Pesan, dan Ambil!',
      description:
          'Temukan surplus di sekitar Anda, lakukan pemesanan, dan ambil langsung dari penjual.',
      ctaLabel: 'Mulai Sekarang',
      ctaIcon: Icons.arrow_forward_rounded,
    ),
  ];

  @override
  State<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<PromoBanner> with WidgetsBindingObserver {
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;
  bool _isPausedByLifecycle = false;
  bool _isUserInteracting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    WidgetsBinding.instance.addObserver(this);
    _syncAutoSlideTimer();
  }

  @override
  void didUpdateWidget(covariant PromoBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive ||
        oldWidget.enableAutoSlide != widget.enableAutoSlide ||
        oldWidget.autoSlideInterval != widget.autoSlideInterval) {
      _syncAutoSlideTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldPause = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (_isPausedByLifecycle != shouldPause) {
      _isPausedByLifecycle = shouldPause;
      _syncAutoSlideTimer();
    }
  }

  void _syncAutoSlideTimer() {
    _stopAutoSlideTimer();
    if (!mounted ||
        !widget.enableAutoSlide ||
        !widget.isActive ||
        _isPausedByLifecycle ||
        _isUserInteracting) {
      return;
    }

    _autoSlideTimer = Timer.periodic(widget.autoSlideInterval, (_) {
      if (!mounted ||
          !_pageController.hasClients ||
          _isUserInteracting ||
          _isPausedByLifecycle ||
          !widget.isActive) {
        return;
      }
      final nextPage = (_currentPage + 1) % PromoBanner.slides.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _stopAutoSlideTimer() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = null;
  }

  @override
  void dispose() {
    _stopAutoSlideTimer();
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  VoidCallback _resolveCtaCallback(BuildContext context, int slideIndex) {
    switch (slideIndex) {
      case 0:
        return widget.onCheckSurplusTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Menampilkan surplus pakan hari ini...'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            };
      case 1:
        return widget.onExploreSurplusTap ??
            widget.onCheckSurplusTap ??
            () {};
      case 2:
        return widget.onViewCategoriesTap ??
            widget.onCheckSurplusTap ??
            () {};
      case 3:
      default:
        return widget.onStartNowTap ??
            widget.onExploreSurplusTap ??
            widget.onCheckSurplusTap ??
            () {};
    }
  }

  Widget _buildSlideBadge(PromoBannerSlideData slide) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: slide.isAccentBadge
              ? const Color(0xFFFEF3C7)
              : Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (slide.badgeIcon != null) ...[
              Icon(
                slide.badgeIcon,
                size: 11,
                color: slide.isAccentBadge
                    ? const Color(0xFF92400E)
                    : Colors.white,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              slide.badgeText,
              style: TextStyle(
                fontFamily: AppTheme.headingFontFamily,
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: slide.isAccentBadge
                    ? const Color(0xFF92400E)
                    : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicPriceWidget(int? lowestPricePerKg) {
    return Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              lowestPricePerKg == null ? 'Program' : 'Mulai dari',
              style: TextStyle(
                fontFamily: AppTheme.bodyFontFamily,
                fontSize: 9.5,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            RichText(
              text: TextSpan(
                text: lowestPricePerKg == null
                    ? 'Zero-Waste'
                    : (lowestPricePerKg == 0
                        ? 'Gratis'
                        : 'Rp${_formatNumber(lowestPricePerKg)}'),
                style: const TextStyle(
                  fontFamily: AppTheme.headingFontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFA7F3D0),
                ),
                children: [
                  if (lowestPricePerKg != null && lowestPricePerKg > 0)
                    const TextSpan(
                      text: '/kg',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    )
                  else if (lowestPricePerKg == null)
                    const TextSpan(
                      text: ' Pakan',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlideContent(BuildContext context, int index) {
    final slide = PromoBanner.slides[index];
    final ctaCallback = _resolveCtaCallback(context, index);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSlideBadge(slide),
          const SizedBox(height: 2),
          Text(
            slide.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTheme.headingFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            slide.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.bodyFontFamily,
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.3,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: Key('promo_cta_$index'),
                      onTap: ctaCallback,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              slide.ctaLabel,
                              style: const TextStyle(
                                fontFamily: AppTheme.headingFontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(
                              slide.ctaIcon,
                              size: 14,
                              color: AppTheme.primaryColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (slide.showDynamicPrice) ...[
                const SizedBox(width: 8),
                _buildDynamicPriceWidget(widget.lowestPricePerKg),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDotsIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(PromoBanner.slides.length, (index) {
        final isActive = index == _currentPage;
        return GestureDetector(
          key: Key('promo_dot_$index'),
          onTap: () {
            if (_pageController.hasClients) {
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
              );
              _syncAutoSlideTimer();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: isActive ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    final slideAreaHeight = 148.0 * textScale;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 6.0),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF059669),
              Color(0xFF047857),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF059669).withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: slideAreaHeight,
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification &&
                      notification.dragDetails != null) {
                    if (!_isUserInteracting) {
                      _isUserInteracting = true;
                      _stopAutoSlideTimer();
                    }
                  } else if (notification is ScrollEndNotification) {
                    if (_isUserInteracting) {
                      _isUserInteracting = false;
                      _syncAutoSlideTimer();
                    }
                  }
                  return false;
                },
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: PromoBanner.slides.length,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemBuilder: _buildSlideContent,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: _buildDotsIndicator(),
            ),
          ],
        ),
      ),
    );
  }
}
