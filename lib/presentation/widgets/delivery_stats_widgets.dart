import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/rider_delivery_stats_entity.dart';

/// Preset metadata for period filter chips across Dashboard, Orders, and Revenue.
class DeliveryPeriodPreset {
  final String key;
  final String label;

  const DeliveryPeriodPreset(this.key, this.label);
}

const List<DeliveryPeriodPreset> kDeliveryPeriodPresets = [
  DeliveryPeriodPreset('all', 'All Time'),
  DeliveryPeriodPreset('today', 'Today'),
  DeliveryPeriodPreset('yesterday', 'Yesterday'),
  DeliveryPeriodPreset('week', '7 Days'),
  DeliveryPeriodPreset('this_week', 'This Week'),
  DeliveryPeriodPreset('month', 'This Month'),
  DeliveryPeriodPreset('last_30_days', '30 Days'),
];

/// Opens Flutter's Material date-range picker and returns formatted `(startDate, endDate)`
/// in `YYYY-MM-DD`, or `null` if cancelled.
Future<({String startDate, String endDate})?> pickDeliveryDateRange(
  BuildContext context, {
  String? initialStartDate,
  String? initialEndDate,
}) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final parsedStart = initialStartDate != null && initialStartDate.isNotEmpty
      ? DateTime.tryParse(initialStartDate)
      : null;
  final parsedEnd = initialEndDate != null && initialEndDate.isNotEmpty
      ? DateTime.tryParse(initialEndDate)
      : null;

  DateTimeRange? initialRange;
  if (parsedStart != null && parsedEnd != null && !parsedStart.isAfter(parsedEnd)) {
    final clampedEnd = parsedEnd.isAfter(today) ? today : parsedEnd;
    final clampedStart = parsedStart.isAfter(clampedEnd) ? clampedEnd : parsedStart;
    initialRange = DateTimeRange(start: clampedStart, end: clampedEnd);
  } else {
    initialRange = DateTimeRange(
      start: today.subtract(const Duration(days: 6)),
      end: today,
    );
  }

  final picked = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2024, 1, 1),
    lastDate: today,
    initialDateRange: initialRange,
    helpText: 'Select Delivery Date Range',
    saveText: 'Apply Range',
    builder: (ctx, child) {
      final theme = Theme.of(ctx);
      return Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            primary: AppColors.primary,
            onPrimary: Colors.white,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    },
  );

  if (picked == null) return null;
  return (
    startDate: Formatters.formatApiDate(picked.start),
    endDate: Formatters.formatApiDate(picked.end),
  );
}

/// Reusable horizontal period chips + Custom Date Range trigger + active custom pill.
class DeliveryPeriodFilterBar extends StatelessWidget {
  final String selectedPeriod;
  final String? customStartDate;
  final String? customEndDate;
  final bool includeAllPreset;
  final ValueChanged<String> onPeriodSelected;
  final void Function(String startDate, String endDate) onCustomRangeSelected;
  final VoidCallback? onClearCustomRange;

  const DeliveryPeriodFilterBar({
    super.key,
    required this.selectedPeriod,
    this.customStartDate,
    this.customEndDate,
    this.includeAllPreset = true,
    required this.onPeriodSelected,
    required this.onCustomRangeSelected,
    this.onClearCustomRange,
  });

  bool get _hasCustomRange =>
      selectedPeriod == 'custom' ||
      ((customStartDate?.isNotEmpty ?? false) || (customEndDate?.isNotEmpty ?? false));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
    final presets = includeAllPreset
        ? kDeliveryPeriodPresets
        : kDeliveryPeriodPresets.where((p) => p.key != 'all').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < presets.length; i++) ...[
                _PeriodChip(
                  label: presets[i].label,
                  isSelected: selectedPeriod == presets[i].key && !_hasCustomRange,
                  isDark: isDark,
                  textPrimary: textPrimary,
                  borderColor: borderColor,
                  onTap: () => onPeriodSelected(presets[i].key),
                ),
                const SizedBox(width: 8),
              ],
              _PeriodChip(
                label: 'Custom Range',
                icon: Icons.date_range_rounded,
                isSelected: _hasCustomRange,
                isDark: isDark,
                textPrimary: textPrimary,
                borderColor: borderColor,
                onTap: () async {
                  final picked = await pickDeliveryDateRange(
                    context,
                    initialStartDate: customStartDate,
                    initialEndDate: customEndDate,
                  );
                  if (picked != null) {
                    onCustomRangeSelected(picked.startDate, picked.endDate);
                  }
                },
              ),
            ],
          ),
        ),
        if (_hasCustomRange &&
            ((customStartDate?.isNotEmpty ?? false) ||
                (customEndDate?.isNotEmpty ?? false))) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(isDark ? 40 : 18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary.withAlpha(70)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Range: ${customStartDate ?? 'Start'} to ${customEndDate ?? 'Now'}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onClearCustomRange != null) ...[
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: onClearCustomRange,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded, size: 15, color: AppColors.primary),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final bool isDark;
  final Color textPrimary;
  final Color borderColor;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.isDark,
    required this.textPrimary,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppColors.primary,
            )
          : null,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : textPrimary,
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: isDark ? AppColors.darkSurfaceVariant : AppColors.lightSurfaceVariant,
      checkmarkColor: Colors.white,
      side: BorderSide(color: isSelected ? AppColors.primary : borderColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => onTap(),
    );
  }
}

