import 'package:flutter/material.dart';
import 'package:frontend/app.dart';
import 'package:frontend/services/api_service.dart';

void main() {
  // Backend URL: from ?api= query, or default to localhost:8080 when running locally
  final api = Uri.base.queryParameters['api'];
  if (api != null && api.isNotEmpty) {
    ApiService.setBaseUrl(api);
  } else {
    ApiService.setBaseUrlFromOrigin(Uri.base);
  }
  runApp(const TempConvApp());
}
