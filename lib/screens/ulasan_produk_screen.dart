import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/api_config.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/full_screen_image_viewer.dart';

class UlasanProdukScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const UlasanProdukScreen({super.key, required this.product});

  List<Map> get _reviews {
    final reviews = product['reviews'];
    return reviews is List ? reviews.whereType<Map>().toList() : const [];
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final reviews = _reviews;
    return Scaffold(
      backgroundColor: AppTheme.bgWarm,
      appBar: AppBar(
        backgroundColor: AppTheme.bgWarm,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
        title: Text(
          'Ulasan Pelanggan',
          style: GoogleFonts.outfit(
            fontSize: r.fontLg,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      body: ListView(
        padding: EdgeInsets.fromLTRB(r.pagePaddingH, 8, r.pagePaddingH, 24),
        children: [
          Text(
            product['name']?.toString() ?? 'Produk Batik',
            style: GoogleFonts.plusJakartaSans(
              fontSize: r.fontMd,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${reviews.length} ulasan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: r.fontSm,
              color: AppTheme.textSubtle,
            ),
          ),
          SizedBox(height: r.spacingMd),
          ...reviews.asMap().entries.map(
            (entry) => Padding(
              padding: EdgeInsets.only(bottom: r.spacingSm),
              child: _CustomerReviewCard(
                review: entry.value,
                index: entry.key,
                r: r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerReviewCard extends StatelessWidget {
  final Map review;
  final int index;
  final Responsive r;

  const _CustomerReviewCard({
    required this.review,
    required this.index,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    final rawName = review['user_name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'Pelanggan' : rawName;
    final rawRating = review['rating'];
    final rating =
        (rawRating is num ? rawRating.toInt() : int.tryParse('$rawRating') ?? 5)
            .clamp(0, 5);
    final photos = _photos;
    final date = _formatDate(review['created_at']?.toString());

    return Container(
      padding: EdgeInsets.all(r.spacingMd),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(r.cardRadius * 0.75),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.terracottaLight,
                child: Text(
                  name[0].toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: AppTheme.terracotta,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: r.fontSm,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
              ),
              Text(
                date,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: r.fontXs,
                  color: AppTheme.textSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
              5,
              (star) => Icon(
                Icons.star_rounded,
                size: 14,
                color: star < rating
                    ? const Color(0xFFE5A93C)
                    : AppTheme.borderLight,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            review['comment']?.toString() ?? '',
            style: GoogleFonts.plusJakartaSans(
              fontSize: r.fontSm,
              color: AppTheme.textMuted,
              height: 1.4,
            ),
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, photoIndex) => ReviewPhotoThumbnail(
                  imageUrl: photos[photoIndex],
                  index: photoIndex,
                  allImageUrls: photos,
                  heroTagPrefix: 'product_review_${review['id'] ?? index}',
                  size: 72,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<String> get _photos {
    final photos = <String>[];
    void addPhoto(dynamic value) {
      if (value is Map) {
        value =
            value['url'] ??
            value['image_url'] ??
            value['image_path'] ??
            value['path'];
      }
      final path = value?.toString().trim() ?? '';
      if (path.isEmpty) return;

      final uri = Uri.tryParse(path);
      final url = uri != null && uri.hasScheme ? path : _resolvePhotoUrl(path);
      if (!photos.contains(url)) photos.add(url);
    }

    final rawPhotos =
        review['photos'] ?? review['photo_urls'] ?? review['images'];
    if (rawPhotos is List) {
      for (final photo in rawPhotos) {
        addPhoto(photo);
      }
    } else {
      addPhoto(rawPhotos);
    }

    for (final key in [
      'image_path',
      'image',
      'image_url',
      'photo_url',
      'photo_path',
    ]) {
      addPhoto(review[key]);
    }
    return photos;
  }

  String _resolvePhotoUrl(String path) {
    final cleanPath = path.replaceFirst(RegExp(r'^/+'), '');
    if (cleanPath.startsWith('api/media/') ||
        cleanPath.startsWith('storage/') ||
        cleanPath.startsWith('images/')) {
      final baseUri = Uri.parse(ApiConfig.baseUrl);
      final rootUri = baseUri.replace(path: '/', query: null, fragment: null);
      return rootUri.resolve(cleanPath).toString();
    }
    final apiBase = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$apiBase/media/$cleanPath';
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '';
    try {
      final date = DateTime.parse(value).toLocal();
      const months = [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      return '${date.day} ${months[date.month]} ${date.year}';
    } on FormatException {
      return value.split('T').first;
    }
  }
}
