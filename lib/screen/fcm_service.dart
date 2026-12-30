// fcm_service.dart
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// Background & terminated message handler
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  _showLocalNotification(message);
}

/// Show local notification with sound
void _showLocalNotification(RemoteMessage message) async {
  final notification = message.notification;

  const androidSpec = AndroidNotificationDetails(
    'mya_alerts',
    'Mya Alerts',
    channelDescription: 'Alerts for new transactions',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('alert'), // ensure alert.mp3 exists
  );

  const iosSpec = DarwinNotificationDetails(
    presentSound: true,
    sound: 'alert.mp3',
  );

  final platform = NotificationDetails(android: androidSpec, iOS: iosSpec);

  await flutterLocalNotificationsPlugin.show(
    0,
    notification?.title ?? 'New Alert',
    notification?.body ?? 'You have a new item',
    platform,
    payload: message.data['docId'] ?? '',
  );
}

/// Register or update this admin device (document ID = token)
Future<void> registerAdminDevice() async {
  final messaging = FirebaseMessaging.instance;
  final firestore = FirebaseFirestore.instance;

  try {
    // Request permission first (important for iOS)
    final settings = await messaging.requestPermission(alert: true, badge: true, sound: true);
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      print('[FCM] Notification permission denied');
      return;
    }

    final token = await messaging.getToken();

    if (token == null) {
      print('[FCM] Failed to get FCM token');
      return;
    }

    final docRef = firestore.collection('admin_devices').doc(token);

    // Always create/merge document
    await docRef.set({
      'token': token,
      'platform': Platform.operatingSystem,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    print('[FCM] Admin device registered/updated: $token');

    // Listen for token refresh
    messaging.onTokenRefresh.listen((newToken) async {
      final newDocRef = firestore.collection('admin_devices').doc(newToken);
      await newDocRef.set({
        'token': newToken,
        'platform': Platform.operatingSystem,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('[FCM] Admin device token refreshed: $newToken');
    });
  } catch (e) {
    print('[FCM] Error registering admin device: $e');
  }
}


/// Main FCM setup
Future<void> setupFCM() async {
  await Firebase.initializeApp();

  // Initialize local notifications
  const initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  final initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings,
      onDidReceiveNotificationResponse: (payload) {
    // handle tap if needed
  });

  // 🔔 Create custom Android notification channel
  final androidChannel = AndroidNotificationChannel(
    'mya_alerts',
    'Mya Alerts',
    description: 'Alerts for new transactions',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('alert'),
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(androidChannel);

  // Request permissions (iOS)
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  // Background & terminated messages
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Foreground messages
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    _showLocalNotification(message);
  });

  // Notification taps
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    // Optional: navigate to specific screen
  });

  // Register device for admin notifications
  await registerAdminDevice();
}
