import 'package:flutter/foundation.dart';

import '../../models/vehicle_maintenance_model.dart';
import '../services/api_client.dart';
import 'dashboard_repository.dart';

/// Manages vehicle maintenance records and history via `/api/vehicles/{vehicleId}/maintenance`.
class VehicleMaintenanceRepository extends ChangeNotifier {
  static final VehicleMaintenanceRepository _instance =
      VehicleMaintenanceRepository._internal();

  factory VehicleMaintenanceRepository() => _instance;

  VehicleMaintenanceRepository._internal();

  /// Fetches maintenance history for [vehicleId] ordered newest first.
  Future<List<VehicleMaintenance>> getHistory(String vehicleId) async {
    final response = await ApiClient.dio.get(
      '/vehicles/$vehicleId/maintenance',
    );
    final items = response.data as List<dynamic>? ?? const [];
    return items
        .map(
          (item) =>
              VehicleMaintenance.fromApiJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  /// Fetches a single maintenance record by ID.
  Future<VehicleMaintenance> getRecordById(
    String vehicleId,
    String recordId,
  ) async {
    final response = await ApiClient.dio.get(
      '/vehicles/$vehicleId/maintenance/$recordId',
    );
    return VehicleMaintenance.fromApiJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Creates a maintenance record via `POST /api/vehicles/{vehicleId}/maintenance`.
  Future<String> createRecord(
    String vehicleId,
    VehicleMaintenance record,
  ) async {
    final response = await ApiClient.dio.post(
      '/vehicles/$vehicleId/maintenance',
      data: record.toRequestJson(),
    );

    final createdId = response.data.toString();
    _syncDashboardIfLoaded();
    notifyListeners();
    return createdId;
  }

  /// Updates a maintenance record via `PUT /api/vehicles/{vehicleId}/maintenance/{recordId}`.
  Future<VehicleMaintenance> updateRecord(
    String vehicleId,
    VehicleMaintenance record,
  ) async {
    final response = await ApiClient.dio.put(
      '/vehicles/$vehicleId/maintenance/${record.id}',
      data: record.toRequestJson(),
    );

    final updated = VehicleMaintenance.fromApiJson(
      response.data as Map<String, dynamic>,
    );
    _syncDashboardIfLoaded();
    notifyListeners();
    return updated;
  }

  /// Deletes a maintenance record via `DELETE /api/vehicles/{vehicleId}/maintenance/{recordId}`.
  Future<void> deleteRecord(String vehicleId, String recordId) async {
    await ApiClient.dio.delete('/vehicles/$vehicleId/maintenance/$recordId');
    _syncDashboardIfLoaded();
    notifyListeners();
  }

  void _syncDashboardIfLoaded() {
    if (DashboardRepository().summary != null) {
      DashboardRepository().fetchSummary();
    }
  }
}
