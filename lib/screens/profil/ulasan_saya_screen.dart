import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/profile_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/full_screen_image_viewer.dart';
import 'profil_shared_widgets.dart';

class UlasanSayaScreen extends StatelessWidget {
  const UlasanSayaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reviews = ProfileStore.instance.reviews;
    return SubpageScaffold(
      title: 'Ulasan Saya',
      child: reviews.isEmpty
          ? const EmptySubpage(message: 'Belum ada ulasan')
          : ListView.separated(
              padding: EdgeInsets.all(Responsive.of(context).pagePaddingH),
              itemCount: reviews.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final review = reviews[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              review.imageUrl,
                              width: 48,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 48,
                                height: 52,
                                color: AppTheme.terracottaLight,
                                child: const Icon(
                                  Icons.checkroom_outlined,
                                  color: AppTheme.terracotta,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  review.product,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  review.date,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    color: AppTheme.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: List.generate(
                          5,
                          (index) => Icon(
                            index < review.rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 16,
                            color: const Color(0xFFE49A36),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        review.comment,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          height: 1.45,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      if (review.photos.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 54,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: review.photos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, photoIndex) =>
                                ReviewPhotoThumbnail(
                                  imageUrl: review.photos[photoIndex],
                                  index: photoIndex,
                                  allImageUrls: review.photos,
                                  heroTagPrefix: 'profile_review_${review.orderId}_$photoIndex',
                                  size: 54,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}


