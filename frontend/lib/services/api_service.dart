import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/analytics.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/expense.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({required String baseUrl, http.Client? client})
      : _baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  String _baseUrl;
  final http.Client _client;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newUrl) {
    _baseUrl = _normalizeBaseUrl(newUrl);
  }

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final parsed = Uri.parse('$_baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: queryParameters);
  }

  dynamic _decodeBody(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    String message = 'Request failed (${response.statusCode}).';
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        message = decoded['detail'].toString();
      }
    } catch (_) {
      // Keep default message if response body is not JSON.
    }
    throw ApiException(message, statusCode: response.statusCode);
  }

  Future<bool> checkHealth() async {
    try {
      final resp = await _client.get(_uri('/api/health')).timeout(const Duration(seconds: 5));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<CategoryModel>> fetchCategories({String? type}) async {
    final params = <String, String>{};
    if (type != null && type.isNotEmpty) {
      params['type'] = type;
    }
    final resp = await _client.get(_uri('/api/categories', params)).timeout(const Duration(seconds: 10));
    final data = _decodeBody(resp) as List<dynamic>;
    return data.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<CategoryModel> createCategory({
    required String name,
    required String type,
    required String icon,
    required String color,
  }) async {
    final resp = await _client
        .post(
          _uri('/api/categories'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name.trim(),
            'type': type,
            'icon': icon,
            'color': color,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return CategoryModel.fromJson(_decodeBody(resp) as Map<String, dynamic>);
  }

  Future<void> deleteCategory(int categoryId) async {
    final resp = await _client
        .delete(_uri('/api/categories/$categoryId'))
        .timeout(const Duration(seconds: 10));
    _decodeBody(resp);
  }

  Future<List<ExpenseModel>> fetchExpenses({
    String? search,
    int? categoryId,
    String? type,
    String? month,
    String sort = 'date_desc',
    int limit = 200,
    int offset = 0,
  }) async {
    final params = <String, String>{
      'sort': sort,
      'limit': limit.toString(),
      'offset': offset.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (categoryId != null) {
      params['category_id'] = categoryId.toString();
    }
    if (type != null && type.isNotEmpty) {
      params['type'] = type;
    }
    if (month != null && month.isNotEmpty) {
      params['month'] = month;
    }

    final resp = await _client.get(_uri('/api/expenses', params)).timeout(const Duration(seconds: 10));
    final body = _decodeBody(resp) as Map<String, dynamic>;
    final items = body['items'] as List<dynamic>;
    return items.map((e) => ExpenseModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ExpenseModel> createExpense(ExpensePayload payload) async {
    final resp = await _client
        .post(
          _uri('/api/expenses'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload.toJson()),
        )
        .timeout(const Duration(seconds: 10));
    return ExpenseModel.fromJson(_decodeBody(resp) as Map<String, dynamic>);
  }

  Future<ExpenseModel> updateExpense(int id, ExpensePayload payload) async {
    final resp = await _client
        .put(
          _uri('/api/expenses/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload.toJson()),
        )
        .timeout(const Duration(seconds: 10));
    return ExpenseModel.fromJson(_decodeBody(resp) as Map<String, dynamic>);
  }

  Future<void> deleteExpense(int id) async {
    final resp = await _client.delete(_uri('/api/expenses/$id')).timeout(const Duration(seconds: 10));
    _decodeBody(resp);
  }

  Future<List<BudgetModel>> fetchBudgets({required String month}) async {
    final resp = await _client
        .get(_uri('/api/budgets', {'month': month}))
        .timeout(const Duration(seconds: 10));
    final data = _decodeBody(resp) as List<dynamic>;
    return data.map((e) => BudgetModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<BudgetModel> upsertBudget({
    required String month,
    int? categoryId,
    required double limitAmount,
  }) async {
    final resp = await _client
        .put(
          _uri('/api/budgets'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'month': month,
            'category_id': categoryId,
            'limit_amount': double.parse(limitAmount.toStringAsFixed(2)),
          }),
        )
        .timeout(const Duration(seconds: 10));
    return BudgetModel.fromJson(_decodeBody(resp) as Map<String, dynamic>);
  }

  Future<void> deleteBudget(int budgetId) async {
    final resp = await _client.delete(_uri('/api/budgets/$budgetId')).timeout(const Duration(seconds: 10));
    _decodeBody(resp);
  }

  Future<AnalyticsSummary> fetchSummary({required String month, int months = 6}) async {
    final resp = await _client
        .get(_uri('/api/analytics/summary', {'month': month, 'months': months.toString()}))
        .timeout(const Duration(seconds: 10));
    return AnalyticsSummary.fromJson(_decodeBody(resp) as Map<String, dynamic>);
  }

  Future<String> seedDemoData({bool force = false}) async {
    final resp = await _client
        .post(_uri('/api/seed', {'force': force.toString()}))
        .timeout(const Duration(seconds: 15));
    final body = _decodeBody(resp) as Map<String, dynamic>;
    return body['message'] as String? ?? 'Demo data updated.';
  }

  String csvExportUrl({String? month, String? type, int? categoryId, String? search}) {
    final params = <String, String>{};
    if (month != null && month.isNotEmpty) params['month'] = month;
    if (type != null && type.isNotEmpty) params['type'] = type;
    if (categoryId != null) params['category_id'] = categoryId.toString();
    if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();
    return _uri('/api/expenses/export/csv', params).toString();
  }
}
