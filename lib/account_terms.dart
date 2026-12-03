import 'models.dart';

/// Where one customer stands against the terms agreed with them — the day
/// they promised to pay and the credit limit — across the store accounts in
/// view.
///
/// Terms belong to a store account, like the money they are about. A customer
/// buying from two stores is summed up by whichever promise comes first and
/// by everything they owe above a limit, because those are what the
/// wholesaler has to act on.
class AccountStanding {
  const AccountStanding({
    this.promiseDate,
    this.daysUntilPromise,
    this.dueByToday = 0,
    this.overLimitBy = 0,
  });

  /// The earliest promised day among the accounts that still owe money.
  final DateTime? promiseDate;

  /// Calendar days from today to [promiseDate]: 0 today, negative once the
  /// day has passed without the due being cleared. Null with no promise.
  final int? daysUntilPromise;

  /// What is owed at the accounts whose promised day is today or earlier.
  final double dueByToday;

  /// How far the dues stand above their credit limits, summed over the
  /// accounts that have one. Zero when every account is within its limit.
  final double overLimitBy;

  bool get hasPromise => promiseDate != null;

  /// The promised day has arrived or passed: time to collect.
  bool get promiseReached => (daysUntilPromise ?? 1) <= 0;

  /// The promised day passed and the account still owes.
  bool get promiseBroken => (daysUntilPromise ?? 0) < 0;

  bool get isOverLimit => overLimitBy > 0;

  /// Sort key that lists the earliest promise first and customers with no
  /// promise last.
  int get sortDays => daysUntilPromise ?? 1 << 30;
}

/// Calendar days from [from] to [to], counted on dates so a daylight-saving
/// change cannot lose or add a day.
int _calendarDaysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// The standing of every customer who has a promise or is over a limit, by
/// customer id. Customers with neither are left out.
///
/// An account that owes nothing is skipped entirely: a promise is kept once
/// the due is cleared, and nobody is over a limit they do not owe against.
Map<String, AccountStanding> accountStandings({
  required Iterable<StoreCustomer> accounts,
  required LedgerBalances balances,
  required DateTime now,
}) {
  final promise = <String, DateTime>{};
  final dueByToday = <String, List<double>>{};
  final overLimit = <String, List<double>>{};

  for (final account in accounts) {
    final due = balances.dueOfAccount(account.storeId, account.customerId);
    if (due <= 0) continue;
    final id = account.customerId;

    final promised = account.promiseDate;
    if (promised != null) {
      final earliest = promise[id];
      if (earliest == null || _calendarDaysBetween(earliest, promised) < 0) {
        promise[id] = promised;
      }
      if (_calendarDaysBetween(now, promised) <= 0) {
        dueByToday.putIfAbsent(id, () => <double>[]).add(due);
      }
    }

    if (account.hasCreditLimit && due > account.creditLimit) {
      overLimit
          .putIfAbsent(id, () => <double>[])
          .add(sumMoneyAmounts([due, -account.creditLimit]));
    }
  }

  return {
    for (final id in {...promise.keys, ...overLimit.keys})
      id: AccountStanding(
        promiseDate: promise[id],
        daysUntilPromise: promise[id] == null
            ? null
            : _calendarDaysBetween(now, promise[id]!),
        dueByToday: sumMoneyAmounts(dueByToday[id] ?? const <double>[]),
        overLimitBy: sumMoneyAmounts(overLimit[id] ?? const <double>[]),
      ),
  };
}

/// What the dashboard says about promises that have come due: how many
/// customers, and how much they owe at the accounts concerned.
({int customers, double amount}) promisesToCollect(
  Iterable<AccountStanding> standings,
) {
  final reached = standings
      .where((standing) => standing.hasPromise && standing.promiseReached);
  return (
    customers: reached.length,
    amount: sumMoneyAmounts(reached.map((standing) => standing.dueByToday)),
  );
}

/// The due a sale of [saleAmount] would leave, when that is above
/// [creditLimit]; null when there is no limit or the sale stays within it.
double? dueAboveLimit({
  required double currentDue,
  required double saleAmount,
  required double creditLimit,
}) {
  if (creditLimit <= 0 || !saleAmount.isFinite || saleAmount <= 0) return null;
  final after = sumMoneyAmounts([currentDue, saleAmount]);
  return after > creditLimit ? after : null;
}
