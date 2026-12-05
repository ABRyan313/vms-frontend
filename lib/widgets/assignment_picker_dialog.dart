import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../data/services/api_client.dart';
import 'search_bar_widget.dart';

/// Reusable searchable selection dialog for driver-vehicle assignment flows.
class AssignmentPickerDialog<T> extends StatefulWidget {
  final String title;
  final String subtitle;
  final String searchHint;
  final String? notice;
  final Future<List<T>> Function(String query) onLoadItems;
  final String Function(T item) titleBuilder;
  final String Function(T item) subtitleBuilder;
  final Widget Function(T item)? trailingBuilder;
  final IconData itemIcon;

  const AssignmentPickerDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.onLoadItems,
    required this.titleBuilder,
    required this.subtitleBuilder,
    this.trailingBuilder,
    this.notice,
    this.itemIcon = Icons.person_outline,
  });

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String searchHint,
    required Future<List<T>> Function(String query) onLoadItems,
    required String Function(T item) titleBuilder,
    required String Function(T item) subtitleBuilder,
    Widget Function(T item)? trailingBuilder,
    String? notice,
    IconData itemIcon = Icons.person_outline,
  }) {
    return showDialog<T>(
      context: context,
      builder: (_) => AssignmentPickerDialog<T>(
        title: title,
        subtitle: subtitle,
        searchHint: searchHint,
        onLoadItems: onLoadItems,
        titleBuilder: titleBuilder,
        subtitleBuilder: subtitleBuilder,
        trailingBuilder: trailingBuilder,
        notice: notice,
        itemIcon: itemIcon,
      ),
    );
  }

  @override
  State<AssignmentPickerDialog<T>> createState() =>
      _AssignmentPickerDialogState<T>();
}

class _AssignmentPickerDialogState<T> extends State<AssignmentPickerDialog<T>> {
  final TextEditingController _searchController = TextEditingController();
  List<T> _items = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await widget.onLoadItems(_searchController.text.trim());
      if (mounted) {
        setState(() => _items = results);
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.extractErrorMessage(
            e,
            fallback: 'Failed to load options.',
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      actionsPadding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.normal,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        height: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.notice != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryContainer),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.notice!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: SearchBarWidget(
                    controller: _searchController,
                    hintText: widget.searchHint,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _load(),
                    onClear: _load,
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _isLoading ? null : _load,
                  child: const Text('Search'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.statusOutOfService,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: _load,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : _items.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching records found.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      widget.itemIcon,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  title: Text(
                                    widget.titleBuilder(item),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    widget.subtitleBuilder(item),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  trailing: widget.trailingBuilder != null
                                      ? widget.trailingBuilder!(item)
                                      : const Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                  onTap: () => Navigator.of(context).pop(item),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
