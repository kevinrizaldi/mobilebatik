import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// Shared unread notification counter for [NotificationButton] and [NotifikasiScreen].
class NotificationStore {
  NotificationStore._();

  static final NotificationStore instance = NotificationStore._();

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  Future<void>? _inFlight;
  DateTime? _lastFetchedAt;

  void setUnreadCount(int count) {
    unreadCount.value = count < 0 ? 0 : count;
    _lastFetchedAt = DateTime.now();
  }

  void reset() {
    unreadCount.value = 0;
    _lastFetchedAt = null;
  }

  /// Fetches unread count from `/notifications`, throttled so multiple
  /// [NotificationButton] widgets do not trigger duplicate requests.
  Future<void> refresh({bool force = false}) {
    if (!ApiClient.instance.isLoggedIn) {
      reset();
      return Future.value();
    }

    if (!force &&
        _lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) < const Duration(seconds: 10)) {
      return Future.value();
    }

    if (_inFlight != null) return _inFlight!;

    _inFlight = () async {
      try {
        final response = await ApiClient.instance.get('/notifications');
        final count = response['unread_count'];
        if (count is int) {
          unreadCount.value = count < 0 ? 0 : count;
        }
        _lastFetchedAt = DateTime.now();
      } catch (_) {
        // Keep previous value on transient network failure.
      } finally {
        _inFlight = null;
      }
    }();

    return _inFlight!;
  }
}
