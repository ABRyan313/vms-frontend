/// Represents an active 1-to-1 driver-vehicle assignment from `/api/vehicles/{vehicleId}/driver`.
class DriverVehicleAssignment {
  final String id;
  final String driverId;
  final String vehicleId;

  const DriverVehicleAssignment({
    required this.id,
    required this.driverId,
    required this.vehicleId,
  });

  factory DriverVehicleAssignment.fromApiJson(Map<String, dynamic> json) {
    return DriverVehicleAssignment(
      id: (json['id'] ?? '').toString(),
      driverId: (json['driverId'] ?? '').toString(),
      vehicleId: (json['vehicleId'] ?? '').toString(),
    );
  }
}
