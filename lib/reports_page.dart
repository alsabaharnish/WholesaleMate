import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'reports.dart';
import 'theme.dart';
import 'widgets.dart';

/// Chart colours for sales and collections: the brand's `sell` and
/// `payment` tokens, so the chart says what the rest of the app says. The
/// legend, fixed bar order and tooltips carry identity as well, so colour is
/// never the only cue.
({Color sales, Color collections}) _chartColors(BuildContext context) {
  final palette = context.palette;
  return (sales: palette.sell, collections: palette.payment);
}

/// Equal-width digits, so amounts stacked in a column line up by place value.
const _figures = [FontFeature.tabularFigures()];

/// Sales, collections and follow-ups for the stores in view over a period.
class ReportsView extends StatefulWidget {
  const ReportsView({
    required this.transactions,
    required this.customers,
    required this.stores,
    required this.balances,
    required this.onOpenLedger,
    this.onShareSummary,
    this.now,
    this.initialRange,
    super.key,
  });

  /// Shares the figures of the period on screen as text. The button is
  /// hidden when this is null.
  final ValueChanged<LedgerReport>? onShareSummary;

  final List<LedgerTransaction> transactions;
  final List<Customer> customers;
  final List<Store> stores;
  final LedgerBalances balances;
  final ValueChanged<Customer> onOpenLedger;

  /// Fixed clock for tests; defaults to the current time.
  final DateTime Function()? now;

  /// Opens on this custom period instead of this month.
  final DayRange? initialRange;

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  late ReportPeriod _period = widget.initialRange == null
      ? ReportPeriod.thisMonth
      : ReportPeriod.custom;
  late DayRange? _custom = widget.initialRange;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  DayRange get _range => _period == ReportPeriod.custom && _custom != null
      ? _custom!
      : (_period.rangeAt(_now) ?? ReportPeriod.thisMonth.rangeAt(_now)!);

