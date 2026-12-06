import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/assignment_repository.dart';
import '../../data/repositories/vehicle_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/driver_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/assignment_picker_dialog.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/status_badge.dart';
import 'vehicle_documents_tab.dart';
import 'vehicle_form_screen.dart';
import 'vehicle_maintenance_tab.dart';

/// Detail modal presenting backend vehicle specifications, driver assignment,
/// and vehicle document management.
class VehicleDetailDialog extends StatefulWidget {
  final Vehicle vehicle;
  final int initialTabIndex;

  const VehicleDetailDialog({
    super.key,
    required this.vehicle,
    this.initialTabIndex = 0,
  });

  static Future<void> show(
    BuildContext context,
    Vehicle vehicle, {
    int initialTabIndex = 0,
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => VehicleDetailDialog(
        vehicle: vehicle,
        initialTabIndex: initialTabIndex,
      ),
    );
  }

  @override
  State<VehicleDetailDialog> createState() => _VehicleDetailDialogState();
}

class _VehicleDetailDialogState extends State<VehicleDetailDialog> {
  late Vehicle _vehicle;
  Driver? _assignedDriver;
  bool _isRefreshing = false;
  bool _isLoadingAssignment = true;
  bool _isMutatingAssignment = false;
  String? _assignmentError;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([_refreshVehicle(), _loadAssignedDriver()]);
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

  Future<void> _loadAssignedDriver() async {
    if (_vehicle.id.isEmpty) {
      setState(() => _isLoadingAssignment = false);
      return;
    }

    setState(() {
      _isLoadingAssignment = true;
      _assignmentError = null;
    });

    try {
      final driver = await AssignmentRepository().getDriverByVehicleId(
        _vehicle.id,
      );
      if (mounted) {
        setState(() => _assignedDriver = driver);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _assignmentError = ApiClient.extractErrorMessage(
            e,
            fallback: 'Failed to load assigned driver.',
          );
        });
      }
    } catch (e) {
      debugPrint('Load assigned driver error: $e');
      if (mounted) {
        setState(() {
          _assignmentError =
              'Unable to load assigned driver. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingAssignment = false);
      }
    }
  }

  Future<void> _handleAssignDriver() async {
    final selectedDriver = await AssignmentPickerDialog.show<Driver>(
      context,
      title: 'Assign Driver to ${_vehicle.vehicleNumber}',
      subtitle: 'Select a driver for ${_vehicle.displayName}.',
      searchHint: 'Search by driver name...',
      notice: 'Assigning a driver replaces any previous assignment on this vehicle or that driver.',
      itemIcon: Icons.person_outline,
      onLoadItems: (query) =>
          AssignmentRepository().searchDriversForAssignment(nameQuery: query),
      titleBuilder: (d) => d.name,
      subtitleBuilder: (d) => '${d.phone} • License: ${d.licenseNumber}',
      trailingBuilder: (d) =>
          StatusBadge.driver(status: d.status, compact: true),
    );

    if (selectedDriver == null || !mounted) return;

    setState(() => _isMutatingAssignment = true);
    try {
      await AssignmentRepository().assignDriverToVehicle(
        vehicleId: _vehicle.id,
        driverId: selectedDriver.id,
      );
      if (!mounted) return;
      setState(() => _assignedDriver = selectedDriver);
      _showFeedback(
        'Assigned ${selectedDriver.name} to ${_vehicle.vehicleNumber}.',
        isError: false,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      _showFeedback(
        ApiClient.extractErrorMessage(e, fallback: 'Failed to assign driver.'),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutatingAssignment = false);
      }
    }
  }

  Future<void> _handleUnassignDriver() async {
    final driver = _assignedDriver;
    if (driver == null) return;

    final confirm = await ConfirmDialog.show(
      context,
      title: 'Unassign Driver',
      message:
          'Remove "${driver.name}" from vehicle "${_vehicle.vehicleNumber}"?',
      confirmLabel: 'Unassign',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    setState(() => _isMutatingAssignment = true);
    try {
      await AssignmentRepository().unassignDriverFromVehicle(_vehicle.id);
      if (!mounted) return;
      setState(() => _assignedDriver = null);
      _showFeedback(
        'Unassigned ${driver.name} from ${_vehicle.vehicleNumber}.',
        isError: false,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      _showFeedback(
        ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to unassign driver.',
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
    return Dialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 660),
        child: DefaultTabController(
          length: 3,
          initialIndex: widget.initialTabIndex.clamp(0, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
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
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Vehicle Number: ${_vehicle.vehicleNumber}',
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
                    const SizedBox(width: 12),
                    StatusBadge(status: _vehicle.status),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              if (_isRefreshing) const LinearProgressIndicator(minHeight: 2),

              // Tabs
              TabBar(
                isScrollable: Responsive.isMobile(context),
                tabAlignment: Responsive.isMobile(context)
                    ? TabAlignment.start
                    : TabAlignment.fill,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                tabs: const [
                  Tab(
                    icon: Icon(Icons.info_outline, size: 18),
                    text: 'Overview & Driver',
                  ),
                  Tab(
                    icon: Icon(Icons.folder_outlined, size: 18),
                    text: 'Documents',
                  ),
                  Tab(
                    icon: Icon(Icons.build_outlined, size: 18),
                    text: 'Maintenance',
                  ),
                ],
              ),
              const Divider(height: 1),

              // Tab Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: TabBarView(
                    children: [
                      _buildOverviewTab(),
                      VehicleDocumentsTab(vehicle: _vehicle),
                      VehicleMaintenanceTab(vehicle: _vehicle),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1),
              // Footer Actions
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                VehicleFormScreen(vehicleToEdit: _vehicle),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit Vehicle'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSpecRow('Vehicle ID', '#${_vehicle.id}'),
          _buildSpecRow('Vehicle Number', _vehicle.vehicleNumber),
          _buildSpecRow('Brand / Manufacturer', _vehicle.brand),
          _buildSpecRow('Model Variant', _vehicle.model),
          _buildSpecRow('Operational Status', _vehicle.status.label),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 18),
          _buildAssignedDriverSection(),
        ],
      ),
    );
  }

  Widget _buildAssignedDriverSection() {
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
                'Assigned Driver',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (!_isLoadingAssignment && _assignmentError == null)
                TextButton.icon(
                  onPressed: _isMutatingAssignment ? null : _handleAssignDriver,
                  icon: const Icon(Icons.person_add_alt_1, size: 16),
                  label: Text(
                    _assignedDriver == null ? 'Assign Driver' : 'Change Driver',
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
                  onPressed: _loadAssignedDriver,
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (_assignedDriver == null)
            const Text(
              'No driver is currently assigned to this vehicle.',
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
                        _assignedDriver!.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_assignedDriver!.phone} • License: ${_assignedDriver!.licenseNumber}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusBadge.driver(
                        status: _assignedDriver!.status,
                        compact: true,
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _handleUnassignDriver,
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
