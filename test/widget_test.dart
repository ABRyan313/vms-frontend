import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/repositories/auth_repository.dart';
import 'package:vms_frontend/main.dart';
import 'package:vms_frontend/models/dashboard_summary_model.dart';
import 'package:vms_frontend/models/driver_model.dart';
import 'package:vms_frontend/models/vehicle_document_model.dart';
import 'package:vms_frontend/models/vehicle_maintenance_model.dart';
import 'package:vms_frontend/models/vehicle_model.dart';
import 'package:vms_frontend/routes/app_routes.dart';
import 'package:vms_frontend/widgets/full_width_table.dart';

void main() {
  setUp(() {
    AuthRepository().logout();
  });

  group('Authentication UI & Route Guard', () {
    testWidgets('renders LoginScreen initially with Register link', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Register here'), findsOneWidget);
    });

    testWidgets('validates login fields before submission', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('navigates between LoginScreen and RegisterScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Register here'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ElevatedButton, 'Register'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Login here'), findsOneWidget);

      final loginHereFinder = find.text('Login here');
      await tester.ensureVisible(loginHereFinder);
      await tester.tap(loginHereFinder);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
    });

    testWidgets('validates RegisterScreen fields', (WidgetTester tester) async {
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Register here'));
      await tester.pumpAndSettle();

      final registerBtn = find.widgetWithText(ElevatedButton, 'Register');
      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pump();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
      expect(find.text('Please confirm your password'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@vms.corp');
      await tester.enterText(fields.at(1), '12345');
      await tester.enterText(fields.at(2), '123456');

      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pump();

      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('redirects unauthenticated protected routes to LoginScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const VmsApp());
      await tester.pumpAndSettle();

      for (final route in [
        AppRoutes.dashboard,
        AppRoutes.vehicles,
        AppRoutes.drivers,
      ]) {
        AppRoutes.navigatorKey.currentState!.pushNamed(route);
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
      }
    });
  });

  group('FullWidthTable Layout', () {
    testWidgets('expands table to full container width on desktop', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FullWidthTable(
              minWidth: 760,
              columns: const [
                FullWidthTableColumn(
                  label: 'VEHICLE NUMBER',
                  width: FlexColumnWidth(2),
                ),
                FullWidthTableColumn(label: 'BRAND', width: FlexColumnWidth(2)),
                FullWidthTableColumn(
                  label: 'ACTION',
                  width: FixedColumnWidth(160),
                  alignment: Alignment.centerRight,
                ),
              ],
              rows: const [
                [Text('SG-1042-TK'), Text('Volvo'), Icon(Icons.edit_outlined)],
              ],
            ),
          ),
        ),
      );

      final tableSize = tester.getSize(find.byType(Table));
      expect(tableSize.width, 1200);
    });

    testWidgets('renders without overflow on narrow mobile viewport', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: FullWidthTable(
                minWidth: 760,
                columns: const [
                  FullWidthTableColumn(
                    label: 'VEHICLE NUMBER',
                    width: FlexColumnWidth(2),
                  ),
                  FullWidthTableColumn(
                    label: 'BRAND',
                    width: FlexColumnWidth(2),
                  ),
                  FullWidthTableColumn(
                    label: 'ACTION',
                    width: FixedColumnWidth(160),
                  ),
                ],
                rows: const [
                  [
                    Text('SG-1042-TK'),
                    Text('Volvo'),
                    Icon(Icons.edit_outlined),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

      final tableSize = tester.getSize(find.byType(Table));
      expect(tableSize.width, 760);
      expect(tester.takeException(), isNull);
    });
  });

  group('Backend DTO Alignment Models', () {
    test('parses DashboardSummary from backend JSON', () {
      final summary = DashboardSummary.fromJson({
        'vehicles': {
          'total': 12,
          'active': 8,
          'underMaintenance': 3,
          'inactive': 1,
        },
        'documents': {
          'total': 20,
          'valid': 14,
          'expiringSoon': 3,
          'expired': 2,
          'unknown': 1,
        },
        'maintenance': {
          'totalRecords': 45,
          'totalCost': 12500.75,
          'currentMonthRecords': 4,
          'currentMonthCost': 950.5,
        },
      });

      expect(summary.vehicles.total, 12);
      expect(summary.vehicles.underMaintenance, 3);
      expect(summary.vehicles.inactive, 1);
      expect(summary.documents.expiringSoon, 3);
      expect(summary.maintenance.totalCost, 12500.75);
      expect(summary.maintenance.currentMonthRecords, 4);
    });

    test(
      'parses and serializes Vehicle, Driver, Document, and Maintenance',
      () {
        final vehicle = Vehicle.fromApiJson({
          'id': 7,
          'vehicleNumber': 'SG-700',
          'brand': 'Scania',
          'model': 'R500',
          'status': 'MAINTENANCE',
        });
        expect(vehicle.status, VehicleStatus.maintenance);
        expect(vehicle.toRequestJson()['status'], 'MAINTENANCE');

        final driver = Driver.fromApiJson({
          'id': 3,
          'name': 'Lars Nielsen',
          'phone': '+45123456',
          'email': null,
          'licenseNumber': 'DL-101',
          'licenseExpiryDate': '2028-01-15',
          'address': '',
          'status': 'INACTIVE',
        });
        expect(driver.status, DriverStatus.inactive);
        expect(driver.toRequestJson()['email'], isNull);
        expect(driver.toRequestJson()['address'], isNull);

        final doc = VehicleDocument.fromApiJson({
          'id': 9,
          'vehicleId': 7,
          'documentType': 'FITNESS_CERTIFICATE',
          'originalFilename': 'fitness.pdf',
          'contentType': 'application/pdf',
          'fileSize': 2048,
          'issueDate': '2026-01-01',
          'expiryDate': '2026-12-20',
          'status': 'EXPIRING_SOON',
          'daysUntilExpiry': 14,
        });
        expect(doc.documentType, DocumentType.fitnessCertificate);
        expect(doc.status, DocumentStatus.expiringSoon);
        expect(doc.daysUntilExpiry, 14);

        final maint = VehicleMaintenance.fromApiJson({
          'id': 15,
          'vehicleId': 7,
          'serviceDate': '2026-11-30',
          'maintenanceType': 'OIL_CHANGE',
          'cost': 199.95,
          'workshopVendor': 'Nordic Garage',
          'notes': 'Full synthetic',
        });
        expect(maint.maintenanceType, MaintenanceType.oilChange);
        expect(maint.toRequestJson()['maintenanceType'], 'OIL_CHANGE');
        expect(maint.toRequestJson()['cost'], 199.95);
      },
    );
  });
}
