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
      _error = ApiClient.extractErrorMessage(
        e,
        fallback: 'Failed to load dashboard summary.',
      );
    } catch (e) {
      debugPrint('Dashboard summary parse error: $e');
      _error = 'Unable to display dashboard summary. Please try again.';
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
}
