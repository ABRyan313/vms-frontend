import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/repositories/vehicle_repository.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/status_badge.dart';
import 'vehicle_form_screen.dart';

/// Detail modal presenting backend vehicle specifications with live refresh.
class VehicleDetailDialog extends StatefulWidget {
  final Vehicle vehicle;

  const VehicleDetailDialog({
    super.key,
    required this.vehicle,
  });

  static Future<void> show(BuildContext context, Vehicle vehicle) {
    return showDialog(
      context: context,
      builder: (ctx) => VehicleDetailDialog(vehicle: vehicle),
    );
  }

  @override
  State<VehicleDetailDialog> createState() => _VehicleDetailDialogState();
}

class _VehicleDetailDialogState extends State<VehicleDetailDialog> {
  late Vehicle _vehicle;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _refreshVehicle();
  }

  Future<void> _refreshVehicle() async {
    if (_vehicle.id.isEmpty) return;
    setState(() => _isRefreshing = true);
    try {
      final latest = await VehicleRepository().getVehicleById(_vehicle.id);
      if (mounted) {
        setState(() => _vehicle = latest);
      }
    } catch (_) {
      // Keep the passed snapshot if background refresh fails.
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.directions_car,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _vehicle.displayName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Vehicle Number: ${_vehicle.vehicleNumber}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge(status: _vehicle.status),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isRefreshing) const LinearProgressIndicator(minHeight: 2),
              const Divider(height: 1),
              const SizedBox(height: 16),
              _buildSpecRow('Vehicle ID', '#${_vehicle.id}'),
              _buildSpecRow('Vehicle Number', _vehicle.vehicleNumber),
              _buildSpecRow('Brand / Manufacturer', _vehicle.brand),
              _buildSpecRow('Model Variant', _vehicle.model),
              _buildSpecRow('Operational Status', _vehicle.status.label),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VehicleFormScreen(vehicleToEdit: _vehicle),
              ),
            );
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit Vehicle'),
        ),
      ],
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          SelectableText(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