  Future<void> _pickCustom() async {
    final days = pickableDays(widget.transactions, _now, current: _range);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: days.first,
      lastDate: days.last,
      initialDateRange:
          DateTimeRange(start: days.initial.start, end: days.initial.end),
      helpText: context.l10n.reportPeriodHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = DayRange(picked.start, picked.end);
      _period = ReportPeriod.custom;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final range = _range;
    final report = LedgerReport.build(
      range: range,
      transactions: widget.transactions,
      customers: widget.customers,
      stores: widget.stores,
      balances: widget.balances,
      now: _now,
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _PeriodPicker(
          period: _period,
          range: range,
          onSelected: (period) {
            if (period == ReportPeriod.custom) {
              _pickCustom();
            } else {
              setState(() => _period = period);
            }
          },
        ),
        if (widget.onShareSummary != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => widget.onShareSummary!(report),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.ios_share_outlined, size: 18),
              label: Text(l10n.summaryShare),
            ),
          )
        else
          const SizedBox(height: 14),
        _SummaryGrid(report: report),
        const SizedBox(height: 14),
        if (report.isEmpty)
          _ReportCard(
            child: EmptyState(
              icon: Icons.insights_outlined,
              title: l10n.reportEmptyTitle,
              message: l10n.reportEmptyMessage,
            ),
          )
        else ...[
          _ReportCard(
            title: l10n.reportTrendTitle,
            subtitle: report.trend.first.monthly
                ? l10n.reportByMonth
                : l10n.reportByDay,
            child: _TrendChart(buckets: report.trend),
          ),
          if (widget.stores.length > 1) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: l10n.reportByStoreTitle,
              subtitle: l10n.reportByStoreSubtitle,
              child: _StoreTable(rows: report.stores),
            ),
          ],
          if (report.collectionsByMethod.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: l10n.reportMethodsTitle,
              child: _MethodBreakdown(
                methods: report.collectionsByMethod,
                total: report.collections,
              ),
            ),
          ],
          if (report.topBuyers.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: l10n.reportTopBuyersTitle,
              subtitle: l10n.reportTopBuyersSubtitle,
              child: Column(
                children: [
                  for (final (index, row) in report.topBuyers.indexed)
                    _CustomerRow(
                      leading: formatCount(index + 1),
                      customer: row.customer,
                      detail: l10n.reportSaleCount(
                        row.entries,
                        formatCount(row.entries),
                      ),
                      amount: formatMoney(row.sales),
                      onTap: () => widget.onOpenLedger(row.customer),
                    ),
                ],
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        _ReportCard(
          title: l10n.reportFollowUpTitle,
          subtitle: l10n.reportFollowUpSubtitle(
            formatCount(LedgerReport.followUpAfterDays),
          ),
          child: report.followUps.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: context.palette.payment, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(l10n.reportFollowUpNone(
                          formatCount(LedgerReport.followUpAfterDays),
                        )),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final row in report.followUps)
                      _CustomerRow(
                        leading: initialOf(row.customer.shopName),
                        customer: row.customer,
                        detail: row.lastPayment == null
                            ? l10n.reportNoPaymentRecorded
                            : l10n.reportLastPaidDaysAgo(
                                formatCount(row.daysSincePayment),
                              ),
                        amount: formatMoney(row.due),
                        amountColor: context.palette.sell,
                        onTap: () => widget.onOpenLedger(row.customer),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker({
    required this.period,
    required this.range,
    required this.onSelected,
  });

  final ReportPeriod period;
  final DayRange range;
  final ValueChanged<ReportPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    // The span is spelled out so "Last 7 days" or a custom pick can be read
    // without counting the dates.
    final label = '${formatDateRange(range.start, range.end)} · '
        '${context.l10n.reportRangeDays(range.dayCount, formatCount(range.dayCount))}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in ReportPeriod.values) ...[
                ChoiceChip(
                  label: Text(option == ReportPeriod.custom
                      ? context.l10n.reportPeriodCustomPick
                      : option.label),
                  selected: option == period,
                  onSelected: (_) => onSelected(option),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            style: context.texts.bodySmall?.copyWith(
              color: context.palette.subtle,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.report});

  final LedgerReport report;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final change = report.dueChange;
    final rate = report.collectionRate;
    return AdaptiveCardGrid(
      minItemWidth: 165,
      children: [
        StatCard(
          label: l10n.commonSales,
          value: formatMoney(report.sales),
          helper: l10n.reportCreditSaleCount(
            report.saleCount,
            formatCount(report.saleCount),
          ),
          icon: Icons.north_east,
          color: palette.sell,
        ),
        StatCard(
          label: l10n.commonCollected,
          value: formatMoney(report.collections),
          helper: l10n.reportPaymentCount(
            report.paymentCount,
            formatCount(report.paymentCount),
          ),
          icon: Icons.south_west,
          color: palette.payment,
        ),
        StatCard(
          label: l10n.reportDuesChange,
          value: change == 0
              ? formatMoney(0)
              : '${change > 0 ? '+' : '−'}${formatMoney(change.abs())}',
          helper: change > 0
              ? l10n.reportOweMore
              : change < 0
                  ? l10n.reportOweLess
                  : l10n.reportNoChange,
          icon: change > 0
              ? Icons.trending_up
              : change < 0
                  ? Icons.trending_down
                  : Icons.trending_flat,
          // Dues are brand violet; the sign, icon and helper say which way.
          color: palette.brand,
        ),
        StatCard(
          label: l10n.reportCollectionRate,
          value: rate == null ? '—' : formatPercent(rate),
          helper:
              rate == null ? l10n.reportNoSales : l10n.reportOfSalesCollected,
          icon: Icons.percent,
          color: palette.brand,
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.child, this.title, this.subtitle});

  final String? title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              SectionHeader(title: title!, subtitle: subtitle),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Paired bars per day or month: sales on the left, collections on the
/// right, on one shared axis. Each pair has a tooltip, and the same figures
/// are available as a list for screen readers and exact reading.
class _TrendChart extends StatefulWidget {
  const _TrendChart({required this.buckets});

  final List<ReportBucket> buckets;

  @override
  State<_TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<_TrendChart> {
  bool _asList = false;

  /// Axis and list labels follow the app language, e.g. `3 Nov` or `৩ নভে`.
  String _label(ReportBucket bucket) {
    if (!bucket.monthly) return formatDateWith('d MMM', bucket.start);
    final spansYears =
        widget.buckets.first.start.year != widget.buckets.last.start.year;
    return formatDateWith(spansYears ? 'MMM yy' : 'MMM', bucket.start);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final colors = _chartColors(context);
    final buckets = widget.buckets;
    final peak = buckets.fold<double>(
      0,
      (top, b) => math.max(top, math.max(b.sales, b.collections)),
    );
    final axisStyle = context.texts.labelSmall?.copyWith(
      color: palette.subtle,
      fontSize: 11,
    );

    Widget legendItem(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: context.texts.bodySmall),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            legendItem(colors.sales, l10n.commonSales),
            legendItem(colors.collections, l10n.commonCollected),
            TextButton.icon(
              onPressed: () => setState(() => _asList = !_asList),
              icon: Icon(
                  _asList ? Icons.bar_chart_outlined : Icons.list_outlined,
                  size: 18),
              label: Text(_asList ? l10n.reportShowChart : l10n.reportShowList),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_asList)
          _TrendList(buckets: buckets, label: _label)
        else ...[
          Text(l10n.reportPeak(formatCompactMoney(peak)), style: axisStyle),
          const SizedBox(height: 4),
          SizedBox(
            height: 150,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = constraints.maxWidth / buckets.length;
                // Two bars and a gap per slot, with breathing room between
                // slots; never wider than a comfortable 12px. A two-month
                // custom period on a small phone leaves under 5px a slot,
                // so the gap and bars shrink with it instead of overflowing.
                final gap = math.min(2.0, slot * 0.2);
                // No minimum width: over a very long custom period a slot
                // can be under a pixel, and two bars must still fit in it.
                final bar = math.min(12.0, math.max(0.0, (slot - gap) * 0.36));
                return DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: palette.hairline),
                      top: BorderSide(
                        color: palette.hairline.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final bucket in buckets)
                        SizedBox(
                          width: slot,
                          height: double.infinity,
                          child: Tooltip(
                            message: l10n.reportBarTooltip(
                              _label(bucket),
                              formatMoney(bucket.sales),
                              formatMoney(bucket.collections),
                            ),
                            triggerMode: TooltipTriggerMode.tap,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _Bar(
                                  value: bucket.sales,
                                  peak: peak,
                                  width: bar,
                                  color: colors.sales,
                                ),
                                SizedBox(width: gap),
                                _Bar(
                                  value: bucket.collections,
                                  peak: peak,
                                  width: bar,
                                  color: colors.collections,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _AxisLabel(_label(buckets.first), axisStyle)),
              if (buckets.length > 2)
                Expanded(
                  child: _AxisLabel(
                    _label(buckets[buckets.length ~/ 2]),
                    axisStyle,
                    align: TextAlign.center,
                  ),
                ),
              if (buckets.length > 1)
                Expanded(
                  child: _AxisLabel(
                    _label(buckets.last),
                    axisStyle,
                    align: TextAlign.end,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text, this.style, {this.align = TextAlign.start});

  final String text;
  final TextStyle? style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: style,
        textAlign: align,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
      );
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.value,
    required this.peak,
    required this.width,
    required this.color,
  });

  final double value;
  final double peak;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = peak <= 0 || value <= 0
            ? 0.0
            : math.max(2.0, constraints.maxHeight * value / peak);
        final radius = Radius.circular(math.min(4, width / 2));
        return AnimatedContainer(
          duration: context.motion,
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(topLeft: radius, topRight: radius),
          ),
        );
      },
    );
  }
}

class _TrendList extends StatelessWidget {
  const _TrendList({required this.buckets, required this.label});

  final List<ReportBucket> buckets;
  final String Function(ReportBucket) label;

  @override
  Widget build(BuildContext context) {
    final active = buckets
        .where((b) => b.sales > 0 || b.collections > 0)
        .toList()
        .reversed
        .toList();
    final l10n = context.l10n;
    final muted = context.texts.bodySmall?.copyWith(
      color: context.palette.subtle,
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(l10n.reportColumnPeriod, style: muted),
            ),
            Expanded(
              flex: 3,
              child: Text(
                l10n.commonSales,
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                l10n.commonCollected,
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
          ],
        ),
        const Divider(),
        for (final bucket in active)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text(label(bucket))),
                Expanded(
                  flex: 3,
                  child: Text(
                    formatMoney(bucket.sales),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontFeatures: _figures),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    formatMoney(bucket.collections),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontFeatures: _figures),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StoreTable extends StatelessWidget {
  const _StoreTable({required this.rows});

  final List<StoreReportRow> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final muted = context.texts.bodySmall?.copyWith(color: palette.subtle);
    Widget amount(double value, Color? color) => Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              formatMoney(value),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: _figures,
              ),
            ),
          ),
        );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(l10n.reportColumnStore, style: muted),
            ),
            Expanded(
              flex: 3,
              child: Text(
                l10n.commonSales,
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                l10n.commonCollected,
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                l10n.reportColumnDueNow,
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
          ],
        ),
        const Divider(),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    row.storeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                amount(row.sales, null),
                amount(row.collections, null),
                amount(row.due, row.due > 0 ? palette.sell : palette.subtle),
              ],
            ),
          ),
      ],
    );
  }
}

