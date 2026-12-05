/// Operational status of a fleet vehicle matching backend `VehicleStatus`.
enum VehicleStatus {
  active('ACTIVE', 'Active'),
  maintenance('MAINTENANCE', 'In Maintenance'),
  inactive('INACTIVE', 'Inactive');

  final String apiValue;
  final String label;

  const VehicleStatus(this.apiValue, this.label);

  static VehicleStatus fromString(String? val) {
    if (val == null || val.trim().isEmpty) {
      return VehicleStatus.active;
    }
    final normalized = val.trim().toLowerCase();
    return VehicleStatus.values.firstWhere(
      (e) =>
          e.apiValue.toLowerCase() == normalized ||
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized,
      orElse: () => VehicleStatus.active,
    );
  }
}

/// Core domain entity for a Fleet Vehicle aligned with backend `Vehicle` DTO.
class Vehicle {
  final String id;
  final String vehicleNumber;
  final String brand;
  final String model;
  final VehicleStatus status;

  const Vehicle({
    required this.id,
    required this.vehicleNumber,
    required this.brand,
    required this.model,
    required this.status,
  });

  /// Display title combining Brand & Model.
  String get displayName => '$brand $model';

  /// Aliases for UI compatibility.
  String get plateNumber => vehicleNumber;
  String get make => brand;

  Vehicle copyWith({
    String? id,
    String? vehicleNumber,
    String? brand,
    String? model,
    VehicleStatus? status,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      status: status ?? this.status,
    );
  }

  /// Request payload matching `CreateVehicleRequest` and `UpdateVehicleRequest`.
  Map<String, dynamic> toRequestJson() {
    return {
      'vehicleNumber': vehicleNumber,
      'brand': brand,
      'model': model,
      'status': status.apiValue,
    };
  }

  factory Vehicle.fromApiJson(Map<String, dynamic> json) {
    return Vehicle(
      id: (json['id'] ?? '').toString(),
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      status: VehicleStatus.fromString(json['status'] as String?),
    );
  }
}
