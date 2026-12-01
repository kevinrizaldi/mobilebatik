import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_client.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/batik_header_logo.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_button.dart';

class KatalogScreen extends StatefulWidget {
  const KatalogScreen({super.key});

  @override
  State<KatalogScreen> createState() => _KatalogScreenState();
}

class _KatalogScreenState extends State<KatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';
  String _selectedSort = 'Paling Sesuai';
  String _selectedPriceRange = 'Semua Harga';
  List<String> _categories = [
    'Semua',
    'Baju Batik',
    'Kain Batik',
    'Olahan Kain',
    'Aksesoris',
  ];
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final sortParam = switch (_selectedSort) {
        'Harga Terendah' => 'price_low',
        'Harga Tertinggi' => 'price_high',
        'Terbaru' => 'latest',
        _ => 'latest',
      };

      final results = await Future.wait([
        ProductService.instance.fetchCategories(),
        ProductService.instance.fetchProducts(sort: sortParam),
      ]);

      if (!mounted) return;
      final fetchedCategories = results[0] as List<String>;
      final fetchedProducts = results[1] as List<Map<String, dynamic>>;

      setState(() {
        if (fetchedCategories.length > 1) {
          _categories = fetchedCategories;
        }
        _products = fetchedProducts;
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

  List<Map<String, dynamic>> get _filteredProducts {
    var list = _selectedCategory == 'Semua'
        ? List<Map<String, dynamic>>.from(_products)
        : _products.where((p) => p['category'] == _selectedCategory).toList();

    if (_selectedPriceRange != 'Semua Harga') {
      list = list.where((p) {
        final price = (p['rawPrice'] is num)
            ? (p['rawPrice'] as num).toDouble()
            : double.tryParse('${p['rawPrice']}') ?? 0;
        return switch (_selectedPriceRange) {
          '< Rp 200.000' => price < 200000,
          'Rp 200rb - Rp 400rb' => price >= 200000 && price <= 400000,
          '> Rp 400.000' => price > 400000,
          _ => true,
        };
      }).toList();
    }

    final q = _searchController.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((p) {
        final name = (p['name']?.toString() ?? '').toLowerCase();
        final cat = (p['category']?.toString() ?? '').toLowerCase();
        return name.contains(q) || cat.contains(q);
      }).toList();
    }

    if (_selectedSort == 'Rating Tertinggi') {
      list.sort((a, b) {
        final ra = double.tryParse('${a['rating']}') ?? 0;
        final rb = double.tryParse('${b['rating']}') ?? 0;
        return rb.compareTo(ra);
      });
    } else if (_selectedSort == 'Harga Terendah') {
      list.sort((a, b) {
        final pa = (a['rawPrice'] is num) ? (a['rawPrice'] as num) : 0;
        final pb = (b['rawPrice'] is num) ? (b['rawPrice'] as num) : 0;
        return pa.compareTo(pb);
      });
    } else if (_selectedSort == 'Harga Tertinggi') {
      list.sort((a, b) {
        final pa = (a['rawPrice'] is num) ? (a['rawPrice'] as num) : 0;
        final pb = (b['rawPrice'] is num) ? (b['rawPrice'] as num) : 0;
        return pb.compareTo(pa);
      });
    }

    return list;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet(BuildContext context) {
    final r = Responsive.of(context);
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.cardRadius)),
      ),
      backgroundColor: AppTheme.bgWarm,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          r.spacingLg,
          r.spacingMd,
          r.spacingLg,
          r.spacingLg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: r.spacingMd),
              Row(
                children: [
                  Text(
                    'Rentang Harga',
                    style: GoogleFonts.outfit(
                      fontSize: r.fontLg,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const Spacer(),
                  if (_selectedPriceRange != 'Semua Harga' ||
                      _selectedSort != 'Paling Sesuai')
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedPriceRange = 'Semua Harga';
                          _selectedSort = 'Paling Sesuai';
                        });
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        'Reset',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.terracotta,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: r.spacingSm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  'Semua Harga',
                  '< Rp 200.000',
                  'Rp 200rb - Rp 400rb',
                  '> Rp 400.000',
                ].map((range) {
                  final active = _selectedPriceRange == range;
                  return ChoiceChip(
                    label: Text(
                      range,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: r.fontSm,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? Colors.white : AppTheme.textMain,
                      ),
                    ),
                    selected: active,
                    selectedColor: AppTheme.primaryBlack,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: active
                          ? AppTheme.primaryBlack
                          : AppTheme.borderLight,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedPriceRange = range);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: r.spacingMd),
              Text(
                'Urutkan',
                style: GoogleFonts.outfit(
                  fontSize: r.fontLg,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMain,
                ),
              ),
              SizedBox(height: r.spacingSm),
              ...[
                'Paling Sesuai',
                'Harga Terendah',
                'Harga Tertinggi',
                'Rating Tertinggi',
                'Terbaru',
              ].map(
                (sort) => ListTile(
                  title: Text(
                    sort,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: r.fontMd,
                      fontWeight: _selectedSort == sort
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: _selectedSort == sort
                          ? AppTheme.terracotta
                          : AppTheme.textMuted,
                    ),
                  ),
                  trailing: _selectedSort == sort
                      ? Icon(
                          Icons.check_rounded,
                          color: AppTheme.terracotta,
                          size: r.iconSm,
                        )
                      : null,
                  onTap: () {
                    setState(() => _selectedSort = sort);
                    Navigator.pop(ctx);
                    if (sort != 'Rating Tertinggi') {
                      _loadCatalog();
                    }
                  },
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              SizedBox(height: r.spacingMd),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final pad = r.pagePaddingH;
    final filtered = _filteredProducts;

    return Scaffold(
      backgroundColor: AppTheme.bgWarm,
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      appBar: AppBar(
        backgroundColor: AppTheme.bgWarm,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: BatikAppBarLogo(
          titleFontSize: r.fontMd,
          subtitleFontSize: r.fontXs,
          spacing: r.spacingSm,
        ),
        actions: [
          NotificationButton(
            padding: EdgeInsets.only(right: pad),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppTheme.inputBg,
                borderRadius: BorderRadius.circular(r.cardRadius * 0.75),
              ),
              alignment: Alignment.center,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: r.fontMd,
                  color: AppTheme.textMain,
                ),
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Cari produk batik...',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: r.fontMd,
                    color: AppTheme.textSubtle,
                  ),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(right: 10),
                    child: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppTheme.textSubtle,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 20,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.clear_rounded,
                            size: 18,
                            color: AppTheme.textSubtle,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),

          // Category chips
          Padding(
            padding: EdgeInsets.only(top: r.spacingSm),
            child: SizedBox(
              height: r.isTablet || r.isDesktop ? 42 : 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => SizedBox(width: r.spacingXs),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = _selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: r.spacingMd,
                        vertical: r.spacingXs,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryDark
                            : AppTheme.inputBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryDark
                              : AppTheme.borderLight,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppTheme.textMuted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Count + sort
          Padding(
            padding: EdgeInsets.fromLTRB(pad, r.spacingSm, pad, r.spacingXs),
            child: Row(
              children: [
                Text(
                  '${filtered.length} produk',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: r.fontSm,
                    color: AppTheme.textSubtle,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _showFilterSheet(context),
                  child: Row(
                    children: [
                      Icon(
                        Icons.sort_rounded,
                        size: r.iconSm - 4,
                        color: AppTheme.terracotta,
                      ),
                      SizedBox(width: r.spacingXs),
                      Text(
                        _selectedPriceRange == 'Semua Harga'
                            ? _selectedSort
                            : '$_selectedSort • $_selectedPriceRange',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: r.fontSm,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.terracotta,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Product grid (responsive)
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.terracotta,
                    ),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: r.isTablet ? 64 : 48,
                            color: AppTheme.borderLight,
                          ),
                          SizedBox(height: r.spacingSm),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: r.fontMd,
                              color: AppTheme.textSubtle,
                            ),
                          ),
                          SizedBox(height: r.spacingMd),
                          ElevatedButton(
                            onPressed: _loadCatalog,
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
                : filtered.isEmpty
                ? RefreshIndicator(
                    color: AppTheme.terracotta,
                    onRefresh: _loadCatalog,
                    child: ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.2,
                        ),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: r.isTablet ? 64 : 48,
                                color: AppTheme.borderLight,
                              ),
                              SizedBox(height: r.spacingSm),
                              Text(
                                'Produk tidak ditemukan',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: r.fontMd,
                                  color: AppTheme.textSubtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: AppTheme.terracotta,
                    onRefresh: _loadCatalog,
                    child: GridView.builder(
                      padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: r.productGridColumns,
                        childAspectRatio: r.productGridAspectRatio,
                        crossAxisSpacing: r.spacingMd,
                        mainAxisSpacing: r.spacingMd,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final p = filtered[index];
                        return _KatalogProductCard(
                          r: r,
                          name: p['name']?.toString() ?? '',
                          price: p['price']?.toString() ?? 'Rp 0',
                          originalPrice: p['originalPrice']?.toString(),
                          discountPercent:
                              (p['discountPercent'] as num?)?.toInt() ?? 0,
                          rating: p['rating']?.toString() ?? '5.0',
                          sold: p['sold']?.toString() ?? '0',
                          imageUrl: p['imageUrl']?.toString() ?? '',
                          onTap: () => context.push('/detail-produk', extra: p),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _KatalogProductCard extends StatelessWidget {
  final Responsive r;
  final String name;
  final String price;
  final String? originalPrice;
  final int discountPercent;
  final String rating;
  final String sold;
  final String imageUrl;
  final VoidCallback onTap;

  const _KatalogProductCard({
    required this.r,
    required this.name,
    required this.price,
    this.originalPrice,
    this.discountPercent = 0,
    required this.rating,
    required this.sold,
    required this.imageUrl,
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
