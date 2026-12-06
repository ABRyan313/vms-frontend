/// Operational status of a fleet driver matching backend `DriverStatus`.
enum DriverStatus {
  active('ACTIVE', 'Active'),
  inactive('INACTIVE', 'Inactive');

  final String apiValue;
  final String label;

  const DriverStatus(this.apiValue, this.label);

  static DriverStatus fromString(String? val) {
    if (val == null || val.trim().isEmpty) {
      return DriverStatus.active;
    }
    final normalized = val.trim().toLowerCase();
    return DriverStatus.values.firstWhere(
      (e) =>
          e.apiValue.toLowerCase() == normalized ||
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized,
      orElse: () => DriverStatus.active,
    );
  }
}

/// Core domain entity for a Fleet Driver aligned with backend `Driver` DTO.
class Driver {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String licenseNumber;
  final DateTime licenseExpiryDate;
  final String? address;
  final DriverStatus status;

  const Driver({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.licenseNumber,
    required this.licenseExpiryDate,
    this.address,
    required this.status,
  });

  /// Formats `licenseExpiryDate` as ISO `YYYY-MM-DD`.
  String get formattedLicenseExpiry => formatIsoDate(licenseExpiryDate);

  bool get isLicenseExpired {
    final today = _dateOnly(DateTime.now());
    return _dateOnly(licenseExpiryDate).isBefore(today);
  }

  bool get isLicenseExpiringSoon {
    final today = _dateOnly(DateTime.now());
    final expiry = _dateOnly(licenseExpiryDate);
    if (expiry.isBefore(today)) return false;
    return !expiry.isAfter(today.add(const Duration(days: 30)));
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String formatIsoDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  Driver copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? licenseNumber,
    DateTime? licenseExpiryDate,
    String? address,
    DriverStatus? status,
  }) {
    return Driver(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseExpiryDate: licenseExpiryDate ?? this.licenseExpiryDate,
      address: address ?? this.address,
      status: status ?? this.status,
    );
  }

  /// Request payload matching `CreateDriverRequest` and `UpdateDriverRequest`.
  Map<String, dynamic> toRequestJson() {
    final cleanEmail = email?.trim();
    final cleanAddress = address?.trim();
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      'email': (cleanEmail == null || cleanEmail.isEmpty) ? null : cleanEmail,
      'licenseNumber': licenseNumber.trim(),
      'licenseExpiryDate': formattedLicenseExpiry,
      'address': (cleanAddress == null || cleanAddress.isEmpty)
          ? null
          : cleanAddress,
      'status': status.apiValue,
    };
  }

  factory Driver.fromApiJson(Map<String, dynamic> json) {
    final expiryRaw = json['licenseExpiryDate'] as String?;
    final parsedExpiry = expiryRaw != null
        ? DateTime.tryParse(expiryRaw)
        : null;

    return Driver(
      id: (json['id'] ?? '').toString(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      licenseNumber: json['licenseNumber'] as String? ?? '',
      licenseExpiryDate: parsedExpiry ?? DateTime.now(),
      address: json['address'] as String?,
      status: DriverStatus.fromString(json['status'] as String?),
    );
  }
}
