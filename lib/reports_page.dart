import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'formatting.dart';
import 'models.dart';
import 'reports.dart';
import 'theme.dart';
import 'widgets.dart';

/// Chart colours for sales and collections. They keep the app's red/green
/// meaning but are stepped so the pair stays apart for colour-blind readers;
/// the legend, fixed bar order and tooltips carry identity as well.
({Color sales, Color collections}) _chartColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? (sales: const Color(0xFFF58593), collections: const Color(0xFF198763))
        : (
            sales: const Color(0xFFD03B4C),
            collections: const Color(0xFF13835F)
          );

/// Sales, collections and follow-ups for the stores in view over a period.
class ReportsView extends StatefulWidget {
  const ReportsView({
    required this.transactions,
    required this.customers,
    required this.stores,
    required this.balances,
    required this.onOpenLedger,
    this.now,
    super.key,
  });

  final List<LedgerTransaction> transactions;
  final List<Customer> customers;
  final List<Store> stores;
  final LedgerBalances balances;
  final ValueChanged<Customer> onOpenLedger;

  /// Fixed clock for tests; defaults to the current time.
  final DateTime Function()? now;

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  ReportPeriod _period = ReportPeriod.thisMonth;
  DayRange? _custom;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  DayRange get _range => _period == ReportPeriod.custom && _custom != null
      ? _custom!
      : (_period.rangeAt(_now) ?? ReportPeriod.thisMonth.rangeAt(_now)!);

