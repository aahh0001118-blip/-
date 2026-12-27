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
}
