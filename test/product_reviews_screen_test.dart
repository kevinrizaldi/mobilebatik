import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobilebatik/screens/detail_produk_screen.dart';
import 'package:mobilebatik/screens/ulasan_produk_screen.dart';
import 'package:mobilebatik/theme/app_theme.dart';

void main() {
  const product = <String, dynamic>{
    'name': 'Batik Uji',
    'price': 'Rp 200.000',
    'reviews': [
      {'user_name': 'Pelanggan 1', 'rating': 5, 'comment': 'Ulasan pertama'},
      {'user_name': 'Pelanggan 2', 'rating': 4, 'comment': 'Ulasan kedua'},
      {'user_name': 'Pelanggan 3', 'rating': 5, 'comment': 'Ulasan ketiga'},
    ],
  };

  testWidgets('Lihat Semua membuka halaman dengan seluruh ulasan produk', (
    tester,
  ) async {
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
