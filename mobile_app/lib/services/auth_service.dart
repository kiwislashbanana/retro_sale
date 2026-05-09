import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  static const String baseUrl = 'http://10.0.2.2:8000';

  static Future<String?> login(String email, String password) async {
    try {
      print('LOGIN REQUEST: $baseUrl/login');

      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode == 200) {
        return null;
      }

      final data = jsonDecode(response.body);
      return data['detail'].toString();
    } catch (e) {
      print('LOGIN ERROR: $e');
      return e.toString();
    }
  }

  static Future<String?> register(String email, String password) async {
    try {
      print('REGISTER REQUEST: $baseUrl/register');

      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode == 200) {
        return null;
      }

      final data = jsonDecode(response.body);
      return data['detail'].toString();
    } catch (e) {
      print('REGISTER ERROR: $e');
      return e.toString();
    }
  }
}
