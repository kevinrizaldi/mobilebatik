import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Tipe SnackBar sesuai konteks.
enum AppSnackType { error, success, info }

class AppSnackBar {
  AppSnackBar._();

  /// Tampilkan SnackBar seragam (mengikuti gaya & posisi SnackBar pilih ukuran).
  static void show(
    BuildContext context,
    String message, {
    AppSnackType type = AppSnackType.info,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final (bgColor, iconData) = switch (type) {
      AppSnackType.error => (AppTheme.errorRed, Icons.warning_amber_rounded),
      AppSnackType.success => (AppTheme.successGreen, Icons.check_circle_rounded),
      AppSnackType.info => (AppTheme.primaryDark, Icons.info_outline_rounded),
    };

    messenger.clearSnackBars();
    final controller = messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bgColor,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        action: action,
        content: Row(
          children: [
            Icon(iconData, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.plusJakartaSans(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );

    // Di Flutter (terutama Web / Material 3), SnackBar dengan action tidak
    // otomatis tertutup setelah duration; tutup paksa agar tidak menempel terus.
    if (action != null) {
      Future<void>.delayed(duration, controller.close);
    }
  }
}
