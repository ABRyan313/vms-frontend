import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/vehicle_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/status_badge.dart';

/// Clean, responsive form screen for Registering or Editing a Fleet Vehicle.
/// Focused on 4 core fields: Vehicle Number, Brand, Model, and Status.
/// Corporate blue styling, clear validation, and consistent spacing.
class VehicleFormScreen extends StatefulWidget {
  final Vehicle? vehicleToEdit;

  const VehicleFormScreen({super.key, this.vehicleToEdit});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _vehicleNumberController;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late VehicleStatus _selectedStatus;

  bool _isDirty = false;
  bool _isSaving = false;

  bool get isEditMode => widget.vehicleToEdit != null;

  // Common fleet brands for quick selection
  static const List<String> _quickBrands = [
    'Volvo',
    'Scania',
    'Mercedes-Benz',
    'MAN',
    'DAF',
    'Ford',
  ];

  @override
  void initState() {
    super.initState();
    final v = widget.vehicleToEdit;

    _vehicleNumberController = TextEditingController(
      text: v?.plateNumber ?? '',
    );
    _brandController = TextEditingController(text: v?.make ?? '');
    _modelController = TextEditingController(text: v?.model ?? '');
    _selectedStatus = v?.status ?? VehicleStatus.active;

    _vehicleNumberController.addListener(_markDirty);
    _brandController.addListener(_markDirty);
    _modelController.addListener(_markDirty);
  }

  void _markDirty() {
    if (!_isDirty) {
      setState(() => _isDirty = true);
    }
  }

