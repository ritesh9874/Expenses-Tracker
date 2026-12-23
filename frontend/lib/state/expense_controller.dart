import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/analytics.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/expense.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

class ExpenseController extends ChangeNotifier {
  ExpenseController({ApiService? apiService})
      : api = apiService ?? ApiService(baseUrl: ApiConfig.defaultBaseUrl) {
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  final ApiService api;

  late DateTime _selectedMonth;
  DateTime get selectedMonth => _selectedMonth;
  String get monthKey => AppFormatters.monthKey(_selectedMonth);

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  String _currencySymbol = '\$';
  String get currencySymbol => _currencySymbol;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<CategoryModel> _categories = const [];
  List<CategoryModel> get categories => _categories;

  List<CategoryModel> categoriesForType(String type) =>
      _categories.where((c) => c.type == type).toList();

  List<ExpenseModel> _expenses = const [];
  List<ExpenseModel> get expenses => _expenses;

  List<BudgetModel> _budgets = const [];
  List<BudgetModel> get budgets => _budgets;

  AnalyticsSummary? _summary;
  AnalyticsSummary? get summary => _summary;

  // Transaction filter state
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String? _typeFilter;
  String? get typeFilter => _typeFilter;

  int? _categoryFilterId;
  int? get categoryFilterId => _categoryFilterId;

  String _sortBy = 'date_desc';
  String get sortBy => _sortBy;

  Future<void> initialize() async {
    await refreshAll();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void setCurrencySymbol(String symbol) {
    _currencySymbol = symbol;
    notifyListeners();
  }

  Future<void> updateBaseUrl(String newUrl) async {
    api.updateBaseUrl(newUrl);
    await refreshAll();
  }

  Future<void> shiftMonth(int delta) async {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    await refreshAll();
  }

  Future<void> setMonth(DateTime month) async {
    _selectedMonth = DateTime(month.year, month.month);
    await refreshAll();
  }

  void updateFilters({
    String? search,
    Object? type = _noChange,
    Object? categoryId = _noChange,
    String? sort,
  }) {
    if (search != null) _searchQuery = search;
    if (type != _noChange) _typeFilter = type as String?;
    if (categoryId != _noChange) _categoryFilterId = categoryId as int?;
    if (sort != null) _sortBy = sort;
    loadExpenses();
  }

  void clearFilters() {
    _searchQuery = '';
    _typeFilter = null;
    _categoryFilterId = null;
    _sortBy = 'date_desc';
    loadExpenses();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        api.fetchCategories(),
        api.fetchSummary(month: monthKey),
        api.fetchBudgets(month: monthKey),
        api.fetchExpenses(
          month: monthKey,
          search: _searchQuery,
          type: _typeFilter,
          categoryId: _categoryFilterId,
          sort: _sortBy,
        ),
      ]);
      _categories = results[0] as List<CategoryModel>;
      _summary = results[1] as AnalyticsSummary;
      _budgets = results[2] as List<BudgetModel>;
      _expenses = results[3] as List<ExpenseModel>;
      _errorMessage = null;
    } catch (err) {
      _errorMessage = _readableError(err);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadExpenses() async {
    try {
      _expenses = await api.fetchExpenses(
        month: monthKey,
        search: _searchQuery,
        type: _typeFilter,
        categoryId: _categoryFilterId,
        sort: _sortBy,
      );
      _errorMessage = null;
    } catch (err) {
      _errorMessage = _readableError(err);
    }
    notifyListeners();
  }

  Future<void> saveExpense(ExpensePayload payload, {int? editingId}) async {
    if (editingId == null) {
      await api.createExpense(payload);
    } else {
      await api.updateExpense(editingId, payload);
    }
    // Jump to the month of the saved transaction if it differs, so user sees it immediately.
    _selectedMonth = DateTime(payload.date.year, payload.date.month);
    await refreshAll();
  }

  Future<void> deleteExpense(int id) async {
    await api.deleteExpense(id);
    await refreshAll();
  }

  Future<void> saveBudget({int? categoryId, required double limitAmount}) async {
    await api.upsertBudget(
      month: monthKey,
      categoryId: categoryId,
      limitAmount: limitAmount,
    );
    await refreshAll();
  }

  Future<void> deleteBudget(int budgetId) async {
    await api.deleteBudget(budgetId);
    await refreshAll();
  }

  Future<void> createCategory({
    required String name,
    required String type,
    required String icon,
    required String color,
  }) async {
    await api.createCategory(name: name, type: type, icon: icon, color: color);
    await refreshAll();
  }

  Future<void> deleteCategory(int categoryId) async {
    await api.deleteCategory(categoryId);
    await refreshAll();
  }

  Future<String> loadDemoData({bool force = false}) async {
    final message = await api.seedDemoData(force: force);
    await refreshAll();
    return message;
  }

  Future<bool> testConnection() => api.checkHealth();

  String _readableError(Object err) {
    if (err is ApiException) return err.message;
    return 'Unable to reach backend at ${api.baseUrl}. Make sure the Python server is running.';
  }
}

const Object _noChange = Object();
