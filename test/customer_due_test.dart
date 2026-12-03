import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/models.dart';

const _customer = Customer(
  id: 'customer-1',
  shopName: 'Iqbal Store',
  ownerName: 'Md. Iqbal',
  location: 'Dhaka',
  phone: '01700000000',
);

const _storeId = 'khan-glass';

StoreCustomer _account(
  double opening, {
  String customerId = 'customer-1',
  String storeId = _storeId,
}) =>
    StoreCustomer(
      storeId: storeId,
      customerId: customerId,
      openingBalance: opening,
    );

LedgerTransaction _sale(
  double amount, {
  String customerId = 'customer-1',
  String storeId = _storeId,
}) =>
    LedgerTransaction(
      id: 'sale-$amount-$customerId-$storeId',
      storeId: storeId,
      customerId: customerId,
      type: TransactionType.sell,
      description: 'RFL Mug 100ml x 4',
      amount: amount,
      date: DateTime(2026, 8, 1),
    );

LedgerTransaction _payment(
  double amount, {
  String customerId = 'customer-1',
  String storeId = _storeId,
}) =>
    LedgerTransaction(
      id: 'payment-$amount-$customerId-$storeId',
      storeId: storeId,
      customerId: customerId,
      type: TransactionType.payment,
      description: 'Payment received',
      amount: amount,
      date: DateTime(2026, 8, 2),
      paymentMethod: 'Cash',
    );

