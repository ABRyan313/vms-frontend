import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/repositories/vehicle_repository.dart';
import '../../data/services/api_client.dart';
import '../../models/vehicle_model.dart';
import '../../routes/app_routes.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/full_width_table.dart';
import '../../widgets/search_bar_widget.dart';
import '../../widgets/status_badge.dart';
import 'vehicle_detail_dialog.dart';
import 'vehicle_form_screen.dart';

enum _VehicleSearchField {
  vehicleNumber('Vehicle Number', 'Search by vehicle number...'),
  brand('Brand', 'Search by brand...'),
  model('Model', 'Search by model...');

  final String label;
  final String hint;

  const _VehicleSearchField(this.label, this.hint);
}

class _VehicleSortOption {
  final String value;
  final String label;

  const _VehicleSortOption(this.value, this.label);
}

/// Vehicle Management List Screen.
/// Columns: Vehicle Number | Brand | Model | Status | Action.
/// Uses server-side pagination, sorting, and filtering via `VehicleRepository`.
class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final TextEditingController _searchController = TextEditingController();
  _VehicleSearchField _searchField = _VehicleSearchField.vehicleNumber;
  VehicleStatus? _statusFilter;
  String _selectedSort = 'id,desc';

  int _currentPage = 1;
  static const int _rowsPerPage = 10;

  static const List<_VehicleSortOption> _sortOptions = [
    _VehicleSortOption('id,desc', 'Newest First'),
    _VehicleSortOption('id,asc', 'Oldest First'),
    _VehicleSortOption('vehicleNumber,asc', 'Vehicle Number (A–Z)'),
    _VehicleSortOption('vehicleNumber,desc', 'Vehicle Number (Z–A)'),
    _VehicleSortOption('brand,asc', 'Brand (A–Z)'),
    _VehicleSortOption('status,asc', 'Status'),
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

    await VehicleRepository().fetchVehicles(
      page: page - 1,
      size: _rowsPerPage,
      vehicleNumber: _searchField == _VehicleSearchField.vehicleNumber
          ? query
          : null,
      brand: _searchField == _VehicleSearchField.brand ? query : null,
      model: _searchField == _VehicleSearchField.model ? query : null,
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

  void _handleEdit(Vehicle vehicle) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VehicleFormScreen(vehicleToEdit: vehicle),
      ),
    );
  }

  Future<void> _handleDelete(Vehicle vehicle) async {
    final confirm = await ConfirmDialog.show(
      context,
      title: 'Delete Vehicle',
      message:
          'Are you sure you want to remove "${vehicle.displayName}" (${vehicle.plateNumber}) from the fleet? This action cannot be undone.',
      confirmLabel: 'Delete Vehicle',
      isDestructive: true,
    );

    if (confirm != true || !mounted) return;

    try {
      await VehicleRepository().deleteVehicle(vehicle.id);

      if (!mounted) return;

      setState(() {
        _currentPage = VehicleRepository().currentPage + 1;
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
              Expanded(
                child: Text(
                  'Vehicle "${vehicle.displayName}" (${vehicle.plateNumber}) removed.',
                ),
              ),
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
        fallback: 'Failed to delete vehicle. Please try again.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Delete vehicle error: $e');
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
    final vehicleRepo = VehicleRepository();
    final isDesktop = Responsive.isDesktop(context);

    return ListenableBuilder(
      listenable: vehicleRepo,
      builder: (context, _) {
        final pageItems = vehicleRepo.vehicles;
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

        final totalItems = vehicleRepo.totalElements;
        final totalPages = vehicleRepo.totalPages.clamp(1, 9999);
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
                            SizedBox(width: 210, child: _buildSortDropdown()),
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
                                ? '0 Vehicles'
                                : 'Showing ${startIndex + 1}–$endIndex of $totalItems Vehicles',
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

                    if (vehicleRepo.isLoading)
                      const Padding(
                        padding: EdgeInsets.all(48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (vehicleRepo.error != null)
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
                              vehicleRepo.error!,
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
                            : Icons.directions_car_outlined,
                        title: hasActiveFilters
                            ? 'No Matching Vehicles Found'
                            : 'No Vehicles in Fleet',
                        description: hasActiveFilters
                            ? 'No vehicles match your search or filter criteria. Try resetting the filters.'
                            : 'Your fleet inventory is currently empty. Add your first vehicle to get started.',
                        activeFilters: hasActiveFilters
                            ? activeFilterTags
                            : null,
                        actionLabel: hasActiveFilters
                            ? 'Reset Filters'
                            : 'New Vehicle',
                        onAction: hasActiveFilters
                            ? _clearFilters
                            : () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.vehicleRegister),
                        secondaryActionLabel: hasActiveFilters
                            ? 'New Vehicle'
                            : null,
                        onSecondaryAction: hasActiveFilters
                            ? () =>
                                  Navigator.of(context)
                                      .pushNamed(AppRoutes.vehicleRegister)
                            : null,
                      )
                    else
                      FullWidthTable(
                        minWidth: 780,
                        columns: const [
                          FullWidthTableColumn(
                            label: 'VEHICLE NUMBER',
                            width: FlexColumnWidth(2.1),
                          ),
                          FullWidthTableColumn(
                            label: 'BRAND',
                            width: FlexColumnWidth(1.8),
                          ),
                          FullWidthTableColumn(
                            label: 'MODEL',
                            width: FlexColumnWidth(2.5),
                          ),
                          FullWidthTableColumn(
                            label: 'STATUS',
                            width: FlexColumnWidth(1.7),
                          ),
                          FullWidthTableColumn(
                            label: 'ACTION',
                            width: FixedColumnWidth(224),
                            alignment: Alignment.centerRight,
                          ),
                        ],
                        rows: pageItems.map((vehicle) {
                          return [
                            InkWell(
                              onTap: () =>
                                  VehicleDetailDialog.show(context, vehicle),
                              borderRadius: BorderRadius.circular(6),
                              child: _buildPlateTag(vehicle.plateNumber),
                            ),
                            Text(
                              vehicle.make,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              vehicle.model,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            StatusBadge(status: vehicle.status),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'View Details',
                                  color: AppColors.textSecondary,
                                  onPressed: () => VehicleDetailDialog.show(
                                    context,
                                    vehicle,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.folder_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'Documents',
                                  color: AppColors.textSecondary,
                                  onPressed: () => VehicleDetailDialog.show(
                                    context,
                                    vehicle,
                                    initialTabIndex: 1,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.build_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'Maintenance',
                                  color: AppColors.textSecondary,
                                  onPressed: () => VehicleDetailDialog.show(
                                    context,
                                    vehicle,
                                    initialTabIndex: 2,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  tooltip: 'Edit',
                                  color: AppColors.primary,
                                  onPressed: () => _handleEdit(vehicle),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  tooltip: 'Delete',
                                  color: AppColors.statusOutOfService,
                                  onPressed: () => _handleDelete(vehicle),
                                ),
                              ],
                            ),
                          ];
                        }).toList(),
                      ),

                    if (!vehicleRepo.isLoading &&
                        vehicleRepo.error == null &&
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

  Widget _buildPlateTag(String plateNumber) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderMedium, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            plateNumber,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 0.6,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Vehicle List',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        ElevatedButton.icon(
          onPressed: () =>
              Navigator.of(context).pushNamed(AppRoutes.vehicleRegister),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New Vehicle'),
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
            label: VehicleStatus.active.label,
            isSelected: _statusFilter == VehicleStatus.active,
            activeColor: AppColors.statusActive,
            onTap: () {
              setState(() => _statusFilter = VehicleStatus.active);
              _loadPage(1);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: VehicleStatus.maintenance.label,
            isSelected: _statusFilter == VehicleStatus.maintenance,
            activeColor: AppColors.statusMaintenance,
            onTap: () {
              setState(() => _statusFilter = VehicleStatus.maintenance);
              _loadPage(1);
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: VehicleStatus.inactive.label,
            isSelected: _statusFilter == VehicleStatus.inactive,
            activeColor: AppColors.statusReserved,
            onTap: () {
              setState(() => _statusFilter = VehicleStatus.inactive);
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
      child: DropdownButtonFormField<_VehicleSearchField>(
        initialValue: _searchField,
        decoration: const InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 12),
        ),
        items: _VehicleSearchField.values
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
