import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/profile_store.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'address_editor_sheet.dart';
import 'profil_shared_widgets.dart';

class DaftarAlamatScreen extends StatelessWidget {
  const DaftarAlamatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ProfileStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => SubpageScaffold(
        title: 'Daftar Alamat',
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openAddressEditor(context),
          backgroundColor: AppTheme.primaryBlack,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            'Tambah Alamat',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
        ),
        child: store.addresses.isEmpty
            ? const EmptySubpage(message: 'Belum ada alamat tersimpan')
            : ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  Responsive.of(context).pagePaddingH,
                  12,
                  Responsive.of(context).pagePaddingH,
                  88,
                ),
                itemCount: store.addresses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final address = store.addresses[index];
                  final isPrimary = address.isPrimary;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isPrimary ? const Color(0xFFFAF3EA) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isPrimary
                            ? AppTheme.primaryDark
                            : const Color(0xFFECE4D8),
                        width: isPrimary ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isPrimary
                                    ? AppTheme.primaryDark
                                    : const Color(0xFFF5EDE1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    address.label.toLowerCase() == 'kantor'
                                        ? Icons.business_outlined
                                        : Icons.home_outlined,
                                    size: 13,
                                    color: isPrimary
                                        ? Colors.white
                                        : AppTheme.primaryDark,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    address.label,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isPrimary
                                          ? Colors.white
                                          : AppTheme.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isPrimary) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryDark,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'UTAMA',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          address.recipient,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          address.phone,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          address.displayAddress,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            height: 1.45,
                            color: const Color(0xFF4A4036),
                          ),
                        ),
                        if (address.latitude != null &&
                            address.longitude != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.pin_drop_outlined,
                                size: 14,
                                color: Color(0xFF8C6226),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Titik Maps: ${address.latitude!.toStringAsFixed(5)}, ${address.longitude!.toStringAsFixed(5)}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF8C6226),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  final uri = Uri.parse(
                                    'https://www.google.com/maps?q=${address.latitude},${address.longitude}',
                                  );
                                  launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                                child: Text(
                                  'Buka di Maps',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryDark,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Divider(
                          color: Color(0xFFECE4D8),
                          height: 1,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: const Color(0xFFF5EDE1),
                                side: const BorderSide(
                                  color: Color(0xFFDECDB8),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _openAddressEditor(
                                context,
                                address: address,
                              ),
                              child: Text(
                                'Ubah',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textMain,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: Colors.red.shade700,
                              ),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Hapus Alamat?'),
                                    content: Text(
                                      'Apakah Anda yakin ingin menghapus alamat "${address.label}"?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              Colors.red.shade700,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  store.removeAddress(address.id);
                                }
                              },
                              child: Text(
                                'Hapus',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (!isPrimary) ...[
                              const Spacer(),
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  backgroundColor: const Color(0xFFF1EBE4),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () =>
                                    store.setPrimaryAddress(address.id),
                                child: Text(
                                  'Jadikan Utama',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMain,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  static Future<void> _openAddressEditor(
    BuildContext context, {
    ProfileAddress? address,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgWarm,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddressEditor(address: address),
    );
  }
}


