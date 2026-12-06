import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Column definition for [FullWidthTable].
class FullWidthTableColumn {
  final String label;
  final TableColumnWidth width;
  final Alignment alignment;

  const FullWidthTableColumn({
    required this.label,
    required this.width,
    this.alignment = Alignment.centerLeft,
  });
}

/// Corporate-styled responsive table that always expands to fill 100% of its
/// parent container's width while falling back to horizontal scrolling below
/// [minWidth].
class FullWidthTable extends StatelessWidget {
  final List<FullWidthTableColumn> columns;
  final List<List<Widget>> rows;
  final double minWidth;
  final double headingRowHeight;
  final double dataRowHeight;
  final double horizontalMargin;

  const FullWidthTable({
    super.key,
    required this.columns,
    required this.rows,
    this.minWidth = 760,
    this.headingRowHeight = 44,
    this.dataRowHeight = 62,
    this.horizontalMargin = 20,
  });

  @override
  Widget build(BuildContext context) {
    final columnWidths = <int, TableColumnWidth>{
      for (var i = 0; i < columns.length; i++) i: columns[i].width,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? math.max(minWidth, constraints.maxWidth)
            : minWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: effectiveWidth,
            child: Table(
              columnWidths: columnWidths,
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: const TableBorder(
                horizontalInside: BorderSide(
                  color: AppColors.borderLight,
                  width: 1,
                ),
              ),
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                  ),
                  children: [
                    for (var i = 0; i < columns.length; i++)
                      Container(
                        height: headingRowHeight,
                        padding: _cellPadding(i, columns.length),
                        alignment: columns[i].alignment,
                        child: Text(
                          columns[i].label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                for (final row in rows)
                  TableRow(
                    children: [
                      for (var i = 0; i < columns.length; i++)
                        Container(
                          constraints: BoxConstraints(minHeight: dataRowHeight),
                          padding: _cellPadding(
                            i,
                            columns.length,
                            isData: true,
                          ),
                          alignment: columns[i].alignment,
                          child: i < row.length
                              ? row[i]
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  EdgeInsets _cellPadding(int index, int count, {bool isData = false}) {
    final left = index == 0 ? horizontalMargin : 12.0;
    final right = index == count - 1 ? horizontalMargin : 12.0;
    final vertical = isData ? 10.0 : 0.0;
    return EdgeInsets.fromLTRB(left, vertical, right, vertical);
  }
}
