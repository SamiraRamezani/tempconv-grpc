import 'dart:convert';
import 'package:http/http.dart' as http;

/// Calls the temperature conversion backend.
/// Base URL is read from query param ?api= or env / build-time default.
class ApiService {
  static String _baseUrl = '';

  /// Set the backend base URL (e.g. http://localhost:8080 or https://api.example.com).
  static void setBaseUrl(String url) {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  /// When no ?api= is set: on localhost always use :8080 (Go backend); otherwise same origin.
  static void setBaseUrlFromOrigin(Uri pageOrigin) {
    if (_baseUrl.isNotEmpty) return;
    final host = pageOrigin.host;
    if (host.isEmpty || host == 'localhost' || host == '127.0.0.1') {
      _baseUrl = 'http://localhost:8080';
    }
    // else leave _baseUrl empty = same origin (deployed behind nginx with /convert/ proxy)
  }

  String get baseUrl {
    if (_baseUrl.isNotEmpty) return _baseUrl;
    return '';
  }

  Future<double> celsiusToFahrenheit(double c) async {
    final uri = Uri.parse('$baseUrl/convert/c-to-f').replace(queryParameters: {'c': c.toString()});
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('API error: ${res.statusCode} ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['fahrenheit'] as num).toDouble();
  }

  Future<double> fahrenheitToCelsius(double f) async {
    final uri = Uri.parse('$baseUrl/convert/f-to-c').replace(queryParameters: {'f': f.toString()});
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('API error: ${res.statusCode} ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['celsius'] as num).toDouble();
  }
}
