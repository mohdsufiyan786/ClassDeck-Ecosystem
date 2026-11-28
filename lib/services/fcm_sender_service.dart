import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

/// Direct FCM HTTP v1 Sender Service
/// Sends high-priority push notifications to FCM topics (e.g. topic_bca_sem_1)
/// via Google Cloud FCM HTTP v1 API so that student phones receive
/// notifications in the Android Status Bar even when the app is completely CLOSED.
class FcmSenderService {
  FcmSenderService._();
  static final FcmSenderService instance = FcmSenderService._();

  static const String projectId = 'noteverse-38ba9';
  static const String _fcmEndpoint =
      'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';

  static const Map<String, dynamic> _serviceAccountCredentials = {
    "type": "service_account",
    "project_id": "YOUR_PROJECT_ID",
    "private_key_id": "YOUR_PRIVATE_KEY_ID",
    "private_key":
        "-----BEGIN PRIVATE KEY-----\nYOUR_GCP_SERVICE_ACCOUNT_PRIVATE_KEY_HERE\n-----END PRIVATE KEY-----\n",
    "client_email":
        "firebase-adminsdk-placeholder@your-project.iam.gserviceaccount.com",
    "client_id": "YOUR_CLIENT_ID",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url":
        "https://www.googleapis.com/robot/v1/metadata/x509/placeholder",
    "universe_domain": "googleapis.com"
  };

  AutoRefreshingAuthClient? _cachedClient;

  /// Retrieves an authenticated HTTP client authorized for Firebase Messaging.
  Future<http.Client?> _getAuthenticatedClient() async {
    if (_cachedClient != null &&
        _cachedClient!.credentials.accessToken.hasExpired == false) {
      return _cachedClient!;
    }

    final privateKey =
        _serviceAccountCredentials['private_key'] as String? ?? '';
    if (privateKey.contains('YOUR_GCP_SERVICE_ACCOUNT_PRIVATE_KEY') ||
        privateKey.isEmpty) {
      debugPrint(
          '[FcmSenderService] Placeholder service account credentials. FCM topic push skipped.');
      return null;
    }

    final accountCredentials =
        ServiceAccountCredentials.fromJson(_serviceAccountCredentials);
    final scopes = const [
      'https://www.googleapis.com/auth/firebase.messaging',
    ];

    _cachedClient =
        await clientViaServiceAccount(accountCredentials, scopes);
    return _cachedClient!;
  }

  /// Sends a push notification to an FCM topic (e.g. "topic_bca_sem_1").
  /// This will trigger an Android Status Bar alert on student phones
  /// EVEN when their phone is locked or app is completely closed.
  Future<bool> sendTopicNotification({
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      final client = await _getAuthenticatedClient();
      if (client == null) {
        return false;
      }

      final payload = {
        "message": {
          "topic": topic,
          "notification": {
            "title": title.trim(),
            "body": body.trim(),
          },
          "android": {
            "priority": "HIGH",
            "notification": {
              "channel_id": "noteverse_channel",
              "notification_priority": "PRIORITY_MAX",
              "default_sound": true,
              "default_vibrate_timings": true,
              "icon": "ic_notification",
              "click_action": "FLUTTER_NOTIFICATION_CLICK",
            },
          },
          "data": {
            "click_action": "FLUTTER_NOTIFICATION_CLICK",
            "title": title.trim(),
            "body": body.trim(),
            ...?data,
          }
        }
      };

      final response = await client.post(
        Uri.parse(_fcmEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('[FcmSenderService] Successfully dispatched FCM push to topic: $topic');
        return true;
      } else {
        debugPrint(
            '[FcmSenderService] FCM send error (${response.statusCode}): ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('[FcmSenderService] Exception sending push to topic $topic: $e');
      return false;
    }
  }
}
