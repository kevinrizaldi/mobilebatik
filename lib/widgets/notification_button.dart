import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/notification_store.dart';
import '../theme/app_theme.dart';

/// Reusable Notification Button used across all screens in the app header / AppBar.
class NotificationButton extends StatefulWidget {
  final EdgeInsetsGeometry? padding;

  const NotificationButton({
    super.key,
    this.padding,
  });

  @override
  State<NotificationButton> createState() => _NotificationButtonState();
}

class _NotificationButtonState extends State<NotificationButton> {
  @override
  void initState() {
    super.initState();
    NotificationStore.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    Widget button = Center(
      child: SizedBox(
        width: 40,
        height: 40,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () async {
              await context.push('/notifikasi');
              NotificationStore.instance.refresh(force: true);
            },
            borderRadius: BorderRadius.circular(10),
            child: Tooltip(
              message: 'Notifikasi',
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.inputBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: NotificationStore.instance.unreadCount,
                  builder: (context, unreadCount, _) {
                    return Stack(
                      children: [
                        const Center(
                          child: Icon(
                            Icons.notifications_outlined,
                            size: 20,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF401100),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                unreadCount > 99 ? '99+' : '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.padding != null) {
      return Padding(
        padding: widget.padding!,
        child: button,
      );
    }

    return button;
  }
}
