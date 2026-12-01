import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobilebatik/screens/home_screen.dart';
import 'package:mobilebatik/services/api_client.dart';
import 'package:mobilebatik/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    ApiClient.debugClientOverride = null;
  });

  testWidgets('HomeScreen Produk Utama only renders products with is_featured: true', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    ApiClient.debugClientOverride = MockClient((request) async {
      final path = request.url.path;
      final query = request.url.queryParameters;

      if (path.endsWith('/categories')) {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': 'Baju Batik', 'image_url': ''},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      } else if (path.endsWith('/products')) {
        if (query['featured'] == '1') {
          // Return only 1 featured product
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 17,
                  'name': 'kemeja cowo',
                  'price': 2000,
                  'is_featured': true,
                  'image_url': '',
                  'category': 'Baju Batik',
                  'sold': 0,
                  'rating': 5.0,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else {
          // Return latest products
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 17,
                  'name': 'kemeja cowo',
                  'price': 2000,
                  'is_featured': true,
                  'image_url': '',
                  'category': 'Baju Batik',
                  'sold': 0,
                  'rating': 5.0,
                },
                {
                  'id': 16,
                  'name': 'Kemeja Batik Pria Modern Fit',
                  'price': 200000,
                  'is_featured': false,
                  'image_url': '',
                  'category': 'Baju Batik',
                  'sold': 0,
                  'rating': 5.0,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
      }
      return http.Response('{"data": []}', 200, headers: {'content-type': 'application/json'});
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify "Produk Utama" header (and featured badge) is present
    expect(find.text('Produk Utama'), findsWidgets);

    // Verify "kemeja cowo" (the only featured product) is rendered
    expect(find.text('kemeja cowo'), findsWidgets);

    // Verify non-featured product "Kemeja Batik Pria Modern Fit" is NOT in the grid
    expect(find.text('Kemeja Batik Pria Modern Fit'), findsNothing);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('HomeScreen Produk Utama shows empty state when no featured products exist', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    ApiClient.debugClientOverride = MockClient((request) async {
      final path = request.url.path;
      final query = request.url.queryParameters;

      if (path.endsWith('/categories')) {
        return http.Response(
          jsonEncode({'data': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      } else if (path.endsWith('/products')) {
        if (query['featured'] == '1') {
          return http.Response(
            jsonEncode({'data': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        } else {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 16,
                  'name': 'Kemeja Batik Pria Modern Fit',
                  'price': 200000,
                  'is_featured': false,
                  'image_url': '',
                  'category': 'Baju Batik',
                  'sold': 0,
                  'rating': 5.0,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
      }
      return http.Response('{"data": []}', 200, headers: {'content-type': 'application/json'});
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify empty state text
    expect(find.text('Belum ada Produk Utama yang dipilih.'), findsOneWidget);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
