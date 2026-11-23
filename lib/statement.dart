import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'reports.dart';

int _poisha(double amount) => (amount * 100).round();
double _taka(int poisha) => poisha / 100;

/// One ledger entry on a statement with the balance after it.
class StatementLine {
  const StatementLine({required this.entry, required this.balance});

  final LedgerTransaction entry;

  /// Signed balance after this entry: positive is owed, negative an advance.
  final double balance;
}

/// A customer's account statement at one store, optionally for a period.
///
/// Entries before the period are folded into the balance brought forward,
/// so the closing balance always matches the ledger.
class CustomerStatement {
  const CustomerStatement._({
    required this.customer,
    required this.store,
    required this.businessName,
    required this.range,
    required this.generatedAt,
    required this.broughtForward,
    required this.lines,
    required this.sales,
    required this.payments,
  });

  factory CustomerStatement.build({
    required Customer customer,
    required Store store,
    required String businessName,
    required double openingBalance,
    required Iterable<LedgerTransaction> transactions,
    required DateTime generatedAt,
    DayRange? range,
  }) {
    // Oldest first, using the same ordering as the ledger.
    final ordered = transactions
        .where((item) =>
            item.customerId == customer.id && item.storeId == store.id)
        .toList()
      ..sort(LedgerTransaction.byNewest);
    final chronological = ordered.reversed;

    var balance = _poisha(openingBalance);
    var broughtForward = balance;
    var sales = 0;
    var payments = 0;
    final lines = <StatementLine>[];
    for (final item in chronological) {
      final amount = _poisha(item.amount);
      balance += item.isSell ? amount : -amount;
      if (range != null && range.start.isAfter(item.date)) {
        broughtForward = balance;
        continue;
      }
      if (range != null && !range.contains(item.date)) continue;
      if (item.isSell) {
        sales += amount;
      } else {
        payments += amount;
      }
      lines.add(StatementLine(entry: item, balance: _taka(balance)));
    }

    return CustomerStatement._(
      customer: customer,
      store: store,
      businessName: businessName,
      range: range,
      generatedAt: generatedAt,
      broughtForward: _taka(broughtForward),
      lines: lines,
      sales: _taka(sales),
      payments: _taka(payments),
    );
  }

  final Customer customer;
  final Store store;
  final String businessName;

  /// Null for the whole account history.
  final DayRange? range;
  final DateTime generatedAt;

  /// Balance before the first line: the opening balance plus any earlier
  /// entries when a period is chosen.
  final double broughtForward;
  final List<StatementLine> lines;
  final double sales;
  final double payments;

  double get closing =>
      _taka(_poisha(broughtForward) + _poisha(sales) - _poisha(payments));

  /// Human description of the period, e.g. `1 Nov 2026 – 23 Nov 2026`, in
  /// the app language.
  String get periodLabel {
    final range = this.range;
    if (range == null) {
      return L10n.current.statementAllEntriesTo(formatDate(generatedAt));
    }
    return formatDateRange(range.start, range.end);
  }

  /// `৳500 due`, `৳200 advance` or `Settled`, in the app language.
  static String describeBalance(double balance) {
    final l10n = L10n.current;
    if (balance > 0) return l10n.statementAmountDue(formatMoney(balance));
    if (balance < 0) return l10n.statementAmountAdvance(formatMoney(-balance));
    return l10n.commonSettled;
  }

