import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/api_client.dart';
import 'routes/app_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VmsApp());
}

/// Root widget of the Vehicle Management System Web Frontend.
class VmsApp extends StatefulWidget {
  const VmsApp({super.key});

  @override
  State<VmsApp> createState() => _VmsAppState();
}

class _VmsAppState extends State<VmsApp> {
  @override
  void initState() {
    super.initState();
    ApiClient.onUnauthorized = _handleUnauthorizedSession;
  }

  @override
  void dispose() {
    if (ApiClient.onUnauthorized == _handleUnauthorizedSession) {
      ApiClient.onUnauthorized = null;
    }
    super.dispose();
  }

  void _handleUnauthorizedSession() {
    if (!AuthRepository().isAuthenticated) return;

    AuthRepository().logout();
    final nav = AppRoutes.navigatorKey.currentState;
    if (nav == null) return;

    nav.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    final context = AppRoutes.navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your session has expired. Please sign in again.'),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: AppRoutes.navigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      initialRoute: AppRoutes.login,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
