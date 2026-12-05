import 'package:dio/dio.dart';

class ApiClient {
  ApiClient._();

  static String? accessToken;

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'http://localhost:8080/api',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = accessToken;

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
      ),
    );

  /// Extracts a user-friendly error message from Spring Boot RFC 9457 ProblemDetail responses.
  static String extractErrorMessage(
    DioException e, {
    String fallback = 'An unexpected network error occurred.',
  }) {
    if (e.response?.statusCode == 401) {
      return 'Your session has expired. Please sign in again.';
    }

    final data = e.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        return errors.values.map((v) => v.toString()).join('\n');
      }

      final detail = data['detail'] ?? data['message'] ?? data['title'];
      if (detail != null && detail.toString().trim().isNotEmpty) {
        return detail.toString();
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data;
    }

    return e.message ?? fallback;
  }
}
