import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilebatik/data/cart_store.dart';
import 'package:mobilebatik/screens/keranjang_screen.dart';
import 'package:mobilebatik/theme/app_theme.dart';

void main() {
  setUpAll(() {
    HttpOverrides.global = null;
  });

  tearDown(() {
    CartStore.instance.items.clear();
  });

  testWidgets('Single item delete icon shows confirmation popup and cancels on "Tidak"', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        productId: 10,
        name: 'Kemeja Cowo Parang',
        variant: 'Ukuran L',
        imageUrl: '',
        unitPrice: 200000,
        quantity: 1,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kemeja Cowo Parang'), findsOneWidget);

    // Tap single item trash button
    final deleteBtn = find.byTooltip('Hapus item');
    expect(deleteBtn, findsOneWidget);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    // Verify popup appears
    expect(find.text('Anda yakin menghapus produk ini?'), findsOneWidget);
    expect(find.text('Kemeja Cowo Parang (Ukuran L)'), findsOneWidget);
    expect(find.text('Iya'), findsOneWidget);
    expect(find.text('Tidak'), findsOneWidget);

    // Tap "Tidak" to cancel
    await tester.tap(find.text('Tidak'));
    await tester.pumpAndSettle();

    // Popup closed, item still in cart
    expect(find.text('Anda yakin menghapus produk ini?'), findsNothing);
    expect(find.text('Kemeja Cowo Parang'), findsOneWidget);
    expect(store.items.length, 1);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Single item delete icon confirms deletion on "Iya" and shows toast', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        productId: 10,
        name: 'Kemeja Cowo Parang',
        variant: 'Ukuran L',
        imageUrl: '',
        unitPrice: 200000,
        quantity: 1,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap trash button
    await tester.tap(find.byTooltip('Hapus item'));
    await tester.pumpAndSettle();

    // Tap "Iya"
    await tester.tap(find.text('Iya'));
    await tester.pumpAndSettle();

    // Popup closed, item removed
    expect(find.text('Anda yakin menghapus produk ini?'), findsNothing);
    expect(store.items.isEmpty, isTrue);
    expect(find.text('Kemeja Cowo Parang dihapus dari keranjang'), findsOneWidget);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Selected items delete shows confirmation popup and deletes on "Iya"', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.addAll([
      CartItem(
        id: 'c1',
        name: 'Item Satu',
        variant: 'M',
        imageUrl: '',
        unitPrice: 100000,
        quantity: 1,
        isSelected: true,
      ),
      CartItem(
        id: 'c2',
        name: 'Item Dua',
        variant: 'L',
        imageUrl: '',
        unitPrice: 150000,
        quantity: 1,
        isSelected: true,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap header "Hapus"
    await tester.tap(find.text('Hapus').first);
    await tester.pumpAndSettle();

    // Verify popup for selected items
    expect(find.text('Anda yakin menghapus produk terpilih?'), findsOneWidget);
    expect(find.text('2 produk terpilih akan dihapus dari keranjang.'), findsOneWidget);

    // Tap "Iya"
    await tester.tap(find.text('Iya'));
    await tester.pumpAndSettle();

    // Items deleted, toast displayed
    expect(store.items.isEmpty, isTrue);
    expect(find.text('2 produk terpilih berhasil dihapus'), findsOneWidget);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Tapping "Hapus" header when no items selected shows warning toast', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        name: 'Item Satu',
        variant: 'M',
        imageUrl: '',
        unitPrice: 100000,
        quantity: 1,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap header "Hapus"
    await tester.tap(find.text('Hapus').first);
    await tester.pumpAndSettle();

    // Warning toast shown
    expect(find.text('Pilih produk yang ingin dihapus terlebih dahulu'), findsOneWidget);
    expect(store.items.length, 1);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Minus button when quantity is 1 shows delete confirmation popup and cancels on "Tidak"', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        name: 'Kemeja Cowo Parang',
        variant: 'Ukuran L',
        imageUrl: '',
        unitPrice: 200000,
        quantity: 1,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap minus button
    final minusBtn = find.byTooltip('Kurangi jumlah');
    expect(minusBtn, findsOneWidget);
    await tester.tap(minusBtn);
    await tester.pumpAndSettle();

    // Popup shows
    expect(find.text('Anda yakin menghapus produk ini?'), findsOneWidget);
    expect(find.text('Kemeja Cowo Parang (Ukuran L)'), findsOneWidget);

    // Tap "Tidak"
    await tester.tap(find.text('Tidak'));
    await tester.pumpAndSettle();

    // Item not deleted, quantity remains 1
    expect(find.text('Anda yakin menghapus produk ini?'), findsNothing);
    expect(store.items.length, 1);
    expect(store.items.first.quantity, 1);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Minus button when quantity is 1 confirms deletion on "Iya" and removes item', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        name: 'Kemeja Cowo Parang',
        variant: 'Ukuran L',
        imageUrl: '',
        unitPrice: 200000,
        quantity: 1,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap minus button
    await tester.tap(find.byTooltip('Kurangi jumlah'));
    await tester.pumpAndSettle();

    // Confirm deletion
    await tester.tap(find.text('Iya'));
    await tester.pumpAndSettle();

    // Item deleted, toast shown
    expect(find.text('Anda yakin menghapus produk ini?'), findsNothing);
    expect(store.items.isEmpty, isTrue);
    expect(find.text('Kemeja Cowo Parang dihapus dari keranjang'), findsOneWidget);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('Minus button when quantity > 1 decreases quantity without popup', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;

    final store = CartStore.instance;
    store.items.clear();
    store.items.add(
      CartItem(
        id: 'c1',
        name: 'Kemeja Cowo Parang',
        variant: 'Ukuran L',
        imageUrl: '',
        unitPrice: 200000,
        quantity: 2,
        isSelected: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KeranjangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap minus button
    await tester.tap(find.byTooltip('Kurangi jumlah'));
    await tester.pumpAndSettle();

    // No popup, quantity decreased to 1
    expect(find.text('Anda yakin menghapus produk ini?'), findsNothing);
    expect(store.items.first.quantity, 1);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
