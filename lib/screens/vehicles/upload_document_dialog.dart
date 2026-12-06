import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/vehicle_document_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_document_model.dart';

/// Modal dialog for uploading a new vehicle document or replacing an existing type.
class UploadDocumentDialog extends StatefulWidget {
  final String vehicleId;
  final String vehicleNumber;
  final Set<DocumentType> existingTypes;
  final VehicleDocument? documentToReplace;

  const UploadDocumentDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.existingTypes,
    this.documentToReplace,
  });

  static Future<VehicleDocument?> show(
    BuildContext context, {
    required String vehicleId,
    required String vehicleNumber,
    required Set<DocumentType> existingTypes,
    VehicleDocument? documentToReplace,
  }) {
    return showDialog<VehicleDocument>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UploadDocumentDialog(
        vehicleId: vehicleId,
        vehicleNumber: vehicleNumber,
        existingTypes: existingTypes,
        documentToReplace: documentToReplace,
      ),
    );
  }

  @override
  State<UploadDocumentDialog> createState() => _UploadDocumentDialogState();
}

class _UploadDocumentDialogState extends State<UploadDocumentDialog> {
  final _formKey = GlobalKey<FormState>();

  late DocumentType _selectedType;
  DateTime _issueDate = DateTime.now();
  DateTime? _expiryDate;

  late final TextEditingController _issueDateController;
  late final TextEditingController _expiryDateController;

  Uint8List? _selectedFileBytes;
  String? _selectedFilename;
  int? _selectedFileSize;

  bool _isUploading = false;
  String? _errorMessage;

  bool get _isReplacingSelectedType =>
      widget.documentToReplace != null ||
      widget.existingTypes.contains(_selectedType);

  @override
  void initState() {
    super.initState();
    final replaceDoc = widget.documentToReplace;
    if (replaceDoc != null) {
      _selectedType = replaceDoc.documentType;
      _issueDate = replaceDoc.issueDate ?? DateTime.now();
      _expiryDate = replaceDoc.expiryDate;
    } else {
      _selectedType = DocumentType.values.firstWhere(
        (t) => !widget.existingTypes.contains(t),
        orElse: () => DocumentType.registration,
      );
    }

    _issueDateController = TextEditingController(
      text: VehicleDocument.formatIsoDate(_issueDate),
    );
    _expiryDateController = TextEditingController(
      text: _expiryDate != null
          ? VehicleDocument.formatIsoDate(_expiryDate!)
          : '',
    );
  }

