import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/vehicle_maintenance_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_maintenance_model.dart';

/// Modal dialog for creating or editing a vehicle maintenance record.
class MaintenanceFormDialog extends StatefulWidget {
  final String vehicleId;
  final String vehicleNumber;
  final VehicleMaintenance? recordToEdit;

  const MaintenanceFormDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    this.recordToEdit,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String vehicleId,
    required String vehicleNumber,
    VehicleMaintenance? recordToEdit,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MaintenanceFormDialog(
        vehicleId: vehicleId,
        vehicleNumber: vehicleNumber,
        recordToEdit: recordToEdit,
      ),
    );
  }

  @override
  State<MaintenanceFormDialog> createState() => _MaintenanceFormDialogState();
}

class _MaintenanceFormDialogState extends State<MaintenanceFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _serviceDate;
  late MaintenanceType _maintenanceType;
  late TextEditingController _serviceDateController;
  late TextEditingController _costController;
  late TextEditingController _vendorController;
  late TextEditingController _notesController;

  bool _isSaving = false;
  String? _errorMessage;

  bool get isEditMode => widget.recordToEdit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.recordToEdit;
    _serviceDate = existing?.serviceDate ?? DateTime.now();
    _maintenanceType =
        existing?.maintenanceType ?? MaintenanceType.routineService;
    _serviceDateController = TextEditingController(
      text: VehicleMaintenance.formatIsoDate(_serviceDate),
    );
    _costController = TextEditingController(
      text: existing != null ? existing.cost.toStringAsFixed(2) : '',
    );
    _vendorController = TextEditingController(
      text: existing?.workshopVendor ?? '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
  }

  @override
  void dispose() {
    _serviceDateController.dispose();
    _costController.dispose();
    _vendorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickServiceDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate.isAfter(today) ? today : _serviceDate,
      firstDate: DateTime(1990),
      lastDate: today,
    );

    if (picked != null) {
      setState(() {
        _serviceDate = picked;
        _serviceDateController.text = VehicleMaintenance.formatIsoDate(picked);
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final parsedCost = double.tryParse(_costController.text.trim());
    if (parsedCost == null) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final repo = VehicleMaintenanceRepository();
    final notesText = _notesController.text.trim();

    try {
      if (isEditMode) {
        final updated = widget.recordToEdit!.copyWith(
          serviceDate: _serviceDate,
          maintenanceType: _maintenanceType,
          cost: parsedCost,
          workshopVendor: _vendorController.text.trim(),
          notes: notesText.isEmpty ? null : notesText,
        );
        await repo.updateRecord(widget.vehicleId, updated);
      } else {
        final created = VehicleMaintenance(
          id: '',
          vehicleId: widget.vehicleId,
          serviceDate: _serviceDate,
          maintenanceType: _maintenanceType,
          cost: parsedCost,
          workshopVendor: _vendorController.text.trim(),
          notes: notesText.isEmpty ? null : notesText,
        );
        await repo.createRecord(widget.vehicleId, created);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ApiClient.extractErrorMessage(
          e,
          fallback:
              'Failed to ${isEditMode ? 'update' : 'save'} maintenance record.',
        );
      });
    } catch (e) {
      debugPrint('Save maintenance record error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to save maintenance record. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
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
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditMode ? 'Edit Maintenance Record' : 'Record Maintenance',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Vehicle ${widget.vehicleNumber}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.normal,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(height: 1),
                const SizedBox(height: 16),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.statusOutOfServiceBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.statusOutOfServiceBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.statusOutOfService,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.statusOutOfService,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Service Date & Maintenance Type
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Service Date *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _serviceDateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickServiceDate,
                            decoration: const InputDecoration(
                              hintText: 'YYYY-MM-DD',
                              prefixIcon: Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Service date is required';
                              }
                              final now = DateTime.now();
                              final today = DateTime(
                                now.year,
                                now.month,
                                now.day,
                              );
                              final selected = DateTime(
                                _serviceDate.year,
                                _serviceDate.month,
                                _serviceDate.day,
                              );
                              if (selected.isAfter(today)) {
                                return 'Cannot be in the future';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Maintenance Type *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<MaintenanceType>(
                            initialValue: _maintenanceType,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(
                                Icons.build_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            items: MaintenanceType.values
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(
                                      t.label,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isSaving
                                ? null
                                : (val) {
                                    if (val != null) {
                                      setState(() => _maintenanceType = val);
                                    }
                                  },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Cost & Workshop / Vendor
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cost *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _costController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              hintText: '0.00',
                              prefixIcon: Icon(
                                Icons.attach_money,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            validator: (val) {
                              final trimmed = val?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Cost is required';
                              }
                              final parsed = double.tryParse(trimmed);
                              if (parsed == null || parsed < 0) {
                                return 'Enter a valid non-negative amount';
                              }
                              if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$')
                                  .hasMatch(trimmed)) {
                                return 'Max 10 digits and 2 decimals';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Workshop / Vendor *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _vendorController,
                            enabled: !_isSaving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Nordic Truck Service',
                              prefixIcon: Icon(
                                Icons.storefront_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            validator: (val) {
                              final trimmed = val?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Workshop/vendor is required';
                              }
                              if (trimmed.length > 150) {
                                return 'Cannot exceed 150 characters';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notes
                const Text(
                  'Notes',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Optional parts replaced, technician notes, invoice ref...',
                  ),
                  validator: (val) {
                    if ((val?.trim().length ?? 0) > 1000) {
                      return 'Notes cannot exceed 1000 characters';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _handleSave,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check, size: 18),
          label: Text(
            _isSaving
                ? 'Saving...'
                : (isEditMode ? 'Save Changes' : 'Save Record'),
          ),
        ),
      ],
    );
  }
}
