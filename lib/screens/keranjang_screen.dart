import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/cart_store.dart';
import '../services/api_config.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/app_snack_bar.dart';
import '../widgets/batik_header_logo.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_button.dart';

class KeranjangScreen extends StatefulWidget {
  const KeranjangScreen({super.key});

  @override
  State<KeranjangScreen> createState() => _KeranjangScreenState();
}

class _KeranjangScreenState extends State<KeranjangScreen> {
  @override
  void initState() {
    super.initState();
    CartStore.instance.onError = _showCartError;
    CartStore.instance.syncFromServer();
  }

  @override
  void dispose() {
    if (CartStore.instance.onError == _showCartError) {
      CartStore.instance.onError = null;
    }
    super.dispose();
  }

  void _showCartError(String message) {
    if (!mounted) return;
    AppSnackBar.show(context, message, type: AppSnackType.error);
  }

  String _formatPrice(int price) => ApiConfig.formatRupiah(price);

  void _openProductDetail(BuildContext context, CartItem item) {
    final productMap = <String, dynamic>{
      if (item.productId != null) 'id': item.productId,
      'name': item.name,
      'price': _formatPrice(item.unitPrice),
      'rawPrice': item.unitPrice,
      'imageUrl': item.imageUrl,
    };
    context.push('/detail-produk', extra: productMap);
  }

