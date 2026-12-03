import 'formatting.dart';
import 'l10n/l10n.dart';
import 'reports.dart';

/// The figures of [report] as a short text a wholesaler can send to a partner
/// or keep as the day's closing note: sales, collections by method, how dues
/// moved, and what is owed in total.
///
/// Written in the app language. [scopeLabel] is the store in view or "All
/// stores"; [totalDue] is what is owed now across that scope, whatever period
/// the report covers.
String composeReportSummary({
  required LedgerReport report,
  required String businessName,
  required String scopeLabel,
  required double totalDue,
}) {
  final l10n = L10n.current;
  final business = businessName.trim();
  final change = report.dueChange;
  final lines = <String>[
    business.isEmpty ? scopeLabel : l10n.summaryHeading(business, scopeLabel),
    formatDateRange(report.range.start, report.range.end),
    '',
    l10n.summaryLineWithCount(
      l10n.commonSales,
      formatMoney(report.sales),
      l10n.reportCreditSaleCount(
        report.saleCount,
        formatCount(report.saleCount),
      ),
    ),
    l10n.summaryLineWithCount(
      l10n.commonCollected,
      formatMoney(report.collections),
      l10n.reportPaymentCount(
        report.paymentCount,
        formatCount(report.paymentCount),
      ),
    ),
    for (final entry in report.collectionsByMethod.entries)
      '  • ${l10n.summaryLine(
        entry.key == LedgerReport.unspecifiedMethod
            ? l10n.reportMethodNotSpecified
            : paymentMethodLabel(l10n, entry.key),
        formatMoney(entry.value),
      )}',
    l10n.summaryLine(
      l10n.reportDuesChange,
      change == 0
          ? formatMoney(0)
          : '${change > 0 ? '+' : '−'}${formatMoney(change.abs())}',
    ),
    '',
    l10n.summaryLine(l10n.homeTotalOutstandingDue, formatMoney(totalDue)),
  ];
  return lines.join('\n');
}
