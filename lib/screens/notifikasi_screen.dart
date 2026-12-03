import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_client.dart';
import '../services/notification_store.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack_bar.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiClient.instance.get('/notifications');
      final list = response['data'] as List<dynamic>? ?? [];
      setState(() {
        _notifications = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _unreadCount = response['unread_count'] as int? ?? 0;
        _isLoading = false;
      });
      NotificationStore.instance.setUnreadCount(_unreadCount);
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal memuat notifikasi: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await ApiClient.instance.post('/notifications/read-all');
      setState(() {
        _unreadCount = 0;
        for (var n in _notifications) {
          n['read'] = true;
        }
      });
      NotificationStore.instance.setUnreadCount(0);
      if (mounted) {
        AppSnackBar.show(
          context,
          'Semua notifikasi ditandai dibaca',
          type: AppSnackType.success,
        );
      }
    } catch (e) {
      // Ignored
    }
  }

  Future<void> _markAsRead(String id, int index) async {
    try {
      await ApiClient.instance.post('/notifications/$id/read');
      setState(() {
        if (_notifications[index]['read'] != true) {
          _notifications[index]['read'] = true;
          if (_unreadCount > 0) _unreadCount--;
        }
      });
      NotificationStore.instance.setUnreadCount(_unreadCount);
    } catch (_) {}
  }

  Future<bool> _confirmDeleteDialog({bool all = false}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          all ? 'Hapus Semua Notifikasi?' : 'Hapus Notifikasi?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
        content: Text(
          all
              ? 'Semua notifikasi akan dihapus secara permanen.'
              : 'Notifikasi ini akan dihapus secara permanen.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textMuted,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    side: const BorderSide(color: AppTheme.borderLight),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Batal',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppTheme.errorRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Hapus',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<bool> _deleteNotification(String id) async {
    if (id.isEmpty) return false;
    try {
      final res = await ApiClient.instance.delete('/notifications/$id');
      if (!mounted) return true;
      setState(() {
        _notifications.removeWhere((n) => n['id']?.toString() == id);
        if (res['unread_count'] is int) {
          _unreadCount = res['unread_count'] as int;
        }
      });
      NotificationStore.instance.setUnreadCount(_unreadCount);
      AppSnackBar.show(
        context,
        'Notifikasi dihapus',
        type: AppSnackType.success,
      );
      return true;
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          'Gagal menghapus notifikasi: $e',
          type: AppSnackType.error,
        );
      }
      return false;
    }
  }

  Future<void> _deleteAllNotifications() async {
    final confirmed = await _confirmDeleteDialog(all: true);
    if (!confirmed) return;

    try {
      await ApiClient.instance.delete('/notifications');
      if (!mounted) return;
      setState(() {
        _notifications.clear();
        _unreadCount = 0;
      });
      NotificationStore.instance.setUnreadCount(0);
      AppSnackBar.show(
        context,
        'Semua notifikasi dihapus',
        type: AppSnackType.success,
      );
    } catch (e) {
      if (mounted) {
        AppSnackBar.show(
          context,
          'Gagal menghapus notifikasi: $e',
          type: AppSnackType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgWarm,
      appBar: AppBar(
        backgroundColor: AppTheme.bgWarm,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textMain),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Notifikasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'Tandai Dibaca',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.terracotta,
                ),
              ),
            ),
          if (_notifications.isNotEmpty)
            IconButton(
              tooltip: 'Hapus Semua',
              icon: const Icon(
                Icons.delete_sweep_outlined,
                color: AppTheme.textMuted,
              ),
              onPressed: _deleteAllNotifications,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.terracotta),
            )
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _errorMessage!,
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textSubtle,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadNotifications,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryDark,
                        ),
                        child: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                )
              : _notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderLight),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              size: 32,
                              color: AppTheme.textSubtle,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum Ada Notifikasi',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pembaruan status transaksi Anda akan muncul di sini',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppTheme.textSubtle,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      color: AppTheme.terracotta,
                      onRefresh: _loadNotifications,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _notifications[index];
                          final bool isRead = item['read'] == true;
                          final String title = item['title'] ?? 'Pembaruan Pesanan';
                          final String message = item['message'] ?? '';
                          final String time = item['created_at'] ?? 'Baru saja';
                          final String status = item['status'] ?? '';
                          final String iconType = item['icon'] ?? 'info';

                          IconData iconData = Icons.info_outline_rounded;
                          Color iconColor = AppTheme.textSubtle;

                          if (iconType == 'payment_success' || status == 'Menunggu Diproses') {
                            iconData = Icons.check_circle_outline_rounded;
                            iconColor = const Color(0xFF1E88E5);
                          } else if (iconType == 'processing' || status == 'Diproses') {
                            iconData = Icons.inventory_2_outlined;
                            iconColor = AppTheme.terracotta;
                          } else if (iconType == 'shipping' || status == 'Dikirim') {
                            iconData = Icons.local_shipping_outlined;
                            iconColor = AppTheme.successGreen;
                          } else if (iconType == 'completed' || status == 'Selesai') {
                            iconData = Icons.verified_rounded;
                            iconColor = AppTheme.primaryDark;
                          }

                          final String id = item['id']?.toString() ?? '';

                          return Dismissible(
                            key: ValueKey(id.isNotEmpty ? id : 'notif_$index'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.errorRed,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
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
                              final confirmed = await _confirmDeleteDialog();
                              if (!confirmed) return false;
                              return _deleteNotification(id);
                            },
                            child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              if (id.isNotEmpty) {
                                _markAsRead(id, index);
                              }
                              context.push('/pesanan');
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isRead ? AppTheme.bgCard : const Color(0xFFFBF6EF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isRead
                                      ? AppTheme.borderLight.withValues(alpha: 0.6)
                                      : AppTheme.terracottaLight,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: iconColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(iconData, size: 20, color: iconColor),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                title,
                                                style: GoogleFonts.plusJakartaSans(
                                                  fontSize: 13,
                                                  fontWeight: isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.w700,
                                                  color: AppTheme.textMain,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              time,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 10,
                                                color: AppTheme.textSubtle,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          message,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            color: AppTheme.textMuted,
                                            height: 1.35,
                                          ),
                                        ),
                                        if (status.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: status == 'Menunggu Diproses'
                                                  ? const Color(0xFFE3F2FD)
                                                  : (status == 'Diproses'
                                                      ? AppTheme.terracottaLight
                                                      : (status == 'Dikirim'
                                                          ? const Color(0xFFE8F5E9)
                                                          : AppTheme.inputBg)),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              status,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: status == 'Menunggu Diproses'
                                                    ? const Color(0xFF1E88E5)
                                                    : (status == 'Diproses'
                                                        ? AppTheme.terracotta
                                                        : (status == 'Dikirim'
                                                            ? AppTheme.successGreen
                                                            : AppTheme.textMuted)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (!isRead)
                                    Container(
                                      width: 6,
                                      height: 6,
                                      margin: const EdgeInsets.only(left: 6, top: 4),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.terracotta,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          );
                        },
                      ),
                    ),
    );
  }
}
