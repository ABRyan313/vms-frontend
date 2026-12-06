import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/assignment_repository.dart';
import '../../data/repositories/driver_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/driver_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/assignment_picker_dialog.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/status_badge.dart';
import 'driver_form_screen.dart';

/// Detail modal presenting backend driver details and assigned vehicle management.
class DriverDetailDialog extends StatefulWidget {
  final Driver driver;

  const DriverDetailDialog({super.key, required this.driver});

  static Future<void> show(BuildContext context, Driver driver) {
    return showDialog(
      context: context,
      builder: (_) => DriverDetailDialog(driver: driver),
    );
  }

  @override
  State<DriverDetailDialog> createState() => _DriverDetailDialogState();
}

class _DriverDetailDialogState extends State<DriverDetailDialog> {
  late Driver _driver;
  Vehicle? _assignedVehicle;
  bool _isRefreshing = false;
  bool _isLoadingAssignment = true;
  bool _isMutatingAssignment = false;
  String? _assignmentError;

  @override
  void initState() {
    super.initState();
    _driver = widget.driver;
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([_refreshDriver(), _loadAssignedVehicle()]);
  }

  Future<void> _refreshDriver() async {
    if (_driver.id.isEmpty) return;
    setState(() => _isRefreshing = true);
    try {
      final latest = await DriverRepository().getDriverById(_driver.id);
      if (mounted) {
        setState(() => _driver = latest);
      }
    } catch (_) {
      // Keep snapshot if background refresh fails.
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _loadAssignedVehicle() async {
    setState(() {
      _isLoadingAssignment = true;
      _assignmentError = null;
    });

    try {
      final vehicle = await AssignmentRepository().getVehicleByDriverId(
        _driver.id,
      );
      if (mounted) {
        setState(() => _assignedVehicle = vehicle);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _assignmentError = ApiClient.extractErrorMessage(
            e,
            fallback: 'Failed to load assigned vehicle.',
          );
        });
      }
    } catch (e) {
      debugPrint('Load assigned vehicle error: $e');
      if (mounted) {
        setState(() {
          _assignmentError =
              'Unable to load assigned vehicle. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingAssignment = false);
      }
    }
  }

  Future<void> _handleAssignVehicle() async {
    final selectedVehicle = await AssignmentPickerDialog.show<Vehicle>(
      context,
      title: 'Assign Vehicle to ${_driver.name}',
      subtitle: 'Select a fleet vehicle to assign to this driver.',
      searchHint: 'Search by vehicle number...',
      notice: 'Assigning a vehicle replaces any existing assignment on that vehicle or this driver.',
      itemIcon: Icons.directions_car_outlined,
      onLoadItems: (query) => AssignmentRepository()
          .searchVehiclesForAssignment(vehicleNumberQuery: query),
      titleBuilder: (v) => '${v.vehicleNumber} • ${v.displayName}',
      subtitleBuilder: (v) => 'ID #${v.id}',
      trailingBuilder: (v) => StatusBadge(status: v.status, compact: true),
    );

    if (selectedVehicle == null || !mounted) return;

    setState(() => _isMutatingAssignment = true);
    try {
      await AssignmentRepository().assignDriverToVehicle(
        vehicleId: selectedVehicle.id,
        driverId: _driver.id,
      );
      if (!mounted) return;
      setState(() => _assignedVehicle = selectedVehicle);
      _showFeedback(
        'Assigned ${_driver.name} to ${selectedVehicle.vehicleNumber}.',
        isError: false,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      _showFeedback(
        ApiClient.extractErrorMessage(e, fallback: 'Failed to assign vehicle.'),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutatingAssignment = false);
      }
    }
  }

  Future<void> _handleUnassignVehicle() async {
    final vehicle = _assignedVehicle;
    if (vehicle == null) return;

    final confirm = await ConfirmDialog.show(
      context,
      title: 'Unassign Vehicle',
      message:
          'Remove the assignment between "${_driver.name}" and "${vehicle.vehicleNumber}"?',
      confirmLabel: 'Unassign',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    setState(() => _isMutatingAssignment = true);
    try {
      await AssignmentRepository().unassignDriverFromVehicle(vehicle.id);
      if (!mounted) return;
      setState(() => _assignedVehicle = null);
      _showFeedback(
        'Unassigned ${_driver.name} from ${vehicle.vehicleNumber}.',
        isError: false,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      _showFeedback(
        ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to unassign vehicle.',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutatingAssignment = false);
      }
    }
  }

  void _showFeedback(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.statusOutOfService
            : AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
                    Icons.badge_outlined,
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
                        _driver.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'License: ${_driver.licenseNumber}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge.driver(status: _driver.status),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isRefreshing) const LinearProgressIndicator(minHeight: 2),
              const Divider(height: 1),
              const SizedBox(height: 16),
              _buildSpecRow('Driver ID', '#${_driver.id}'),
              _buildSpecRow('Full Name', _driver.name),
              _buildSpecRow('Phone', _driver.phone),
              _buildSpecRow('Email', _driver.email ?? 'Not provided'),
              _buildSpecRow('License Number', _driver.licenseNumber),
              _buildSpecRow(
                'License Expiry',
                _driver.isLicenseExpired
                    ? '${_driver.formattedLicenseExpiry} (Expired)'
                    : _driver.isLicenseExpiringSoon
                    ? '${_driver.formattedLicenseExpiry} (Expiring Soon)'
                    : _driver.formattedLicenseExpiry,
              ),
              _buildSpecRow('Address', _driver.address ?? 'Not provided'),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              _buildAssignedVehicleSection(),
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
                builder: (_) => DriverFormScreen(driverToEdit: _driver),
              ),
            );
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit Driver'),
        ),
      ],
    );
  }

  Widget _buildAssignedVehicleSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Assigned Vehicle',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (!_isLoadingAssignment && _assignmentError == null)
                TextButton.icon(
                  onPressed: _isMutatingAssignment
                      ? null
                      : _handleAssignVehicle,
                  icon: const Icon(Icons.swap_horiz, size: 16),
                  label: Text(
                    _assignedVehicle == null
                        ? 'Assign Vehicle'
                        : 'Change Vehicle',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_isLoadingAssignment || _isMutatingAssignment)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (_assignmentError != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _assignmentError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.statusOutOfService,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadAssignedVehicle,
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (_assignedVehicle == null)
            const Text(
              'No vehicle is currently assigned to this driver.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_assignedVehicle!.vehicleNumber} • ${_assignedVehicle!.displayName}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      StatusBadge(
                        status: _assignedVehicle!.status,
                        compact: true,
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _handleUnassignVehicle,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.statusOutOfService,
                    side: const BorderSide(
                      color: AppColors.statusOutOfServiceBorder,
                    ),
                  ),
                  icon: const Icon(Icons.link_off, size: 16),
                  label: const Text('Unassign'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
