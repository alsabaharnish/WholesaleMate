import 'package:flutter/foundation.dart';

import 'l10n/l10n.dart';
import 'models.dart';

/// A span of calendar days, inclusive at both ends.
///
/// Entries carry a business date with no meaningful time, so ranges compare
/// calendar days only and never drop an entry dated late on the last day.
class DayRange {
  DayRange(DateTime start, DateTime end)
      : start = _day(start),
        end = _day(end) {
    if (this.end.isBefore(this.start)) {
      throw ArgumentError('The range ends before it starts.');
    }
  }

  /// A single calendar day.
  DayRange.day(DateTime day) : this(day, day);

  final DateTime start;
  final DateTime end;

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool contains(DateTime value) {
    final day = _day(value);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  /// Number of calendar days covered, counted on dates so daylight-saving
  /// shifts cannot make a day disappear.
  int get dayCount =>
      DateTime.utc(end.year, end.month, end.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays +
      1;

  @override
  bool operator ==(Object other) =>
      other is DayRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// The days a period picker can offer, from the oldest entry (or 2020, if
/// every entry is newer) up to today, and [current] fitted inside them.
///
/// History imported from paper books can be older than 2020, and a phone
/// whose clock is wrong can put "today" before it; a fixed first day would
/// hide that history or make the picker refuse to open.
({DateTime first, DateTime last, DayRange initial}) pickableDays(
  Iterable<LedgerTransaction> entries,
  DateTime now, {
  DayRange? current,
}) {
  final last = DayRange._day(now);
  var first = DateTime(2020);
  for (final entry in entries) {
    if (entry.date.isBefore(first)) first = DayRange._day(entry.date);
  }
  if (last.isBefore(first)) first = last;
  DateTime fit(DateTime day) =>
      day.isBefore(first) ? first : (day.isAfter(last) ? last : day);
  final initial = current == null
      ? DayRange.day(last)
      : DayRange(fit(current.start), fit(current.end));
  return (first: first, last: last, initial: initial);
}

/// Preset periods for reports and the entry filter.
enum ReportPeriod {
  today,
  last7Days,
  thisMonth,
  lastMonth,
  thisYear,
  custom;

  /// The preset's name in the app language.
  String get label {
    final l10n = L10n.current;
    return switch (this) {
      ReportPeriod.today => l10n.commonToday,
      ReportPeriod.last7Days => l10n.reportPeriodLast7Days,
      ReportPeriod.thisMonth => l10n.reportPeriodThisMonth,
      ReportPeriod.lastMonth => l10n.reportPeriodLastMonth,
      ReportPeriod.thisYear => l10n.reportPeriodThisYear,
      ReportPeriod.custom => l10n.reportPeriodCustom,
    };
  }

  /// The days this preset covers as of [now]. [custom] has no preset range.
  DayRange? rangeAt(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      ReportPeriod.today => DayRange.day(today),
      ReportPeriod.last7Days =>
        DayRange(DateTime(today.year, today.month, today.day - 6), today),
      ReportPeriod.thisMonth =>
        DayRange(DateTime(today.year, today.month), today),
      ReportPeriod.lastMonth => DayRange(
          DateTime(today.year, today.month - 1),
          DateTime(today.year, today.month, 0),
        ),
      ReportPeriod.thisYear => DayRange(DateTime(today.year), today),
      ReportPeriod.custom => null,
    };
  }
}

/// Exact sums in poisha. Amounts are validated to two decimals, so integer
/// arithmetic keeps report totals free of floating-point drift.
int _poisha(double amount) => (amount * 100).round();
double _taka(int poisha) => poisha / 100;

/// Sales and collections for one trend bucket (a day or a month).
class ReportBucket {
  const ReportBucket({
    required this.start,
    required this.monthly,
    required this.sales,
    required this.collections,
  });

  final DateTime start;

  /// True when the bucket spans a calendar month rather than a single day.
  final bool monthly;
  final double sales;
  final double collections;
}

/// Activity at one store within the period.
class StoreReportRow {
  const StoreReportRow({
    required this.storeId,
    required this.storeName,
    required this.sales,
    required this.collections,
    required this.due,
  });

  final String storeId;
  final String storeName;
  final double sales;
  final double collections;

  /// Outstanding due at this store today, regardless of the period.
  final double due;
}

/// A customer's purchases within the period.
class CustomerSalesRow {
  const CustomerSalesRow({
    required this.customer,
    required this.sales,
    required this.entries,
  });

  final Customer customer;
  final double sales;
  final int entries;
}

/// A customer who owes money at one or more stores and has not paid there
/// recently.
class FollowUpRow {
  const FollowUpRow({
    required this.customer,
    required this.due,
    required this.lastPayment,
    required this.daysSincePayment,
  });

  final Customer customer;

  /// What the customer owes at the stores where a payment is overdue.
  final double due;

  /// The most recent payment at the most overdue store, or null if they have
  /// never paid there.
  final DateTime? lastPayment;

  /// Days since [lastPayment], or since that store's first entry if the
  /// customer never paid there.
  final int daysSincePayment;
}

/// How long a customer's debt has waited for a payment, at whichever of
/// their stores has waited longest.
class DueAge {
  const DueAge({
    required this.lastPayment,
    required this.days,
    required this.asOf,
  });

  /// The most recent payment towards the current debt at that store, or null
  /// if nothing has been paid towards it. A payment that settled an earlier
  /// debt, before the customer bought on credit again, does not count.
  final DateTime? lastPayment;

  /// Days since [lastPayment], or since the debt began when nothing has been
  /// paid towards it. Null when they never paid and the debt includes an
  /// opening balance from before WholesaleMate, which gives nothing to count
  /// from.
  final int? days;

  /// The day [days] was counted to, so a label such as "Yesterday" is worded
  /// against the same clock as the count beside it.
  final DateTime asOf;

  /// Whether the debt has gone long enough without a payment to chase.
  bool get needsFollowUp =>
      (days ?? LedgerReport.followUpAfterDays) >=
      LedgerReport.followUpAfterDays;

  /// Sort key that puts the longest-waiting debt first; a debt with no
  /// history has never been followed up, so it leads.
  int get sortDays => days ?? 1 << 30;
}

/// When each store account was last paid and first used, in one pass.
///
/// Keyed by store account: each store keeps its own books, so a recent
/// payment at one store says nothing about a debt gone stale at another.
({Map<String, DateTime> lastPayment, Map<String, DateTime> firstEntry})
    _paymentHistory(Iterable<LedgerTransaction> all) {
  final lastPayment = <String, DateTime>{};
  final firstEntry = <String, DateTime>{};
  for (final item in all) {
    final account = StoreCustomer.idFor(item.storeId, item.customerId);
    final first = firstEntry[account];
    if (first == null || item.date.isBefore(first)) {
      firstEntry[account] = item.date;
    }
    if (item.isSell) continue;
    final last = lastPayment[account];
    if (last == null || item.date.isAfter(last)) {
      lastPayment[account] = item.date;
    }
  }
  return (lastPayment: lastPayment, firstEntry: firstEntry);
}

/// The day a store account's debt has waited since: its last payment, or its
/// first entry when it was never paid. Null when it was never paid and was
/// opened with a due carried in from the paper books: that debt is older than
/// any entry, so a sale recorded today must not make it look new.
DateTime? _dueSince(
  DateTime? lastPayment,
  DateTime? firstEntry, {
  required bool openingDue,
}) {
  if (lastPayment != null) return lastPayment;
  return openingDue ? null : firstEntry;
}

/// The day each owing store account's *current* debt began, for accounts
/// that were settled (or in advance) at some point and then bought again.
///
/// A customer who cleared their account in September and bought on credit
/// yesterday owes a one-day-old debt. Without this, its age would be counted
/// from the September payment and the customer chased the day after buying.
/// Accounts that have owed continuously since they were opened are absent.
Map<String, DateTime> _debtRestarts(
  Iterable<LedgerTransaction> all,
  LedgerBalances balances,
) {
  final byAccount = <String, List<LedgerTransaction>>{};
  for (final item in all) {
    if (balances.dueOfAccount(item.storeId, item.customerId) <= 0) continue;
    byAccount
        .putIfAbsent(
          StoreCustomer.idFor(item.storeId, item.customerId),
          () => <LedgerTransaction>[],
        )
        .add(item);
  }
  final restarts = <String, DateTime>{};
  for (final entry in byAccount.entries) {
    final items = entry.value..sort(LedgerTransaction.byNewest);
    // Walk back from today's balance, undoing one entry at a time, to the
    // most recent entry before which nothing was owed.
    var after = balances.balanceOfAccount(
      items.first.storeId,
      items.first.customerId,
    );
    for (final item in items) {
      final before = sumMoneyAmounts([after, -item.signedAmount]);
      if (before <= 0 && after > 0) {
        restarts[entry.key] = item.date;
        break;
      }
      after = before;
    }
  }
  return restarts;
}

/// When an owing account's debt has waited since, and the payment to show
/// beside it.
///
/// [restart] is from [_debtRestarts]. A payment made before the debt began
/// settled an earlier one, so it neither dates this debt nor counts as a
/// payment towards it.
({DateTime? since, DateTime? lastPayment}) _debtClock(
  DateTime? lastPayment,
  DateTime? firstEntry,
  DateTime? restart, {
  required bool openingDue,
}) {
  if (restart == null) {
    return (
      since: _dueSince(lastPayment, firstEntry, openingDue: openingDue),
      lastPayment: lastPayment,
    );
  }
  final paidSince = lastPayment != null &&
      !DayRange._day(lastPayment).isBefore(DayRange._day(restart));
  return (
    since: paidSince ? lastPayment : restart,
    lastPayment: paidSince ? lastPayment : null,
  );
}

/// Whole days from [since] to [today]; never negative for a future date.
int _daysSince(DateTime since, DateTime today) =>
    DayRange(since, today.isBefore(since) ? since : today).dayCount - 1;

/// The age of every outstanding debt in [balances], by customer id.
///
/// A customer owing several stores is represented by the store that has
/// waited longest, because that is the debt most at risk.
Map<String, DueAge> dueAges({
  required Iterable<LedgerTransaction> transactions,
  required Iterable<Customer> customers,
  required LedgerBalances balances,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final all = transactions.toList();
  final history = _paymentHistory(all);
  final restarts = _debtRestarts(all, balances);
  final ages = <String, DueAge>{};
  for (final customer in customers) {
    DueAge? stalest;
    for (final storeId in balances.storeIdsOf(customer.id)) {
      if (balances.dueOfAccount(storeId, customer.id) <= 0) continue;
      final account = StoreCustomer.idFor(storeId, customer.id);
      final clock = _debtClock(
        history.lastPayment[account],
        history.firstEntry[account],
        restarts[account],
        openingDue: balances.hasOpeningDue(storeId, customer.id),
      );
      final since = clock.since;
      final age = DueAge(
        lastPayment: clock.lastPayment,
        days: since == null ? null : _daysSince(since, today),
        asOf: today,
      );
      if (stalest == null || age.sortDays > stalest.sortDays) stalest = age;
    }
    if (stalest != null) ages[customer.id] = stalest;
  }
  return ages;
}

/// Everything the reports screen shows for one scope and period.
class LedgerReport {
  const LedgerReport._({
    required this.range,
    required this.sales,
    required this.collections,
    required this.saleCount,
    required this.paymentCount,
    required this.trend,
    required this.stores,
    required this.collectionsByMethod,
    required this.topBuyers,
    required this.followUps,
  });

  /// Days without a payment before a customer who owes money needs a call.
  static const followUpAfterDays = 30;

  /// Builds a report over [transactions] in [range].
  ///
  /// [balances] supplies today's dues for the follow-up list and store rows;
  /// [stores] lists the stores in scope so a quiet store still appears.
  factory LedgerReport.build({
    required DayRange range,
    required Iterable<LedgerTransaction> transactions,
    required Iterable<Customer> customers,
    required Iterable<Store> stores,
    required LedgerBalances balances,
    required DateTime now,
  }) {
    final all = transactions.toList();
    final inRange = all.where((item) => range.contains(item.date)).toList();

    var sales = 0;
    var collections = 0;
    var saleCount = 0;
    var paymentCount = 0;
    final storeSales = <String, int>{};
    final storeCollections = <String, int>{};
    final methods = <String, int>{};
    final buyerSales = <String, int>{};
    final buyerEntries = <String, int>{};

    for (final item in inRange) {
      final amount = _poisha(item.amount);
      if (item.isSell) {
        sales += amount;
        saleCount++;
        storeSales.update(item.storeId, (v) => v + amount,
            ifAbsent: () => amount);
        buyerSales.update(item.customerId, (v) => v + amount,
            ifAbsent: () => amount);
        buyerEntries.update(item.customerId, (v) => v + 1, ifAbsent: () => 1);
      } else {
        collections += amount;
        paymentCount++;
        storeCollections.update(item.storeId, (v) => v + amount,
            ifAbsent: () => amount);
        // Keyed by the stored value; the screen translates it.
        final method = item.paymentMethod.trim();
        methods.update(method, (v) => v + amount, ifAbsent: () => amount);
      }
    }

    final customersById = {for (final c in customers) c.id: c};
    final topBuyers = [
      for (final entry in buyerSales.entries)
        if (customersById[entry.key] != null)
          CustomerSalesRow(
            customer: customersById[entry.key]!,
            sales: _taka(entry.value),
            entries: buyerEntries[entry.key] ?? 0,
          ),
    ]..sort((a, b) => b.sales.compareTo(a.sales));

    final storeRows = [
      for (final store in stores)
        StoreReportRow(
          storeId: store.id,
          storeName: store.storeName,
          sales: _taka(storeSales[store.id] ?? 0),
          collections: _taka(storeCollections[store.id] ?? 0),
          due: balances.dueOfStore(store.id),
        ),
    ]..sort((a, b) => b.sales.compareTo(a.sales));

    final methodTotals = Map.fromEntries(
      (methods.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .map((e) => MapEntry(e.key, _taka(e.value))),
    );

    return LedgerReport._(
      range: range,
      sales: _taka(sales),
      collections: _taka(collections),
      saleCount: saleCount,
      paymentCount: paymentCount,
      trend: _trend(range, inRange),
      stores: storeRows,
      collectionsByMethod: methodTotals,
      topBuyers: topBuyers.take(5).toList(),
      followUps: _followUps(all, customersById, balances, now),
    );
  }

  final DayRange range;
  final double sales;
  final double collections;
  final int saleCount;
  final int paymentCount;
  final List<ReportBucket> trend;
  final List<StoreReportRow> stores;

  /// Collections per stored payment method, largest first. Payments saved
  /// without a method are under [unspecifiedMethod].
  final Map<String, double> collectionsByMethod;

  /// The [collectionsByMethod] key for payments saved without a method.
  static const unspecifiedMethod = '';
  final List<CustomerSalesRow> topBuyers;
  final List<FollowUpRow> followUps;

  /// Change in what customers owe over the period: positive when dues grew.
  double get dueChange => _taka(_poisha(sales) - _poisha(collections));

  /// Share of the period's sales that was collected, or null with no sales.
  double? get collectionRate => sales == 0 ? null : collections / sales;

  bool get isEmpty => saleCount == 0 && paymentCount == 0;

  static List<ReportBucket> _trend(
    DayRange range,
    List<LedgerTransaction> items,
  ) {
    // Daily bars stay readable up to about two months; beyond that, months.
    final monthly = range.dayCount > 62;
    DateTime keyOf(DateTime date) => monthly
        ? DateTime(date.year, date.month)
        : DateTime(date.year, date.month, date.day);

    final sales = <DateTime, int>{};
    final collections = <DateTime, int>{};
    for (final item in items) {
      final key = keyOf(item.date);
      final target = item.isSell ? sales : collections;
      target.update(key, (v) => v + _poisha(item.amount),
          ifAbsent: () => _poisha(item.amount));
    }

    final buckets = <ReportBucket>[];
    var cursor = keyOf(range.start);
    final last = keyOf(range.end);
    while (!cursor.isAfter(last)) {
      buckets.add(ReportBucket(
        start: cursor,
        monthly: monthly,
        sales: _taka(sales[cursor] ?? 0),
        collections: _taka(collections[cursor] ?? 0),
      ));
      cursor = monthly
          ? DateTime(cursor.year, cursor.month + 1)
          : DateTime(cursor.year, cursor.month, cursor.day + 1);
    }
    return buckets;
  }

  static List<FollowUpRow> _followUps(
    List<LedgerTransaction> all,
    Map<String, Customer> customersById,
    LedgerBalances balances,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final (:lastPayment, :firstEntry) = _paymentHistory(all);
    final restarts = _debtRestarts(all, balances);

    final rows = <FollowUpRow>[];
    for (final customer in customersById.values) {
      if (!customer.isActive) continue;
      final overdue = <double>[];
      DateTime? stalestPayment;
      var stalestDays = -1;
      for (final storeId in balances.storeIdsOf(customer.id)) {
        final due = balances.dueOfAccount(storeId, customer.id);
        if (due <= 0) continue;
        final account = StoreCustomer.idFor(storeId, customer.id);
        final clock = _debtClock(
          lastPayment[account],
          firstEntry[account],
          restarts[account],
          openingDue: balances.hasOpeningDue(storeId, customer.id),
        );
        final paid = clock.lastPayment;
        final since = clock.since;
        final days =
            since == null ? followUpAfterDays : _daysSince(since, today);
        // A recent first sale is not overdue yet; an unpaid opening balance
        // has never been followed up, so it always qualifies.
        if (days < followUpAfterDays) continue;
        overdue.add(due);
        if (days > stalestDays) {
          stalestDays = days;
          stalestPayment = paid;
        }
      }
      if (overdue.isEmpty) continue;
      rows.add(FollowUpRow(
        customer: customer,
        due: sumMoneyAmounts(overdue),
        lastPayment: stalestPayment,
        daysSincePayment: stalestDays,
      ));
    }
    rows.sort((a, b) => b.due.compareTo(a.due));
    return rows.take(10).toList();
  }
}

/// How long a debt has waited for a payment, in the bands a receivables
/// ageing report uses.
enum DueAgeBand {
  upTo30,
  upTo60,
  upTo90,
  over90,

  /// Never paid, and opened with a due carried in from the paper books, so
  /// there is no day to count from. Kept apart rather than guessed.
  undated;

  /// The band for [age]; [undated] when there is nothing to count from.
  static DueAgeBand of(DueAge? age) {
    final days = age?.days;
    if (days == null) return DueAgeBand.undated;
    if (days <= 30) return DueAgeBand.upTo30;
    if (days <= 60) return DueAgeBand.upTo60;
    if (days <= 90) return DueAgeBand.upTo90;
    return DueAgeBand.over90;
  }
}

/// What is owed in one [DueAgeBand], and by how many customers.
@immutable
class DueAgeBucket {
  const DueAgeBucket({
    required this.band,
    required this.amount,
    required this.customers,
  });

  final DueAgeBand band;
  final double amount;
  final int customers;
}

/// The outstanding due of [customers] split by how long it has waited.
///
/// Each customer's whole due goes to the band of their longest-waiting store
/// debt, the same age the dues list shows beside them, so the bands add up
/// to the dues total and tapping one lists exactly those customers. Every
/// band is returned, in order, even when empty.
List<DueAgeBucket> dueAgeBuckets({
  required Iterable<Customer> customers,
  required LedgerBalances balances,
  required Map<String, DueAge> ages,
}) {
  final poisha = {for (final band in DueAgeBand.values) band: 0};
  final counts = {for (final band in DueAgeBand.values) band: 0};
  for (final customer in customers) {
    final due = balances.dueOf(customer.id);
    if (due <= 0) continue;
    final band = DueAgeBand.of(ages[customer.id]);
    poisha[band] = poisha[band]! + _poisha(due);
    counts[band] = counts[band]! + 1;
  }
  return [
    for (final band in DueAgeBand.values)
      DueAgeBucket(
        band: band,
        amount: _taka(poisha[band]!),
        customers: counts[band]!,
      ),
  ];
}
