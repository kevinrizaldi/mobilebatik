import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/profile_store.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/notification_button.dart';

class DetailPesananScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const DetailPesananScreen({super.key, required this.order});

  String get _productName => order['productName'] as String? ?? 'Produk Batik';
  String get _variant => order['variant'] as String? ?? 'Varian standar';
  String get _imageUrl => order['imageUrl'] as String? ?? '';
  int get _quantity => (order['quantity'] as num?)?.toInt() ?? 1;
  int get _unitPrice => (order['price'] as num?)?.toInt() ?? 0;
  int get _shippingFee => (order['shippingFee'] as num?)?.toInt() ?? 0;
  int get _voucherDiscount => (order['voucherDiscount'] as num?)?.toInt() ?? 0;
  String get _orderNumber => order['orderNumber'] as String? ?? '-';
  String get _orderedAt => order['orderedAt'] as String? ?? '-';
  String get _status => order['status'] as String? ?? 'Diproses';
  String get _courier =>
      order['courier'] as String? ?? 'Kurir belum ditentukan';
  String? get _trackingNumber {
    final status = _status.toLowerCase();
    if (status.contains('kirim') || status.contains('selesai')) {
      final tn = order['trackingNumber'] as String? ?? order['tracking_number'] as String?;
      if (tn != null && tn.isNotEmpty) return tn;
    }
    return null;
  }
  bool get _isPaid => order['isPaid'] as bool? ?? false;
  String get _paymentMethod =>
      (order['paymentMethod']?.toString() ?? '').trim().isNotEmpty
      ? order['paymentMethod'].toString().trim()
      : 'Pembayaran Online';

  List<Map<String, dynamic>> get _items {
    final raw = order['items'];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  int get _productSubtotal {
    if (_items.isNotEmpty) {
      return _items.fold<int>(0, (sum, item) {
        final sub = item['subtotal'];
        if (sub is num) return sum + sub.round();
        final p = (item['price'] is num) ? (item['price'] as num).round() : 0;
        final q = (item['quantity'] is num) ? (item['quantity'] as num).toInt() : 1;
        return sum + (p * q);
      });
    }
    final tp = (order['totalPrice'] as num?)?.toInt();
    if (tp != null) {
      return (tp - _shippingFee + _voucherDiscount).clamp(0, tp);
    }
    return _unitPrice * _quantity;
  }

  int get _total {
    final tp = (order['totalPrice'] as num?)?.toInt();
    if (tp != null && tp > 0) return tp;
    return _productSubtotal + _shippingFee - _voucherDiscount;
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return Scaffold(
      backgroundColor: AppTheme.bgWarm,
      appBar: AppBar(
        backgroundColor: AppTheme.bgWarm,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 19),
        ),
        title: Text(
          'Detail Pesanan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
        actions: [
          NotificationButton(
            padding: EdgeInsets.only(right: r.pagePaddingH),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(height: 1, color: AppTheme.borderLight),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                r.pagePaddingH,
                12,
                r.pagePaddingH,
                16,
              ),
              children: [
                _buildOrderSummary(),
                const SizedBox(height: 10),
                _buildCourierAndAddress(context),
                const SizedBox(height: 10),
                _buildProductSection(context, r),
                const SizedBox(height: 12),
                _buildCostSummary(),
              ],
            ),
          ),
          _buildActions(context, r),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    final statusColor = _isPaid ? AppTheme.successGreen : AppTheme.terracotta;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'No. Pesanan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    color: AppTheme.textSubtle,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: _isPaid ? AppTheme.terracottaLight : AppTheme.inputBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  _status,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            _orderNumber,
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Waktu pemesanan: $_orderedAt',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9,
              color: AppTheme.textSubtle,
            ),
          ),
        ],
      ),
    );
  }

  (String, String) _latestStatusText() {
    final lower = _status.toLowerCase();
    if (lower.contains('batal')) {
      return (
        'Pesanan Dibatalkan',
        'Pesanan ini telah dibatalkan.',
      );
    }
    if (lower.contains('selesai') || lower.contains('diterima')) {
      return (
        'Pesanan Telah Tiba & Diterima',
        'Pesanan telah berhasil diserahkan kepada penerima. Terima kasih telah mempercayai karya batik autentik Hamzah Style Official!',
      );
    }
    if (lower.contains('kirim')) {
      return (
        'Pesanan Sedang Dalam Pengiriman',
        'Paket telah diserahkan ke kurir $_courier. Gunakan nomor resi di atas untuk melacak posisi paket di situs resmi kurir.',
      );
    }
    if (lower.contains('menunggu diproses') || lower.contains('sudah dibayar')) {
      return (
        'Pembayaran Terverifikasi — Menunggu Diproses',
        'Pembayaran Anda sudah diterima. Penjual akan segera menyiapkan dan mengemas pesanan Anda.',
      );
    }
    if (lower.contains('diproses')) {
      return (
        'Pesanan Sedang Dipersiapkan & Dikemas',
        'Tim Hamzah Style sedang melakukan Quality Control dan mengemas busana batik Anda dengan eco packaging ramah lingkungan.',
      );
    }
    return (
      'Menunggu Pembayaran dari Pelanggan',
      'Silakan selesaikan pembayaran pesanan Anda agar pesanan dapat segera dipersiapkan dan dikirimkan.',
    );
  }

  Widget _buildCourierAndAddress(BuildContext context) {
    final address = ProfileStore.instance.addresses
        .cast<ProfileAddress?>()
        .firstWhere(
          (item) => item?.isPrimary == true,
          orElse: () => ProfileStore.instance.addresses.isEmpty
              ? null
              : ProfileStore.instance.addresses.first,
        );
    final isCancelled = _status.toLowerCase().contains('batal');
    final (statusTitle, statusDesc) = _latestStatusText();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: AppTheme.borderLight.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: AppTheme.primaryDark,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Informasi Pengiriman & Resi',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: AppTheme.borderLight),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kurir:',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            color: AppTheme.textSubtle,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _courier,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isPaid && _trackingNumber != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgWarm,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: AppTheme.borderLight.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'NO. RESI: ',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSubtle,
                            ),
                          ),
                          Text(
                            _trackingNumber!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () async {
                              await Clipboard.setData(
                                ClipboardData(text: _trackingNumber!.trim()),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Nomor resi disalin.'),
                                  ),
                                );
                            },
                            borderRadius: BorderRadius.circular(4),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.copy_outlined,
                                size: 13,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (!isCancelled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgWarm,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: AppTheme.borderLight.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Text(
                        'NO. RESI: Belum tersedia',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textSubtle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCancelled
                      ? AppTheme.errorRed.withValues(alpha: 0.06)
                      : AppTheme.bgWarm,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCancelled
                        ? AppTheme.errorRed.withValues(alpha: 0.25)
                        : AppTheme.borderLight.withValues(alpha: 0.8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isCancelled
                                ? AppTheme.errorRed
                                : AppTheme.terracotta,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'STATUS TERKINI',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: isCancelled
                                ? AppTheme.errorRed
                                : AppTheme.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusTitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusDesc,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        height: 1.4,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: AppTheme.borderLight),
              ),
              Text(
                'ALAMAT PENGIRIMAN',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppTheme.textSubtle,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppTheme.primaryDark,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final orderRecipient =
                            (order['customerName']?.toString() ?? '').trim();
                        final orderPhone =
                            (order['phone']?.toString() ?? '').trim();
                        final orderAddress =
                            (order['address']?.toString() ?? '').trim();
                        final recipient = orderRecipient.isNotEmpty
                            ? orderRecipient
                            : (address?.recipient ?? ProfileStore.instance.name);
                        final addrText = orderAddress.isNotEmpty
                            ? '$orderAddress${orderPhone.isNotEmpty ? '\n$orderPhone' : ''}'
                            : (address == null
                                  ? 'Alamat belum tersedia'
                                  : '${address.address}\n${address.phone}');
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recipient,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              ),
                            ),
                            Text(
                              addrText,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9.5,
                                height: 1.4,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_isPaid && _trackingNumber != null) ...[
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: OutlinedButton.icon(
              onPressed: () async {
                final resi = _trackingNumber!.trim();
                final k = _courier.toLowerCase();
                final url = switch (true) {
                  _ when k.contains('jne') => 'https://www.jne.co.id/tracking-package',
                  _ when k.contains('j&t') || k.contains('jnt') => 'https://www.jet.co.id/track',
                  _ when k.contains('sicepat') => 'https://www.sicepat.com/checkAwb',
                  _ when k.contains('pos') => 'https://www.posindonesia.co.id/id/tracking',
                  _ when k.contains('tiki') => 'https://www.tiki.id/id/track',
                  _ when k.contains('anteraja') => 'https://anteraja.id/tracking',
                  _ when k.contains('ninja') => 'https://www.ninjaxpress.co/id-id/tracking',
                  _ when k.contains('id express') || k.contains('idx') => 'https://idexpress.com/tracking/',
                  _ => 'https://cekresi.com/?noresi=${Uri.encodeComponent(resi)}',
                };
                final uri = Uri.tryParse(url);
                if (uri != null &&
                    await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                  return;
                }
                if (!context.mounted) return;
                context.push('/lacak-pesanan', extra: order);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: Text(
                'Lacak Pengiriman',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryDark,
                backgroundColor: AppTheme.terracottaLight,
                side: const BorderSide(color: AppTheme.terracottaLight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProductSection(BuildContext context, Responsive r) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rincian Produk ($_quantity)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: r.fontMd,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
              ),
              Text(
                'Batik tulis pilihan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 9,
                  color: AppTheme.textSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (_items.isNotEmpty)
            ..._items.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final itemName = item['name']?.toString() ?? 'Produk Batik';
              final itemImage = item['image_url']?.toString() ?? '';
              final itemQty = item['quantity'] is num
                  ? (item['quantity'] as num).toInt()
                  : 1;
              final itemPrice = item['price'] is num
                  ? (item['price'] as num).round()
                  : 0;
              return Padding(
                padding: EdgeInsets.only(top: idx == 0 ? 0 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: itemImage.isEmpty
                          ? _productFallback()
                          : Image.network(
                              itemImage,
                              width: 76,
                              height: 84,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _productFallback(),
                            ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            itemName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _formatPrice(itemPrice),
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryDark,
                                  ),
                                ),
                              ),
                              Text(
                                'x $itemQty',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            })
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: _imageUrl.isEmpty
                      ? _productFallback()
                      : Image.network(
                          _imageUrl,
                          width: 76,
                          height: 84,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _productFallback(),
                        ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMain,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _variant,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          color: AppTheme.textSubtle,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _formatPrice(_unitPrice),
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                          Text(
                            'x $_quantity',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _productFallback() => Container(
    width: 76,
    height: 84,
    color: AppTheme.terracottaLight,
    child: const Icon(
      Icons.checkroom_outlined,
      color: AppTheme.terracotta,
      size: 27,
    ),
  );

  Widget _buildCostSummary() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ringkasan Biaya',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.inputBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'RINCIAN',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Builder(
            builder: (_) {
              final isCancelled = _status.toLowerCase().contains('batal');
              final payLabel = _isPaid
                  ? 'Lunas'
                  : (isCancelled ? 'Dibatalkan' : 'Belum Bayar');
              final payBg = _isPaid
                  ? AppTheme.successGreen.withValues(alpha: 0.12)
                  : (isCancelled
                        ? AppTheme.errorRed.withValues(alpha: 0.12)
                        : AppTheme.terracottaLight);
              final payFg = _isPaid
                  ? AppTheme.successGreen
                  : (isCancelled ? AppTheme.errorRed : AppTheme.terracotta);
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.bgWarm,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: AppTheme.borderLight.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 14,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Metode: $_paymentMethod',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: payBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        payLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: payFg,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _costRow('Subtotal Produk', _formatPrice(_productSubtotal)),
          const SizedBox(height: 7),
          _costRow('Biaya Pengiriman', _formatPrice(_shippingFee)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppTheme.borderLight),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PEMBAYARAN',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSubtle,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                ),
              ),
              Text(
                _formatPrice(_total),
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryBlack,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _costRow(String label, String value) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: AppTheme.textMuted,
          ),
        ),
      ),
      Text(
        value,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppTheme.textMain,
        ),
      ),
    ],
  );

  Widget _buildActions(BuildContext context, Responsive r) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        r.pagePaddingH,
        10,
        r.pagePaddingH,
        MediaQuery.paddingOf(context).bottom + 10,
      ),
      decoration: BoxDecoration(
        color: AppTheme.bgWarm,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: () => _showActionNotice(context, 'WhatsApp Penjual'),
              icon: const Icon(Icons.chat_outlined, size: 16),
              label: Text(
                'Hubungi Penjual via WhatsApp',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlack,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showActionNotice(BuildContext context, String action) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$action akan tersedia berikutnya.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _formatPrice(int price) {
    final digits = price.toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(?=(?:\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
  }
}
