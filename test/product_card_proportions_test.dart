import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobilebatik/screens/home_screen.dart';
import 'package:mobilebatik/theme/app_theme.dart';
import 'package:mobilebatik/utils/responsive.dart';

class HomeScreenProductCardForTest extends StatelessWidget {
  final Map<String, dynamic> p;

  const HomeScreenProductCardForTest({super.key, required this.p});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final name = p['name']?.toString() ?? '';
    final price = p['price']?.toString() ?? 'Rp 0';
    final originalPrice = p['originalPrice']?.toString();
    final rating = p['rating']?.toString() ?? '5.0';
    final sold = p['sold']?.toString() ?? '0';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.0,
            child: Container(color: Colors.grey),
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
                          style: GoogleFonts.outfit(
                            fontSize: r.fontLg - 1,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (originalPrice != null) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            originalPrice,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: r.fontXs,
                              color: AppTheme.textSubtle,
                              decoration: TextDecoration.lineThrough,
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
                        child: const Icon(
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
    );
  }
}

void main() {
  setUpAll(() {
    HttpOverrides.global = null;
  });

  final testSizes = [
    const Size(360, 780),
    const Size(390, 844),
    const Size(412, 915),
    const Size(460, 800),
    const Size(500, 800),
    const Size(768, 1024),
    const Size(1200, 800),
  ];

  final realProducts = [
    {
      'name': 'Artisan Patchwork Batik Canvas Tote Bag',
      'price': 'Rp 245.000',
      'rating': '5.0',
      'sold': '0',
    },
    {
      'name': 'Dompet & Zipper Pouch Batik Multifungsi',
      'price': 'Rp 155.000',
      'rating': '5.0',
      'sold': '0',
    },
    {
      'name': 'Kemeja Batik Parang Seling Slim Fit',
      'price': 'Rp 385.000',
      'rating': '5.0',
      'sold': '0',
    },
    {
      'name': 'Dress Asimetris Kawung Gold Foil Pesta',
      'price': 'Rp 620.000',
      'rating': '5.0',
      'sold': '0',
    },
  ];

  for (final size in testSizes) {
    testWidgets('Real 2-line product cards render without overflow on ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = Size(size.width * 2, size.height * 2);
      tester.view.devicePixelRatio = 2.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final r = Responsive.of(context);
                final pad = r.pagePaddingH;
                return GridView.builder(
                  padding: EdgeInsets.all(pad),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.productGridColumns,
                    childAspectRatio: r.productGridAspectRatio,
                    crossAxisSpacing: r.spacingMd,
                    mainAxisSpacing: r.spacingMd,
                  ),
                  itemCount: realProducts.length,
                  itemBuilder: (context, index) {
                    final p = realProducts[index];
                    return HomeScreenProductCardForTest(p: p);
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });

    testWidgets('HomeScreen renders without overflow on ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = Size(size.width * 2, size.height * 2);
      tester.view.devicePixelRatio = 2.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });
  }
}
