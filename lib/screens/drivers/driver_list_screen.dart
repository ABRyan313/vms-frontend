import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/driver_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/driver_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/full_width_table.dart';
import '../../widgets/search_bar_widget.dart';
import '../../widgets/status_badge.dart';
import 'driver_detail_dialog.dart';
import 'driver_form_screen.dart';

enum _DriverSearchField {
  name('Driver Name', 'Search by driver name...'),
  licenseNumber('License Number', 'Search by license number...');

  final String label;
  final String hint;

  const _DriverSearchField(this.label, this.hint);
}

class _DriverSortOption {
  final String value;
  final String label;

  const _DriverSortOption(this.value, this.label);
}

/// Driver Management List Screen.
/// Uses server-side pagination, sorting, and filtering via `DriverRepository`.
class DriverListScreen extends StatefulWidget {
  const DriverListScreen({super.key});

  @override
  State<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends State<DriverListScreen> {
  final TextEditingController _searchController = TextEditingController();
  _DriverSearchField _searchField = _DriverSearchField.name;
  DriverStatus? _statusFilter;
  String _selectedSort = 'id,desc';

  int _currentPage = 1;
  static const int _rowsPerPage = 10;

  static const List<_DriverSortOption> _sortOptions = [
    _DriverSortOption('id,desc', 'Newest First'),
    _DriverSortOption('id,asc', 'Oldest First'),
    _DriverSortOption('name,asc', 'Name (A–Z)'),
    _DriverSortOption('name,desc', 'Name (Z–A)'),
    _DriverSortOption('licenseExpiryDate,asc', 'License Expiry (Soonest)'),
    _DriverSortOption('status,asc', 'Status'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadPage(1);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPage(int page) async {
    setState(() {
      _currentPage = page;
    });

    final query = _searchController.text.trim();

    await DriverRepository().fetchDrivers(
      page: page - 1,
      size: _rowsPerPage,
      name: _searchField == _DriverSearchField.name ? query : null,
      licenseNumber: _searchField == _DriverSearchField.licenseNumber
          ? query
          : null,
      status: _statusFilter,
      sort: _selectedSort,
    );
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _statusFilter = null;
      _selectedSort = 'id,desc';
      _currentPage = 1;
    });
    _loadPage(1);
  }

  void _applyFilter() {
    _loadPage(1);
  }

  void _handleEdit(Driver driver) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DriverFormScreen(driverToEdit: driver)),
    );
  }

  Future<void> _handleDelete(Driver driver) async {
    final confirm = await ConfirmDialog.show(
      context,
      title: 'Delete Driver',
      message:
          'Are you sure you want to remove "${driver.name}" (${driver.licenseNumber})? This action cannot be undone.',
      confirmLabel: 'Delete Driver',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    try {
      await DriverRepository().deleteDriver(driver.id);

      if (!mounted) return;

      setState(() {
        _currentPage = DriverRepository().currentPage + 1;
      });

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
              Expanded(child: Text('Driver "${driver.name}" removed.')),
            ],
          ),
          backgroundColor: AppColors.statusActive,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;

      final message = ApiClient.extractErrorMessage(
        e,
        fallback: 'Failed to delete driver. Please try again.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Delete driver error: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An unexpected error occurred. Please try again.'),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final driverRepo = DriverRepository();
    final isDesktop = Responsive.isDesktop(context);

    return ListenableBuilder(
      listenable: driverRepo,
      builder: (context, _) {
        final pageItems = driverRepo.drivers;
        final hasActiveFilters =
            _searchController.text.trim().isNotEmpty || _statusFilter != null;

        final activeFilterTags = <String>[];
        if (_searchController.text.trim().isNotEmpty) {
          activeFilterTags.add(
            '${_searchField.label}: "${_searchController.text.trim()}"',
          );
        }
        if (_statusFilter != null) {
          activeFilterTags.add('Status: ${_statusFilter!.label}');
        }

        final totalItems = driverRepo.totalElements;
        final totalPages = driverRepo.totalPages.clamp(1, 9999);
        final safePage = _currentPage.clamp(1, totalPages);
        final startIndex = (safePage - 1) * _rowsPerPage;
        final endIndex = startIndex + pageItems.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),

              _buildStatusTabs(),
              const SizedBox(height: 16),

              // Search, Filter & Sort Toolbar
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: isDesktop
                      ? Row(
                          children: [
                            SizedBox(
                              width: 170,
                              child: _buildSearchFieldDropdown(),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: SearchBarWidget(
                                controller: _searchController,
                                hintText: _searchField.hint,
                                onChanged: (_) => setState(() {}),
                                onSubmitted: (_) => _applyFilter(),
                                onClear: _applyFilter,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(width: 220, child: _buildSortDropdown()),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: _applyFilter,
                              icon: const Icon(Icons.filter_list, size: 16),
                              label: const Text('Filter List'),
                            ),
                            if (hasActiveFilters ||
                                _selectedSort != 'id,desc') ...[
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.clear_all, size: 16),
                                label: const Text('Reset'),
                              ),
                            ],
                          ],
                        )
                      : Column(
                          children: [
                            _buildSearchFieldDropdown(),
                            const SizedBox(height: 10),
                            SearchBarWidget(
                              controller: _searchController,
                              hintText: _searchField.hint,
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _applyFilter(),
                              onClear: _applyFilter,
                            ),
                            const SizedBox(height: 10),
                            _buildSortDropdown(),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _applyFilter,
                                  icon: const Icon(Icons.filter_list, size: 16),
                                  label: const Text('Filter List'),
                                ),
                                if (hasActiveFilters ||
                                    _selectedSort != 'id,desc') ...[
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _clearFilters,
                                    icon: const Icon(Icons.clear_all, size: 16),
                                    label: const Text('Reset'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),

              // Data Table Card
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Row(
                        children: [
                          Text(
                            totalItems == 0
                                ? '0 Drivers'
                                : 'Showing ${startIndex + 1}–$endIndex of $totalItems Drivers',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (hasActiveFilters) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                              child: const Text(
                                'Filtered',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1),

                    if (driverRepo.isLoading)
                      const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (driverRepo.error != null)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 40,
                              color: AppColors.statusOutOfService,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              driverRepo.error!,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => _loadPage(_currentPage),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (pageItems.isEmpty)
                      EmptyStateWidget(
                        icon: hasActiveFilters
                            ? Icons.search_off_outlined
                            : Icons.badge_outlined,
                        title: hasActiveFilters
                            ? 'No Matching Drivers Found'
                            : 'No Drivers Registered',
                        description: hasActiveFilters
                            ? 'No drivers match your search or filter criteria. Try resetting the filters.'
                            : 'Your driver roster is currently empty. Add your first driver to get started.',
                        activeFilters: hasActiveFilters
                            ? activeFilterTags
                            : null,
                        actionLabel: hasActiveFilters
                            ? 'Reset Filters'
                            : 'New Driver',
                        onAction: hasActiveFilters
                            ? _clearFilters
                            : () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.driverRegister),
                        secondaryActionLabel: hasActiveFilters
                            ? 'New Driver'
                            : null,
                        onSecondaryAction: hasActiveFilters
                            ? () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.driverRegister)
                            : null,
                      )
                    else
                      FullWidthTable(
                        minWidth: 860,
                        columns: const [
                          FullWidthTableColumn(
                            label: 'DRIVER NAME',
                            width: FlexColumnWidth(2.3),
                          ),
                          FullWidthTableColumn(
                            label: 'PHONE',
                            width: FlexColumnWidth(1.8),
                          ),
                          FullWidthTableColumn(
                            label: 'LICENSE NO.',
                            width: FlexColumnWidth(1.9),
                          ),
                          FullWidthTableColumn(
                            label: 'LICENSE EXPIRY',
                            width: FlexColumnWidth(1.8),
                          ),
                          FullWidthTableColumn(
                            label: 'STATUS',
                            width: FlexColumnWidth(1.4),
                          ),
                          FullWidthTableColumn(
                            label: 'ACTION',
                            width: FixedColumnWidth(156),
                            alignment: Alignment.centerRight,
                          ),
                        ],
                        rows: pageItems.map((driver) {
                          return [
                            InkWell(
                              onTap: () =>
                                  DriverDetailDialog.show(context, driver),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(
                                  driver.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            Text(driver.phone, overflow: TextOverflow.ellipsis),
                            Text(
                              driver.licenseNumber,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            _buildLicenseExpiryCell(driver),
                            StatusBadge.driver(status: driver.status),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'View Details & Assignment',
                                  color: AppColors.textSecondary,
                                  onPressed: () =>
                                      DriverDetailDialog.show(context, driver),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'Edit',
                                  color: AppColors.primary,
                                  onPressed: () => _handleEdit(driver),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  tooltip: 'Delete',
                                  color: AppColors.statusOutOfService,
                                  onPressed: () => _handleDelete(driver),
                                ),
                              ],
                            ),
                          ];
                        }).toList(),
                      ),

                    if (!driverRepo.isLoading &&
                        driverRepo.error == null &&
                        totalItems > 0) ...[
                      const Divider(height: 1),
                      _buildPagination(totalItems, totalPages, safePage),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLicenseExpiryCell(Driver driver) {
    Color textColor = AppColors.textPrimary;
    if (driver.isLicenseExpired) {
      textColor = AppColors.statusOutOfService;
    } else if (driver.isLicenseExpiringSoon) {
      textColor = AppColors.statusMaintenance;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          driver.formattedLicenseExpiry,
          style: TextStyle(
            fontSize: 13,
            fontWeight: driver.isLicenseExpired || driver.isLicenseExpiringSoon
                ? FontWeight.w700
                : FontWeight.w500,
            color: textColor,
          ),
        ),
        if (driver.isLicenseExpired) ...[
          const SizedBox(width: 6),
          const Tooltip(
            message: 'License expired',
            child: Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: AppColors.statusOutOfService,
            ),
          ),
        ] else if (driver.isLicenseExpiringSoon) ...[
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Expiring within 30 days',
            child: Icon(
              Icons.schedule,
              size: 16,
              color: AppColors.statusMaintenance,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Driver List',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        ElevatedButton.icon(
          onPressed: () =>
              Navigator.of(context).pushNamed(AppRoutes.driverRegister),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New Driver'),
        ),
      ],
    );
  }

  Widget _buildStatusTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All',
            isSelected: _statusFilter == null,
            onTap: () {
              setState(() => _statusFilter = null);
              _loadPage(1);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: DriverStatus.active.label,
            isSelected: _statusFilter == DriverStatus.active,
            activeColor: AppColors.statusActive,
            onTap: () {
              setState(() => _statusFilter = DriverStatus.active);
              _loadPage(1);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: DriverStatus.inactive.label,
            isSelected: _statusFilter == DriverStatus.inactive,
            activeColor: AppColors.statusReserved,
            onTap: () {
              setState(() => _statusFilter = DriverStatus.inactive);
              _loadPage(1);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    Color? activeColor,
    required VoidCallback onTap,
  }) {
    final effectiveColor = activeColor ?? AppColors.primary;

    return Material(
      color: isSelected ? effectiveColor.withValues(alpha: 0.12) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? effectiveColor : AppColors.borderLight,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? effectiveColor : AppColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? effectiveColor : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchFieldDropdown() {
    return SizedBox(
      height: 44,
      child: DropdownButtonFormField<_DriverSearchField>(
        initialValue: _searchField,
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 12),
        ),
        items: _DriverSearchField.values
            .map(
              (f) => DropdownMenuItem(
                value: f,
                child: Text(f.label, style: const TextStyle(fontSize: 13)),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() => _searchField = val);
            if (_searchController.text.trim().isNotEmpty) {
              _loadPage(1);
            }
          }
        },
      ),
    );
  }

  Widget _buildSortDropdown() {
    return SizedBox(
      height: 44,
      child: DropdownButtonFormField<String>(
        initialValue: _selectedSort,
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 12),
          prefixIcon: Icon(
            Icons.sort,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ),
        items: _sortOptions
            .map(
              (option) => DropdownMenuItem(
                value: option.value,
                child: Text(
                  option.label,
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() => _selectedSort = val);
            _loadPage(1);
          }
        },
      ),
    );
  }

  Widget _buildPagination(int totalItems, int totalPages, int currentPage) {
    final canPrev = currentPage > 1;
    final canNext = currentPage < totalPages;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Text(
              '$totalItems record${totalItems != 1 ? 's' : ''}  •  Page $currentPage of $totalPages',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _pageButton(
                    icon: Icons.first_page,
                    tooltip: 'First page',
                    enabled: canPrev,
                    onTap: () => _loadPage(1),
                  ),
                  _pageButton(
                    icon: Icons.chevron_left,
                    tooltip: 'Previous page',
                    enabled: canPrev,
                    onTap: () => _loadPage(currentPage - 1),
                  ),
                  ...List.generate(totalPages.clamp(0, 5), (i) {
                    int page;
                    if (totalPages <= 5) {
                      page = i + 1;
                    } else if (currentPage <= 3) {
                      page = i + 1;
                    } else if (currentPage >= totalPages - 2) {
                      page = totalPages - 4 + i;
                    } else {
                      page = currentPage - 2 + i;
                    }

                    final isActive = page == currentPage;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        onTap: () => _loadPage(page),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isActive
                                  ? AppColors.primary
                                  : AppColors.borderMedium,
                            ),
                          ),
                          child: Text(
                            '$page',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  _pageButton(
                    icon: Icons.chevron_right,
                    tooltip: 'Next page',
                    enabled: canNext,
                    onTap: () => _loadPage(currentPage + 1),
                  ),
                  _pageButton(
                    icon: Icons.last_page,
                    tooltip: 'Last page',
                    enabled: canNext,
                    onTap: () => _loadPage(totalPages),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageButton({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.borderMedium),
            color: enabled ? Colors.white : const Color(0xFFF8FAFC),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.textSecondary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
