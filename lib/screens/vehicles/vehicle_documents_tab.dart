import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../data/repositories/vehicle_document_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_document_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import 'upload_document_dialog.dart';

/// Tab view inside `VehicleDetailDialog` for listing, uploading, replacing,
/// downloading, and deleting a vehicle's documents.
class VehicleDocumentsTab extends StatefulWidget {
  final Vehicle vehicle;

  const VehicleDocumentsTab({
    super.key,
    required this.vehicle,
  });

  @override
  State<VehicleDocumentsTab> createState() => _VehicleDocumentsTabState();
}

class _VehicleDocumentsTabState extends State<VehicleDocumentsTab> {
  List<VehicleDocument> _documents = [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _busyDocumentIds = {};

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    if (widget.vehicle.id.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final docs =
          await VehicleDocumentRepository().getDocuments(widget.vehicle.id);
      if (mounted) {
        setState(() => _documents = docs);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.extractErrorMessage(
            e,
            fallback: 'Failed to load vehicle documents.',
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

  Future<void> _openUploadDialog({VehicleDocument? replaceDoc}) async {
    final existingTypes = _documents.map((d) => d.documentType).toSet();
    final saved = await UploadDocumentDialog.show(
      context,
      vehicleId: widget.vehicle.id,
      vehicleNumber: widget.vehicle.vehicleNumber,
      existingTypes: existingTypes,
      documentToReplace: replaceDoc,
    );

    if (saved == null || !mounted) return;

    await _loadDocuments();
    if (!mounted) return;

    _showSnackBar(
      replaceDoc != null
          ? '${saved.documentType.label} document replaced.'
          : '${saved.documentType.label} document uploaded.',
      isError: false,
    );
  }

  Future<void> _handleDownload(VehicleDocument doc) async {
    setState(() => _busyDocumentIds.add(doc.id));
    try {
      await VehicleDocumentRepository().downloadDocument(doc);
      if (!mounted) return;
      _showSnackBar('Downloading ${doc.originalFilename}...', isError: false);
    } on DioException catch (e) {
      if (!mounted) return;
      _showSnackBar(
        ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to download document.',
        ),
        isError: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(e.toString(), isError: true);
    } finally {
      if (mounted) {
        setState(() => _busyDocumentIds.remove(doc.id));
      }
    }
  }

  Future<void> _handleDelete(VehicleDocument doc) async {
    final confirm = await ConfirmDialog.show(
      context,
      title: 'Delete Document',
      message:
          'Are you sure you want to delete the ${doc.documentType.label} document ("${doc.originalFilename}")? This action cannot be undone.',
      confirmLabel: 'Delete Document',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    setState(() => _busyDocumentIds.add(doc.id));
    try {
      await VehicleDocumentRepository().deleteDocument(
        widget.vehicle.id,
        doc.id,
      );
      if (!mounted) return;
      setState(() {
        _documents.removeWhere((d) => d.id == doc.id);
      });
      _showSnackBar(
        '${doc.documentType.label} document deleted.',
        isError: false,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      _showSnackBar(
        ApiClient.extractErrorMessage(
          e,
          fallback: 'Failed to delete document.',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyDocumentIds.remove(doc.id));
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top action bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vehicle Documents',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'One active document per type. Uploading an existing type replaces it.',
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
              onPressed: _isLoading ? null : () => _openUploadDialog(),
              icon: const Icon(Icons.upload_file_outlined, size: 17),
              label: const Text('Upload Document'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (_documents.isNotEmpty) ...[
          _buildStatusSummaryStrip(),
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
                            onPressed: _loadDocuments,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _documents.isEmpty
                      ? SingleChildScrollView(
                          child: EmptyStateWidget(
                            icon: Icons.folder_open_outlined,
                            title: 'No Documents Uploaded',
                            description:
                                'Upload registration, tax token, insurance, or fitness certificates to track expiry dates.',
                            actionLabel: 'Upload First Document',
                            onAction: () => _openUploadDialog(),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _documents.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _buildDocumentCard(_documents[index]),
                        ),
        ),
      ],
    );
  }

  Widget _buildStatusSummaryStrip() {
    int countByStatus(DocumentStatus status) =>
        _documents.where((d) => d.status == status).length;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StatusBadge.document(
          status: DocumentStatus.valid,
          labelOverride: '${countByStatus(DocumentStatus.valid)} Valid',
          compact: true,
        ),
        StatusBadge.document(
          status: DocumentStatus.expiringSoon,
          labelOverride:
              '${countByStatus(DocumentStatus.expiringSoon)} Expiring Soon',
          compact: true,
        ),
        StatusBadge.document(
          status: DocumentStatus.expired,
          labelOverride: '${countByStatus(DocumentStatus.expired)} Expired',
          compact: true,
        ),
        StatusBadge.document(
          status: DocumentStatus.unknown,
          labelOverride: '${countByStatus(DocumentStatus.unknown)} No Expiry',
          compact: true,
        ),
      ],
    );
  }

  Widget _buildDocumentCard(VehicleDocument doc) {
    final isBusy = _busyDocumentIds.contains(doc.id);

    Color countdownColor;
    switch (doc.status) {
      case DocumentStatus.valid:
        countdownColor = AppColors.statusActive;
        break;
      case DocumentStatus.expiringSoon:
        countdownColor = AppColors.statusMaintenance;
        break;
      case DocumentStatus.expired:
        countdownColor = AppColors.statusOutOfService;
        break;
      case DocumentStatus.unknown:
        countdownColor = AppColors.textSecondary;
        break;
    }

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
                child: Icon(
                  doc.isPdf
                      ? Icons.picture_as_pdf_outlined
                      : Icons.image_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          doc.documentType.label,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        StatusBadge.document(status: doc.status, compact: true),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${doc.originalFilename}  •  ${doc.formattedFileSize}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isBusy)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.download_outlined, size: 19),
                      tooltip: 'Download',
                      color: AppColors.textSecondary,
                      onPressed: () => _handleDownload(doc),
                    ),
                    IconButton(
                      icon: const Icon(Icons.upload_file_outlined, size: 19),
                      tooltip: 'Replace Document',
                      color: AppColors.primary,
                      onPressed: () => _openUploadDialog(replaceDoc: doc),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 19),
                      tooltip: 'Delete',
                      color: AppColors.statusOutOfService,
                      onPressed: () => _handleDelete(doc),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Wrap(
            spacing: 20,
            runSpacing: 6,
            children: [
              _buildDateMeta('Issued', doc.formattedIssueDate),
              _buildDateMeta('Expires', doc.formattedExpiryDate),
              Text(
                doc.expiryCountdownLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: countdownColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateMeta(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