  @override
  Widget build(BuildContext buildContext) {
    final r = Responsive.of(buildContext);
    final store = CartStore.instance;

    return AnimatedBuilder(
      animation: store,
      builder: (_, child) {
        return Scaffold(
          backgroundColor: AppTheme.bgWarm,
          appBar: AppBar(
            backgroundColor: AppTheme.bgWarm,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            titleSpacing: r.pagePaddingH,
            title: const BatikAppBarLogo(
              title: 'Hamzah',
              subtitle: 'OFFICIAL',
              titleFontSize: 14,
              subtitleFontSize: 9,
              subtitleLetterSpacing: 0.5,
            ),
            actions: [
              NotificationButton(
                padding: EdgeInsets.only(right: r.pagePaddingH),
              ),
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCheckoutSummary(context, r, store),
              const BottomNavBar(currentIndex: 2),
            ],
          ),
          body: Column(
            children: [
              Container(height: 1, color: AppTheme.borderLight),
              if (store.items.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.pagePaddingH,
                    8,
                    r.pagePaddingH,
                    4,
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: store.allSelected,
                        onChanged: (value) => store.toggleAll(value ?? false),
                        activeColor: AppTheme.primaryBlack,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      Expanded(
                        child: Text(
                          'Pilih Semua (${store.productCount} item)',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: r.fontSm,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          if (store.selectedItemCount == 0) {
                            AppSnackBar.show(
                              context,
                              'Pilih produk yang ingin dihapus terlebih dahulu',
                              type: AppSnackType.info,
                            );
                            return;
                          }
                          final count = store.selectedItemCount;
                          final confirmed = await _showDeleteConfirmation(
                            selectedCount: count,
                          );
                          if (confirmed == true && mounted) {
                            store.removeSelected();
                            AppSnackBar.show(
                              context,
                              '$count produk terpilih berhasil dihapus',
                              type: AppSnackType.info,
                            );
                          }
                        },
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: r.iconSm,
                              color: store.selectedItemCount == 0
                                  ? AppTheme.textMuted.withValues(alpha: 0.5)
                                  : AppTheme.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Hapus',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: r.fontSm,
                                color: store.selectedItemCount == 0
                                    ? AppTheme.textMuted.withValues(alpha: 0.5)
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: store.isSyncing && store.items.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.terracotta,
                        ),
                      )
                    : store.items.isEmpty
                    ? RefreshIndicator(
                        color: AppTheme.terracotta,
                        onRefresh: store.syncFromServer,
                        child: ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.15,
                            ),
                            _buildEmptyCart(r),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: AppTheme.terracotta,
                        onRefresh: store.syncFromServer,
                        child: ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            r.pagePaddingH,
                            4,
                            r.pagePaddingH,
                            20,
                          ),
                          itemCount: store.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) =>
                              _buildCartItem(r, store.items[index], store),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool?> _showDeleteConfirmation({
    CartItem? singleItem,
    int? selectedCount,
  }) {
    final isSingle = singleItem != null;
    final title = isSingle
        ? 'Anda yakin menghapus produk ini?'
        : 'Anda yakin menghapus produk terpilih?';

    final message = isSingle
        ? (singleItem.variant.isNotEmpty
            ? '${singleItem.name} (${singleItem.variant})'
            : singleItem.name)
        : '${selectedCount ?? CartStore.instance.selectedItemCount} produk terpilih akan dihapus dari keranjang.';

    return showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFECE4D8)),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFE11D48),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  height: 1.4,
                  color: const Color(0xFF44403C),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Iya',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF44403C),
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        side: const BorderSide(color: Color(0xFFECE4D8)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Tidak',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF44403C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartItem(Responsive r, CartItem item, CartStore store) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.errorRed,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(
              'Hapus',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        final confirmed = await _showDeleteConfirmation(singleItem: item);
        if (confirmed == true) {
          store.removeItem(item.id);
          if (mounted) {
            AppSnackBar.show(
              context,
              '${item.name} dihapus dari keranjang',
              type: AppSnackType.info,
            );
          }
          return true;
        }
        return false;
      },
      child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.isSelected,
            onChanged: (_) => store.toggleItem(item.id),
            activeColor: AppTheme.primaryBlack,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _openProductDetail(context, item),
            borderRadius: BorderRadius.circular(7),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.network(
                item.imageUrl,
                width: r.isTablet ? 92 : 76,
                height: 88,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: r.isTablet ? 92 : 76,
                  height: 88,
                  color: AppTheme.terracottaLight,
                  child: const Icon(
                    Icons.checkroom_rounded,
                    color: AppTheme.terracotta,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _openProductDetail(context, item),
                        borderRadius: BorderRadius.circular(4),
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: r.fontSm + 1,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 28,
                      height: 26,
                      child: IconButton(
                        tooltip: 'Hapus item',
                        padding: EdgeInsets.zero,
                        onPressed: () async {
                          final confirmed = await _showDeleteConfirmation(
                            singleItem: item,
                          );
                          if (confirmed == true && mounted) {
                            store.removeItem(item.id);
                            AppSnackBar.show(
                              context,
                              '${item.name} dihapus dari keranjang',
                              type: AppSnackType.info,
                            );
                          }
                        },
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: r.iconSm - 2,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                InkWell(
                  onTap: () => _openProductDetail(context, item),
                  borderRadius: BorderRadius.circular(4),
                  child: Text(
                    item.variant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: r.fontXs + 1,
                      color: AppTheme.textSubtle,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatPrice(item.unitPrice),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: r.fontMd,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                    _buildQuantityControl(item, store),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildQuantityControl(CartItem item, CartStore store) {
    final canIncrease = item.quantity < item.maxStock;
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: AppTheme.inputBg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _quantityButton(
            icon: Icons.remove_rounded,
            label: 'Kurangi jumlah',
            isEnabled: true,
            onPressed: () async {
              if (item.quantity > 1) {
                store.changeQuantity(item.id, -1);
              } else {
                final confirmed = await _showDeleteConfirmation(
                  singleItem: item,
                );
                if (confirmed == true && mounted) {
                  store.removeItem(item.id);
                  AppSnackBar.show(
                    context,
                    '${item.name} dihapus dari keranjang',
                    type: AppSnackType.info,
                  );
                }
              }
            },
          ),
          SizedBox(
            width: 22,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMain,
              ),
            ),
          ),
          _quantityButton(
            icon: Icons.add_rounded,
            label: 'Tambah jumlah',
            isEnabled: canIncrease,
            onPressed: () {
              if (canIncrease) {
                store.changeQuantity(item.id, 1);
              } else {
                _showCartError(
                  'Stok maksimal tercapai (${item.maxStock} pcs)',
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isEnabled = true,
  }) {
    return SizedBox(
      width: 28,
      height: 30,
      child: IconButton(
        tooltip: label,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 15,
          color: isEnabled ? AppTheme.textMain : AppTheme.textSubtle.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  Widget _buildCheckoutSummary(
    BuildContext context,
    Responsive r,
    CartStore store,
  ) {
    final canCheckout = store.selectedItemCount > 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.pagePaddingH, 12, r.pagePaddingH, 10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'TOTAL PEMBAYARAN',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: r.fontXs,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSubtle,
                ),
              ),
              const Spacer(),
              Text(
                _formatPrice(store.selectedSubtotal),
                style: GoogleFonts.outfit(
                  fontSize: r.fontLg,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: canCheckout ? () => context.push('/checkout') : null,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(
                'Checkout (${store.selectedItemCount} Item)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: r.fontSm,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlack,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.borderLight,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCart(Responsive r) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 48,
            color: AppTheme.borderLight,
          ),
          const SizedBox(height: 12),
          Text(
            'Keranjang masih kosong',
            style: GoogleFonts.plusJakartaSans(
              fontSize: r.fontMd,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
