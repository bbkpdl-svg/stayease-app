import 'dart:convert';

import 'package:http/http.dart' as http;

/// Override at run time, e.g. for the Android emulator:
///   flutter run --dart-define=API_URL=http://10.0.2.2:3000/api
const _base = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3000/api');

class ApiException implements Exception {
  ApiException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

class ApiClient {
  String? token;

  Future<dynamic> _send(String method, String path, {Object? body}) async {
    final req = http.Request(method, Uri.parse('$_base$path'));
    req.headers['Content-Type'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) req.body = jsonEncode(body);
    try {
      // Generous timeout: a free-tier host can take ~1 minute to wake from sleep.
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
      final data = res.body.isEmpty ? null : jsonDecode(res.body);
      if (res.statusCode >= 400) {
        final msg = data is Map ? data['error']?.toString() : null;
        throw ApiException(msg ?? 'Request failed (${res.statusCode})', res.statusCode);
      }
      return data;
    } on ApiException {
      rethrow;
    } on Exception {
      throw ApiException('Cannot reach the server. Is the backend running?');
    }
  }

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, {Object? body}) => _send('POST', path, body: body);
  Future<dynamic> put(String path, {Object? body}) => _send('PUT', path, body: body);
  Future<dynamic> patch(String path, {Object? body}) => _send('PATCH', path, body: body);
  Future<dynamic> delete(String path, {Object? body}) => _send('DELETE', path, body: body);
}
