import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/menu_model.dart';
import '../models/service_model.dart';
import '../models/barber_model.dart';

class ApiService {
  static const baseUrl = 'https://antarsukha.id/api';
  static String? token;

  // ================= MENU =================
  static Future<List<MenuModel>> fetchMenus() async {
    final res = await http.get(
      Uri.parse('$baseUrl/menus'),
      headers: {'Accept': 'application/json'},
    );

    print("MENU STATUS: ${res.statusCode}");
    print("MENU BODY: ${res.body}");

    if (res.statusCode == 200) {
      final jsonData = json.decode(res.body);
      final List list = jsonData['data'];
      return list.map((e) => MenuModel.fromJson(e)).toList();
    } else {
      throw Exception('Failed load menus');
    }
  }

  // ================= SERVICE =================
  static Future<List<ServiceModel>> fetchServices() async {
    final res = await http.get(
      Uri.parse('$baseUrl/services'),
      headers: {'Accept': 'application/json'},
    );

    print("SERVICE STATUS: ${res.statusCode}");
    print("SERVICE BODY: ${res.body}");

    if (res.statusCode == 200) {
      final jsonData = json.decode(res.body);
      final List list = jsonData['data'];
      return list.map((e) => ServiceModel.fromJson(e)).toList();
    } else {
      throw Exception('Failed load services');
    }
  }

  static Future<bool> saveBarberTransaction(Map data) async {
    final res = await http.post(
      Uri.parse("$baseUrl/transaction/barber"),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(data),
    );

    print("STATUS: ${res.statusCode}");
    print("BODY: ${res.body}");

    return res.statusCode == 200 || res.statusCode == 201;
  }

  static Future<bool> saveAngkringanTransaction(
    Map<String, dynamic> payload,
  ) async {
    try {
      final res = await http.post(
        // Uri.parse('$baseUrl/angkringan-transactions'),
        Uri.parse('$baseUrl/transaction/angkringan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },

        body: jsonEncode(payload),
      );

      print("STATUS: ${res.statusCode}");
      print("BODY: ${res.body}");

      if (res.statusCode == 422) {
        print("VALIDATION ERROR");
      }

      print("PAYLOAD: ${jsonEncode(payload)}");

      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      print("ERROR API: $e");
      return false;
    }
  }

  static Future<List<BarberModel>> fetchBarbers() async {
    final res = await http.get(
      Uri.parse('$baseUrl/barbers'),
      headers: {"Content-Type": "application/json"},
    );

    print("BARBER API: ${res.body}");

    if (res.statusCode == 200) {
      final jsonData = json.decode(res.body);

      final List list = jsonData['data'];

      return list.map((e) => BarberModel.fromJson(e)).toList();
    } else {
      throw Exception("Failed load barbers");
    }
  }

  static Future<String?> login(String email, String password) async {
    final res = await http.post(
      Uri.parse("$baseUrl/login"),
      headers: {"Accept": "application/json"},
      body: {"email": email, "password": password},
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['token'];
    } else {
      return null;
    }
  }
}
