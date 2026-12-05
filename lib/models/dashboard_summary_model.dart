/// Aggregated vehicle counts returned by `/api/dashboard/summary`.
class VehicleStatistics {
  final int total;
  final int active;
  final int underMaintenance;
  final int inactive;

  const VehicleStatistics({
    required this.total,
    required this.active,
    required this.underMaintenance,
    required this.inactive,
  });

  factory VehicleStatistics.fromJson(Map<String, dynamic> json) {
    return VehicleStatistics(
      total: (json['total'] as num?)?.toInt() ?? 0,
      active: (json['active'] as num?)?.toInt() ?? 0,
      underMaintenance: (json['underMaintenance'] as num?)?.toInt() ?? 0,
      inactive: (json['inactive'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Aggregated document compliance counts returned by `/api/dashboard/summary`.
class DocumentStatistics {
  final int total;
  final int valid;
  final int expiringSoon;
  final int expired;
  final int unknown;

  const DocumentStatistics({
    required this.total,
    required this.valid,
    required this.expiringSoon,
    required this.expired,
    required this.unknown,
  });

  factory DocumentStatistics.fromJson(Map<String, dynamic> json) {
    return DocumentStatistics(
      total: (json['total'] as num?)?.toInt() ?? 0,
      valid: (json['valid'] as num?)?.toInt() ?? 0,
      expiringSoon: (json['expiringSoon'] as num?)?.toInt() ?? 0,
      expired: (json['expired'] as num?)?.toInt() ?? 0,
      unknown: (json['unknown'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Aggregated maintenance record counts and expenditure returned by `/api/dashboard/summary`.
class MaintenanceStatistics {
  final int totalRecords;
  final double totalCost;
  final int currentMonthRecords;
  final double currentMonthCost;

  const MaintenanceStatistics({
    required this.totalRecords,
    required this.totalCost,
    required this.currentMonthRecords,
    required this.currentMonthCost,
  });

  factory MaintenanceStatistics.fromJson(Map<String, dynamic> json) {
    return MaintenanceStatistics(
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0.0,
      currentMonthRecords: (json['currentMonthRecords'] as num?)?.toInt() ?? 0,
      currentMonthCost: (json['currentMonthCost'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Root response model for `GET /api/dashboard/summary`.
class DashboardSummary {
  final VehicleStatistics vehicles;
  final DocumentStatistics documents;
  final MaintenanceStatistics maintenance;

  const DashboardSummary({
    required this.vehicles,
    required this.documents,
    required this.maintenance,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      vehicles: VehicleStatistics.fromJson(
        json['vehicles'] as Map<String, dynamic>? ?? const {},
      ),
      documents: DocumentStatistics.fromJson(
        json['documents'] as Map<String, dynamic>? ?? const {},
      ),
      maintenance: MaintenanceStatistics.fromJson(
        json['maintenance'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}
