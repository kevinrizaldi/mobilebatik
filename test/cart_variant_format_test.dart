import 'package:flutter_test/flutter_test.dart';
import 'package:mobilebatik/data/cart_store.dart';

void main() {
  group('CartStore.formatVariant deduplication tests', () {
    test('Deduplicates size and Ukuran: size variant', () {
      expect(
        CartStore.formatVariant(size: 'XXL', variant: 'Ukuran: XXL'),
        'Ukuran XXL',
      );
      expect(
        CartStore.formatVariant(size: 'M', variant: 'Ukuran: M'),
        'Ukuran M',
      );
      expect(
        CartStore.formatVariant(size: 'S', variant: 'Ukuran:S'),
        'Ukuran S',
      );
      expect(
        CartStore.formatVariant(size: 'L', variant: 'Ukuran L'),
        'Ukuran L',
      );
      expect(
        CartStore.formatVariant(size: 'XL', variant: 'XL'),
        'Ukuran XL',
      );
    });

    test('Deduplicates already doubled variant string (Ukuran XXL · Ukuran: XXL)', () {
      expect(
        CartStore.formatVariant(variant: 'Ukuran XXL · Ukuran: XXL'),
        'Ukuran XXL',
      );
      expect(
        CartStore.formatVariant(size: 'XXL', variant: 'Ukuran XXL · Ukuran: XXL'),
        'Ukuran XXL',
      );
      expect(
        CartStore.formatVariant(size: 'M', variant: 'Ukuran M · Ukuran: M'),
        'Ukuran M',
      );
    });

    test('Formats when only size is provided', () {
      expect(
        CartStore.formatVariant(size: 'XL', variant: ''),
        'Ukuran XL',
      );
      expect(
        CartStore.formatVariant(size: 'Ukuran XL', variant: null),
        'Ukuran XL',
      );
    });

    test('Formats when only variant is provided', () {
      expect(
        CartStore.formatVariant(size: '', variant: 'Ukuran: XXL'),
        'Ukuran XXL',
      );
      expect(
        CartStore.formatVariant(size: null, variant: 'Ukuran M'),
        'Ukuran M',
      );
      expect(
        CartStore.formatVariant(size: null, variant: 'Standar'),
        'Standar',
      );
      expect(
        CartStore.formatVariant(size: '', variant: ''),
        'Standar',
      );
    });

    test('Retains distinct variant attributes without duplicating size', () {
      expect(
        CartStore.formatVariant(size: 'XL', variant: 'Motif Parang'),
        'Ukuran XL · Motif Parang',
      );
      expect(
        CartStore.formatVariant(size: 'L', variant: 'Ukuran: L · Motif Mega Mendung'),
        'Ukuran L · Motif Mega Mendung',
      );
    });

    test('CartItem constructor normalizes duplicate variant automatically', () {
      final item = CartItem(
        id: '1',
        name: 'Kemeja Batik',
        variant: 'Ukuran XXL · Ukuran: XXL',
        imageUrl: '',
        unitPrice: 375000,
      );
      expect(item.variant, 'Ukuran XXL');

      final item2 = CartItem(
        id: '2',
        name: 'Blouse Batik',
        variant: 'Ukuran: M',
        imageUrl: '',
        unitPrice: 285000,
      );
      expect(item2.variant, 'Ukuran M');
    });
  });
}
