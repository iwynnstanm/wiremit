import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';

class ActivityScreen extends StatefulWidget {
  final List<ActivityItem> activities;
  final bool hideBalance;
  final VoidCallback onRefresh;
  final bool showBackButton;

  const ActivityScreen({
    super.key,
    required this.activities,
    required this.hideBalance,
    required this.onRefresh,
    this.showBackButton = false,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'all';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ActivityItem> get _filteredActivities {
    final q = _query.trim().toLowerCase();
    return widget.activities.where((item) {
      final matchesStatus =
          _selectedStatus == 'all' || item.status == _selectedStatus;
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.timestamp.toLowerCase().contains(q);
      return matchesStatus && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wmColors;
    final items = _filteredActivities;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBackButton,
        title: const Text('Activity', style: WmTypography.heading),
      ),
      body: RefreshIndicator(
        onRefresh: () async => widget.onRefresh(),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                WmSpacing.screenPadding,
                WmSpacing.sm,
                WmSpacing.screenPadding,
                WmSpacing.xs,
              ),
              sliver: SliverList.list(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search recipient or date',
                      hintStyle:
                      WmTypography.body.copyWith(color: c.textSecondary),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 22,
                        color: c.textSecondary,
                      ),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                      filled: true,
                      fillColor: c.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: WmSpacing.md,
                        vertical: WmSpacing.sm,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(WmRadius.input),
                        borderSide: BorderSide(color: c.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(WmRadius.input),
                        borderSide: BorderSide(color: c.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: WmSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const [
                          ('all', 'All'),
                          ('paid', 'Paid'),
                          ('pending', 'Pending'),
                          ('failed', 'Failed'),
                        ]) ...[
                          ChoiceChip(
                            label: Text(
                              entry.$2,
                              style: WmTypography.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: _selectedStatus == entry.$1
                                    ? (Theme.of(context).brightness ==
                                    Brightness.dark
                                    ? const Color(0xFF071A10)
                                    : Colors.white)
                                    : c.textPrimary,
                              ),
                            ),
                            selected: _selectedStatus == entry.$1,
                            selectedColor: c.primary,
                            backgroundColor: c.surface,
                            side: BorderSide(color: c.border),
                            onSelected: (_) =>
                                setState(() => _selectedStatus = entry.$1),
                          ),
                          const SizedBox(width: WmSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: WmSpacing.xs),
                  Text(
                    '${items.length} transactions',
                    style: WmTypography.caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(WmSpacing.screenPadding),
                    child: Text(
                      'No matching transactions.',
                      style: WmTypography.body.copyWith(color: c.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WmSpacing.screenPadding,
                ),
                sliver: SliverFixedExtentList(
                  itemExtent: 72,
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final item = items[index];
                      final kind = switch (item.status) {
                        'pending' => WmStatusType.pending,
                        'failed' => WmStatusType.failed,
                        'cancelled' => WmStatusType.cancelled,
                        _ => WmStatusType.paidOrActive,
                      };
                      final statusLabel = switch (item.status) {
                        'pending' => 'Pending',
                        'failed' => 'Failed',
                        'cancelled' => 'Cancelled',
                        _ => 'Paid',
                      };
                      return WmListRow(
                        title: item.title,
                        subtitle: item.timestamp,
                        leadingIcon: Icons.receipt_long_outlined,
                        onTap: () => _showReceiptSheet(context, item, statusLabel, kind),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              widget.hideBalance
                                  ? '••••'
                                  : WmFormatters.formatCurrency(
                                item.amount,
                                currency: item.currency,
                              ),
                              style: WmTypography.body.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            WmStatusChip(label: statusLabel, status: kind),
                          ],
                        ),
                      );
                    },
                    childCount: items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showReceiptSheet(
      BuildContext context,
      ActivityItem item,
      String statusLabel,
      WmStatusType kind,
      ) {
    final c = context.wmColors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(WmRadius.card)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(WmSpacing.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.title,
                      style: WmTypography.title.copyWith(color: c.textPrimary),
                    ),
                    WmStatusChip(label: statusLabel, status: kind),
                  ],
                ),
                const SizedBox(height: WmSpacing.xs),
                Text(
                  item.timestamp,
                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: WmSpacing.md),
                WmAmountDisplay(
                  formattedAmount: WmFormatters.formatCurrency(
                    item.amount,
                    currency: item.currency,
                  ),
                  isHidden: widget.hideBalance,
                ),
                const SizedBox(height: WmSpacing.xs),
                Text(
                  'Reference: ${item.id.toUpperCase()}',
                  style: WmTypography.caption.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: WmSpacing.lg),
                WmButton(
                  label: 'Close',
                  variant: WmButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
