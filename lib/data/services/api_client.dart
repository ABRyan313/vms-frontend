import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient._();

  static String? accessToken;

  /// Optional callback invoked when a protected endpoint returns HTTP 401.
  static VoidCallback? onUnauthorized;

  static final Dio dio =
      Dio(
          BaseOptions(
            baseUrl: 'http://localhost:8080/api',
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        )
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              final token = accessToken;

              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }

              handler.next(options);
            },
            onError: (error, handler) {
              final status = error.response?.statusCode;
              final path = error.requestOptions.path;
              final isAuthEndpoint =
                  path.startsWith('/auth/login') ||
                  path.startsWith('/auth/register');

              if (status == 401 && !isAuthEndpoint) {
                onUnauthorized?.call();
              }

              handler.next(error);
            },
          ),
        );

  /// Extracts a clean, user-friendly error message from Dio and Spring Boot
  /// RFC 9457 `ProblemDetail` responses without exposing raw stack traces.
  static String extractErrorMessage(
    DioException e, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Request timed out. Please check your connection and try again.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return 'Unable to reach the server. Please verify the backend is running.';
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == 401) {
      final data = e.response?.data;
      if (data is Map) {
        final detail = data['detail'] ?? data['message'];
        if (detail != null && detail.toString().trim().isNotEmpty) {
          return detail.toString();
        }
      }
      return 'Invalid credentials or expired session. Please sign in again.';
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
    }

    if (statusCode != null && statusCode >= 500) {
      return 'A server error occurred. Please try again later.';
    }

    return fallback;
  }
}
