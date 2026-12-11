import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;
  String? token;

  Map<String, String> _headers({bool json = true}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${AppConfig.origin}$normalized');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _send(() => _http.get(_uri(path, query), headers: _headers()));
  }

  Future<Map<String, dynamic>> post(String path, {Object? body}) {
    return _send(() => _http.post(
          _uri(path),
          headers: _headers(),
          body: jsonEncode(body ?? const {}),
        ));
  }

  Future<Map<String, dynamic>> patch(String path, {Object? body}) {
    return _send(() => _http.patch(
          _uri(path),
          headers: _headers(),
          body: jsonEncode(body ?? const {}),
        ));
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(() => _http.delete(_uri(path), headers: _headers(json: false)));
  }

  Future<Map<String, dynamic>> upload(
    String path, {
    required String field,
    required List<String> filePaths,
  }) async {
    final request = http.MultipartRequest('POST', _uri(path));
    if (token != null && token!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    for (final filePath in filePaths) {
      request.files.add(await http.MultipartFile.fromPath(field, filePath));
    }
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 40));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    } on TimeoutException {
      throw ApiException('The upload took too long. Try again.');
    } on SocketException {
      throw ApiException('Cannot reach SiteCrew. Check your connection.');
    } on http.ClientException {
      throw ApiException('Cannot reach SiteCrew. Check your connection.');
    }
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() call) async {
    try {
      final response = await call().timeout(const Duration(seconds: 25));
      return _decode(response);
    } on TimeoutException {
      throw ApiException('SiteCrew took too long to respond.');
    } on SocketException {
      throw ApiException('Cannot reach SiteCrew. Check your connection.');
    } on http.ClientException {
      throw ApiException('Cannot reach SiteCrew. Check your connection.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode == 204 || response.body.isEmpty) {
      if (response.statusCode >= 400) {
        throw ApiException('Request failed.', statusCode: response.statusCode);
      }
      return {};
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      if (response.statusCode >= 400) {
        throw ApiException('Request failed.', statusCode: response.statusCode);
      }
      return {};
    }

    if (response.statusCode >= 400) {
      final message = decoded is Map && decoded['error'] != null
          ? '${decoded['error']}'
          : 'Request failed.';
      throw ApiException(message, statusCode: response.statusCode);
    }

    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {'data': decoded};
  }
}
