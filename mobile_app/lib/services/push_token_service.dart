import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'notification_service.dart';

class PushTokenService {
  static bool _refreshListenerAttached = false;
  static bool _foregroundListenerAttached = false;

  static Future<void> registerDevice() async {
    if (!AuthService.isSignedIn || kIsWeb) return;

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return;
    }

    final token = await messaging.getToken();
    if (token != null) {
      await _sendToken(token);
    }

    if (!_refreshListenerAttached) {
      _refreshListenerAttached = true;
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _sendToken(token);
      });
    }

    if (!_foregroundListenerAttached) {
      _foregroundListenerAttached = true;
      FirebaseMessaging.onMessage.listen(NotificationService.showRemoteMessage);
    }
  }

  static Future<void> _sendToken(String token) async {
    final userId = AuthService.currentUserId;
    if (userId == null || AuthService.accessToken == null) return;

    try {
      await http.post(
        Uri.parse('${AuthService.baseUrl}/users/$userId/push-token'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'token': token, 'platform': 'android'}),
      );
    } catch (error) {
      debugPrint('PUSH TOKEN ERROR: $error');
    }
  }
}