class _MethodBreakdown extends StatelessWidget {
  const _MethodBreakdown({required this.methods, required this.total});

  final Map<String, double> methods;
  final double total;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    return Column(
      children: [
        for (final entry in methods.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key == LedgerReport.unspecifiedMethod
                            ? l10n.reportMethodNotSpecified
                            : paymentMethodLabel(l10n, entry.key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text.rich(
                          TextSpan(children: [
                            if (total > 0)
                              TextSpan(
                                text: '${formatPercent(entry.value / total)}  ',
                                style: context.texts.bodySmall?.copyWith(
                                  color: palette.subtle,
                                ),
                              ),
                            TextSpan(
                              text: formatMoney(entry.value),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontFeatures: _figures,
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : entry.value / total,
                    minHeight: 6,
                    color: _chartColors(context).collections,
                    backgroundColor: palette.hairline,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({
    required this.leading,
    required this.customer,
    required this.detail,
    required this.amount,
    required this.onTap,
    this.amountColor,
  });

  final String leading;
  final Customer customer;
  final String detail;
  final String amount;
  final Color? amountColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: palette.brand.withValues(alpha: 0.12),
              foregroundColor: palette.brand,
              child: Text(
                leading,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Fixed share of the row so amounts line up down the list and
            // shrink rather than push the name out on narrow screens.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  amount,
                  style: TextStyle(
                    color: amountColor,
                    fontWeight: FontWeight.w800,
                    fontFeatures: _figures,
                  ),
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: palette.subtle, size: 20),
          ],
        ),
      ),
    );
  }
}