/// 4-Card Delivery Performance Grid (Daily, Weekly, Monthly, Custom / All Time)
/// conforming to Section 6.1 of the Delivery Stats API documentation.
class DeliveryStatsSummaryGrid extends StatelessWidget {
  final RiderDeliveryStatsBundleEntity stats;
  final String currency;
  final bool isLoading;
  final ValueChanged<DeliveryBucketStatsEntity>? onCardTap;
  final VoidCallback? onPickCustomRange;
  final VoidCallback? onClearCustomRange;

  const DeliveryStatsSummaryGrid({
    super.key,
    required this.stats,
    this.currency = 'NLe',
    this.isLoading = false,
    this.onCardTap,
    this.onPickCustomRange,
    this.onClearCustomRange,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final hasCustom = stats.custom != null;
    final fourthBucket = hasCustom ? stats.custom! : stats.allTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Delivery Performance',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            if (onPickCustomRange != null)
              InkWell(
                onTap: onPickCustomRange,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: hasCustom
                        ? AppColors.primary
                        : AppColors.primary.withAlpha(isDark ? 45 : 18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.date_range_rounded,
                        size: 13,
                        color: hasCustom ? Colors.white : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hasCustom ? 'Change Range' : 'Custom Range',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: hasCustom ? Colors.white : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DeliveryStatCard(
                title: 'Daily (Today)',
                count: stats.daily.deliveredCount,
                earnings: stats.daily.earnings,
                currency: currency,
                subtitle: stats.daily.inProgressCount > 0
                    ? '${stats.daily.inProgressCount} active now'
                    : 'Today completed',
                accentColor: AppColors.primary,
                icon: Icons.today_rounded,
                onTap: onCardTap != null ? () => onCardTap!(stats.daily) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DeliveryStatCard(
                title: 'Weekly (7 Days)',
                count: stats.weekly.deliveredCount,
                earnings: stats.weekly.earnings,
                currency: currency,
                subtitle: 'This week (Mon–Today): ${stats.thisWeek.deliveredCount}',
                accentColor: const Color(0xFF0F766E),
                icon: Icons.view_week_rounded,
                onTap: onCardTap != null ? () => onCardTap!(stats.weekly) : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DeliveryStatCard(
                title: 'Monthly (This Month)',
                count: stats.monthly.deliveredCount,
                earnings: stats.monthly.earnings,
                currency: currency,
                subtitle: 'Past 30 days: ${stats.last30Days.deliveredCount}',
                accentColor: const Color(0xFF7C3AED),
                icon: Icons.calendar_month_rounded,
                onTap: onCardTap != null ? () => onCardTap!(stats.monthly) : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DeliveryStatCard(
                title: hasCustom ? 'Custom Range' : 'All Time',
                count: fourthBucket.deliveredCount,
                earnings: fourthBucket.earnings,
                currency: currency,
                subtitle: hasCustom
                    ? (fourthBucket.label.isNotEmpty
                        ? fourthBucket.label
                        : 'Selected window')
                    : '${stats.allTime.totalAssignedCount} total assigned',
                accentColor: hasCustom ? const Color(0xFFD97706) : const Color(0xFF334155),
                icon: hasCustom ? Icons.filter_alt_rounded : Icons.all_inclusive_rounded,
                trailingAction: hasCustom && onClearCustomRange != null
                    ? GestureDetector(
                        onTap: onClearCustomRange,
                        child: Icon(Icons.close_rounded, size: 15, color: textSecondary),
                      )
                    : null,
                onTap: onCardTap != null ? () => onCardTap!(fourthBucket) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DeliveryStatCard extends StatelessWidget {
  final String title;
  final int count;
  final double earnings;
  final String currency;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final Widget? trailingAction;
  final VoidCallback? onTap;

  const _DeliveryStatCard({
    required this.title,
    required this.count,
    required this.earnings,
    required this.currency,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
    this.trailingAction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 18 : 6),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: accentColor.withAlpha(24),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: accentColor),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (trailingAction != null) trailingAction!,
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      count == 1 ? 'delivery' : 'deliveries',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                Formatters.formatRevenueAmount(earnings, currency: currency),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
                  color: textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom pure-Flutter bar chart + day detail strip for `dailyBreakdown`.
class DailyBreakdownChartCard extends StatefulWidget {
  final List<DailyBreakdownPointEntity> breakdown;
  final DeliveryBucketStatsEntity? selectedRange;
  final String currency;
  final String title;

  const DailyBreakdownChartCard({
    super.key,
    required this.breakdown,
    this.selectedRange,
    this.currency = 'NLe',
    this.title = 'Daily Breakdown',
  });

  @override
  State<DailyBreakdownChartCard> createState() => _DailyBreakdownChartCardState();
}

class _DailyBreakdownChartCardState extends State<DailyBreakdownChartCard> {
  bool _showEarnings = false;
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant DailyBreakdownChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.breakdown != widget.breakdown) {
      _selectedIndex = widget.breakdown.isNotEmpty ? widget.breakdown.length - 1 : null;
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.breakdown.isNotEmpty) {
      _selectedIndex = widget.breakdown.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final borderColor = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    final points = widget.breakdown;
    final maxVal = points.fold<double>(0.0, (maxSoFar, item) {
      final val = _showEarnings ? item.earnings : item.deliveredCount.toDouble();
      return val > maxSoFar ? val : maxSoFar;
    });

    final safeIdx = (_selectedIndex != null && _selectedIndex! >= 0 && _selectedIndex! < points.length)
        ? _selectedIndex!
        : (points.isNotEmpty ? points.length - 1 : -1);
    final activePoint = safeIdx >= 0 ? points[safeIdx] : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 18 : 6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    if (widget.selectedRange != null &&
                        widget.selectedRange!.label.isNotEmpty)
                      Text(
                        '${widget.selectedRange!.label} • ${widget.selectedRange!.deliveredCount} delivered (${Formatters.formatRevenueAmount(widget.selectedRange!.earnings, currency: widget.currency)})',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceVariant : AppColors.lightSurfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MetricToggleBtn(
                      label: 'Trips',
                      selected: !_showEarnings,
                      onTap: () => setState(() => _showEarnings = false),
                    ),
                    _MetricToggleBtn(
                      label: widget.currency,
                      selected: _showEarnings,
                      onTap: () => setState(() => _showEarnings = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (points.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'No daily activity recorded for this range.',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: points.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final p = points[idx];
                  final val = _showEarnings ? p.earnings : p.deliveredCount.toDouble();
                  final fraction = maxVal > 0 ? (val / maxVal).clamp(0.0, 1.0) : 0.0;
                  final barHeight = val > 0 ? (fraction * 66).clamp(8.0, 66.0) : 4.0;
                  final isSelected = idx == safeIdx;

                  final valueLabel = _showEarnings
                      ? (p.earnings > 0 ? p.earnings.toStringAsFixed(0) : '0')
                      : '${p.deliveredCount}';

                  return GestureDetector(
                    onTap: () => setState(() => _selectedIndex = idx),
                    child: SizedBox(
                      width: points.length <= 7 ? 42 : 38,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            valueLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? AppColors.primary : textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 18,
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: val == 0
                                  ? borderColor
                                  : (isSelected
                                      ? AppColors.primary
                                      : AppColors.primary.withAlpha(140)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.label.isNotEmpty ? p.label : p.date,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? textPrimary : textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (activePoint != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceVariant : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${activePoint.label.isNotEmpty ? activePoint.label : activePoint.date} • ${activePoint.deliveredCount} delivered'
                        '${activePoint.inProgressCount > 0 ? ' • ${activePoint.inProgressCount} active' : ''}'
                        '${activePoint.cancelledCount > 0 ? ' • ${activePoint.cancelledCount} cancelled' : ''}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Formatters.formatRevenueAmount(
                        activePoint.earnings,
                        currency: widget.currency,
                      ),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MetricToggleBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MetricToggleBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondaryLight,
          ),
        ),
      ),
    );
  }
}
