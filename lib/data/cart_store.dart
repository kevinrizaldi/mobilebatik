import 'package:flutter/foundation.dart';
import '../services/api_client.dart';
import '../services/cart_service.dart';

class CartItem {
  final String id;
  final int? cartItemId;
  final Object? productId;
  final String name;
  final String variant;
  final String imageUrl;
  final int unitPrice;
  int quantity;
  bool isSelected;
  int maxStock;

  CartItem({
    required this.id,
    this.cartItemId,
    this.productId,
    required this.name,
    required String variant,
    required this.imageUrl,
    required this.unitPrice,
    this.quantity = 1,
    this.isSelected = false,
    this.maxStock = 99,
  }) : variant = CartStore.formatVariant(variant: variant);
}

class CartStore extends ChangeNotifier {
  CartStore._();

  static final CartStore instance = CartStore._();

  final List<CartItem> items = [];
  bool isSyncing = false;

  /// Callback untuk menampilkan error aksi keranjang ke user (SnackBar).
  /// Layar yang memuat keranjang (mis. `keranjang_screen`) menyetel ini;
  /// jika tidak diset, error tetap tidak crash tapi tidak ditampilkan.
  void Function(String message)? onError;

  void _reportError(Object error) {
    final handler = onError;
    if (handler == null) return;
    handler(
      error is ApiException
          ? error.message
          : 'Gagal memperbarui keranjang. Periksa koneksi Anda.',
    );
  }

  /// Total kuantitas semua item (pcs) di keranjang.
  int get totalQuantity => items.fold(0, (total, item) => total + item.quantity);

  /// Jumlah jenis produk yang ada di keranjang, sesuai dengan website Laravel (CartItem::count() / items.length).
  int get productCount => items.length;

  int get itemCount => items.fold(0, (total, item) => total + item.quantity);

  int get selectedItemCount => items
      .where((item) => item.isSelected)
      .fold(0, (total, item) => total + item.quantity);

  int get selectedSubtotal => items
      .where((item) => item.isSelected)
      .fold(0, (total, item) => total + item.unitPrice * item.quantity);

  bool get allSelected =>
      items.isNotEmpty && items.every((item) => item.isSelected);

  /// Membersihkan isi keranjang di memori lokal (misalnya saat pengguna keluar/logout).
  void clear() {
    items.clear();
    isSyncing = false;
    notifyListeners();
  }

