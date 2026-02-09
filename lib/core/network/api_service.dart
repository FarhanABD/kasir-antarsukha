import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = "http://YOUR_SERVER_IP/api";

  static Future post(String endpoint, Map body) async {
    final prefs = await SharedPreferences.getInstance();

    String? token = prefs.getString('auth_token');
    String mode = prefs.getString('app_mode') ?? 'barber';

    final response = await http.post(
      Uri.parse("$baseUrl/$endpoint"),
      headers: {
        'Authorization': 'Bearer $token',
        'X-APP-MODE': mode,
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    return response;
  }
}