  @override
  void dispose() {
    _issueDateController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _errorMessage = null);

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file == null) return;

      final name = file.name;
      final lowerName = name.toLowerCase();

      if (!lowerName.endsWith('.pdf') &&
          !lowerName.endsWith('.jpg') &&
          !lowerName.endsWith('.jpeg') &&
          !lowerName.endsWith('.png')) {
        setState(() {
          _errorMessage = 'Only PDF, JPEG, and PNG files are allowed.';
        });
        return;
      }

      final knownLength = file.lengthSync() ?? await file.length();
      if (knownLength != null &&
          knownLength > VehicleDocumentRepository.maxFileSizeBytes) {
        setState(() {
          _errorMessage = 'File size exceeds the 10 MB maximum allowed limit.';
        });
        return;
      }

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        setState(() {
          _errorMessage = 'Selected file is empty or could not be read.';
        });
        return;
      }

      if (bytes.length > VehicleDocumentRepository.maxFileSizeBytes) {
        setState(() {
          _errorMessage = 'File size exceeds the 10 MB maximum allowed limit.';
        });
        return;
      }

      setState(() {
        _selectedFileBytes = bytes;
        _selectedFilename = name;
        _selectedFileSize = bytes.length;
      });
    } catch (e) {
      debugPrint('Pick document file error: $e');
      setState(() {
        _errorMessage = 'Could not read the selected file. Please try again.';
      });
    }
  }

  Future<void> _pickIssueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _issueDate.isAfter(now) ? now : _issueDate,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year, now.month, now.day),
    );

    if (picked != null) {
      setState(() {
        _issueDate = picked;
        _issueDateController.text = VehicleDocument.formatIsoDate(picked);
        _errorMessage = null;
      });
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = _expiryDate ?? _issueDate.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(_issueDate) ? _issueDate : initial,
      firstDate: DateTime(_issueDate.year, _issueDate.month, _issueDate.day),
      lastDate: DateTime(now.year + 30),
    );

    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _expiryDateController.text = VehicleDocument.formatIsoDate(picked);
        _errorMessage = null;
      });
    }
  }

  void _clearExpiryDate() {
    setState(() {
      _expiryDate = null;
      _expiryDateController.clear();
    });
  }

  Future<void> _handleSubmit() async {
    if (_isUploading) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFileBytes == null || _selectedFilename == null) {
      setState(() {
        _errorMessage = 'Please select a PDF, JPEG, or PNG document file.';
      });
      return;
    }

    if (_expiryDate != null && _expiryDate!.isBefore(_issueDate)) {
      setState(() {
        _errorMessage = 'Expiry date cannot be before issue date.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      final saved = await VehicleDocumentRepository().uploadOrReplaceDocument(
        vehicleId: widget.vehicleId,
        documentType: _selectedType,
        fileBytes: _selectedFileBytes!,
        filename: _selectedFilename!,
        issueDate: _issueDate,
        expiryDate: _expiryDate,
      );

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to upload document.',
        );
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      debugPrint('Upload document error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to upload document. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final isLockedType = widget.documentToReplace != null;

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
            _isReplacingSelectedType
                ? 'Replace Vehicle Document'
                : 'Upload Vehicle Document',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Vehicle ${widget.vehicleNumber} • PDF, JPEG, or PNG up to 10 MB',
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

                // Document Type Selector
                const Text(
                  'Document Type *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<DocumentType>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(
                      Icons.description_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  items: DocumentType.values
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(
                            type.label,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isLockedType || _isUploading
                      ? null
                      : (val) {
                          if (val != null) {
                            setState(() => _selectedType = val);
                          }
                        },
                ),

                if (_isReplacingSelectedType) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primaryContainer),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Uploading a new file will replace the existing ${_selectedType.label} document and dates.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // File Picker Box
                const Text(
                  'Document File *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _isUploading ? null : _pickFile,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _selectedFilename != null
                            ? AppColors.primary
                            : AppColors.borderMedium,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _selectedFilename == null
                                ? Icons.upload_file_outlined
                                : (_selectedFilename!.toLowerCase().endsWith(
                                        '.pdf',
                                      )
                                      ? Icons.picture_as_pdf_outlined
                                      : Icons.image_outlined),
                            color: AppColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedFilename ??
                                    'Choose PDF, JPEG, or PNG file',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedFilename != null
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedFileSize != null
                                    ? _formatBytes(_selectedFileSize!)
                                    : 'Maximum allowed file size: 10 MB',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _isUploading ? null : _pickFile,
                          child: Text(
                            _selectedFilename == null ? 'Browse' : 'Change',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Issue Date & Expiry Date Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Issue Date *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _issueDateController,
                            readOnly: true,
                            onTap: _isUploading ? null : _pickIssueDate,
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
                                return 'Issue date is required';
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
                            'Expiry Date',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _expiryDateController,
                            readOnly: true,
                            onTap: _isUploading ? null : _pickExpiryDate,
                            decoration: InputDecoration(
                              hintText: 'Optional (YYYY-MM-DD)',
                              prefixIcon: const Icon(
                                Icons.event_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              suffixIcon: _expiryDate != null
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear,
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
                                      tooltip: 'Clear expiry date',
                                      onPressed: _isUploading
                                          ? null
                                          : _clearExpiryDate,
                                    )
                                  : null,
                            ),
                            validator: (_) {
                              if (_expiryDate != null &&
                                  _expiryDate!.isBefore(_issueDate)) {
                                return 'Must be on or after issue date';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _handleSubmit,
          icon: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.cloud_upload_outlined, size: 18),
          label: Text(
            _isUploading
                ? 'Uploading...'
                : (_isReplacingSelectedType
                      ? 'Replace Document'
                      : 'Upload Document'),
          ),
        ),
      ],
    );
  }
}
