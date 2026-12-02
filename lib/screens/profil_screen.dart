import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../data/profile_store.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/batik_header_logo.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_button.dart';

class ProfilScreen extends StatefulWidget {
  final ImagePicker? imagePicker;

  const ProfilScreen({super.key, this.imagePicker});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  @override
  void initState() {
    super.initState();
    AuthService.instance.fetchCurrentUser().catchError((_) => null);
    ProfileStore.instance.syncAddressesFromServer();
    ProfileStore.instance.syncOrdersCountFromServer();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final profile = ProfileStore.instance;
    return AnimatedBuilder(
      animation: profile,
      builder: (context, _) => Scaffold(
        backgroundColor: AppTheme.bgWarm,
        bottomNavigationBar: const BottomNavBar(currentIndex: 4),
        appBar: _buildAppBar(r),
        body: ListView(
          padding: EdgeInsets.fromLTRB(r.pagePaddingH, 12, r.pagePaddingH, 24),
          children: [
            _ProfileCard(profile: profile, imagePicker: widget.imagePicker),
            const SizedBox(height: 18),
            _Section(
              title: 'AKTIVITAS & AKUN',
              children: [
                _ProfileMenuRow(
                  icon: Icons.badge_outlined,
                  title: 'Data Diri',
                  subtitle: 'Kelola identitas, sandi, dan keamanan',
                  onTap: () => context.push('/profil/data-diri'),
                ),
                _ProfileMenuRow(
                  icon: Icons.location_on_outlined,
                  title: 'Daftar Alamat',
                  subtitle: 'Kelola alamat pengiriman',
                  trailing: '${profile.addresses.length} Tersimpan',
                  onTap: () => context.push('/profil/daftar-alamat'),
                ),
                _ProfileMenuRow(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Pesanan Saya',
                  subtitle: 'Lihat status dan riwayat pesanan',
                  trailing: '${profile.activeOrdersCount} Aktif',
                  onTap: () => context.go('/pesanan'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 42,
              child: TextButton.icon(
                onPressed: () async {
                  await AuthService.instance.logout();
                  if (context.mounted) context.go('/home');
                },
                icon: const Icon(Icons.logout_rounded, size: 16),
                label: Text(
                  'Keluar dari Akun',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  backgroundColor: AppTheme.terracottaLight,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(Responsive r) {
    return AppBar(
      backgroundColor: AppTheme.bgWarm,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: r.pagePaddingH,
      title: const BatikAppBarLogo(
        title: 'HAMZAH',
        subtitle: 'OFFICIAL',
        titleFontSize: 13,
        titleFontWeight: FontWeight.w800,
        subtitleFontSize: 9,
        subtitleLetterSpacing: 0.5,
      ),
      actions: [
        NotificationButton(padding: EdgeInsets.only(right: r.pagePaddingH)),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final ProfileStore profile;
  final ImagePicker? imagePicker;

  const _ProfileCard({required this.profile, this.imagePicker});

  Future<void> _pickPhoto(BuildContext context) async {
    try {
      final image = await (imagePicker ?? ImagePicker()).pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image == null) return;
      profile.setPhoto(await image.readAsBytes());
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message ??
                'Tidak dapat memilih foto profil. Silakan coba lagi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppTheme.primaryDark,
                backgroundImage: profile.photoBytes == null
                    ? null
                    : MemoryImage(profile.photoBytes!),
                child: profile.photoBytes == null
                    ? Text(
                        _initials(profile.name),
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Tooltip(
                  message: 'Ubah foto profil',
                  child: Material(
                    color: AppTheme.primaryDark,
                    shape: CircleBorder(
                      side: const BorderSide(color: Colors.white, width: 2),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _pickPhoto(context),
                      child: const SizedBox(
                        width: 25,
                        height: 25,
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: AppTheme.textSubtle,
                  ),
                ),
                if (profile.phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    profile.phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
                if (profile.photoBytes != null) ...[
                  const SizedBox(height: 5),
                  OutlinedButton.icon(
                    onPressed: profile.clearPhoto,
                    icon: const Icon(Icons.delete_outline_rounded, size: 14),
                    label: Text(
                      'Hapus foto',
                      style: GoogleFonts.plusJakartaSans(fontSize: 10),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                      side: BorderSide(
                        color: AppTheme.errorRed.withValues(alpha: 0.25),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'P';
    final parts = clean.split(RegExp(r'\s+'));
    final chars = parts
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();
    return chars.isNotEmpty ? chars : 'P';
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 6),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSubtle,
                letterSpacing: 0.35,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback onTap;

  const _ProfileMenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: AppTheme.terracottaLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, size: 14, color: AppTheme.primaryDark),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.inputBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            trailing!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 8,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9,
                        color: AppTheme.textSubtle,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: Color(0xFFB7AAA2),
            ),
          ],
        ),
      ),
    );
  }
}
