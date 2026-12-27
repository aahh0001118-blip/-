import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiService {
  static Future<dynamic> get(
    String endpoint, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$apiBaseUrl$endpoint')
        .replace(queryParameters: query);

    final response = await http
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(apiTimeout);

    final body = utf8.decode(response.bodyBytes);
    dynamic data;
    try {
      data = jsonDecode(body);
    } catch (_) {
      throw Exception('استجابة الخادم ليست JSON صحيحة');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map && data['message'] != null
          ? data['message'].toString()
          : 'HTTP ${response.statusCode}';
      throw Exception(message);
    }
    return data;
  }

  static Future<dynamic> health() => get('/health');

  static Future<dynamic> searchOffers({
    String? search,
    String? city,
  }) {
    return get('/api/v1/offers', query: {
      if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
      if (city != null && city != 'كل المدن') 'city': city,
    });
  }

  static Future<dynamic> salvageYards({String? city}) {
    return get('/api/v1/salvage-yards', query: {
      if (city != null && city != 'كل المدن') 'city': city,
    });
  }

  static Future<dynamic> registerSalvageYard({
    required String fullName,
    required String phone,
    required String password,
    required String storeName,
    required String city,
    required String contactPhone,
    String? district,
    String? address,
    String? commercialRegistration,
  }) async {
    final uri = Uri.parse('$apiBaseUrl/api/v1/salvage-yards/register');
    final response = await http
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'full_name': fullName.trim(),
            'phone_e164': phone.trim(),
            'password': password,
            'store_name': storeName.trim(),
            'city': city,
            'contact_phone': contactPhone.trim(),
            if (district != null && district.trim().isNotEmpty)
              'district': district.trim(),
            if (address != null && address.trim().isNotEmpty)
              'address_text': address.trim(),
            if (commercialRegistration != null &&
                commercialRegistration.trim().isNotEmpty)
              'commercial_registration': commercialRegistration.trim(),
          }),
        )
        .timeout(apiTimeout);

    final dynamic data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw Exception('استجابة الخادم ليست JSON صحيحة');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data is Map
            ? (data['message'] ?? data['error'] ?? 'تعذر التسجيل')
            : 'تعذر التسجيل',
      );
    }
    return data;
  }
}
