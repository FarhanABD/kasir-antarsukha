import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/menu_model.dart';
import '../models/service_model.dart';
import '../models/barber_model.dart';
import '../models/angkringan_expense_model.dart';
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const baseUrl = 'https://antarsukha.id/api';
  // static const baseUrl = 'http://192.168.100.24:8000/api'; //  Hubungkan dengan port :8000
  static String? token;

  // ================= MENU =================
  static Future<List<MenuModel>> fetchMenus() async {
    try {
      print("REQUEST MENU");

      final res = await http.get(
        Uri.parse('$baseUrl/menus'),
        headers: {'Accept': 'application/json'},
      );

      print("STATUS = ${res.statusCode}");
      print("BODY = ${res.body}");

      if (res.statusCode == 200) {
        final jsonData = jsonDecode(res.body);
        final List list = jsonData['data'];

        return list.map((e) => MenuModel.fromJson(e)).toList();
      }

      throw Exception("Gagal Ambil Menu");
    } catch (e) {
      print("ERROR MENU = $e");
      rethrow;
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
      throw Exception('Gagal Ambil Layanan');
    }
  }

  static Future<bool> saveBarberTransaction(Map data) async {
    final response = await http.post(
      Uri.parse("$baseUrl/transaction/barber"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(data),
    );

    print("STATUS: ${response.statusCode}");
    print("BODY: ${response.body}");

    if (response.statusCode == 200) {
      return true;
    }

    return false;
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
    } catch (e, stackTrace) {
      print("ERROR API : $e");
      print(stackTrace);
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

  static Future fetchBarberTransactions({
    String? kasir,
    String? tanggal,
  }) async {
    final query = {
      if (kasir != null) "kasir": kasir,
      if (tanggal != null) "tanggal": tanggal,
    };

    final uri = Uri.parse(
      "$baseUrl/transactions/barber",
    ).replace(queryParameters: query);

    final res = await http.get(uri);

    return jsonDecode(res.body);
  }

  static Future fetchAngkringanTransactions({
    String? kasir,
    String? tanggal,
    String? metodePembayaran,
  }) async {
    final query = {
      if (kasir != null) "kasir": kasir,
      if (tanggal != null) "tanggal": tanggal,
      if (metodePembayaran != null) "metode_pembayaran": metodePembayaran,
    };

    final uri = Uri.parse(
      "$baseUrl/transactions/angkringan",
    ).replace(queryParameters: query);

    final res = await http.get(uri);

    return jsonDecode(res.body);
  }

  // ================= ANGKRINGAN EXPENSES =================
  static Future<List<AngkringanExpenseModel>> fetchAngkringanExpenses() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/angkringan-expenses'),
        headers: {'Accept': 'application/json'},
      );

      print("EXPENSE STATUS: ${res.statusCode}");
      print("EXPENSE BODY: ${res.body}");

      if (res.statusCode == 200) {
        final jsonData = jsonDecode(res.body);
        final List list = jsonData['data'];
        return list.map((e) => AngkringanExpenseModel.fromJson(e)).toList();
      }

      throw Exception("Gagal Ambil Pengeluaran");
    } catch (e) {
      print("ERROR EXPENSE = $e");
      rethrow;
    }
  }

  static Future<bool> createAngkringanExpense({
    required String namaPengeluaran,
    required int jumlah,
    required String tanggal,
    String? namaKasir,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/angkringan-expenses'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'nama_pengeluaran': namaPengeluaran,
          'jumlah': jumlah,
          'tanggal': tanggal,
          'nama_kasir': namaKasir,
        }),
      );

      print("CREATE EXPENSE STATUS: ${res.statusCode}");
      print("CREATE EXPENSE BODY: ${res.body}");

      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      print("ERROR CREATE EXPENSE: $e");
      return false;
    }
  }

  static Future<String?> uploadAngkringanExpenseReceipt(int id, XFile imageFile) async {
    try {
      final uri = Uri.parse('$baseUrl/angkringan-expenses/$id/upload-receipt');
      final request = http.MultipartRequest('POST', uri);
      
      request.headers.addAll({
        'Accept': 'application/json',
      });

      final bytes = await imageFile.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'bukti_resi',
          bytes,
          filename: imageFile.name,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print("UPLOAD RECEIPT STATUS: ${response.statusCode}");
      print("UPLOAD RECEIPT BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return null; // Success
      } else {
        try {
          final resData = jsonDecode(response.body);
          if (resData['errors'] != null) {
            final Map errors = resData['errors'];
            return errors.values.map((e) => (e as List).join(", ")).join("; ");
          }
          return resData['message'] ?? "Gagal dengan status ${response.statusCode}";
        } catch (_) {
          return "Server error: ${response.statusCode}";
        }
      }
    } catch (e) {
      print("ERROR UPLOAD RECEIPT: $e");
      return e.toString();
    }
  }
}
