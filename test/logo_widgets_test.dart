import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilebatik/widgets/batik_header_logo.dart';

void main() {
  testWidgets('BatikHeaderLogo renders logo_mark asset and brand title', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BatikHeaderLogo())),
    );
    await tester.pump();

    expect(find.text('HAMZAH STYLE'), findsOneWidget);
    expect(find.text('BOUTIQUE ATELIER'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/images/logo_mark.png');
    expect(tester.takeException(), isNull);
  });

  testWidgets('BatikAppBarLogo renders logo_mark asset and store labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const BatikAppBarLogo()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Hamzah Style'), findsOneWidget);
    expect(find.text('Official Store'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/images/logo_mark.png');
    expect(tester.takeException(), isNull);
  });
}
