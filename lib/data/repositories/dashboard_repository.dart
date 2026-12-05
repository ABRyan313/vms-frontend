import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/dashboard_summary_model.dart';
import '../services/api_client.dart';

/// Fetches and caches fleet dashboard summary statistics from `/api/dashboard/summary`.
class DashboardRepository extends ChangeNotifier {
  static final DashboardRepository _instance = DashboardRepository._internal();

  factory DashboardRepository() => _instance;

  DashboardRepository._internal();

  DashboardSummary? _summary;
  bool _isLoading = false;
  String? _error;

  DashboardSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Loads aggregated vehicle, document, and maintenance statistics.
  Future<void> fetchSummary() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await ApiClient.dio.get('/dashboard/summary');
      final data = response.data as Map<String, dynamic>;
      _summary = DashboardSummary.fromJson(data);
    } on DioException catch (e) {
      _error = _extractErrorMessage(e);
    } catch (e) {
      _error = 'Failed to parse dashboard summary: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears cached dashboard state (e.g. on logout).
  void clear() {
    _summary = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  String _extractErrorMessage(DioException e) {
    if (e.response?.statusCode == 401) {
      return 'Your session has expired. Please sign in again.';
    }
    final data = e.response?.data;
    if (data is Map) {
      final detail = data['detail'] ?? data['message'] ?? data['title'];
      if (detail != null && detail.toString().trim().isNotEmpty) {
        return detail.toString();
      }
    }
    return e.message ?? 'Failed to load dashboard summary.';
  }
}
