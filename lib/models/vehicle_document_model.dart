/// Supported vehicle document categories matching backend `DocumentType`.
enum DocumentType {
  registration('REGISTRATION', 'Registration'),
  taxToken('TAX_TOKEN', 'Tax Token'),
  insurance('INSURANCE', 'Insurance'),
  fitnessCertificate('FITNESS_CERTIFICATE', 'Fitness Certificate'),
  other('OTHER', 'Other');

  final String apiValue;
  final String label;

  const DocumentType(this.apiValue, this.label);

  static DocumentType fromString(String? val) {
    if (val == null || val.trim().isEmpty) {
      return DocumentType.other;
    }
    final normalized = val.trim().toLowerCase();
    return DocumentType.values.firstWhere(
      (e) =>
          e.apiValue.toLowerCase() == normalized ||
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized,
      orElse: () => DocumentType.other,
    );
  }
}

/// Expiry status calculated by backend `DocumentStatus`.
enum DocumentStatus {
  valid('VALID', 'Valid'),
  expiringSoon('EXPIRING_SOON', 'Expiring Soon'),
  expired('EXPIRED', 'Expired'),
  unknown('UNKNOWN', 'No Expiry');

  final String apiValue;
  final String label;

  const DocumentStatus(this.apiValue, this.label);

  static DocumentStatus fromString(String? val) {
    if (val == null || val.trim().isEmpty) {
      return DocumentStatus.unknown;
    }
    final normalized = val.trim().toLowerCase();
    return DocumentStatus.values.firstWhere(
      (e) =>
          e.apiValue.toLowerCase() == normalized ||
          e.name.toLowerCase() == normalized ||
          e.label.toLowerCase() == normalized,
      orElse: () => DocumentStatus.unknown,
    );
  }
}

/// Vehicle document metadata aligned with backend `VehicleDocumentResponse`.
class VehicleDocument {
  final String id;
  final String vehicleId;
  final DocumentType documentType;
  final String originalFilename;
  final String contentType;
  final int fileSize;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DateTime? uploadedAt;
  final DateTime? updatedAt;
  final DocumentStatus status;
  final int? daysUntilExpiry;

  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.documentType,
    required this.originalFilename,
    required this.contentType,
    required this.fileSize,
    this.issueDate,
    this.expiryDate,
    this.uploadedAt,
    this.updatedAt,
    required this.status,
    this.daysUntilExpiry,
  });

  bool get isPdf => contentType.toLowerCase().contains('pdf');

  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String get formattedIssueDate =>
      issueDate != null ? formatIsoDate(issueDate!) : '—';

  String get formattedExpiryDate =>
      expiryDate != null ? formatIsoDate(expiryDate!) : 'Not specified';

  String get expiryCountdownLabel {
    final days = daysUntilExpiry;
    switch (status) {
      case DocumentStatus.expired:
        if (days == null) return 'Expired';
        final overdue = days.abs();
        return overdue == 1 ? 'Expired 1 day ago' : 'Expired $overdue days ago';
      case DocumentStatus.expiringSoon:
        if (days == null) return 'Expiring soon';
        if (days == 0) return 'Expires today';
        return days == 1 ? 'Expires in 1 day' : 'Expires in $days days';
      case DocumentStatus.valid:
        if (days == null) return 'Valid';
        return days == 1 ? '1 day remaining' : '$days days remaining';
      case DocumentStatus.unknown:
        return 'No expiry date set';
    }
  }

  static String formatIsoDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  factory VehicleDocument.fromApiJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic raw) {
      if (raw is String && raw.isNotEmpty) {
        return DateTime.tryParse(raw);
      }
      return null;
    }

    return VehicleDocument(
      id: (json['id'] ?? '').toString(),
      vehicleId: (json['vehicleId'] ?? '').toString(),
      documentType: DocumentType.fromString(json['documentType'] as String?),
      originalFilename: json['originalFilename'] as String? ?? 'document',
      contentType: json['contentType'] as String? ?? 'application/octet-stream',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      issueDate: parseDate(json['issueDate']),
      expiryDate: parseDate(json['expiryDate']),
      uploadedAt: parseDate(json['uploadedAt']),
      updatedAt: parseDate(json['updatedAt']),
      status: DocumentStatus.fromString(json['status'] as String?),
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt(),
    );
  }
}
