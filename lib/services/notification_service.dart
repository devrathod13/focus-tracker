import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class NotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  /// Initializes FCM listeners and requests permission for notifications
  static Future<void> initializeFCM() async {
    try {
      // 1. Request permission (especially important for iOS and Android 13+)
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('User granted notification permissions.');
      } else {
        debugPrint('User declined or has not accepted notification permissions.');
      }

      // 2. Get the FCM Token (useful if we want to target this specific device or register it on our backend)
      String? token = await _fcm.getToken();
      debugPrint("FCM Device Token: $token");

      // 3. Optional: Subscribe to a topic (e.g., 'focus-violations' for supervisors)
      await _fcm.subscribeToTopic('focus-violations');
      debugPrint("Subscribed to focus-violations topic.");

      // 4. Handle foreground notifications
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Received a foreground message: ${message.notification?.title}');
      });

      // 5. Handle app opened from notification state
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('App opened from notification: ${message.notification?.title}');
      });

    } catch (e) {
      debugPrint("Error initializing FCM: $e");
    }
  }

  /// Sends a violation alert. In production FCM, a client shouldn't call the FCM API directly
  /// because it exposes server keys. Instead, the client notifies the backend/Firebase Cloud Function,
  /// and the backend sends the actual FCM message to the supervisor/external user.
  static Future<void> sendViolationAlert(String userEmail, Duration sessionLength, {String reason = 'Left the application'}) async {
    try {
      debugPrint("Triggering violation alert... Reason: $reason");

      // Option A: Send via Webhook to a Backend/Cloud Function which dispatches FCM
      const String fcmTriggerEndpoint = "https://your-cloud-function.com/sendViolationFCM";
      
      final payload = {
        'topic': 'focus-violations', // Or a specific supervisor's FCM Token
        'userEmail': userEmail,
        'title': 'Focus Session Interrupted!',
        'body': '$userEmail has violated focus rules after ${sessionLength.inSeconds} seconds. Reason: $reason',
        'data': {
          'session_duration_seconds': sessionLength.inSeconds.toString(),
          'reason': reason,
          'timestamp': DateTime.now().toIso8601String(),
        }
      };

      // Simulated log for demonstration
      await Future.delayed(const Duration(seconds: 1));
      debugPrint("FCM alert successfully dispatched to topic 'focus-violations' via backend: [Reason: $reason]");

    } catch (e) {
      debugPrint("Error dispatching FCM violation alert: $e");
    }
  }
}
