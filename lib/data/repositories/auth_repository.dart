import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/user_model.dart';
import '../services/api_client.dart';
import 'dashboard_repository.dart';
import 'driver_repository.dart';
import 'vehicle_repository.dart';

/// Manages authentication state using the Spring Boot `/api/auth` endpoints.
class AuthRepository extends ChangeNotifier {
  static final AuthRepository _instance = AuthRepository._internal();

  factory AuthRepository() => _instance;

  AuthRepository._internal();

  UserModel? _currentUser;
  String? _token;
  int? _expiresAt;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  int? get expiresAt => _expiresAt;
  String? get errorMessage => _errorMessage;

  bool get isTokenExpired {
    if (_expiresAt == null) return false;
    return DateTime.now().millisecondsSinceEpoch >= _expiresAt!;
  }

  bool get isAuthenticated =>
      _currentUser != null && _token != null && !isTokenExpired;

  /// Authenticates a user using `POST /api/auth/login`.
  Future<bool> login(String email, String password) async {
    _errorMessage = null;

    try {
      final response = await ApiClient.dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );

      final data = response.data as Map<String, dynamic>;

      final token = data['token'] as String?;
      final authenticatedEmail = data['email'] as String?;
      final expiresAt = (data['expiresAt'] as num?)?.toInt();

      if (token == null || token.isEmpty || authenticatedEmail == null) {
        _errorMessage = 'Received an invalid authentication response.';
        return false;
      }

      _token = token;
      _expiresAt = expiresAt;
      ApiClient.accessToken = token;

      final name = authenticatedEmail.split('@').first;
      final initials = name.isNotEmpty
          ? name.substring(0, 1).toUpperCase()
          : 'U';

      _currentUser = UserModel(
        id: authenticatedEmail,
        name: name,
        email: authenticatedEmail,
        role: 'Fleet Operator',
        avatarInitials: initials,
      );

      notifyListeners();
      return true;
    } on DioException catch (e) {
      _errorMessage = ApiClient.extractErrorMessage(
        e,
        fallback: 'Invalid email or password. Please try again.',
      );
      return false;
    } catch (e) {
      debugPrint('Login error: $e');
      _errorMessage = 'Unable to sign in right now. Please try again.';
      return false;
    }
  }

  /// Registers a new user account using `POST /api/auth/register`.
  /// Does not automatically log in because the backend returns HTTP 201 with no JWT.
  Future<bool> register(String email, String password) async {
    _errorMessage = null;

    try {
      await ApiClient.dio.post(
        '/auth/register',
        data: {'email': email.trim(), 'password': password},
      );
      return true;
    } on DioException catch (e) {
      _errorMessage = ApiClient.extractErrorMessage(
        e,
        fallback:
            'Registration failed. Please check your details and try again.',
      );
      return false;
    } catch (e) {
      debugPrint('Registration error: $e');
      _errorMessage = 'Unable to complete registration. Please try again.';
      return false;
    }
  }

  /// Logs out the user and clears cached repository state.
  void logout() {
    _currentUser = null;
    _token = null;
    _expiresAt = null;
    _errorMessage = null;
    ApiClient.accessToken = null;
    DashboardRepository().clear();
    VehicleRepository().clear();
    DriverRepository().clear();

    notifyListeners();
  }
}
