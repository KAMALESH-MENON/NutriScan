import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/daily_goals.dart';
import '../models/food_item.dart';

class BackendApiException implements Exception {
  BackendApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthResponse {
  AuthResponse({required this.token, required this.email});

  final String token;
  final String email;
}

class BackendApiService {
  BackendApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _defaultBaseUrl = String.fromEnvironment(
    'NUTRISCAN_API_BASE_URL',
    defaultValue: 'http://localhost:4000',
  );

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final trimmed = _defaultBaseUrl.trim();
    final baseUrl = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;

    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _requestJson({
    required String method,
    required String path,
    String? authToken,
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (authToken != null) 'Authorization': 'Bearer $authToken',
    };

    final uri = _buildUri(path, query);
    late final http.Response response;

    switch (method) {
      case 'GET':
        response = await _client.get(uri, headers: headers);
        break;
      case 'POST':
        response = await _client.post(
          uri,
          headers: headers,
          body: jsonEncode(body ?? const <String, dynamic>{}),
        );
        break;
      case 'PUT':
        response = await _client.put(
          uri,
          headers: headers,
          body: jsonEncode(body ?? const <String, dynamic>{}),
        );
        break;
      case 'DELETE':
        response = await _client.delete(uri, headers: headers);
        break;
      default:
        throw BackendApiException('Unsupported method: $method');
    }

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message'] as String? ?? 'Request failed.';
      throw BackendApiException(message);
    }

    return decoded;
  }

  Future<AuthResponse> register({
    required String email,
    required String password,
  }) async {
    final json = await _requestJson(
      method: 'POST',
      path: '/auth/register',
      body: <String, dynamic>{'email': email, 'password': password},
    );

    return AuthResponse(
      token: json['token'] as String,
      email: (json['user'] as Map<String, dynamic>)['email'] as String,
    );
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _requestJson(
      method: 'POST',
      path: '/auth/login',
      body: <String, dynamic>{'email': email, 'password': password},
    );

    return AuthResponse(
      token: json['token'] as String,
      email: (json['user'] as Map<String, dynamic>)['email'] as String,
    );
  }

  Future<List<FoodItem>> fetchFoodItemsForDate({
    required String authToken,
    required DateTime date,
  }) async {
    final json = await _requestJson(
      method: 'GET',
      path: '/api/food-items',
      authToken: authToken,
      query: <String, String>{'date': _dayKey(date)},
    );

    final items = (json['items'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    return items.map(FoodItem.fromJson).toList();
  }

  Future<void> upsertFoodItem({
    required String authToken,
    required FoodItem item,
  }) async {
    await _requestJson(
      method: 'POST',
      path: '/api/food-items',
      authToken: authToken,
      body: item.toJson(),
    );
  }

  Future<void> deleteFoodItem({
    required String authToken,
    required String id,
  }) async {
    await _requestJson(
      method: 'DELETE',
      path: '/api/food-items/${Uri.encodeComponent(id)}',
      authToken: authToken,
    );
  }

  Future<DailyGoals?> fetchGoals({required String authToken}) async {
    final json = await _requestJson(
      method: 'GET',
      path: '/api/goals',
      authToken: authToken,
    );

    final goals = json['goals'];
    if (goals == null) {
      return null;
    }

    return DailyGoals.fromJson((goals as Map).cast<String, dynamic>());
  }

  Future<void> saveGoals({
    required String authToken,
    required DailyGoals goals,
  }) async {
    await _requestJson(
      method: 'PUT',
      path: '/api/goals',
      authToken: authToken,
      body: goals.toJson(),
    );
  }

  Future<int> fetchWaterForDate({
    required String authToken,
    required DateTime date,
  }) async {
    final json = await _requestJson(
      method: 'GET',
      path: '/api/water',
      authToken: authToken,
      query: <String, String>{'date': _dayKey(date)},
    );

    return (json['valueMl'] as num?)?.toInt() ?? 0;
  }

  Future<void> saveWaterForDate({
    required String authToken,
    required DateTime date,
    required int valueMl,
  }) async {
    await _requestJson(
      method: 'PUT',
      path: '/api/water',
      authToken: authToken,
      body: <String, dynamic>{'date': _dayKey(date), 'valueMl': valueMl},
    );
  }

  String _dayKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
