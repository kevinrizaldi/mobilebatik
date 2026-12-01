import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/cart_store.dart';
import '../services/api_client.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/batik_header_logo.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _featuredProducts = [];
  List<Map<String, dynamic>> _bannerProducts = [];
  bool _isLoading = true;
  String? _errorMessage;
  DateTime? _lastBackPressed;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
    CartStore.instance.syncFromServer();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ProductService.instance.fetchCategoryObjects(),
        ProductService.instance.fetchProducts(featured: true),
        ProductService.instance.fetchProducts(sort: 'latest'),
      ]);

      if (!mounted) return;
      final featured = results[1];
      final latest = results[2];

      // Sesuai logika Laravel web (web.php:58-85):
      // Banner memprioritaskan produk utama (featured), jika < 4 disuplemen dengan produk terbaru.
      final bannerList = <Map<String, dynamic>>[...featured];
      if (bannerList.length < 4) {
        final existingIds = bannerList.map((p) => p['id']).toSet();
        for (final p in latest) {
          if (!existingIds.contains(p['id'])) {
            bannerList.add(p);
            if (bannerList.length >= 4) break;
          }
        }
      }

      setState(() {
        _categories = results[0];
        _featuredProducts = featured;
        _bannerProducts = bannerList;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final pad = r.pagePaddingH;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        final last = _lastBackPressed;
        if (last != null && now.difference(last) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressed = now;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tekan kembali sekali lagi untuk keluar'),
          ),
        );
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgWarm,
        appBar: _buildAppBar(context, r),
        bottomNavigationBar: const BottomNavBar(currentIndex: 0),
        body: CustomScrollView(
          slivers: [
            // Hero Banner (Carousel Produk Unggulan Sesuai Laravel Web)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 12, pad, 0),
                child: _HeroBanner(
                  r: r,
                  products: _bannerProducts,
                  isLoading: _isLoading,
                ),
              ),
            ),

            // Category Section
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: r.sectionSpacing),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Jelajahi Koleksi',
                              style: GoogleFonts.outfit(
                                fontSize: r.fontLg,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => context.go('/katalog'),
                            child: Text(
                              'Lihat semua',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: r.fontSm,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.terracotta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: r.spacingMd),
                    SizedBox(
                      height: r.categoryCardHeight,
                      child: _categories.isEmpty
                          ? ListView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: pad),
                              children: [
                                _CategoryCard(
                                  r: r,
                                  label: 'Baju Batik',
                                  imageUrl: '',
                                ),
                                SizedBox(width: r.spacingSm),
                                _CategoryCard(
                                  r: r,
                                  label: 'Kain Batik',
                                  imageUrl: '',
                                ),
                                SizedBox(width: r.spacingSm),
                                _CategoryCard(
                                  r: r,
                                  label: 'Olahan Kain Sisa',
                                  imageUrl: '',
                                ),
                              ],
                            )
                          : ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: pad),
                              itemCount: _categories.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(width: r.spacingSm),
                              itemBuilder: (context, index) {
                                final cat = _categories[index];
                                return _CategoryCard(
                                  r: r,
                                  label: cat['name']?.toString() ?? 'Batik',
                                  imageUrl: cat['image_url']?.toString() ?? '',
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Featured Products header
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  r.sectionSpacing,
                  pad,
                  r.spacingMd,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Produk Utama',
                        style: GoogleFonts.outfit(
                          fontSize: r.fontLg,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => context.go('/katalog'),
                      child: Text(
                        'Lihat semua',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.terracotta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Product Grid (responsive columns)
            if (_isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.terracotta,
                    ),
                  ),
                ),
              )
            else if (_errorMessage != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: pad, vertical: 32),
                  child: Column(
                    children: [
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          color: AppTheme.textSubtle,
                        ),
                      ),
                      SizedBox(height: r.spacingSm),
                      ElevatedButton(
                        onPressed: _loadHomeData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                        ),
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (_featuredProducts.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, 32),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 36,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(r.cardRadius),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Belum ada Produk Utama yang dipilih.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: r.fontSm,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Admin dapat memilih maksimal 8 produk utama melalui panel website.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: r.fontXs,
                            color: AppTheme.textSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, 32),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.productGridColumns,
                    childAspectRatio: r.productGridAspectRatio,
                    crossAxisSpacing: r.spacingMd,
                    mainAxisSpacing: r.spacingMd,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final p = _featuredProducts[index];
                      return _ProductCard(
                        r: r,
                        name: p['name']?.toString() ?? '',
                        price: p['price']?.toString() ?? 'Rp 0',
                        originalPrice: p['originalPrice']?.toString(),
                        discountPercent:
                            (p['discountPercent'] as num?)?.toInt() ?? 0,
                        rating: p['rating']?.toString() ?? '5.0',
                        sold: p['sold']?.toString() ?? '0',
                        imageUrl: p['imageUrl']?.toString() ?? '',
                        isFeatured: p['isFeatured'] == true,
                        onTap: () => context.push('/detail-produk', extra: p),
                      );
                    },
                    childCount: _featuredProducts.length > 8
                        ? 8
                        : _featuredProducts.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, Responsive r) {
    return AppBar(
      backgroundColor: AppTheme.bgWarm,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      toolbarHeight: r.isMedium || r.isLarge || r.isXLarge ? 64 : 56,
      title: BatikAppBarLogo(
        titleFontSize: r.fontMd,
        subtitleFontSize: r.fontXs,
        spacing: r.spacingSm,
      ),
      actions: [
        NotificationButton(
          padding: EdgeInsets.only(right: r.pagePaddingH),
        ),
      ],
    );
  }
}

