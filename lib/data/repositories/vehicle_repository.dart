import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/vehicle_model.dart';
import '../services/api_client.dart';
import 'dashboard_repository.dart';

class VehicleRepository extends ChangeNotifier {
  static final VehicleRepository _instance = VehicleRepository._internal();

  factory VehicleRepository() => _instance;

  VehicleRepository._internal();

  List<Vehicle> _vehicles = [];

  int _totalElements = 0;
  int _totalPages = 0;
  int _currentPage = 0;
  int _pageSize = 10;

  String? _vehicleNumberFilter;
  String? _brandFilter;
  String? _modelFilter;
  VehicleStatus? _statusFilter;
  String _sort = 'id,desc';

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  int get totalElements => _totalElements;
  int get totalPages => _totalPages;
  int get currentPage => _currentPage;
  int get pageSize => _pageSize;

  String? get vehicleNumberFilter => _vehicleNumberFilter;
  String? get brandFilter => _brandFilter;
  String? get modelFilter => _modelFilter;
  VehicleStatus? get statusFilter => _statusFilter;
  String get sort => _sort;

  /// Fetches paginated, sorted, and server-filtered vehicles from `GET /api/vehicles`.
  Future<void> fetchVehicles({
    int page = 0,
    int size = 10,
    String? vehicleNumber,
    String? brand,
    String? model,
    VehicleStatus? status,
    String? sort,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _vehicleNumberFilter = _normalizeFilter(vehicleNumber);
    _brandFilter = _normalizeFilter(brand);
    _modelFilter = _normalizeFilter(model);
    _statusFilter = status;
    if (sort != null && sort.isNotEmpty) {
      _sort = sort;
    }

    final queryParameters = <String, dynamic>{
      'page': page,
      'size': size,
      'sort': _sort,
    };

    if (_vehicleNumberFilter != null) {
      queryParameters['vehicleNumber'] = _vehicleNumberFilter;
    }
    if (_brandFilter != null) {
      queryParameters['brand'] = _brandFilter;
    }
    if (_modelFilter != null) {
      queryParameters['model'] = _modelFilter;
    }
    if (_statusFilter != null) {
      queryParameters['status'] = _statusFilter!.apiValue;
    }

    try {
      final response = await ApiClient.dio.get(
        '/vehicles',
        queryParameters: queryParameters,
      );

      final data = response.data as Map<String, dynamic>;
      final content = data['content'] as List<dynamic>? ?? const [];

      _vehicles = content
          .map((item) => Vehicle.fromApiJson(item as Map<String, dynamic>))
          .toList();

      _totalElements = (data['totalElements'] as num?)?.toInt() ?? 0;
      _totalPages = (data['totalPages'] as num?)?.toInt() ?? 0;
      _currentPage = (data['number'] as num?)?.toInt() ?? page;
      _pageSize = (data['size'] as num?)?.toInt() ?? size;
    } on DioException catch (e) {
      _error = ApiClient.extractErrorMessage(
        e,
        fallback: 'Failed to load vehicles.',
      );
    } catch (e) {
      debugPrint('Vehicle fetch error: $e');
      _error = 'Unable to load vehicles right now. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes the vehicle list using the most recent query parameters.
  Future<void> refreshCurrentQuery({int? page}) {
    return fetchVehicles(
      page: page ?? _currentPage,
      size: _pageSize,
      vehicleNumber: _vehicleNumberFilter,
      brand: _brandFilter,
      model: _modelFilter,
      status: _statusFilter,
      sort: _sort,
    );
  }

  /// Fetches a single vehicle by ID from `GET /api/vehicles/{id}`.
  Future<Vehicle> getVehicleById(String id) async {
    final response = await ApiClient.dio.get('/vehicles/$id');
    return Vehicle.fromApiJson(response.data as Map<String, dynamic>);
  }

  Vehicle? findById(String id) {
    try {
      return _vehicles.firstWhere((v) => v.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Creates a vehicle via `POST /api/vehicles` and reloads page 0.
  Future<String> addVehicle(Vehicle vehicle) async {
    final response = await ApiClient.dio.post(
      '/vehicles',
      data: vehicle.toRequestJson(),
    );

    final createdId = response.data.toString();

    await refreshCurrentQuery(page: 0);
    _syncDashboardIfLoaded();

    return createdId;
  }

  /// Updates a vehicle via `PUT /api/vehicles/{id}` and persists backend response.
  Future<Vehicle> updateVehicle(Vehicle updated) async {
    final response = await ApiClient.dio.put(
      '/vehicles/${updated.id}',
      data: updated.toRequestJson(),
    );

    final savedVehicle = Vehicle.fromApiJson(
      response.data as Map<String, dynamic>,
    );

    await refreshCurrentQuery();
    _syncDashboardIfLoaded();

    return savedVehicle;
  }

  /// Deletes a vehicle via `DELETE /api/vehicles/{id}` and reloads current page.
  Future<void> deleteVehicle(String id) async {
    await ApiClient.dio.delete('/vehicles/$id');

    final remainingOnPage = _vehicles.where((v) => v.id != id).length;
    final nextPage = remainingOnPage == 0 && _currentPage > 0
        ? _currentPage - 1
        : _currentPage;

    await refreshCurrentQuery(page: nextPage);
    _syncDashboardIfLoaded();
  }

  /// Clears cached vehicle data (e.g. on logout).
  void clear() {
    _vehicles = [];
    _totalElements = 0;
    _totalPages = 0;
    _currentPage = 0;
    _vehicleNumberFilter = null;
    _brandFilter = null;
    _modelFilter = null;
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

  void _syncDashboardIfLoaded() {
    if (DashboardRepository().summary != null) {
      DashboardRepository().fetchSummary();
    }
  }
}