void main() {
  group('storeAccountDue', () {
    test('sales increase due and payments reduce due', () {
      expect(
        storeAccountDue(_account(5000), [_sale(2000), _payment(1000)]),
        6000,
      );
    });

    test('does not display a negative value', () {
      expect(storeAccountDue(_account(0), [_payment(1000)]), 0);
    });

    test('ignores transactions belonging to another customer', () {
      final transactions = [
        _sale(2000),
        _sale(9999, customerId: 'someone-else'),
      ];
      expect(storeAccountDue(_account(0), transactions), 2000);
    });

    test('ignores the same customer at another store', () {
      final transactions = [
        _sale(2000),
        _sale(9999, storeId: 'khan-musical'),
      ];
      expect(storeAccountDue(_account(0), transactions), 2000);
    });
  });

  group('storeAccountBalance', () {
    test('preserves legacy fractional poisha without rounding stored balances',
        () {
      final account = _account(0.005);
      final transactions = [_sale(0.004), _payment(0.003)];
      final balances = LedgerBalances([account], transactions);

      expect(storeAccountBalance(account, transactions), 0.006);
      expect(balances.balanceOfAccount(_storeId, 'customer-1'), 0.006);
      expect(balances.totalDue, 0.006);
      expect(sumMoneyAmounts([1e-10, 2e-10, -3e-10]), 0);
    });

    test('fully paid fractional sales leave neither debt nor advance', () {
      final account = _account(0);
      final transactions = [_sale(0.10), _sale(0.20), _payment(0.30)];
      final balances = LedgerBalances([account], transactions);

      expect(storeAccountBalance(account, transactions), 0);
      expect(storeAccountDue(account, transactions), 0);
      expect(storeAccountAdvance(account, transactions), 0);
      expect(balances.balanceOf('customer-1'), 0);
      expect(balances.totalDue, 0);
      expect(balances.advanceOf('customer-1'), 0);
      expect(balances.accountsWithDue, 0);
      expect(balances.customersWithDue, 0);
    });

    test('fractional opening balance and repeated entries remain exact', () {
      final account = _account(0.10);
      final transactions = [
        for (var i = 0; i < 1000; i++) _sale(0.01),
        _payment(10),
      ];
      final balances = LedgerBalances([account], transactions);

      expect(storeAccountBalance(account, transactions), 0.10);
      expect(balances.balanceOfAccount(_storeId, 'customer-1'), 0.10);
      expect(balances.dueOfStore(_storeId), 0.10);
    });

    test('keeps the sign so an advance is not lost', () {
      expect(storeAccountBalance(_account(0), [_payment(1000)]), -1000);
    });

    test('reports the advance as a positive credit', () {
      expect(storeAccountAdvance(_account(0), [_payment(1000)]), 1000);
      expect(storeAccountAdvance(_account(0), [_sale(1000)]), 0);
    });
  });

  group('totalOutstandingDue', () {
    test('clamps each account before summing, not after', () {
      final accounts = [
        _account(0, customerId: 'owing'),
        _account(0, customerId: 'advance'),
      ];
      final transactions = [
        _sale(1000, customerId: 'owing'),
        _payment(500, customerId: 'advance'),
      ];

      // The advance must not cancel out the other customer's due.
      expect(totalOutstandingDue(accounts, transactions), 1000);
    });
  });

  group('LedgerBalances', () {
    const owing = Customer(
      id: 'owing',
      shopName: 'Owing Store',
      ownerName: 'A',
      location: 'Dhaka',
      phone: '01700000001',
    );
    const advance = Customer(
      id: 'advance',
      shopName: 'Advance Store',
      ownerName: 'B',
      location: 'Dhaka',
      phone: '01700000002',
    );

    final accounts = [
      _account(500, customerId: 'owing'),
      _account(0, customerId: 'advance'),
    ];

    final transactions = [
      _sale(1000, customerId: 'owing'),
      _payment(200, customerId: 'owing'),
      _payment(500, customerId: 'advance'),
      // Belongs to a customer that no longer exists.
      _sale(9999, customerId: 'ghost'),
    ];

    test('matches storeAccountDue for every account', () {
      final balances = LedgerBalances(accounts, transactions);
      for (final account in accounts) {
        expect(
          balances.dueOfAccount(account.storeId, account.customerId),
          storeAccountDue(account, transactions),
          reason: account.customerId,
        );
        expect(
          balances.balanceOfAccount(account.storeId, account.customerId),
          storeAccountBalance(account, transactions),
          reason: account.customerId,
        );
      }
    });

    test('ignores transactions whose account does not exist', () {
      final balances = LedgerBalances(accounts, transactions);
      expect(balances.balanceOf('ghost'), 0);
      expect(balances.totalDue, 1300);
    });

    test('counts only accounts that actually owe money', () {
      final balances = LedgerBalances(accounts, transactions);
      expect(balances.accountsWithDue, 1);
    });

    test('sorts highest due first', () {
      final balances = LedgerBalances(accounts.reversed, transactions);
      final sorted = [advance, owing]..sort(balances.compareByDueDescending);
      expect(sorted.first.id, 'owing');
    });

    test('unknown customers read as zero rather than throwing', () {
      final balances = LedgerBalances(const <StoreCustomer>[], const []);
      expect(balances.dueOf('nobody'), 0);
      expect(balances.balanceOf('nobody'), 0);
      expect(balances.totalDue, 0);
    });
  });

  group('a customer buying from two stores', () {
    const bondon = Customer(
      id: 'bondon',
      shopName: 'Bondon Store',
      ownerName: 'Bondon',
      location: 'Dhaka',
      phone: '01700000009',
    );
    const glass = Store(
      id: 'khan-glass',
      storeName: 'Khan Glass',
      ownerName: 'Khan',
      location: 'Dhaka',
      phone: '01700000000',
      status: StoreStatus.active,
    );
    const musical = Store(
      id: 'khan-musical',
      storeName: 'Khan Musical',
      ownerName: 'Khan',
      location: 'Dhaka',
      phone: '01700000000',
      status: StoreStatus.active,
    );

    final accounts = [
      _account(5000, customerId: 'bondon'),
      _account(0, customerId: 'bondon', storeId: 'khan-musical'),
    ];
    final transactions = [
      _sale(15000, customerId: 'bondon'),
      _sale(8000, customerId: 'bondon', storeId: 'khan-musical'),
    ];

    test('keeps each store ledger separate', () {
      final balances = LedgerBalances(accounts, transactions);
      expect(balances.dueOfAccount('khan-glass', 'bondon'), 20000);
      expect(balances.dueOfAccount('khan-musical', 'bondon'), 8000);
    });

    test('a store view shows only that store money', () {
      final view = LedgerView(
        stores: const [glass, musical],
        customers: const [bondon],
        accounts: accounts,
        transactions: transactions,
        storeId: 'khan-glass',
      );
      expect(view.transactions.length, 1);
      expect(view.balances.totalDue, 20000);
      expect(view.totalSales, 15000);
    });

    test('the combined view sums the stores without merging them', () {
      final view = LedgerView(
        stores: const [glass, musical],
        customers: const [bondon],
        accounts: accounts,
        transactions: transactions,
      );
      expect(view.balances.totalDue, 28000);
      expect(view.balances.dueOf('bondon'), 28000);
      // One shared identity, two store accounts.
      expect(view.customers.length, 1);
      expect(view.balances.accountsWithDue, 2);
      expect(view.balances.customersWithDue, 1);
    });

    test('an advance at one store never hides a due at another', () {
      final view = LedgerView(
        stores: const [glass, musical],
        customers: const [bondon],
        accounts: accounts,
        transactions: [
          _sale(15000, customerId: 'bondon'),
          _payment(3000, customerId: 'bondon', storeId: 'khan-musical'),
        ],
      );
      // Khan Glass is owed 20,000 while Khan Musical holds 3,000 of credit.
      expect(view.balances.dueOf('bondon'), 20000);
      expect(view.balances.balanceOf('bondon'), 17000);
      expect(view.balances.advanceOf('bondon'), 3000);
    });

    test('a suspended store is excluded from the combined view', () {
      final view = LedgerView(
        stores: [glass, musical.copyWith(status: StoreStatus.suspended)],
        customers: const [bondon],
        accounts: accounts,
        transactions: transactions,
      );
      expect(view.balances.totalDue, 20000);
      expect(view.stores.length, 1);
    });

    test('a suspended store is still readable on its own', () {
      final view = LedgerView(
        stores: [glass, musical.copyWith(status: StoreStatus.suspended)],
        customers: const [bondon],
        accounts: accounts,
        transactions: transactions,
        storeId: 'khan-musical',
      );
      expect(view.balances.totalDue, 8000);
    });

    test('store performance splits the totals per store', () {
      final view = LedgerView(
        stores: const [glass, musical],
        customers: const [bondon],
        accounts: accounts,
        transactions: transactions,
      );
      final rows = view.storePerformance;
      expect(rows.first.store.id, 'khan-glass');
      expect(rows.first.due, 20000);
      expect(rows.last.store.id, 'khan-musical');
      expect(rows.last.due, 8000);
      expect(
        rows.fold<double>(0, (total, row) => total + row.due),
        view.balances.totalDue,
      );
    });
  });

  group('WhatsApp reminder message', () {
    test('signs off with the business name after a blank line', () {
      final message = composeDueReminder(
        ownerName: 'Ali Akbar Khan',
        due: 10940,
        businessName: 'Sobuj Store',
      );
      expect(message, endsWith('Dhonnobad,\n\nSobuj Store'));
      expect(message, contains('৳10,940 taka pawna ache'));
    });

    test('closes cleanly when the shop name is not loaded yet', () {
      final message = composeDueReminder(
        ownerName: 'Ali Akbar Khan',
        due: 500,
        businessName: '',
      );
      expect(message, endsWith('Dhonnobad.'));
      expect(message, isNot(contains('Dhonnobad,')));
    });
  });

  group('formatting', () {
    test('formats whole and fractional amounts', () {
      expect(formatMoney(6000), '৳6,000');
      expect(formatMoney(1234.5), '৳1,234.50');
      expect(formatMoney(0), '৳0');
    });

    test('compacts only large amounts', () {
      expect(formatCompactMoney(99999), '৳99,999');
      expect(formatCompactMoney(1200000), '৳1.2M');
    });

    test('prepares amounts for text inputs', () {
      expect(formatAmountForInput(0), '');
      expect(formatAmountForInput(5000), '5000');
      expect(formatAmountForInput(1250.5), '1250.5');
    });

    test('normalises Bangladeshi mobile numbers for wa.me links', () {
      expect(normalizeBangladeshPhone('01712-345678'), '8801712345678');
      expect(normalizeBangladeshPhone('+8801712345678'), '8801712345678');
      expect(normalizeBangladeshPhone('1712345678'), '8801712345678');
      expect(normalizeBangladeshPhone(''), '');
    });

    test('labels recent days in a friendly way', () {
      final now = DateTime(2026, 8, 2);
      expect(formatDayLabel(now, now: now), 'Today');
      expect(formatDayLabel(DateTime(2026, 8, 1), now: now), 'Yesterday');
      expect(formatDayLabel(DateTime(2025, 8, 1), now: now), '01 Aug 2025');
    });

    test('initialOf survives empty names', () {
      expect(initialOf('Iqbal Store'), 'I');
      expect(initialOf('   '), '?');
      expect(initialOf('👩🏽‍💼 Trading'), '👩🏽‍💼');
      expect(initialOf('মোশারফ'), 'মো');
    });
  });

  group('search', () {
    test('matches customers on any contact field', () {
      final customer = _customer.copyWith(location: 'Mirpur');
      expect(customer.matches('iqbal'), isTrue);
      expect(customer.matches('mirpur'), isTrue);
      expect(customer.matches('01700'), isTrue);
      expect(customer.matches('unrelated'), isFalse);
      expect(customer.matches(''), isTrue);
    });

    test('matches the shop name, the note and the contact number', () {
      final customer = _customer.copyWith(
        shopName: 'Sobuj Store',
        notes: 'Pays every Friday',
        phone: '01711381637',
      );
      expect(customer.matches('sobuj'), isTrue, reason: 'shop name');
      expect(customer.matches('friday'), isTrue, reason: 'note/description');
      expect(customer.matches('01711381637'), isTrue, reason: 'contact number');
    });

    test('finds a number typed without the saved separators', () {
      final customer = _customer.copyWith(phone: '01711-381637');
      expect(customer.matches('01711381637'), isTrue);
      expect(customer.matches('381637'), isTrue);
    });

    test('searches the alternate payment numbers too', () {
      final customer = _customer.copyWith(
        bkashNumber: '01999888777',
        whatsappNumber: '01888777666',
      );
      expect(customer.matches('01999888777'), isTrue);
      expect(customer.matches('01888777666'), isTrue);
      expect(customer.matches('01555444333'), isFalse);
    });
  });
}
