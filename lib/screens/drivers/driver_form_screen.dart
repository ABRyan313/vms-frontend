import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/driver_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/driver_model.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/status_badge.dart';

/// Clean, responsive form screen for Registering or Editing a Fleet Driver.
class DriverFormScreen extends StatefulWidget {
  final Driver? driverToEdit;

  const DriverFormScreen({super.key, this.driverToEdit});

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _licenseNumberController;
  late TextEditingController _licenseExpiryController;
  late TextEditingController _addressController;

  DateTime? _licenseExpiryDate;
  late DriverStatus _selectedStatus;

  bool _isDirty = false;
  bool _isSaving = false;

  bool get isEditMode => widget.driverToEdit != null;

  @override
  void initState() {
    super.initState();
    final d = widget.driverToEdit;

    _nameController = TextEditingController(text: d?.name ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _emailController = TextEditingController(text: d?.email ?? '');
    _licenseNumberController = TextEditingController(
      text: d?.licenseNumber ?? '',
    );
    _licenseExpiryDate = d?.licenseExpiryDate;
    _licenseExpiryController = TextEditingController(
      text: d != null ? d.formattedLicenseExpiry : '',
    );
    _addressController = TextEditingController(text: d?.address ?? '');
    _selectedStatus = d?.status ?? DriverStatus.active;

    _nameController.addListener(_markDirty);
    _phoneController.addListener(_markDirty);
    _emailController.addListener(_markDirty);
    _licenseNumberController.addListener(_markDirty);
    _addressController.addListener(_markDirty);
  }

  void _markDirty() {
    if (!_isDirty) {
      setState(() => _isDirty = true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = _licenseExpiryDate ?? now.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 30),
    );

    if (picked != null) {
      setState(() {
        _licenseExpiryDate = picked;
        _licenseExpiryController.text = Driver.formatIsoDate(picked);
        _markDirty();
      });
    }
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
    if (_licenseExpiryDate == null) return;

    setState(() => _isSaving = true);

    final repo = DriverRepository();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    final licenseNumber = _licenseNumberController.text.trim();
    final address = _addressController.text.trim();

    try {
      if (isEditMode) {
        final updatedDriver = widget.driverToEdit!.copyWith(
          name: name,
          phone: phone,
          email: email.isEmpty ? null : email,
          licenseNumber: licenseNumber,
          licenseExpiryDate: _licenseExpiryDate!,
          address: address.isEmpty ? null : address,
          status: _selectedStatus,
        );
        await repo.updateDriver(updatedDriver);
      } else {
        final newDriver = Driver(
          id: '',
          name: name,
          phone: phone,
          email: email.isEmpty ? null : email,
          licenseNumber: licenseNumber,
          licenseExpiryDate: _licenseExpiryDate!,
          address: address.isEmpty ? null : address,
          status: _selectedStatus,
        );
        await repo.addDriver(newDriver);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isEditMode
                      ? 'Driver "$name" updated successfully.'
                      : 'New driver "$name" registered.',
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
            'Failed to ${isEditMode ? 'update' : 'register'} driver. Please try again.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Save driver error: $e');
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
              'Drivers',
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
              isEditMode ? 'Edit Driver' : 'Register Driver',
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
                          : (isEditMode ? 'Save Changes' : 'Register Driver'),
                    ),
                  ),
                ),
              ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          _buildSectionHeader(
                            icon: Icons.person_outline,
                            title: 'Personal & Contact Details',
                            subtitle: 'Enter driver identification, phone, email, and operational status.',
                          ),
                          const SizedBox(height: 20),
                          _buildResponsiveRow(
                            isDesktop: !isMobile,
                            child1: _buildTextField(
                              controller: _nameController,
                              label: 'Full Name *',
                              hintText: 'e.g. Lars Nielsen',
                              prefixIcon: Icons.badge_outlined,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Driver name is required';
                                }
                                if (trimmed.length > 100) {
                                  return 'Name cannot exceed 100 characters';
                                }
                                return null;
                              },
                            ),
                            child2: _buildStatusDropdown(),
                          ),
                          const SizedBox(height: 20),
                          _buildResponsiveRow(
                            isDesktop: !isMobile,
                            child1: _buildTextField(
                              controller: _phoneController,
                              label: 'Phone Number *',
                              hintText: 'e.g. +45 20 12 34 56',
                              prefixIcon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              textCapitalization: TextCapitalization.none,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Phone number is required';
                                }
                                if (trimmed.length > 20) {
                                  return 'Phone cannot exceed 20 characters';
                                }
                                return null;
                              },
                            ),
                            child2: _buildTextField(
                              controller: _emailController,
                              label: 'Email Address',
                              hintText: 'e.g. lars.nielsen@stark.corp',
                              prefixIcon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              textCapitalization: TextCapitalization.none,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) return null;
                                if (trimmed.length > 150) {
                                  return 'Email cannot exceed 150 characters';
                                }
                                final emailRegex = RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                );
                                if (!emailRegex.hasMatch(trimmed)) {
                                  return 'Please enter a valid email address';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Divider(),
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            icon: Icons.credit_card_outlined,
                            title: 'License & Address',
                            subtitle: 'Provide driver license credentials, expiry date, and residential address.',
                          ),
                          const SizedBox(height: 20),
                          _buildResponsiveRow(
                            isDesktop: !isMobile,
                            child1: _buildTextField(
                              controller: _licenseNumberController,
                              label: 'License Number *',
                              hintText: 'e.g. DL-998120',
                              prefixIcon: Icons.confirmation_number_outlined,
                              textCapitalization: TextCapitalization.characters,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'License number is required';
                                }
                                if (trimmed.length > 50) {
                                  return 'License number cannot exceed 50 characters';
                                }
                                return null;
                              },
                            ),
                            child2: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'License Expiry Date *',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _licenseExpiryController,
                                  readOnly: true,
                                  onTap: _pickExpiryDate,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'YYYY-MM-DD',
                                    prefixIcon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 20,
                                      color: AppColors.textSecondary,
                                    ),
                                    suffixIcon: IconButton(
                                      icon: const Icon(
                                        Icons.edit_calendar_outlined,
                                        size: 20,
                                        color: AppColors.primary,
                                      ),
                                      onPressed: _pickExpiryDate,
                                    ),
                                  ),
                                  validator: (val) {
                                    if (_licenseExpiryDate == null ||
                                        (val?.trim().isEmpty ?? true)) {
                                      return 'License expiry date is required';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildTextField(
                            controller: _addressController,
                            label: 'Address',
                            hintText:
                                'Optional street address, city, postal code',
                            prefixIcon: Icons.location_on_outlined,
                            maxLines: 3,
                            validator: (val) {
                              final trimmed = val?.trim() ?? '';
                              if (trimmed.length > 500) {
                                return 'Address cannot exceed 500 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 36),
                          const Divider(),
                          const SizedBox(height: 24),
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

  Widget _buildEditContextBanner() {
    final d = widget.driverToEdit!;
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
                    'Editing: ${d.name}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'License: ${d.licenseNumber}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatusBadge.driver(status: d.status),
        ],
      ),
    );
  }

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
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [child1, const SizedBox(height: 20), child2],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.words,
    int maxLines = 1,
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
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 20, color: AppColors.textSecondary)
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusDropdown() {
    Color getStatusDotColor(DriverStatus status) {
      switch (status) {
        case DriverStatus.active:
          return AppColors.statusActive;
        case DriverStatus.inactive:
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
        DropdownButtonFormField<DriverStatus>(
          initialValue: _selectedStatus,
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.tune_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
          items: DriverStatus.values.map((status) {
            return DropdownMenuItem<DriverStatus>(
              value: status,
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: getStatusDotColor(status),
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
                  : (isEditMode ? 'Save Changes' : 'Register Driver'),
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
                : (isEditMode ? 'Save Changes' : 'Register Driver'),
          ),
        ),
      ],
    );
  }
}
