import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  const ApiException(this.message, this.statusCode);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  static const String baseUrl = "https://mobile-app-vnfs.onrender.com";

  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await AuthService.getAccessToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static dynamic _decode(http.Response response) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = response.body;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return body;
    final msg = body is Map
        ? (body['detail'] ?? body['error'] ?? body.toString())
        : body.toString();
    throw ApiException(msg.toString(), response.statusCode);
  }

  // ── AUTH ──────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> login(
      String username, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/token/'),
      headers: await _headers(),
      body: jsonEncode({'username': username, 'password': password}),
    );
    return _decode(res);
  }

  static Future<void> register(
      String username, String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/register/'),
      headers: await _headers(),
      body: jsonEncode(
          {'username': username, 'email': email, 'password': password}),
    );
    _decode(res);
  }

  /// Returns null if available, or a Map<field, errorKey> if taken.
  static Future<Map<String, String>?> checkEmail({
    required String email,
    required String username,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/check-email/'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'username': username}),
      );
      if (res.statusCode == 200) return null; // all good
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return body.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return null; // network error → let backend catch it at submit
    }
  }



  // ── PROFILE ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getProfile() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/profile/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  static Future<void> updateProfile(Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/api/profile/update/'),
      headers: await _headers(auth: true),
      body: jsonEncode(data),
    );
    _decode(res);
  }

  // ── HYDRATION SESSION ─────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> startSession({
    required String activityLevel,
    double? ambientTemperature, // من DHT22 تلقائياً → weather يُحسب في Backend
    double? ambientHumidity,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/hydration/start/'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'activity_level': activityLevel,
        if (ambientTemperature != null)
          'ambient_temperature': ambientTemperature,
        if (ambientHumidity != null) 'ambient_humidity': ambientHumidity,
      }),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> endSession() async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/hydration/end/'),
      headers: await _headers(auth: true),
      body: jsonEncode({}),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> logWater(double amount) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/hydration/log/'),
      headers: await _headers(auth: true),
      body: jsonEncode({'amount': amount}),
    );
    return _decode(res);
  }
  static Future<Map<String, dynamic>> undoWater({int? logId}) async {
    final uri = logId != null
        ? Uri.parse('$baseUrl/api/hydration/undo/?log_id=$logId')
        : Uri.parse('$baseUrl/api/hydration/undo/');
    final res = await http.delete(
      uri,
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> getCurrentSession() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/hydration/current/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  // ── BODY AI ───────────────────────────────────────────────────────────────
  // ✅ يرسل body فارغ {} — Backend يأخذ كل شيء من الـ active session

  static Future<Map<String, dynamic>> analyzeBody() async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/body/analyze/'),
      headers: await _headers(auth: true),
      body: jsonEncode({}),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> getBodyDashboard() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/body/dashboard/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  static Future<List<dynamic>> getBodyHistory() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/body/history/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  // ── SKIN AI ───────────────────────────────────────────────────────────────
  // ✅ Time_of_Day يُحسب تلقائياً في Backend — لا نرسله

  static Future<Map<String, dynamic>> analyzeSkin({
    required double electricalCapacitance,
    required double skinTemperature,
    required double skinConductance,
    required double ambientHumidity,
    required double ambientTemperature,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/skin/analyze/'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'Electrical_Capacitance': electricalCapacitance,
        'Skin_Temperature': skinTemperature,
        'Skin_Conductance': skinConductance,
        'Ambient_Humidity': ambientHumidity,
        'Ambient_Temperature': ambientTemperature,
        // Time_of_Day محذوف → يُحسب في Backend تلقائياً
      }),
    );
    return _decode(res);
  }

  static Future<List<dynamic>> getSkinHistory() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/skin/history/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }

  // ── FINAL FUSION ──────────────────────────────────────────────────────────
  // ✅ Body data من session تلقائياً — نرسل Skin data فقط

  static Future<Map<String, dynamic>> analyzeFinal({
    required double electricalCapacitance,
    required double skinTemperature,
    required double skinConductance,
    required double ambientHumidity,
    required double ambientTemperature,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/final/analyze/'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'Electrical_Capacitance': electricalCapacitance,
        'Skin_Temperature': skinTemperature,
        'Skin_Conductance': skinConductance,
        'Ambient_Humidity': ambientHumidity,
        'Ambient_Temperature': ambientTemperature,
        // physicalActivity, weather, waterConsumed → من session تلقائياً
        // Time_of_Day → من Backend تلقائياً
      }),
    );
    return _decode(res);
  }

  static Future<List<dynamic>> getFinalHistory() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/final/history/'),
      headers: await _headers(auth: true),
    );
    return _decode(res);
  }
}