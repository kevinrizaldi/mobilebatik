import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilebatik/screens/katalog_screen.dart';
import 'package:mobilebatik/screens/home_screen.dart';
import 'package:mobilebatik/theme/app_theme.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = null;
  });

  final testSizes = [
    const Size(360, 780),
    const Size(390, 844),
    const Size(412, 915),
    const Size(500, 800),
    const Size(768, 1024),
    const Size(1200, 800),
  ];

  for (final size in testSizes) {
    testWidgets('KatalogScreen renders without overflow on ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = Size(size.width * 2, size.height * 2);
      tester.view.devicePixelRatio = 2.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const KatalogScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final err = tester.takeException();
      if (err != null) {
        if (err is FlutterError) {
          // ignore: avoid_print
          print('ERROR DETAILS ON ${size.width}: ${err.message}');
          for (final d in err.diagnostics) {
            // ignore: avoid_print
            print('  DIAG: ${d.value}');
          }
        } else {
          // ignore: avoid_print
          print('ERROR ON ${size.width}: $err');
        }
      }
      expect(err, isNull);

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });

    testWidgets('HomeScreen renders without overflow on ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = Size(size.width * 2, size.height * 2);
      tester.view.devicePixelRatio = 2.0;

      String? overflowDetail;
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        overflowDetail = details.toString();
        originalOnError?.call(details);
      };

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      FlutterError.onError = originalOnError;

      final err = tester.takeException();
      if (err != null) {
        // ignore: avoid_print
        print('OVERFLOW DETAIL ON ${size.width}: $overflowDetail');
      }
      expect(err, isNull);

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });
  }
}
