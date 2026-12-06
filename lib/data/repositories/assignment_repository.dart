import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/assignment_model.dart';
import '../../models/driver_model.dart';
import '../../models/vehicle_model.dart';
import '../services/api_client.dart';

/// Handles driver-vehicle assignment operations against `/api/vehicles/{id}/driver`
/// and `/api/drivers/{id}/vehicle`.
class AssignmentRepository extends ChangeNotifier {
  static final AssignmentRepository _instance =
      AssignmentRepository._internal();

  factory AssignmentRepository() => _instance;

  AssignmentRepository._internal();

  /// Returns the driver assigned to [vehicleId], or `null` if unassigned.
  Future<Driver?> getDriverByVehicleId(String vehicleId) async {
    try {
      final response = await ApiClient.dio.get('/vehicles/$vehicleId/driver');
      return Driver.fromApiJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (_isUnassignedNotFound(e, 'No driver is assigned')) {
        return null;
      }
      rethrow;
    }
  }

  /// Returns the vehicle assigned to [driverId], or `null` if unassigned.
  Future<Vehicle?> getVehicleByDriverId(String driverId) async {
    try {
      final response = await ApiClient.dio.get('/drivers/$driverId/vehicle');
      return Vehicle.fromApiJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (_isUnassignedNotFound(e, 'No vehicle is assigned')) {
        return null;
      }
      rethrow;
    }
  }

  /// Assigns [driverId] to [vehicleId], replacing any previous assignment atomically.
  Future<DriverVehicleAssignment> assignDriverToVehicle({
    required String vehicleId,
    required String driverId,
  }) async {
    final parsedDriverId = int.tryParse(driverId);
    final response = await ApiClient.dio.put(
      '/vehicles/$vehicleId/driver',
      data: {'driverId': parsedDriverId ?? driverId},
    );

    final assignment = DriverVehicleAssignment.fromApiJson(
      response.data as Map<String, dynamic>,
    );
    notifyListeners();
    return assignment;
  }

  /// Removes the driver assignment for [vehicleId].
  Future<void> unassignDriverFromVehicle(String vehicleId) async {
    await ApiClient.dio.delete('/vehicles/$vehicleId/driver');
    notifyListeners();
  }

  /// Searches drivers for assignment selection without mutating list-screen state.
  Future<List<Driver>> searchDriversForAssignment({String? nameQuery}) async {
    final queryParameters = <String, dynamic>{
      'page': 0,
      'size': 50,
      'sort': 'name,asc',
    };
    if (nameQuery != null && nameQuery.trim().isNotEmpty) {
      queryParameters['name'] = nameQuery.trim();
    }

    final response = await ApiClient.dio.get(
      '/drivers',
      queryParameters: queryParameters,
    );
    final data = response.data as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>? ?? const [];
    return content
        .map((item) => Driver.fromApiJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Searches vehicles for assignment selection without mutating list-screen state.
  Future<List<Vehicle>> searchVehiclesForAssignment({
    String? vehicleNumberQuery,
  }) async {
    final queryParameters = <String, dynamic>{
      'page': 0,
      'size': 50,
      'sort': 'vehicleNumber,asc',
    };
    if (vehicleNumberQuery != null && vehicleNumberQuery.trim().isNotEmpty) {
      queryParameters['vehicleNumber'] = vehicleNumberQuery.trim();
    }

    final response = await ApiClient.dio.get(
      '/vehicles',
      queryParameters: queryParameters,
    );
    final data = response.data as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>? ?? const [];
    return content
        .map((item) => Vehicle.fromApiJson(item as Map<String, dynamic>))
        .toList();
  }

  bool _isUnassignedNotFound(DioException e, String expectedMarker) {
    if (e.response?.statusCode != 404) return false;
    final data = e.response?.data;
    if (data is Map) {
      final detail = (data['detail'] ?? data['message'] ?? '').toString();
      return detail.contains(expectedMarker);
    }
    return false;
  }
}