// ─── Hero Banner (Carousel Produk Unggulan Sesuai Laravel Web) ───────────────
class _HeroBanner extends StatefulWidget {
  final Responsive r;
  final List<Map<String, dynamic>> products;
  final bool isLoading;

  const _HeroBanner({
    required this.r,
    required this.products,
    required this.isLoading,
  });

  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> {
  late final PageController _pageController;
  Timer? _autoplayTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoplay();
  }

  @override
  void didUpdateWidget(covariant _HeroBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products.length != widget.products.length) {
      _startAutoplay();
    }
  }

  @override
  void dispose() {
    _autoplayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoplay() {
    _autoplayTimer?.cancel();
    final count = _slideCount;
    if (count > 1) {
      _autoplayTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
        if (!_pageController.hasClients) return;
        final nextIndex = (_currentIndex + 1) % count;
        _pageController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        );
      });
    }
  }

  void _goToSlide(int index) {
    final count = _slideCount;
    if (count <= 1 || !_pageController.hasClients) return;
    final target = (index + count) % count;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  List<Map<String, dynamic>> get _bannerItems {
    if (widget.products.isEmpty) return const [];
    return widget.products.take(4).toList();
  }

  int get _slideCount => _bannerItems.isNotEmpty ? _bannerItems.length : 1;

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final items = _bannerItems;

    if (widget.isLoading && items.isEmpty) {
      return Container(
        height: r.bannerHeight,
        decoration: BoxDecoration(
          color: AppTheme.inputBg,
          borderRadius: BorderRadius.circular(r.cardRadius),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            color: AppTheme.terracotta,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return _buildStaticFallback(r);
    }

    return Container(
      height: r.bannerHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.cardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r.cardRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // PageView Slider
            PageView.builder(
              controller: _pageController,
              itemCount: items.length,
              onPageChanged: (idx) {
                setState(() => _currentIndex = idx);
              },
              itemBuilder: (context, index) {
                final product = items[index];
                final name = product['name']?.toString() ?? 'Batik Nusantara';
                final price = product['price']?.toString() ?? 'Rp 0';
                final originalPrice = product['originalPrice']?.toString();
                final discountPercent =
                    (product['discountPercent'] as num?)?.toInt() ?? 0;
                final imageUrl = product['imageUrl']?.toString() ?? '';

                return GestureDetector(
                  onTap: () => context.push('/detail-produk', extra: product),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background Image
                      imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (_, _, _) => _fallbackImage(),
                            )
                          : _fallbackImage(),

                      // Gradient Overlay (identik dengan welcome.blade.php web Laravel)
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Color(0x591F1916), // 35% opacity
                              Color(0xF21F1916), // 95% opacity
                            ],
                            stops: [0.35, 0.65, 1.0],
                          ),
                        ),
                      ),

                      // Text Content at Bottom Left
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 26,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: r.isLandscape && r.isMobile ? 22 : 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.15,
                                letterSpacing: -0.3,
                                shadows: const [
                                  Shadow(
                                    color: Colors.black87,
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  price,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 6,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                ),
                                if (originalPrice != null &&
                                    originalPrice.isNotEmpty) ...[
                                  Text(
                                    originalPrice,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white70,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: Colors.white70,
                                    ),
                                  ),
                                  if (discountPercent > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.errorRed,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Diskon $discountPercent%',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Bottom Indicators (Pill active, Dots inactive - identik dengan web)
            if (items.length > 1)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(items.length, (idx) {
                    final isActive = idx == _currentIndex;
                    return GestureDetector(
                      onTap: () => _goToSlide(idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 28 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: isActive
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    return Container(
      color: AppTheme.primaryDark,
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          color: Colors.white54,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildStaticFallback(Responsive r) {
    return Container(
      height: r.bannerHeight,
      decoration: BoxDecoration(
        color: AppTheme.primaryDark,
        borderRadius: BorderRadius.circular(r.cardRadius),
      ),
      child: Center(
        child: Text(
          'Koleksi Batik Nusantara',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ─── Category Card ───────────────────────────────────────────────────────────
class _CategoryCard extends StatelessWidget {
  final Responsive r;
  final String label;
  final String imageUrl;

  const _CategoryCard({
    required this.r,
    required this.label,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/katalog'),
      child: SizedBox(
        width: r.categoryCardWidth,
        height: r.categoryCardHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r.cardRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: AppTheme.inputBg,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.terracotta,
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppTheme.terracottaLight,
                  child: const Center(
                    child: Icon(
                      Icons.category_rounded,
                      color: AppTheme.terracotta,
                      size: 24,
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(r.spacingSm),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Product Card ─────────────────────────────────────────────────────────────
class _ProductCard extends StatelessWidget {
  final Responsive r;
  final String name;
  final String price;
  final String? originalPrice;
  final int discountPercent;
  final String rating;
  final String sold;
  final String imageUrl;
  final bool isFeatured;
  final VoidCallback onTap;

  const _ProductCard({
    required this.r,
    required this.name,
    required this.price,
    this.originalPrice,
    this.discountPercent = 0,
    required this.rating,
    required this.sold,
    required this.imageUrl,
    this.isFeatured = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(r.cardRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image (1:1 square ratio)
            AspectRatio(
              aspectRatio: 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(r.cardRadius),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          color: AppTheme.inputBg,
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.terracotta,
                              ),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppTheme.terracottaLight,
                        child: const Center(
                          child: Icon(
                            Icons.checkroom_rounded,
                            size: 32,
                            color: AppTheme.terracotta,
                          ),
                        ),
                      ),
                    ),

                    if (isFeatured)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.spacingSm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1C130D),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'Produk Utama',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: r.fontXs - 1,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFE5C38E),
                            ),
                          ),
                        ),
                      ),

                    if (originalPrice != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.spacingSm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.errorRed,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            discountPercent > 0
                                ? 'Diskon $discountPercent%'
                                : 'PROMO',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: r.fontXs - 1,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Product info
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(r.spacingSm, 8, r.spacingSm, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: r.fontSm,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMain,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            price,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: r.fontLg - 1,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (originalPrice != null) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              originalPrice!,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: r.fontXs,
                                color: AppTheme.textSubtle,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: AppTheme.textSubtle,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: r.spacingXs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: r.iconSm - 4,
                                color: const Color(0xFFF59E0B),
                              ),
                              SizedBox(width: r.spacingXs),
                              Text(
                                rating,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: r.fontXs + 1,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                              SizedBox(width: r.spacingXs),
                              Flexible(
                                child: Text(
                                  '| $sold terjual',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: r.fontXs,
                                    color: AppTheme.textSubtle,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryDark,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