  @override
  void dispose() {
    _vehicleNumberController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _handleCancel() async {
    if (_isDirty) {
      final discard = await ConfirmDialog.show(
        context,
        title: 'Discard Changes?',
        message: 'You have unsaved changes in this form. Are you sure you want to discard them?',
        confirmLabel: 'Discard Changes',
        cancelLabel: 'Keep Editing',
        isDestructive: true,
      );
      if (discard != true) return;
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final repo = VehicleRepository();
    final vehicleNumber = _vehicleNumberController.text.trim();
    final brand = _brandController.text.trim();
    final model = _modelController.text.trim();

    try {
      if (isEditMode) {
        final updatedVehicle = widget.vehicleToEdit!.copyWith(
          vehicleNumber: vehicleNumber,
          brand: brand,
          model: model,
          status: _selectedStatus,
        );

        await repo.updateVehicle(updatedVehicle);
      } else {
        final newVehicle = Vehicle(
          id: '',
          vehicleNumber: vehicleNumber,
          brand: brand,
          model: model,
          status: _selectedStatus,
        );

        await repo.addVehicle(newVehicle);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isEditMode
                      ? 'Vehicle "$vehicleNumber" ($brand $model) updated successfully.'
                      : 'New vehicle "$vehicleNumber" ($brand $model) registered.',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop();
    } on DioException catch (e) {
      if (!mounted) return;

      final message = ApiClient.extractErrorMessage(
        e,
        fallback:
            'Failed to ${isEditMode ? 'update' : 'register'} vehicle. Please try again.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Save vehicle error: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An unexpected error occurred. Please try again.'),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              'Vehicle Fleet',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.normal,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              isEditMode ? 'Edit Vehicle' : 'Register Vehicle',
              style: TextStyle(
                fontSize: isMobile ? 15 : 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: isMobile
            ? null
            : [
                OutlinedButton(
                  onPressed: _handleCancel,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _handleSave,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : (isEditMode ? 'Save Changes' : 'Register Vehicle'),
                    ),
                  ),
                ),
              ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Edit mode vehicle summary banner
                  if (isEditMode) ...[
                    _buildEditContextBanner(),
                    const SizedBox(height: 16),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section 1: Identification & Status
                          _buildSectionHeader(
                            icon: Icons.badge_outlined,
                            title: 'Vehicle Registration & Status',
                            subtitle: 'Set the unique fleet vehicle registration tag and current operational status.',
                          ),
                          const SizedBox(height: 20),

                          _buildResponsiveRow(
                            isDesktop: !isMobile,
                            child1: _buildTextField(
                              controller: _vehicleNumberController,
                              label: 'Vehicle Number *',
                              hintText: 'e.g. SG-1042-TK',
                              helperText: 'Unique fleet license plate or registration tag',
                              prefixIcon: Icons.confirmation_number_outlined,
                              textCapitalization: TextCapitalization.characters,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Please enter the vehicle number';
                                }
                                if (trimmed.length > 30) {
                                  return 'Vehicle number cannot exceed 30 characters';
                                }
                                return null;
                              },
                            ),
                            child2: _buildStatusDropdown(),
                          ),

                          const SizedBox(height: 28),
                          const Divider(),
                          const SizedBox(height: 24),

                          // Section 2: Manufacturer & Model
                          _buildSectionHeader(
                            icon: Icons.directions_car_outlined,
                            title: 'Vehicle Specification',
                            subtitle: 'Specify the vehicle manufacturer brand and specific model designation.',
                          ),
                          const SizedBox(height: 20),

                          _buildResponsiveRow(
                            isDesktop: !isMobile,
                            child1: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTextField(
                                  controller: _brandController,
                                  label: 'Brand *',
                                  hintText: 'e.g. Volvo, Scania, Mercedes-Benz',
                                  helperText: 'Vehicle manufacturer brand name',
                                  prefixIcon: Icons.business_outlined,
                                  validator: (val) {
                                    final trimmed = val?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return 'Please enter the vehicle brand';
                                    }
                                    if (trimmed.length > 50) {
                                      return 'Brand name cannot exceed 50 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 8),
                                _buildQuickBrandSuggestions(),
                              ],
                            ),
                            child2: _buildTextField(
                              controller: _modelController,
                              label: 'Model *',
                              hintText: 'e.g. FH16 750 Globetrotter',
                              helperText:
                                  'Specific model series or variant name',
                              prefixIcon: Icons.commute_outlined,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Please enter the vehicle model';
                                }
                                if (trimmed.length > 50) {
                                  return 'Model cannot exceed 50 characters';
                                }
                                return null;
                              },
                            ),
                          ),

                          const SizedBox(height: 36),
                          const Divider(),
                          const SizedBox(height: 24),

                          // Action Buttons
                          _buildActionButtons(isMobile),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Banner displayed in Edit Mode summarizing current vehicle details
  Widget _buildEditContextBanner() {
    final v = widget.vehicleToEdit!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.edit_note,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Editing: ${v.plateNumber}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${v.make} ${v.model}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatusBadge(status: v.status),
        ],
      ),
    );
  }

  /// Form Section Header
  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Responsive row layout (2-column on desktop/tablet, 1-column on mobile)
  Widget _buildResponsiveRow({
    required bool isDesktop,
    required Widget child1,
    required Widget child2,
  }) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: child1),
          const SizedBox(width: 20),
          Expanded(child: child2),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [child1, const SizedBox(height: 20), child2],
      );
    }
  }

  /// Consistent reusable text field with floating label, clear helper & error text
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    String? helperText,
    IconData? prefixIcon,
    TextCapitalization textCapitalization = TextCapitalization.words,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          textCapitalization: textCapitalization,
          validator: validator,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            helperMaxLines: 2,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 20, color: AppColors.textSecondary)
                : null,
          ),
        ),
      ],
    );
  }

  /// Quick-select brand chips to speed up data entry
  Widget _buildQuickBrandSuggestions() {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Quick select:',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        ..._quickBrands.map((brand) {
          final isSelected =
              _brandController.text.trim().toLowerCase() == brand.toLowerCase();
          return InkWell(
            onTap: () {
              setState(() {
                _brandController.text = brand;
                _markDirty();
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryContainer
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.borderLight,
                ),
              ),
              child: Text(
                brand,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Operational Status Dropdown with semantic color indicators
  Widget _buildStatusDropdown() {
    Color getStatusDotColor(VehicleStatus status) {
      switch (status) {
        case VehicleStatus.active:
          return AppColors.statusActive;
        case VehicleStatus.maintenance:
          return AppColors.statusMaintenance;
        case VehicleStatus.inactive:
          return AppColors.statusReserved;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Status *',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<VehicleStatus>(
          initialValue: _selectedStatus,
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.tune_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
            helperText: 'Current operational deployment status',
          ),
          items: VehicleStatus.values.map((status) {
            final color = getStatusDotColor(status);
            return DropdownMenuItem<VehicleStatus>(
              value: status,
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    status.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (newStatus) {
            if (newStatus != null) {
              setState(() {
                _selectedStatus = newStatus;
                _markDirty();
              });
            }
          },
        ),
      ],
    );
  }

  /// Bottom action buttons (Cancel & Save)
  Widget _buildActionButtons(bool isMobile) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _isSaving ? null : _handleSave,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check, size: 18),
            label: Text(
              _isSaving
                  ? 'Saving...'
                  : (isEditMode ? 'Save Changes' : 'Register Vehicle'),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _handleCancel,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Cancel'),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(onPressed: _handleCancel, child: const Text('Cancel')),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _handleSave,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check, size: 18),
          label: Text(
            _isSaving
                ? 'Saving...'
                : (isEditMode ? 'Save Changes' : 'Register Vehicle'),
          ),
        ),
      ],
    );
  }
}
