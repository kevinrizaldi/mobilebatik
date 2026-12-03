import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../firebase_options.dart';
import '../router/app_router.dart';
import 'api_client.dart';
import 'notification_store.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;

  String? get currentToken => _currentToken;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Background message handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Request notification permission (wajib untuk Android 13+)
      await _fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      // Inisialisasi local notifications untuk notifikasi saat foreground
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          _handleNotificationTap(rawPayload: response.payload);
        },
      );

      // Tap notifikasi saat app di background → langsung buka halaman terkait.
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleNotificationTap(data: message.data);
      });

      // App dibuka lewat notifikasi (status terminated) → tunda sampai frame pertama.
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleNotificationTap(data: initialMessage.data);
        });
      }

      // Buat notification channel di Android
      const channel = AndroidNotificationChannel(
        'high_importance_channel',
        'Notifikasi Pesanan & Promo',
        description: 'Channel ini digunakan untuk notifikasi penting seperti status pesanan.',
        importance: Importance.high,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      // Ambil token perangkat
      _currentToken = await _fcm.getToken();

      // Daftarkan token ke backend jika user sedang login
      await syncTokenWithBackend();

      // Listener saat token berubah
      _fcm.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        syncTokenWithBackend(newToken);
      });

      // Listener saat aplikasi sedang dibuka di foreground
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        final android = message.notification?.android;

        if (notification != null && !kIsWeb) {
          _localNotifications.show(
            id: notification.hashCode,
            title: notification.title,
            body: notification.body,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                channel.id,
                channel.name,
                channelDescription: channel.description,
                icon: android?.smallIcon ?? '@mipmap/ic_launcher',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
            payload: jsonEncode(message.data),
          );
        }

        // Notifikasi baru masuk → perbarui badge unread tanpa menunggu buka layar.
        NotificationStore.instance.refresh(force: true);
      });

      _initialized = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Gagal menginisialisasi FCM Service: $e');
      }
    }
  }

  /// Mengirimkan FCM device token ke backend Laravel
  Future<void> syncTokenWithBackend([String? token]) async {
    final deviceToken = token ?? _currentToken;
    if (deviceToken == null || deviceToken.isEmpty) return;

    try {
      final authToken = await ApiClient.instance.getToken();
      if (authToken == null || authToken.isEmpty) {
        return;
      }

      await ApiClient.instance.post(
        '/device-token',
        body: {'fcm_token': deviceToken},
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM: Gagal mengirim token ke backend: $e');
      }
    }
  }

  /// Resolve tujuan navigasi dari payload notifikasi (data map FCM).
  /// Order status → `/pesanan`; payload tanpa tujuan jelas → `null`.
  static String? routeForData(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    final orderCode = data['order_code']?.toString();
    if (type == 'order_status' ||
        (orderCode != null && orderCode.isNotEmpty)) {
      return '/pesanan';
    }
    return null;
  }

  /// Resolve tujuan navigasi dari payload JSON string (local notification).
  static String? routeForPayload(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return routeForData(decoded.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  /// Tangani tap notifikasi: refresh unread count lalu navigasi bila ada tujuan.
  void _handleNotificationTap({
    String? rawPayload,
    Map<String, dynamic>? data,
  }) {
    NotificationStore.instance.refresh(force: true);
    final route =
        data != null ? routeForData(data) : routeForPayload(rawPayload);
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.router.push(route);
    });
  }
}