  /// A short statement for WhatsApp or SMS, in the app language. Long
  /// histories list only the latest [maxEntries] entries; the totals always
  /// cover the full period.
  String toText({int maxEntries = 20}) {
    final l10n = L10n.current;
    final from = businessName.trim().isEmpty
        ? store.storeName
        : '${businessName.trim()} · ${store.storeName}';
    final buffer = StringBuffer()
      ..writeln('*${l10n.statementTitleFor(customer.shopName)}*')
      ..writeln(from)
      ..writeln(periodLabel)
      ..writeln()
      ..writeln(
          l10n.statementTextBroughtForward(describeBalance(broughtForward)))
      ..writeln(l10n.statementTextSales(formatMoney(sales)))
      ..writeln(l10n.statementTextPayments(formatMoney(payments)))
      ..writeln('*${l10n.statementTextBalance(describeBalance(closing))}*');
    if (lines.isNotEmpty) {
      buffer.writeln();
      final shown = lines.length > maxEntries
          ? lines.sublist(lines.length - maxEntries)
          : lines;
      if (shown.length < lines.length) {
        buffer.writeln(l10n.statementTextLatest(
          formatCount(shown.length),
          formatCount(lines.length),
        ));
      }
      for (final line in shown) {
        final entry = line.entry;
        buffer.writeln(
          '${formatDate(entry.date)} · '
          '${entry.isSell ? l10n.commonSale : l10n.commonPayment} '
          '${formatMoney(entry.amount)} → ${describeBalance(line.balance)}',
        );
      }
    }
    buffer
      ..writeln()
      ..write(l10n.statementTextGenerated(formatDate(generatedAt)));
    return buffer.toString();
  }
}

/// Quotes a CSV field and neutralises spreadsheet formulas, so a customer
/// name such as `=HYPERLINK(...)` is shown as text instead of executed.
String csvField(Object? value) {
  var text = value?.toString() ?? '';
  if (value is String && text.isNotEmpty && '=+-@\t\r'.contains(text[0])) {
    text = "'$text";
  }
  final needsQuotes = text.contains(RegExp(r'[",\r\n]')) ||
      text.startsWith(' ') ||
      text.endsWith(' ');
  return needsQuotes ? '"${text.replaceAll('"', '""')}"' : text;
}

String _csv(List<List<Object?>> rows) =>
    // A byte-order mark makes Excel open UTF-8 correctly, keeping Bangla
    // names and the Taka sign readable.
    '﻿${rows.map((row) => row.map(csvField).join(',')).join('\r\n')}\r\n';

String _amount(double value) => value.toStringAsFixed(2);

String _isoDate(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Ledger entries as CSV, newest first, with sale and payment columns.
String entriesCsv(
  Iterable<LedgerTransaction> entries, {
  required Map<String, Customer> customers,
  required Map<String, String> storeNames,
}) {
  final rows = <List<Object?>>[
    [
      'Date',
      'Store',
      'Customer',
      'Owner',
      'Type',
      'Description',
      'Payment method',
      'Sale',
      'Payment',
    ],
  ];
  for (final entry in [...entries]..sort(LedgerTransaction.byNewest)) {
    final customer = customers[entry.customerId];
    rows.add([
      _isoDate(entry.date),
      storeNames[entry.storeId] ?? '',
      customer?.shopName ?? '',
      customer?.ownerName ?? '',
      entry.isSell ? 'Sale' : 'Payment',
      entry.description,
      entry.paymentMethod,
      entry.isSell ? _amount(entry.amount) : '',
      entry.isSell ? '' : _amount(entry.amount),
    ]);
  }
  return _csv(rows);
}

/// Customers with contact details and what they owe in the current view.
String customersCsv(
  Iterable<Customer> customers, {
  required LedgerBalances balances,
  required Map<String, List<String>> storeNamesByCustomer,
}) {
  final rows = <List<Object?>>[
    [
      'Shop',
      'Owner',
      'Phone',
      'WhatsApp',
      'Location',
      'Stores',
      'Status',
      'Due',
      'Advance',
    ],
  ];
  final sorted = [...customers]..sort(
      (a, b) => a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase()));
  for (final customer in sorted) {
    rows.add([
      customer.shopName,
      customer.ownerName,
      customer.phone,
      customer.whatsappNumber,
      customer.location,
      (storeNamesByCustomer[customer.id] ?? const []).join('; '),
      customer.isActive ? 'Active' : 'Inactive',
      _amount(balances.dueOf(customer.id)),
      _amount(balances.advanceOf(customer.id)),
    ]);
  }
  return _csv(rows);
}

/// A file name that sorts by date, e.g. `wholesalemate-entries-2026-11-23`.
String exportFileName(String kind, DateTime when, String extension) =>
    'wholesalemate-$kind-${_isoDate(when)}.$extension';