  Future<void> syncFromServer() async {
    final token = await ApiClient.instance.getToken();
    if (token == null || token.isEmpty) return;

    isSyncing = true;
    notifyListeners();

    try {
      final serverItems = await CartService.instance.fetchCart();
      items
        ..clear()
        ..addAll(
          serverItems.map((raw) {
            final size = raw['size']?.toString() ?? '';
            final variant = raw['variant']?.toString() ?? '';
            final formattedVariant = CartStore.formatVariant(
              size: size,
              variant: variant,
            );
            final rawPrice = raw['unit_price'];
            final price = rawPrice is num
                ? rawPrice.round()
                : int.tryParse(rawPrice?.toString() ?? '0') ?? 0;

            final rawStock = raw['stock'] ?? raw['available_stock'];
            final stock = rawStock is num
                ? rawStock.toInt()
                : int.tryParse(rawStock?.toString() ?? '99') ?? 99;

            return CartItem(
              id: raw['id'].toString(),
              cartItemId: raw['id'] is int
                  ? raw['id'] as int
                  : int.tryParse('${raw['id']}'),
              productId: CartStore.parseProductId(raw['product_id']),
              name: raw['name']?.toString() ?? 'Produk Batik',
              variant: formattedVariant,
              imageUrl: raw['image_url']?.toString() ?? '',
              unitPrice: price,
              quantity: raw['quantity'] is int
                  ? raw['quantity'] as int
                  : int.tryParse('${raw['quantity']}') ?? 1,
              isSelected: raw['selected'] == true,
              maxStock: stock > 0 ? stock : 1,
            );
          }),
        );
    } catch (_) {
      // Pertahankan state terakhir bila gagal sync.
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  /// Format label varian & ukuran agar tidak terjadi duplikasi seperti "Ukuran XXL · Ukuran: XXL".
  static String formatVariant({String? size, String? variant}) {
    final cleanSize = size?.trim() ?? '';
    var cleanVariant = variant?.trim() ?? '';

    // Bersihkan jika cleanVariant sudah mengandung duplikasi segmen yang dipisah '·'
    // contoh: "Ukuran XXL · Ukuran: XXL"
    if (cleanVariant.contains('·')) {
      final segments = cleanVariant
          .split('·')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final normalizedSegments = <String>[];
      for (final seg in segments) {
        final stripped = _stripUkuranPrefix(seg);
        final isDuplicate = normalizedSegments.any((existing) {
          return _stripUkuranPrefix(existing).toLowerCase() ==
              stripped.toLowerCase();
        });
        if (!isDuplicate) {
          normalizedSegments.add(seg);
        }
      }
      cleanVariant = normalizedSegments.join(' · ');
    }

    if (cleanSize.isNotEmpty) {
      final sizeFormatted = cleanSize.toLowerCase().startsWith('ukuran')
          ? cleanSize
          : 'Ukuran $cleanSize';

      if (cleanVariant.isEmpty) {
        return sizeFormatted;
      }

      final strippedVariant = _stripUkuranPrefix(cleanVariant);
      final strippedSize = _stripUkuranPrefix(cleanSize);
      if (strippedVariant.toLowerCase() == strippedSize.toLowerCase()) {
        return sizeFormatted;
      }

      if (cleanVariant.contains('·')) {
        final parts = cleanVariant.split('·').map((s) => s.trim()).toList();
        final remainingParts = parts.where((p) {
          return _stripUkuranPrefix(p).toLowerCase() !=
              strippedSize.toLowerCase();
        }).toList();
        if (remainingParts.isEmpty) {
          return sizeFormatted;
        }
        return '$sizeFormatted · ${remainingParts.join(' · ')}';
      }

      return '$sizeFormatted · $cleanVariant';
    }

    if (cleanVariant.isNotEmpty) {
      final strippedVariant = _stripUkuranPrefix(cleanVariant);
      if (cleanVariant.toLowerCase().startsWith('ukuran:') ||
          cleanVariant.toLowerCase().startsWith('ukuran ')) {
        return 'Ukuran $strippedVariant';
      }
      return cleanVariant;
    }

    return 'Standar';
  }

  static String _stripUkuranPrefix(String text) {
    return text
        .replaceFirst(RegExp(r'^ukuran\s*:?\s*', caseSensitive: false), '')
        .trim();
  }

  static Object? parseProductId(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    return int.tryParse(str) ?? str;
  }

  Future<void> addProduct({
    required Object? productId,
    required String name,
    required String size,
    required String imageUrl,
    required int unitPrice,
    int quantity = 1,
  }) async {
    final token = await ApiClient.instance.getToken();
    if (token != null && token.isNotEmpty && productId != null) {
      await CartService.instance.addToCart(
        productId: productId,
        size: size,
        quantity: quantity,
      );
      await syncFromServer();
      return;
    }

    final localId = '${productId ?? name}_$size';
    final existingIndex = items.indexWhere((item) => item.id == localId);
    if (existingIndex >= 0) {
      final max = items[existingIndex].maxStock;
      items[existingIndex].quantity = (items[existingIndex].quantity + quantity)
          .clamp(1, max > 0 ? max : 99);
    } else {
      items.insert(
        0,
        CartItem(
          id: localId,
          productId: productId,
          name: name,
          variant: formatVariant(size: size),
          imageUrl: imageUrl,
          unitPrice: unitPrice,
          quantity: quantity,
          isSelected: true,
        ),
      );
    }
    notifyListeners();
  }

  void toggleAll(bool selected) {
    for (final item in items) {
      item.isSelected = selected;
      if (item.cartItemId != null) {
        CartService.instance
            .updateItem(item.cartItemId!, selected: selected)
            .catchError((Object e) {
              _reportError(e);
              return <String, dynamic>{};
            });
      }
    }
    notifyListeners();
  }

  void toggleItem(String id) {
    final item = items.firstWhere((item) => item.id == id);
    item.isSelected = !item.isSelected;
    notifyListeners();
    if (item.cartItemId != null) {
      CartService.instance
          .updateItem(item.cartItemId!, selected: item.isSelected)
          .catchError((Object e) {
            _reportError(e);
            return <String, dynamic>{};
          });
    }
  }

  void changeQuantity(String id, int delta) {
    final item = items.firstWhere((item) => item.id == id);
    if (delta > 0 && item.quantity >= item.maxStock) {
      _reportError(
        ApiException(
          'Jumlah tidak bisa melebihi stok yang tersedia (${item.maxStock} pcs).',
        ),
      );
      return;
    }
    final nextQty = (item.quantity + delta).clamp(1, item.maxStock);
    if (nextQty == item.quantity && delta != 0) return;
    item.quantity = nextQty;
    notifyListeners();
    if (item.cartItemId != null) {
      CartService.instance
          .updateItem(item.cartItemId!, quantity: item.quantity)
          .then((res) {
            // Jika server memberikan data terbaru (misal stok terkini)
            final updatedItem = res['data'];
            if (updatedItem is Map<String, dynamic>) {
              final s = updatedItem['stock'] ?? updatedItem['available_stock'];
              if (s is num) item.maxStock = s.toInt();
            }
          })
          .catchError((Object e) {
            _reportError(e);
            syncFromServer();
          });
    }
  }

  void removeItem(String id) {
    final idx = items.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final removed = items.removeAt(idx);
    notifyListeners();
    if (removed.cartItemId != null) {
      CartService.instance.removeItem(removed.cartItemId!).catchError((
        Object e,
      ) {
        _reportError(e);
      });
    }
  }

  void removeSelected() {
    final toRemove = items.where((item) => item.isSelected).toList();
    items.removeWhere((item) => item.isSelected);
    notifyListeners();
    for (final item in toRemove) {
      if (item.cartItemId != null) {
        CartService.instance.removeItem(item.cartItemId!).catchError((
          Object e,
        ) {
          _reportError(e);
        });
      }
    }
  }
}
