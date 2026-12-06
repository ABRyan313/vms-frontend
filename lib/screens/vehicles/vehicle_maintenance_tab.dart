import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/vehicle_maintenance_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_maintenance_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import 'maintenance_form_dialog.dart';

/// Tab view inside `VehicleDetailDialog` for viewing, creating, editing,
/// and deleting a vehicle's maintenance history.
class VehicleMaintenanceTab extends StatefulWidget {
  final Vehicle vehicle;

  const VehicleMaintenanceTab({
    super.key,
    required this.vehicle,
  });

  @override
  State<VehicleMaintenanceTab> createState() => _VehicleMaintenanceTabState();
}

class _VehicleMaintenanceTabState extends State<VehicleMaintenanceTab> {
  List<VehicleMaintenance> _records = [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _busyRecordIds = {};

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (widget.vehicle.id.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final records =
          await VehicleMaintenanceRepository().getHistory(widget.vehicle.id);
      if (mounted) {
        setState(() => _records = records);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.extractErrorMessage(
            e,
            fallback: 'Failed to load maintenance history.',
          );
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openFormDialog({VehicleMaintenance? recordToEdit}) async {
    final saved = await MaintenanceFormDialog.show(
      context,
      vehicleId: widget.vehicle.id,
      vehicleNumber: widget.vehicle.vehicleNumber,
      recordToEdit: recordToEdit,
    );

    if (saved != true || !mounted) return;

    await _loadHistory();
    if (!mounted) return;

    _showSnackBar(
      recordToEdit != null
          ? 'Maintenance record updated.'
          : 'Maintenance record added.',
      isError: false,
    );
  }

  Future<void> _handleDelete(VehicleMaintenance record) async {
    final confirm = await ConfirmDialog.show(
      context,
      title: 'Delete Maintenance Record',
      message:
          'Are you sure you want to delete the ${record.maintenanceType.label} record from ${record.formattedServiceDate} (${record.formattedCost})?',
      confirmLabel: 'Delete Record',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    setState(() => _busyRecordIds.add(record.id));
    try {
      await VehicleMaintenanceRepository().deleteRecord(
        widget.vehicle.id,
        record.id,
      );
      if (!mounted) return;
      setState(() {
        _records.removeWhere((r) => r.id == record.id);
      });
      _showSnackBar('Maintenance record deleted.', isError: false);
    } on DioException catch (e) {
      if (!mounted) return;
      _showSnackBar(
        ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to delete maintenance record.',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyRecordIds.remove(record.id));
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.statusOutOfService : AppColors.statusActive,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  double get _totalSpend => _records.fold(0.0, (sum, r) => sum + r.cost);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Maintenance History',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Chronological service logs ordered from most recent to oldest.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _openFormDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Record Maintenance'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_records.isNotEmpty) ...[
          _buildSummaryBanner(),
          const SizedBox(height: 14),
        ],

        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 36,
                            color: AppColors.statusOutOfService,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadHistory,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _records.isEmpty
                      ? SingleChildScrollView(
                          child: EmptyStateWidget(
                            icon: Icons.build_circle_outlined,
                            title: 'No Maintenance Records',
                            description:
                                'No service or repair history has been recorded for this vehicle yet.',
                            actionLabel: 'Record Maintenance',
                            onAction: () => _openFormDialog(),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _records.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _buildRecordCard(_records[index]),
                        ),
        ),
      ],
    );
  }

  Widget _buildSummaryBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_records.length} service record${_records.length == 1 ? '' : 's'}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            'Total Expenditure: \$${_totalSpend.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordCard(VehicleMaintenance record) {
    final isBusy = _busyRecordIds.contains(record.id);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.build_outlined,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge.custom(
                          label: record.maintenanceType.label,
                          textColor: AppColors.primary,
                          bgColor: AppColors.primaryLight,
                          borderColor: AppColors.primaryContainer,
                          compact: true,
                        ),
                        Text(
                          record.formattedServiceDate,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      record.workshopVendor,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    record.formattedCost,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (isBusy)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: 'Edit Record',
                          color: AppColors.primary,
                          onPressed: () =>
                              _openFormDialog(recordToEdit: record),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          tooltip: 'Delete Record',
                          color: AppColors.statusOutOfService,
                          onPressed: () => _handleDelete(record),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
          if (record.notes != null && record.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text(
              record.notes!,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
