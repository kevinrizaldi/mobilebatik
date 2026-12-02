import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobilebatik/screens/detail_produk_screen.dart';
import 'package:mobilebatik/screens/ulasan_produk_screen.dart';
import 'package:mobilebatik/services/api_config.dart';
import 'package:mobilebatik/theme/app_theme.dart';

void main() {
  const product = <String, dynamic>{
    'name': 'Batik Uji',
    'price': 'Rp 200.000',
    'reviews': [
      {
        'user_name': 'Pelanggan 1',
        'rating': 5,
        'comment': 'Ulasan pertama',
        'photos': [
          {'url': '/storage/reviews/foto-pertama.jpg'},
        ],
      },
      {
        'user_name': 'Pelanggan 2',
        'rating': 4,
        'comment': 'Ulasan kedua',
        'photo_urls': ['storage/reviews/foto-kedua.jpg'],
      },
      {'user_name': 'Pelanggan 3', 'rating': 5, 'comment': 'Ulasan ketiga'},
    ],
  };

  testWidgets('Lihat Semua membuka halaman dengan seluruh ulasan produk', (
    tester,
  ) async {
    ApiConfig.debugBaseUrlOverride = 'https://reviews.test/api';
    addTearDown(() => ApiConfig.debugBaseUrlOverride = null);

    tester.view.physicalSize = const Size(780, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/detail',
      routes: [
        GoRoute(
          path: '/detail',
          builder: (context, state) =>
              const DetailProdukScreen(product: product),
        ),
        GoRoute(
          path: '/ulasan-produk',
          builder: (context, state) =>
              UlasanProdukScreen(product: state.extra as Map<String, dynamic>),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();

    final seeAll = find.text('Lihat Semua');
    await tester.scrollUntilVisible(
      seeAll,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(seeAll);
    await tester.pumpAndSettle();

    expect(find.text('Ulasan Pelanggan'), findsOneWidget);
    expect(find.text('Ulasan pertama'), findsOneWidget);
    expect(find.text('Ulasan kedua'), findsOneWidget);
    expect(find.text('Ulasan ketiga'), findsOneWidget);
    final reviewImageUrls = tester
        .widgetList<Image>(find.byType(Image))
        .where((image) => image.image is NetworkImage)
        .map((image) => (image.image as NetworkImage).url)
        .toList();
    expect(
      reviewImageUrls,
      contains('https://reviews.test/storage/reviews/foto-pertama.jpg'),
    );
    expect(
      reviewImageUrls,
      contains('https://reviews.test/storage/reviews/foto-kedua.jpg'),
    );
  });

  testWidgets('tombol Lihat Semua tidak muncul tanpa ulasan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DetailProdukScreen(
          product: {'name': 'Batik Tanpa Ulasan', 'reviews': []},
        ),
      ),
    );

    expect(find.text('Lihat Semua'), findsNothing);
  });
}
