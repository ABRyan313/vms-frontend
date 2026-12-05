import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/utils/file_downloader.dart';
import '../../models/vehicle_document_model.dart';
import '../services/api_client.dart';
import 'dashboard_repository.dart';

/// Handles vehicle document CRUD, multipart upload/replacement, and downloads.
class VehicleDocumentRepository extends ChangeNotifier {
  static final VehicleDocumentRepository _instance =
      VehicleDocumentRepository._internal();

  factory VehicleDocumentRepository() => _instance;

  VehicleDocumentRepository._internal();

  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB backend limit

  /// Retrieves all document records for [vehicleId] from `GET /api/vehicles/{vehicleId}/documents`.
  Future<List<VehicleDocument>> getDocuments(String vehicleId) async {
    final response = await ApiClient.dio.get('/vehicles/$vehicleId/documents');
    final items = response.data as List<dynamic>? ?? const [];
    return items
        .map(
          (item) => VehicleDocument.fromApiJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  /// Retrieves metadata for one document via `GET /api/vehicles/{vehicleId}/documents/{documentId}`.
  Future<VehicleDocument> getDocument(
    String vehicleId,
    String documentId,
  ) async {
    final response = await ApiClient.dio.get(
      '/vehicles/$vehicleId/documents/$documentId',
    );
    return VehicleDocument.fromApiJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Uploads a new document or replaces an existing document of [documentType].
  Future<VehicleDocument> uploadOrReplaceDocument({
    required String vehicleId,
    required DocumentType documentType,
    required Uint8List fileBytes,
    required String filename,
    required DateTime issueDate,
    DateTime? expiryDate,
  }) async {
    final mediaType = _resolveSupportedMediaType(filename);

    final formMap = <String, dynamic>{
      'file': MultipartFile.fromBytes(
        fileBytes,
        filename: filename,
        contentType: mediaType,
      ),
      'issueDate': VehicleDocument.formatIsoDate(issueDate),
    };

    if (expiryDate != null) {
      formMap['expiryDate'] = VehicleDocument.formatIsoDate(expiryDate);
    }

    final response = await ApiClient.dio.put(
      '/vehicles/$vehicleId/documents/${documentType.apiValue}',
      data: FormData.fromMap(formMap),
      options: Options(contentType: 'multipart/form-data'),
    );

    final saved = VehicleDocument.fromApiJson(
      response.data as Map<String, dynamic>,
    );
    _syncDashboardIfLoaded();
    notifyListeners();
    return saved;
  }

  /// Downloads the stored physical file via `GET .../download` and triggers save.
  Future<void> downloadDocument(VehicleDocument document) async {
    final response = await ApiClient.dio.get<List<int>>(
      '/vehicles/${document.vehicleId}/documents/${document.id}/download',
      options: Options(responseType: ResponseType.bytes),
    );

    final bytes = Uint8List.fromList(response.data ?? const []);
    await saveDownloadedFile(
      bytes: bytes,
      filename: document.originalFilename,
      contentType: document.contentType,
    );
  }

  /// Deletes a document via `DELETE /api/vehicles/{vehicleId}/documents/{documentId}`.
  Future<void> deleteDocument(String vehicleId, String documentId) async {
    await ApiClient.dio.delete('/vehicles/$vehicleId/documents/$documentId');
    _syncDashboardIfLoaded();
    notifyListeners();
  }

  static DioMediaType _resolveSupportedMediaType(String filename) {
    final lower = filename.trim().toLowerCase();
    if (lower.endsWith('.pdf')) {
      return DioMediaType('application', 'pdf');
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return DioMediaType('image', 'jpeg');
    }
    if (lower.endsWith('.png')) {
      return DioMediaType('image', 'png');
    }
    throw const FormatException('Only PDF, JPEG, and PNG files are allowed.');
  }

  void _syncDashboardIfLoaded() {
    if (DashboardRepository().summary != null) {
      DashboardRepository().fetchSummary();
    }
  }
}