  Future<void> _pickCustom() async {
    final now = _now;
    final current = _range;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: current.start, end: current.end),
      helpText: 'Report period',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = DayRange(picked.start, picked.end);
      _period = ReportPeriod.custom;
    });
  }

  @override
  Widget build(BuildContext context) {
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
        const SizedBox(height: 14),
        _SummaryGrid(report: report),
        const SizedBox(height: 14),
        if (report.isEmpty)
          const _ReportCard(
            child: EmptyState(
              icon: Icons.insights_outlined,
              title: 'No entries in this period',
              message: 'Choose a longer period, or record sales and '
                  'collections to see them here.',
            ),
          )
        else ...[
          _ReportCard(
            title: 'Sales and collections',
            subtitle: report.trend.first.monthly ? 'By month' : 'By day',
            child: _TrendChart(buckets: report.trend),
          ),
          if (widget.stores.length > 1) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: 'By store',
              subtitle: 'Activity in this period, with each store\'s due today',
              child: _StoreTable(rows: report.stores),
            ),
          ],
          if (report.collectionsByMethod.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: 'Collections by method',
              child: _MethodBreakdown(
                methods: report.collectionsByMethod,
                total: report.collections,
              ),
            ),
          ],
          if (report.topBuyers.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ReportCard(
              title: 'Top buyers',
              subtitle: 'Largest credit sales in this period',
              child: Column(
                children: [
                  for (final (index, row) in report.topBuyers.indexed)
                    _CustomerRow(
                      leading: '${index + 1}',
                      customer: row.customer,
                      detail:
                          row.entries == 1 ? '1 sale' : '${row.entries} sales',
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
          title: 'Needs follow-up',
          subtitle: 'Owes money and no payment for '
              '${LedgerReport.followUpAfterDays}+ days',
          child: report.followUps.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: context.palette.payment, size: 20),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('Every customer who owes money has paid '
                            'within the last 30 days.'),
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
                            ? 'No payment recorded'
                            : 'Last paid ${row.daysSincePayment} days ago',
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
    final sameDay = range.start == range.end;
    final label = sameDay
        ? formatDate(range.start)
        : '${formatDate(range.start)} – ${formatDate(range.end)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in ReportPeriod.values) ...[
                ChoiceChip(
                  label: Text(
                      option == ReportPeriod.custom ? 'Custom…' : option.label),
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
    final change = report.dueChange;
    final rate = report.collectionRate;
    return AdaptiveCardGrid(
      minItemWidth: 165,
      children: [
        StatCard(
          label: 'Sales',
          value: formatMoney(report.sales),
          helper: report.saleCount == 1
              ? '1 credit sale'
              : '${report.saleCount} credit sales',
          icon: Icons.north_east,
          color: palette.sell,
        ),
        StatCard(
          label: 'Collected',
          value: formatMoney(report.collections),
          helper: report.paymentCount == 1
              ? '1 payment'
              : '${report.paymentCount} payments',
          icon: Icons.south_west,
          color: palette.payment,
        ),
        StatCard(
          label: 'Dues change',
          value: change == 0
              ? formatMoney(0)
              : '${change > 0 ? '+' : '−'}${formatMoney(change.abs())}',
          helper: change > 0
              ? 'Customers owe more'
              : change < 0
                  ? 'Customers owe less'
                  : 'No change',
          icon: change > 0 ? Icons.trending_up : Icons.trending_down,
          color: change > 0 ? palette.warning : palette.payment,
        ),
        StatCard(
          label: 'Collection rate',
          value: rate == null ? '—' : '${(rate * 100).round()}%',
          helper:
              rate == null ? 'No sales in this period' : 'Of sales collected',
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

  String _label(ReportBucket bucket) {
    if (!bucket.monthly) return DateFormat('d MMM').format(bucket.start);
    final spansYears =
        widget.buckets.first.start.year != widget.buckets.last.start.year;
    return DateFormat(spansYears ? 'MMM yy' : 'MMM').format(bucket.start);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
            legendItem(colors.sales, 'Sales'),
            legendItem(colors.collections, 'Collected'),
            TextButton.icon(
              onPressed: () => setState(() => _asList = !_asList),
              icon: Icon(_asList ? Icons.bar_chart : Icons.list, size: 18),
              label: Text(_asList ? 'Show chart' : 'Show as list'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_asList)
          _TrendList(buckets: buckets, label: _label)
        else ...[
          Text('Peak ${formatCompactMoney(peak)}', style: axisStyle),
          const SizedBox(height: 4),
          SizedBox(
            height: 150,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = constraints.maxWidth / buckets.length;
                // Two bars and a 2px gap per slot, with breathing room
                // between slots; never wider than a comfortable 12px.
                final bar = ((slot - 2) * 0.36).clamp(1.5, 12.0);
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
                            message: '${_label(bucket)}\n'
                                'Sales ${formatMoney(bucket.sales)}\n'
                                'Collected ${formatMoney(bucket.collections)}',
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
                                const SizedBox(width: 2),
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
          duration: AppTheme.motion,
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
    final muted = context.texts.bodySmall?.copyWith(
      color: context.palette.subtle,
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: Text('Period', style: muted)),
            Expanded(
              flex: 3,
              child: Text('Sales', textAlign: TextAlign.end, style: muted),
            ),
            Expanded(
              flex: 3,
              child: Text('Collected', textAlign: TextAlign.end, style: muted),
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
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    formatMoney(bucket.collections),
                    textAlign: TextAlign.end,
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
    final muted = context.texts.bodySmall?.copyWith(color: palette.subtle);
    Widget amount(double value, Color? color) => Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              formatMoney(value),
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        );
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 4, child: Text('Store', style: muted)),
            Expanded(
              flex: 3,
              child: Text('Sales', textAlign: TextAlign.end, style: muted),
            ),
            Expanded(
              flex: 3,
              child: Text('Collected', textAlign: TextAlign.end, style: muted),
            ),
            Expanded(
              flex: 3,
              child: Text('Due now', textAlign: TextAlign.end, style: muted),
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
                        entry.key,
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
                                text: '${(entry.value / total * 100).round()}%'
                                    '  ',
                                style: context.texts.bodySmall?.copyWith(
                                  color: palette.subtle,
                                ),
                              ),
                            TextSpan(
                              text: formatMoney(entry.value),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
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
