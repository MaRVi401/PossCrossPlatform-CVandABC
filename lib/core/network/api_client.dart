import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  final Dio _dio;

  static String get defaultApiBaseUrl => (!kIsWeb && Platform.isAndroid)
      ? 'http://10.0.2.2:8000/api/v1'
      : 'http://localhost:8000/api/v1';

  static String get defaultCctvBaseUrl => (!kIsWeb && Platform.isAndroid)
      ? 'http://10.0.2.2:5000'
      : 'http://localhost:5000';

  static const String _prefApiKey = 'custom_api_base_url';
  static const String _prefCctvKey = 'custom_cctv_base_url';

  static String _apiBaseUrl = defaultApiBaseUrl;
  static String _cctvBaseUrl = defaultCctvBaseUrl;

  static String get apiBaseUrl => _apiBaseUrl;
  static String get cctvBaseUrl => _cctvBaseUrl;
  static bool get isUsingDefaultLocalhost =>
      _apiBaseUrl == defaultApiBaseUrl && _cctvBaseUrl == defaultCctvBaseUrl;

  ApiClient(this._dio) {
    _dio.options.baseUrl = _apiBaseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);
    _dio.options.headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = _apiBaseUrl;
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  static Future<void> loadSavedServerConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedApi = prefs.getString(_prefApiKey);
    final savedCctv = prefs.getString(_prefCctvKey);

    _apiBaseUrl =
        (savedApi != null && savedApi.isNotEmpty) ? savedApi : defaultApiBaseUrl;
    _cctvBaseUrl = (savedCctv != null && savedCctv.isNotEmpty)
        ? savedCctv
        : defaultCctvBaseUrl;
  }

  static Future<void> setServerConfig({
    required String apiDomainOrHost,
    String? cctvDomainOrHost,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    _apiBaseUrl = _normalizeApiUrl(apiDomainOrHost);
    _cctvBaseUrl = _normalizeCctvUrl(
      (cctvDomainOrHost != null && cctvDomainOrHost.trim().isNotEmpty)
          ? cctvDomainOrHost
          : apiDomainOrHost,
    );

    await prefs.setString(_prefApiKey, _apiBaseUrl);
    await prefs.setString(_prefCctvKey, _cctvBaseUrl);
  }

  static Future<void> resetToLocalhost() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefApiKey);
    await prefs.remove(_prefCctvKey);
    _apiBaseUrl = defaultApiBaseUrl;
    _cctvBaseUrl = defaultCctvBaseUrl;
  }

  static String _normalizeApiUrl(String input) {
    final clean = input.trim().replaceAll(RegExp(r'\/+$'), '');
    if (clean.isEmpty) return defaultApiBaseUrl;

    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean.endsWith('/api/v1') ? clean : '$clean/api/v1';
    }

    final hasPort = RegExp(r':\d+$').hasMatch(clean);
    final hostWithPort = hasPort ? clean : '$clean:8000';
    return 'http://$hostWithPort/api/v1';
  }

  static String _normalizeCctvUrl(String input) {
    final clean = input.trim().replaceAll(RegExp(r'\/+$'), '');
    if (clean.isEmpty) return defaultCctvBaseUrl;

    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean.replaceFirst(RegExp(r'\/api\/v1$'), '');
    }

    final hostOnly = clean.replaceFirst(RegExp(r':\d+$'), '');
    return 'http://$hostOnly:5000';
  }

  Dio get client => _dio;

  Dio get cctvClient {
    return Dio(
      BaseOptions(
        baseUrl: _cctvBaseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        headers: {
          'ngrok-skip-browser-warning': 'true',
        },
      ),
    );
  }
}