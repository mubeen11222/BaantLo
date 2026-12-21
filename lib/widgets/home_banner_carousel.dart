import 'dart:async';
import 'package:flutter/material.dart';

class _BannerSlideData {
  final Color backgroundColor;
  final String badge;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final bool showLogoWatermark;
  final bool isBrowseAction;

  const _BannerSlideData({
    required this.backgroundColor,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.showLogoWatermark,
    required this.isBrowseAction,
  });
}

/// Auto-scrolling promotional carousel for BaantLo's Home screen.
class HomeBannerCarousel extends StatefulWidget {
  final VoidCallback onListItemTap;
  final VoidCallback onBrowseNearbyTap;

  const HomeBannerCarousel({
    super.key,
    required this.onListItemTap,
    required this.onBrowseNearbyTap,
  });

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  static const Color _amberGold = Color(0xFFF5B952);
  static const Color _deepForest = Color(0xFF143D30);
  static const Color _inactiveDot = Color(0xFFCBD5E1);
  static const String _logoAsset = 'assets/images/baantlo_logo.png';

  static const List<_BannerSlideData> _slides = [
    _BannerSlideData(
      backgroundColor: Color(0xFF143D30),
      badge: 'LOCAL P2P RENTALS',
      title: 'Got unused gear at home?',
      subtitle:
          'List tools, cameras, or camping gear and earn extra cash safely.',
      ctaLabel: 'Earn from idle items →',
      showLogoWatermark: true,
      isBrowseAction: false,
    ),
    _BannerSlideData(
      backgroundColor: Color(0xFF1E4D3B),
      badge: 'ISLAMABAD & RWP',
      title: 'Rent instead of buying',
      subtitle:
          'Need a DSLR for a trip or a drill for an hour? Borrow it nearby.',
      ctaLabel: 'Browse nearby →',
      showLogoWatermark: false,
      isBrowseAction: true,
    ),
    _BannerSlideData(
      backgroundColor: Color(0xFF0F2E24),
      badge: 'TRUSTED COMMUNITY',
      title: 'Jo paas hai, wo baant lo',
      subtitle:
          'Connect directly with verified neighbors and chat before booking.',
      ctaLabel: 'Start sharing →',
      showLogoWatermark: true,
      isBrowseAction: false,
    ),
  ];

  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % _slides.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  void _onPageChanged(int index) {
    if (_currentPage != index) {
      setState(() => _currentPage = index);
    }
    // Reset auto-scroll cadence after manual swipes so slides feel natural
    _startAutoSlide();
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 172,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _slides.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final slide = _slides[index];
              final onPressed = slide.isBrowseAction
                  ? widget.onBrowseNearbyTap
                  : widget.onListItemTap;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Container(
                  decoration: BoxDecoration(
                    color: slide.backgroundColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _deepForest.withValues(alpha: 0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      // Soft decorative circle glow
                      Positioned(
                        right: -28,
                        bottom: -28,
                        child: Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.07),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      // Subtle BaantLo logo watermark on slides 1 and 3
                      if (slide.showLogoWatermark)
                        Positioned(
                          right: 10,
                          bottom: 8,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: 0.12,
                              child: Image.asset(
                                _logoAsset,
                                width: 84,
                                height: 84,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                      // Slide Foreground Content
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _amberGold.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    slide.badge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: _amberGold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  slide.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  slide.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.32,
                                    color: Colors.white.withValues(alpha: 0.80),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton(
                              onPressed: onPressed,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _amberGold,
                                foregroundColor: _deepForest,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: Text(
                                slide.ctaLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Centered Animated Pill Indicator Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isActive = index == _currentPage;
            return GestureDetector(
              onTap: () {
                if (!_pageController.hasClients) return;
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeInOut,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isActive ? _deepForest : _inactiveDot,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
