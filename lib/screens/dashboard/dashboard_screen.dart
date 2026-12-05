import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/repositories/vehicle_repository.dart';
import '../../models/dashboard_summary_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/metric_card.dart';
import '../../widgets/status_badge.dart';
import '../vehicles/vehicle_detail_dialog.dart';

/// Admin Dashboard Screen showing backend-aggregated fleet health KPIs,
/// document compliance, maintenance expenditure, and recent vehicle records.
class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToVehicles;

  const DashboardScreen({
    super.key,
    required this.onNavigateToVehicles,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadDashboard();
    });
  }

  Future<void> _loadDashboard() async {
    final dashboardRepo = DashboardRepository();
    final vehicleRepo = VehicleRepository();

    await Future.wait([
      dashboardRepo.fetchSummary(),
      if (vehicleRepo.vehicles.isEmpty && !vehicleRepo.isLoading)
        vehicleRepo.fetchVehicles(page: 0, size: 10),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final dashboardRepo = DashboardRepository();
    final vehicleRepo = VehicleRepository();

    return ListenableBuilder(
      listenable: Listenable.merge([dashboardRepo, vehicleRepo]),
      builder: (context, _) {
        final summary = dashboardRepo.summary;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, dashboardRepo.isLoading),
              const SizedBox(height: 24),

              if (dashboardRepo.isLoading && summary == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(56),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (dashboardRepo.error != null && summary == null)
                _buildErrorCard(dashboardRepo.error!)
              else if (summary != null) ...[
                if (dashboardRepo.isLoading) ...[
                  const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 16),
                ],
                if (dashboardRepo.error != null) ...[
                  _buildInlineErrorBanner(dashboardRepo.error!),
                  const SizedBox(height: 16),
                ],

                // Vehicle KPI Cards Grid
                _buildKpiGrid(context, summary.vehicles),
                const SizedBox(height: 24),

                // Document Compliance & Maintenance Expenditure
                _buildOperationsRow(context, summary),
                const SizedBox(height: 24),

                // Recent Fleet Overview Section
                _buildRecentVehiclesCard(context, vehicleRepo),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isLoading) {
    final isMobile = Responsive.isMobile(context);

    final titleColumn = const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fleet Dashboard',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Monitor fleet status, document compliance, and maintenance expenditure.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: isLoading ? null : _loadDashboard,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            await Navigator.of(context).pushNamed(AppRoutes.vehicleRegister);
            if (mounted) {
              DashboardRepository().fetchSummary();
            }
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Register Vehicle'),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleColumn,
          const SizedBox(height: 14),
          actions,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleColumn),
        const SizedBox(width: 16),
        actions,
      ],
    );
  }

  Widget _buildErrorCard(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 40,
                color: AppColors.statusOutOfService,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to Load Dashboard Summary',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadDashboard,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInlineErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.statusOutOfServiceBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.statusOutOfServiceBorder),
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
              message,
              style: const TextStyle(
                color: AppColors.statusOutOfService,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadDashboard,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, VehicleStatistics stats) {
    final isDesktop = Responsive.isDesktop(context);
    final isTablet = Responsive.isTablet(context);

    final cards = [
      MetricCard(
        title: 'TOTAL FLEET',
        value: stats.total.toString(),
        icon: Icons.directions_car,
        iconColor: AppColors.primary,
        iconBgColor: AppColors.primaryLight,
        subtitle: 'All registered units',
        onTap: widget.onNavigateToVehicles,
      ),
      MetricCard(
        title: 'ACTIVE ON ROAD',
        value: stats.active.toString(),
        icon: Icons.check_circle_outline,
        iconColor: AppColors.statusActive,
        iconBgColor: AppColors.statusActiveBg,
        subtitle: '${stats.total} units total',
        onTap: widget.onNavigateToVehicles,
      ),
      MetricCard(
        title: 'UNDER MAINTENANCE',
        value: stats.underMaintenance.toString(),
        icon: Icons.build_outlined,
        iconColor: AppColors.statusMaintenance,
        iconBgColor: AppColors.statusMaintenanceBg,
        subtitle: 'Currently in service',
        onTap: widget.onNavigateToVehicles,
      ),
      MetricCard(
        title: 'INACTIVE',
        value: stats.inactive.toString(),
        icon: Icons.pause_circle_outline,
        iconColor: AppColors.statusReserved,
        iconBgColor: AppColors.statusReservedBg,
        subtitle: 'Inactive or idle units',
        onTap: widget.onNavigateToVehicles,
      ),
    ];

    if (isDesktop) {
      return Row(
        children: cards
            .map(
              (c) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: c,
                ),
              ),
            )
            .toList(),
      );
    } else if (isTablet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    } else {
      return Column(
        children: cards
            .map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: c,
              ),
            )
            .toList(),
      );
    }
  }

  Widget _buildOperationsRow(BuildContext context, DashboardSummary summary) {
    final docCard = _buildDocumentComplianceCard(summary.documents);
    final maintCard = _buildMaintenanceCard(summary.maintenance);

    if (Responsive.isDesktop(context)) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: docCard),
          const SizedBox(width: 16),
          Expanded(child: maintCard),
        ],
      );
    }

    return Column(
      children: [
        docCard,
        const SizedBox(height: 16),
        maintCard,
      ],
    );
  }

  Widget _buildDocumentComplianceCard(DocumentStatistics docs) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Document Compliance',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Expiry status across all uploaded vehicle documents',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryContainer),
                  ),
                  child: Text(
                    '${docs.total} Total',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    label: 'Valid',
                    value: docs.valid.toString(),
                    accentColor: AppColors.statusActive,
                    bgColor: AppColors.statusActiveBg,
                    borderColor: AppColors.statusActiveBorder,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatBox(
                    label: 'Expiring Soon',
                    value: docs.expiringSoon.toString(),
                    accentColor: AppColors.statusMaintenance,
                    bgColor: AppColors.statusMaintenanceBg,
                    borderColor: AppColors.statusMaintenanceBorder,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    label: 'Expired',
                    value: docs.expired.toString(),
                    accentColor: AppColors.statusOutOfService,
                    bgColor: AppColors.statusOutOfServiceBg,
                    borderColor: AppColors.statusOutOfServiceBorder,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatBox(
                    label: 'No Expiry Date',
                    value: docs.unknown.toString(),
                    accentColor: AppColors.statusReserved,
                    bgColor: AppColors.statusReservedBg,
                    borderColor: AppColors.statusReservedBorder,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenanceCard(MaintenanceStatistics maint) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Maintenance Expenditure',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Service records and maintenance spending summary',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            _buildCostSummaryTile(
              title: 'Current Month',
              amount: '\$${maint.currentMonthCost.toStringAsFixed(2)}',
              subtitle:
                  '${maint.currentMonthRecords} service record${maint.currentMonthRecords == 1 ? '' : 's'} this month',
              icon: Icons.calendar_today_outlined,
            ),
            const SizedBox(height: 10),
            _buildCostSummaryTile(
              title: 'All-Time Total',
              amount: '\$${maint.totalCost.toStringAsFixed(2)}',
              subtitle:
                  '${maint.totalRecords} total service record${maint.totalRecords == 1 ? '' : 's'}',
              icon: Icons.receipt_long_outlined,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox({
    required String label,
    required String value,
    required Color accentColor,
    required Color bgColor,
    required Color borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostSummaryTile({
    required String title,
    required String amount,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentVehiclesCard(
    BuildContext context,
    VehicleRepository vehicleRepo,
  ) {
    final vehicles = vehicleRepo.vehicles.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fleet Activity Overview',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Registered fleet vehicles from backend inventory',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onNavigateToVehicles,
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('View All Vehicles'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            if (vehicleRepo.isLoading && vehicles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (vehicles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No vehicles registered yet.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 700),
                  child: DataTable(
                    headingRowHeight: 46,
                    dataRowMinHeight: 56,
                    dataRowMaxHeight: 60,
                    columns: const [
                      DataColumn(label: Text('VEHICLE NUMBER')),
                      DataColumn(label: Text('BRAND')),
                      DataColumn(label: Text('MODEL')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('ACTION')),
                    ],
                    rows: vehicles.map((v) {
                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              v.plateNumber,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              v.make,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          DataCell(Text(v.model)),
                          DataCell(StatusBadge(status: v.status, compact: true)),
                          DataCell(
                            IconButton(
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 18,
                              ),
                              tooltip: 'View Details',
                              color: AppColors.textSecondary,
                              onPressed: () {
                                VehicleDetailDialog.show(context, v);
                              },
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
