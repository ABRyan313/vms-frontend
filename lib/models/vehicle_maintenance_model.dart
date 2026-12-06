/// Supported vehicle maintenance categories matching backend `MaintenanceType`.
enum MaintenanceType {
  routineService('ROUTINE_SERVICE', 'Routine Service'),
  oilChange('OIL_CHANGE', 'Oil Change'),
  repair('REPAIR', 'Repair'),
  inspection('INSPECTION', 'Inspection'),
  tireService('TIRE_SERVICE', 'Tire Service'),
  other('OTHER', 'Other');

  final String apiValue;
  final String label;

  const MaintenanceType(this.apiValue, this.label);

  static MaintenanceType fromString(String? val) {
    if (val == null || val.trim().isEmpty) {
      return MaintenanceType.other;
    }
    final normalized = val.trim().toLowerCase();
    return MaintenanceType.values.firstWhere(
      (e) =>
          e.apiValue.toLowerCase() == normalized ||
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized,
      orElse: () => MaintenanceType.other,
    );
  }
}

/// Vehicle maintenance record aligned with backend `VehicleMaintenance` DTO.
class VehicleMaintenance {
  final String id;
  final String vehicleId;
  final DateTime serviceDate;
  final MaintenanceType maintenanceType;
  final double cost;
  final String workshopVendor;
  final String? notes;

  const VehicleMaintenance({
    required this.id,
    required this.vehicleId,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.workshopVendor,
    this.notes,
  });

  String get formattedServiceDate => formatIsoDate(serviceDate);

  String get formattedCost => '\$${cost.toStringAsFixed(2)}';

  static String formatIsoDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  VehicleMaintenance copyWith({
    String? id,
    String? vehicleId,
    DateTime? serviceDate,
    MaintenanceType? maintenanceType,
    double? cost,
    String? workshopVendor,
    String? notes,
  }) {
    return VehicleMaintenance(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      serviceDate: serviceDate ?? this.serviceDate,
      maintenanceType: maintenanceType ?? this.maintenanceType,
      cost: cost ?? this.cost,
      workshopVendor: workshopVendor ?? this.workshopVendor,
      notes: notes ?? this.notes,
    );
  }

  /// Request payload matching `CreateVehicleMaintenanceRequest` and
  /// `UpdateVehicleMaintenanceRequest`.
  Map<String, dynamic> toRequestJson() {
    final cleanNotes = notes?.trim();
    return {
      'serviceDate': formattedServiceDate,
      'maintenanceType': maintenanceType.apiValue,
      'cost': double.parse(cost.toStringAsFixed(2)),
      'workshopVendor': workshopVendor.trim(),
      'notes': (cleanNotes == null || cleanNotes.isEmpty) ? null : cleanNotes,
    };
  }

  factory VehicleMaintenance.fromApiJson(Map<String, dynamic> json) {
    final dateRaw = json['serviceDate'] as String?;
    final parsedDate = dateRaw != null ? DateTime.tryParse(dateRaw) : null;

    return VehicleMaintenance(
      id: (json['id'] ?? '').toString(),
      vehicleId: (json['vehicleId'] ?? '').toString(),
      serviceDate: parsedDate ?? DateTime.now(),
      maintenanceType: MaintenanceType.fromString(
        json['maintenanceType'] as String?,
      ),
      cost: (json['cost'] as num?)?.toDouble() ?? 0.0,
      workshopVendor: json['workshopVendor'] as String? ?? '',
      notes: json['notes'] as String?,
    );
  }
}
