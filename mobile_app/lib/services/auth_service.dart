import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  static int? currentUserId;
  static String? currentUserEmail;
  static String? currentUserName;
  static String? currentUserCountry;
  static String? currentDeliveryCountry;
  static String? accessToken;
  static String? tokenExpiresAt;

  static Map<String, String> get authHeaders {
    final token = accessToken;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static bool get isSignedIn => currentUserId != null && accessToken != null;

  static Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    accessToken = prefs.getString('access_token');
    tokenExpiresAt = prefs.getString('token_expires_at');
    currentUserId = prefs.getInt('user_id');
    currentUserEmail = prefs.getString('user_email');
    currentUserName = prefs.getString('user_name');
    currentUserCountry = prefs.getString('user_country');
    currentDeliveryCountry = prefs.getString('delivery_country');

    final expires = tokenExpiresAt == null
        ? null
        : DateTime.tryParse(tokenExpiresAt!);
    if (expires == null || expires.isBefore(DateTime.now().toUtc())) {
      await logout();
    }
  }

  static Future<void> _saveSession(Map<String, dynamic> data) async {
    final user = data['user'] as Map<String, dynamic>;
    currentUserId = (user['id'] as num).toInt();
    currentUserEmail = user['email'].toString();
    currentUserName = user['name']?.toString();
    currentUserCountry = user['country']?.toString() ?? 'US';
    currentDeliveryCountry =
        user['delivery_country']?.toString() ?? currentUserCountry;
    accessToken = data['access_token']?.toString();
    tokenExpiresAt = data['expires_at']?.toString();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', currentUserId!);
    await prefs.setString('user_email', currentUserEmail!);
    await prefs.setString('user_name', currentUserName ?? '');
    await prefs.setString('user_country', currentUserCountry ?? 'US');
    await prefs.setString('delivery_country', currentDeliveryCountry ?? 'US');
    await prefs.setString('access_token', accessToken!);
    if (tokenExpiresAt != null) {
      await prefs.setString('token_expires_at', tokenExpiresAt!);
    }
  }

  static Future<void> logout() async {
    currentUserId = null;
    currentUserEmail = null;
    currentUserName = null;
    currentUserCountry = null;
    currentDeliveryCountry = null;
    accessToken = null;
    tokenExpiresAt = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
    await prefs.remove('user_country');
    await prefs.remove('delivery_country');
    await prefs.remove('access_token');
    await prefs.remove('token_expires_at');
  }

  static Future<String?> login(String email, String password) async {
    try {
      debugPrint('LOGIN REQUEST: $baseUrl/login');

      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      debugPrint('STATUS: ${response.statusCode}');
      debugPrint('BODY: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveSession(data);
        return null;
      }

      final data = jsonDecode(response.body);
      return data['detail'].toString();
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      return e.toString();
    }
  }

  static Future<RegistrationCodeResult> requestRegistrationCode(
    String name,
    String email,
    String password, {
    String country = 'US',
    String? deliveryCountry,
  }) async {
    try {
      debugPrint('REGISTER REQUEST: $baseUrl/register');

      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'country': country,
          'delivery_country': deliveryCountry ?? country,
        }),
      );

      debugPrint('STATUS: ${response.statusCode}');
      debugPrint('BODY: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return RegistrationCodeResult(
          devCode: data['dev_code']?.toString(),
          emailSent: data['email_sent'] == true,
        );
      }

      final data = jsonDecode(response.body);
      return RegistrationCodeResult(error: data['detail'].toString());
    } catch (e) {
      debugPrint('REGISTER ERROR: $e');
      return RegistrationCodeResult(error: e.toString());
    }
  }

  static Future<String?> verifyRegistrationCode(
    String email,
    String code,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'code': code}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        await _saveSession(data);
        return null;
      }

      final data = jsonDecode(response.body);
      return data['detail'].toString();
    } catch (e) {
      debugPrint('VERIFY REGISTER ERROR: $e');
      return e.toString();
    }
  }
}

class RegistrationCodeResult {
  final String? error;
  final String? devCode;
  final bool emailSent;

  const RegistrationCodeResult({
    this.error,
    this.devCode,
    this.emailSent = false,
  });

  bool get ok => error == null;
}
