import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/driver_model.dart';
import '../models/vehicle_document_model.dart';
import '../models/vehicle_model.dart';

/// Semantic Material 3 status badge widget matching corporate design specifications.
/// High contrast, easy scanning in tables and cards.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color textColor;
  final Color bgColor;
  final Color borderColor;
  final bool compact;

  const StatusBadge._({
    super.key,
    required this.label,
    required this.textColor,
    required this.bgColor,
    required this.borderColor,
    this.compact = false,
  });

  factory StatusBadge({
    Key? key,
    required VehicleStatus status,
    bool compact = false,
  }) {
    switch (status) {
      case VehicleStatus.active:
        return StatusBadge._(
          key: key,
          label: status.label,
          textColor: AppColors.statusActive,
          bgColor: AppColors.statusActiveBg,
          borderColor: AppColors.statusActiveBorder,
          compact: compact,
        );
      case VehicleStatus.maintenance:
        return StatusBadge._(
          key: key,
          label: status.label,
          textColor: AppColors.statusMaintenance,
          bgColor: AppColors.statusMaintenanceBg,
          borderColor: AppColors.statusMaintenanceBorder,
          compact: compact,
        );
      case VehicleStatus.inactive:
        return StatusBadge._(
          key: key,
          label: status.label,
          textColor: AppColors.statusReserved,
          bgColor: AppColors.statusReservedBg,
          borderColor: AppColors.statusReservedBorder,
          compact: compact,
        );
    }
  }

  factory StatusBadge.driver({
    Key? key,
    required DriverStatus status,
    bool compact = false,
  }) {
    switch (status) {
      case DriverStatus.active:
        return StatusBadge._(
          key: key,
          label: status.label,
          textColor: AppColors.statusActive,
          bgColor: AppColors.statusActiveBg,
          borderColor: AppColors.statusActiveBorder,
          compact: compact,
        );
      case DriverStatus.inactive:
        return StatusBadge._(
          key: key,
          label: status.label,
          textColor: AppColors.statusReserved,
          bgColor: AppColors.statusReservedBg,
          borderColor: AppColors.statusReservedBorder,
          compact: compact,
        );
    }
  }

  factory StatusBadge.document({
    Key? key,
    required DocumentStatus status,
    String? labelOverride,
    bool compact = false,
  }) {
    switch (status) {
      case DocumentStatus.valid:
        return StatusBadge._(
          key: key,
          label: labelOverride ?? status.label,
          textColor: AppColors.statusActive,
          bgColor: AppColors.statusActiveBg,
          borderColor: AppColors.statusActiveBorder,
          compact: compact,
        );
      case DocumentStatus.expiringSoon:
        return StatusBadge._(
          key: key,
          label: labelOverride ?? status.label,
          textColor: AppColors.statusMaintenance,
          bgColor: AppColors.statusMaintenanceBg,
          borderColor: AppColors.statusMaintenanceBorder,
          compact: compact,
        );
      case DocumentStatus.expired:
        return StatusBadge._(
          key: key,
          label: labelOverride ?? status.label,
          textColor: AppColors.statusOutOfService,
          bgColor: AppColors.statusOutOfServiceBg,
          borderColor: AppColors.statusOutOfServiceBorder,
          compact: compact,
        );
      case DocumentStatus.unknown:
        return StatusBadge._(
          key: key,
          label: labelOverride ?? status.label,
          textColor: AppColors.statusReserved,
          bgColor: AppColors.statusReservedBg,
          borderColor: AppColors.statusReservedBorder,
          compact: compact,
        );
    }
  }

  factory StatusBadge.custom({
    Key? key,
    required String label,
    required Color textColor,
    required Color bgColor,
    required Color borderColor,
    bool compact = false,
  }) {
    return StatusBadge._(
      key: key,
      label: label,
      textColor: textColor,
      bgColor: bgColor,
      borderColor: borderColor,
      compact: compact,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: compact ? 11 : 12,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
