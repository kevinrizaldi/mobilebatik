import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class BatikHeaderLogo extends StatelessWidget {
  final String tag;
  final bool compact;

  const BatikHeaderLogo({
    super.key,
    this.tag = 'BOUTIQUE ATELIER',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape ||
        MediaQuery.of(context).size.height < 600;
    final isCompact = compact || isLandscape;

    final logoHeight = isCompact ? 42.0 : 54.0;
    final fontSize = isCompact ? 18.0 : 22.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo_mark.png',
          height: logoHeight,
          fit: BoxFit.contain,
        ),
        SizedBox(height: isCompact ? 6 : 12),
        // Brand Title & Atelier Subtitle
        Text(
          'HAMZAH STYLE',
          style: GoogleFonts.outfit(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
            color: AppTheme.primaryBlack,
          ),
        ),
        if (tag.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: isCompact ? 12 : 16,
                height: 1,
                color: AppTheme.terracotta.withValues(alpha: 0.5),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  tag,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: isCompact ? 9 : 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                    color: AppTheme.terracotta,
                  ),
                ),
              ),
              Container(
                width: isCompact ? 12 : 16,
                height: 1,
                color: AppTheme.terracotta.withValues(alpha: 0.5),
              ),
            ],
          ),
      ],
    );
  }
}

/// Reusable brand logo + title row for mobile AppBars.
class BatikAppBarLogo extends StatelessWidget {
  final String title;
  final String subtitle;
  final double? titleFontSize;
  final FontWeight titleFontWeight;
  final double? subtitleFontSize;
  final double? subtitleLetterSpacing;
  final double spacing;
  final double logoHeight;

  const BatikAppBarLogo({
    super.key,
    this.title = 'Hamzah Style',
    this.subtitle = 'Official Store',
    this.titleFontSize,
    this.titleFontWeight = FontWeight.w700,
    this.subtitleFontSize,
    this.subtitleLetterSpacing,
    this.spacing = 9,
    this.logoHeight = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          'assets/images/logo_mark.png',
          height: logoHeight,
          fit: BoxFit.contain,
        ),
        SizedBox(width: spacing),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: titleFontSize ?? 14,
                fontWeight: titleFontWeight,
                color: AppTheme.textMain,
                height: 1.1,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(
                fontSize: subtitleFontSize ?? 10,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSubtle,
                letterSpacing: subtitleLetterSpacing,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
