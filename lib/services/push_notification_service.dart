import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../main.dart';
import '../models/note_doc.dart';
import '../screens/note_pdf_screen.dart';
import '../screens/notification_screen.dart';

/// Top-level background message handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM Background] Message received: ${message.messageId} - ${message.notification?.title}');
}

/// Central service managing Firebase Cloud Messaging (FCM), push notifications,
/// topic subscriptions (e.g. BCA Sem 1), and foreground local notifications.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String channelId = 'noteverse_channel';
  static const String channelName = 'ClassDeck Alerts';
  static const String channelDescription =
      'Notifications for new study notes, assignments, and faculty notices';

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    channelId,
    channelName,
    description: channelDescription,
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
  );

  bool _initialized = false;
  StreamSubscription<String>? _tokenRefreshSub;
  final Set<String> _currentSubscribedTopics = <String>{};

  /// Initialize FCM permissions, local notification channels, and event listeners.
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Request OS notification permissions (Android 13+ and iOS)
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('[FCM] Permission status: ${settings.authorizationStatus}');

      // 2. Initialize local notifications
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          _handleNotificationPayload(response.payload);
        },
      );

      // Create Android high-importance notification channel
      final androidPlatform = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlatform != null) {
        await androidPlatform.createNotificationChannel(_androidChannel);
      }

      // 3. Foreground presentation config
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 4. Background handler registration
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // 5. Foreground message handler (shows local heads-up notification)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('[FCM Foreground] Received message: ${message.notification?.title}');
        _showLocalNotification(message);
      });

      // 6. When notification is tapped while app is in background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('[FCM onMessageOpenedApp] Tapped: ${message.data}');
        _handleMessageTap(message.data);
      });

      // 7. Check if app was opened from terminated state by a notification tap
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('[FCM getInitialMessage] Tapped: ${initialMessage.data}');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleMessageTap(initialMessage.data);
        });
      }

      _initialized = true;
    } catch (e) {
      debugPrint('[PushNotificationService] Initialization error: $e');
    }
  }

  /// Sanitizes string into a valid FCM topic name (only [a-zA-Z0-9-_.~%]+).
  static String sanitizeTopic(String raw) {
    var slug = raw.toLowerCase().trim();
    slug = slug.replaceAll(RegExp(r'[^a-z0-9]'), '_');
    slug = slug.replaceAll(RegExp(r'_+'), '_');
    slug = slug.replaceAll(RegExp(r'^_+|_+$'), '');
    return slug.isEmpty ? 'general' : slug;
  }

  /// Generates the standard topic string for a specific course and semester.
  /// Example: Course "BCA", Sem 1 -> "topic_bca_sem_1"
  static String getCourseSemTopic(String course, int semester) {
    final c = sanitizeTopic(course);
    return 'topic_${c}_sem_$semester';
  }

  /// Generates topic for all semesters of a course.
  /// Example: Course "BCA" -> "topic_bca_all"
  static String getCourseAllTopic(String course) {
    final c = sanitizeTopic(course);
    return 'topic_${c}_all';
  }

  /// Synchronizes student FCM topic subscriptions based on their enrolled Course & Semester.
  /// Ensures BCA Sem 1 students ONLY receive BCA Sem 1 notifications.
  Future<void> syncStudentTopics({
    required String uid,
    required String course,
    required int semester,
  }) async {
    if (uid.isEmpty || course.trim().isEmpty || semester <= 0) return;

    try {
      final newCourseSemTopic = getCourseSemTopic(course, semester);
      final newCourseAllTopic = getCourseAllTopic(course);
      const campusAllTopic = 'topic_campus_announcements';

      final desiredTopics = <String>{
        campusAllTopic,
        newCourseAllTopic,
        newCourseSemTopic,
      };

      // Unsubscribe from obsolete topics previously tracked in memory
      for (final oldTopic in _currentSubscribedTopics) {
        if (!desiredTopics.contains(oldTopic)) {
          try {
            await _fcm.unsubscribeFromTopic(oldTopic);
            debugPrint('[FCM] Unsubscribed from old topic: $oldTopic');
          } catch (e) {
            debugPrint('[FCM] Error unsubscribing from $oldTopic: $e');
          }
        }
      }

      // Subscribe to desired topics
      for (final topic in desiredTopics) {
        if (!_currentSubscribedTopics.contains(topic)) {
          try {
            await _fcm.subscribeToTopic(topic);
            debugPrint('[FCM] Subscribed to topic: $topic');
          } catch (e) {
            debugPrint('[FCM] Error subscribing to $topic: $e');
          }
        }
      }

      _currentSubscribedTopics
        ..clear()
        ..addAll(desiredTopics);

      // Save token & subscribed topics in student's Firestore user document
      await _syncTokenAndTopicsToFirestore(uid, desiredTopics.toList());
    } catch (e) {
      debugPrint('[PushNotificationService] syncStudentTopics error: $e');
    }
  }

  /// Unsubscribe from student topics on logout.
  Future<void> unsubscribeAllOnLogout() async {
    for (final topic in _currentSubscribedTopics) {
      try {
        await _fcm.unsubscribeFromTopic(topic);
      } catch (_) {}
    }
    _currentSubscribedTopics.clear();
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  /// Saves the FCM device token & topic list to the user document in Firestore.
  Future<void> _syncTokenAndTopicsToFirestore(
    String uid,
    List<String> topics,
  ) async {
    try {
      final token = await _fcm.getToken();
      if (token == null || token.isEmpty) return;

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmToken': token,
        'subscribedTopics': topics,
        'fcmLastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Listen for token updates from Google Play Services
      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = _fcm.onTokenRefresh.listen((newToken) async {
        final currentAuthUid = FirebaseAuth.instance.currentUser?.uid;
        if (currentAuthUid != null && currentAuthUid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentAuthUid)
              .set({
            'fcmToken': newToken,
            'fcmLastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
    } catch (e) {
      debugPrint('[PushNotificationService] Failed to sync token to Firestore: $e');
    }
  }

  /// Displays a heads-up system tray notification when a message arrives while app is in foreground.
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] ?? 'New Notification';
    final body = notification?.body ?? message.data['body'] ?? '';

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(body),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final payloadString = message.data['pdfUrl'] ??
        message.data['fileUrl'] ??
        message.data['resourceId'] ??
        '';

    await _localNotifications.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: platformDetails,
      payload: payloadString,
    );
  }

  /// Displays a native Android Status Bar notification with sound & vibration (like WhatsApp).
  Future<void> showSystemNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(body),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final notifId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await _localNotifications.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: platformDetails,
      payload: payload ?? '',
    );
  }

  void _handleNotificationPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      _navigateToNotificationScreen();
      return;
    }
    _openPdfDirectly(payload.trim());
  }

  void _handleMessageTap(Map<String, dynamic> data) {
    final pdfUrl = (data['pdfUrl'] ?? data['fileUrl'] ?? data['supabaseUrl'])
        ?.toString()
        .trim();
    if (pdfUrl != null && pdfUrl.isNotEmpty) {
      _openPdfDirectly(
        pdfUrl,
        title: data['title']?.toString(),
        subject: data['subjectName']?.toString(),
        category: data['category']?.toString(),
      );
      return;
    }
    _navigateToNotificationScreen();
  }

  void _navigateToNotificationScreen() {
    final navContext = rootNavigatorKey.currentContext;
    if (navContext != null) {
      Navigator.of(navContext).push(
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      );
    }
  }

  void _openPdfDirectly(
    String pdfUrl, {
    String? title,
    String? subject,
    String? category,
  }) {
    final navContext = rootNavigatorKey.currentContext;
    if (navContext != null) {
      final note = NoteDoc(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        title: title ?? 'Study Material',
        subject: subject ?? 'Academic Document',
        subjectId: '',
        unit: '0',
        category: category ?? 'notes',
        course: '',
        semester: 0,
        uploaderUid: '',
        uploaderName: 'Faculty / Admin',
        pdfUrl: pdfUrl,
        supabaseUrl: pdfUrl,
        createdAt: DateTime.now(),
        status: 'published',
      );

      Navigator.of(navContext).push(
        MaterialPageRoute(builder: (_) => NotePdfScreen(note: note)),
      );
    }
  }
}
