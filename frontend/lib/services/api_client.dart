import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';

class TranslationApiException implements Exception {
  const TranslationApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class TranslationApiResult {
  const TranslationApiResult({
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.provider,
  });

  final String originalText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final String provider;
}

class ApiClient {
  ApiClient({
    String? baseUrl,
    http.Client? client,
  })  : _baseUrl = baseUrl ?? AppConstants.defaultBackendUrl,
        _client = client ?? http.Client();

  String _baseUrl;
  final http.Client _client;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) {
      _baseUrl = trimmed;
    }
  }

  Future<Map<String, dynamic>> checkHealth() async {
    final uri = Uri.parse('$_baseUrl/health');
    final response = await _client.get(uri).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw TranslationApiException(
        'Backend health check failed (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<TranslationApiResult> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/translate');
    final body = jsonEncode({
      'text': text,
      'source_language': sourceLanguage,
      'target_language': targetLanguage,
    });

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const TranslationApiException(
        'Translation request timed out. Check backend connectivity.',
      );
    } on SocketException {
      throw const TranslationApiException(
        'Cannot reach VAANI backend. Ensure the server is running.',
      );
    } on http.ClientException catch (e) {
      throw TranslationApiException('Network error: ${e.message}');
    }

    Map<String, dynamic>? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode != 200) {
      final detail = decoded?['detail']?.toString();
      throw TranslationApiException(
        detail ?? 'Translation failed (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    final translatedText = decoded?['translated_text']?.toString().trim() ?? '';
    if (translatedText.isEmpty) {
      throw const TranslationApiException(
        'Backend returned an empty translation.',
      );
    }

    return TranslationApiResult(
      originalText: decoded?['original_text']?.toString() ?? text,
      translatedText: translatedText,
      sourceLanguage: decoded?['source_language']?.toString() ?? sourceLanguage,
      targetLanguage: decoded?['target_language']?.toString() ?? targetLanguage,
      provider: decoded?['provider']?.toString() ?? 'unknown',
    );
  }
}
