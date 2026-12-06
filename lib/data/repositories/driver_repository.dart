import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/driver_model.dart';
import '../services/api_client.dart';

/// Manages paginated, sorted, and server-filtered driver data from `/api/drivers`.
class DriverRepository extends ChangeNotifier {
  static final DriverRepository _instance = DriverRepository._internal();

  factory DriverRepository() => _instance;

  DriverRepository._internal();

  List<Driver> _drivers = [];

  int _totalElements = 0;
  int _totalPages = 0;
  int _currentPage = 0;
  int _pageSize = 10;

  String? _nameFilter;
  String? _licenseNumberFilter;
  DriverStatus? _statusFilter;
  String _sort = 'id,desc';

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Driver> get drivers => List.unmodifiable(_drivers);
  int get totalElements => _totalElements;
  int get totalPages => _totalPages;
  int get currentPage => _currentPage;
  int get pageSize => _pageSize;

  String? get nameFilter => _nameFilter;
  String? get licenseNumberFilter => _licenseNumberFilter;
  DriverStatus? get statusFilter => _statusFilter;
  String get sort => _sort;

  /// Fetches drivers from `GET /api/drivers` with optional filters, sorting, and pagination.
  Future<void> fetchDrivers({
    int page = 0,
    int size = 10,
    String? name,
    String? licenseNumber,
    DriverStatus? status,
    String? sort,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _nameFilter = _normalizeFilter(name);
    _licenseNumberFilter = _normalizeFilter(licenseNumber);
    _statusFilter = status;
    if (sort != null && sort.isNotEmpty) {
      _sort = sort;
    }

    final queryParameters = <String, dynamic>{
      'page': page,
      'size': size,
      'sort': _sort,
    };

    if (_nameFilter != null) {
      queryParameters['name'] = _nameFilter;
    }
    if (_licenseNumberFilter != null) {
      queryParameters['licenseNumber'] = _licenseNumberFilter;
    }
    if (_statusFilter != null) {
      queryParameters['status'] = _statusFilter!.apiValue;
    }

    try {
      final response = await ApiClient.dio.get(
        '/drivers',
        queryParameters: queryParameters,
      );

      final data = response.data as Map<String, dynamic>;
      final content = data['content'] as List<dynamic>? ?? const [];

      _drivers = content
          .map((item) => Driver.fromApiJson(item as Map<String, dynamic>))
          .toList();

      _totalElements = (data['totalElements'] as num?)?.toInt() ?? 0;
      _totalPages = (data['totalPages'] as num?)?.toInt() ?? 0;
      _currentPage = (data['number'] as num?)?.toInt() ?? page;
      _pageSize = (data['size'] as num?)?.toInt() ?? size;
    } on DioException catch (e) {
      _error = ApiClient.extractErrorMessage(
        e,
        fallback: 'Failed to load drivers.',
      );
    } catch (e) {
      debugPrint('Driver fetch error: $e');
      _error = 'Unable to load drivers right now. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes the driver list using the active filters and sorting.
  Future<void> refreshCurrentQuery({int? page}) {
    return fetchDrivers(
      page: page ?? _currentPage,
      size: _pageSize,
      name: _nameFilter,
      licenseNumber: _licenseNumberFilter,
      status: _statusFilter,
      sort: _sort,
    );
  }

  /// Fetches a single driver by ID from `GET /api/drivers/{id}`.
  Future<Driver> getDriverById(String id) async {
    final response = await ApiClient.dio.get('/drivers/$id');
    return Driver.fromApiJson(response.data as Map<String, dynamic>);
  }

  /// Creates a driver via `POST /api/drivers` and reloads page 0.
  Future<String> addDriver(Driver driver) async {
    final response = await ApiClient.dio.post(
      '/drivers',
      data: driver.toRequestJson(),
    );

    final createdId = response.data.toString();
    await refreshCurrentQuery(page: 0);
    return createdId;
  }

  /// Updates a driver via `PUT /api/drivers/{id}` and refreshes the active page.
  Future<Driver> updateDriver(Driver updated) async {
    final response = await ApiClient.dio.put(
      '/drivers/${updated.id}',
      data: updated.toRequestJson(),
    );

    final savedDriver = Driver.fromApiJson(
      response.data as Map<String, dynamic>,
    );

    await refreshCurrentQuery();
    return savedDriver;
  }

  /// Deletes a driver via `DELETE /api/drivers/{id}` and adjusts page if needed.
  Future<void> deleteDriver(String id) async {
    await ApiClient.dio.delete('/drivers/$id');

    final remainingOnPage = _drivers.where((d) => d.id != id).length;
    final nextPage = remainingOnPage == 0 && _currentPage > 0
        ? _currentPage - 1
        : _currentPage;

    await refreshCurrentQuery(page: nextPage);
  }

  /// Clears cached driver state (e.g. on logout).
  void clear() {
    _drivers = [];
    _totalElements = 0;
    _totalPages = 0;
    _currentPage = 0;
    _nameFilter = null;
    _licenseNumberFilter = null;
    _statusFilter = null;
    _sort = 'id,desc';
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  String? _normalizeFilter(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
