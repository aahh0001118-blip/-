import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  static Uri _uri(String endpoint, {Map<String, String>? query}) {
    final base = Uri.tryParse(apiBaseUrl);
    if (base == null ||
        !base.hasAuthority ||
        (base.scheme != 'https' && base.scheme != 'http')) {
      throw const ApiException('عنوان خادم API غير صالح. تحقق من إعداد التطبيق.');
    }

    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(
      path: '$basePath$endpoint',
      queryParameters: query,
    );
  }

  static Future<dynamic> _send(
    Uri uri,
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(apiTimeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw ApiException('انتهت مهلة الاتصال بالخادم (${uri.host}).');
    } on http.ClientException {
      throw ApiException(
        'تعذر الاتصال بالخادم (${uri.host}). تحقق من نشر API واتصال الإنترنت.',
      );
    }
  }

  static dynamic _decodeResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final contentType =
        response.headers['content-type']?.split(';').first.trim().toLowerCase();
    final isJson = contentType == 'application/json' ||
        (contentType?.endsWith('+json') ?? false);

    dynamic data;
    if (isJson) {
      try {
        data = jsonDecode(body);
      } on FormatException {
        throw ApiException(
          'أعاد الخادم JSON غير صالح (HTTP ${response.statusCode}).',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (data is Map) {
        final message = data['message'] ?? data['error'];
        if (message != null) {
          throw ApiException('HTTP ${response.statusCode}: $message');
        }
      }
      throw ApiException(
        isJson
            ? 'فشل طلب API (HTTP ${response.statusCode}).'
            : 'الخادم لا يعيد JSON (HTTP ${response.statusCode}). '
                'تحقق من نشر خدمة Render ومسار API.',
      );
    }

    if (!isJson) {
      throw const ApiException(
        'استجابة الخادم ليست JSON. تحقق من عنوان API ونشر خدمة Render.',
      );
    }
    return data;
  }

  static Future<dynamic> get(
    String endpoint, {
    Map<String, String>? query,
  }) async {
    final uri = _uri(endpoint, query: query);
    return _send(
      uri,
      () => http.get(uri, headers: {'Accept': 'application/json'}),
    );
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
    final uri = _uri('/api/v1/salvage-yards/register');
    return _send(
      uri,
      () => http.post(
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
      ),
    );
  }
}
