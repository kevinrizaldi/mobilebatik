import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../firebase_options.dart';
import 'api_client.dart';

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
        onDidReceiveNotificationResponse: (NotificationResponse response) {},
      );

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
}
