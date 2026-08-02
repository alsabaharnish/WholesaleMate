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

LedgerTransaction _sale(double amount, {String customerId = 'customer-1'}) =>
    LedgerTransaction(
      id: 'sale-$amount-$customerId',
      customerId: customerId,
      type: TransactionType.sell,
      description: 'RFL Mug 100ml x 4',
      amount: amount,
      date: DateTime(2026, 8, 1),
    );

LedgerTransaction _payment(double amount, {String customerId = 'customer-1'}) =>
    LedgerTransaction(
      id: 'payment-$amount-$customerId',
      customerId: customerId,
      type: TransactionType.payment,
      description: 'Payment received',
      amount: amount,
      date: DateTime(2026, 8, 2),
      paymentMethod: 'Cash',
    );

void main() {
  group('customerDue', () {
    test('sales increase due and payments reduce due', () {
      final customer = _customer.copyWith(openingBalance: 5000);
      expect(
        customerDue(customer, [_sale(2000), _payment(1000)]),
        6000,
      );
    });

    test('does not display a negative value', () {
      expect(customerDue(_customer, [_payment(1000)]), 0);
    });

    test('ignores transactions belonging to another customer', () {
      final transactions = [
        _sale(2000),
        _sale(9999, customerId: 'someone-else'),
      ];
      expect(customerDue(_customer, transactions), 2000);
    });
  });

  group('customerBalance', () {
    test('keeps the sign so an advance is not lost', () {
      expect(customerBalance(_customer, [_payment(1000)]), -1000);
    });

    test('reports the advance as a positive credit', () {
      expect(customerAdvance(_customer, [_payment(1000)]), 1000);
      expect(customerAdvance(_customer, [_sale(1000)]), 0);
    });
  });

  group('totalOutstandingDue', () {
    test('clamps each customer before summing, not after', () {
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
      final transactions = [
        _sale(1000, customerId: 'owing'),
        _payment(500, customerId: 'advance'),
      ];

      // The advance must not cancel out the other customer's due.
      expect(totalOutstandingDue([owing, advance], transactions), 1000);
    });
  });

  group('LedgerBalances', () {
    const owing = Customer(
      id: 'owing',
      shopName: 'Owing Store',
      ownerName: 'A',
      location: 'Dhaka',
      phone: '01700000001',
      openingBalance: 500,
    );
    const advance = Customer(
      id: 'advance',
      shopName: 'Advance Store',
      ownerName: 'B',
      location: 'Dhaka',
      phone: '01700000002',
    );

    final transactions = [
      _sale(1000, customerId: 'owing'),
      _payment(200, customerId: 'owing'),
      _payment(500, customerId: 'advance'),
      // Belongs to a customer that no longer exists.
      _sale(9999, customerId: 'ghost'),
    ];

    test('matches customerDue for every customer', () {
      final balances = LedgerBalances([owing, advance], transactions);
      for (final customer in [owing, advance]) {
        expect(
          balances.dueOf(customer.id),
          customerDue(customer, transactions),
          reason: customer.shopName,
        );
        expect(
          balances.balanceOf(customer.id),
          customerBalance(customer, transactions),
          reason: customer.shopName,
        );
      }
    });

    test('ignores transactions whose customer was removed', () {
      final balances = LedgerBalances([owing, advance], transactions);
      expect(balances.balanceOf('ghost'), 0);
      expect(balances.totalDue, 1300);
    });

    test('counts only accounts that actually owe money', () {
      final balances = LedgerBalances([owing, advance], transactions);
      expect(balances.accountsWithDue, 1);
    });

    test('sorts highest due first', () {
      final balances = LedgerBalances([advance, owing], transactions);
      final sorted = [advance, owing]..sort(balances.compareByDueDescending);
      expect(sorted.first.id, 'owing');
    });

    test('unknown customers read as zero rather than throwing', () {
      final balances = LedgerBalances(const <Customer>[], const []);
      expect(balances.dueOf('nobody'), 0);
      expect(balances.balanceOf('nobody'), 0);
      expect(balances.totalDue, 0);
    });
  });

  group('WhatsApp reminder message', () {
    // Mirrors the composition in _sendReminder so the wording and the shop
    // sign-off stay locked down.
    String compose(String ownerName, double due, String signature) {
      final closing =
          signature.isEmpty ? 'Dhonnobad.' : 'Dhonnobad,\n\n$signature';
      return 'Assalamualaikum $ownerName bhai,\n\n'
          'Apnar kache amar ${formatMoney(due)} taka pawna ache. '
          'Doya kore payment korar bebostha korben.\n\n$closing';
    }

    test('signs off with the business name after a blank line', () {
      final message = compose('Ali Akbar Khan', 10940, 'Sobuj Store');
      expect(message, endsWith('Dhonnobad,\n\nSobuj Store'));
      expect(message, contains('৳10,940 taka pawna ache'));
    });

    test('closes cleanly when the shop name is not loaded yet', () {
      final message = compose('Ali Akbar Khan', 500, '');
      expect(message, endsWith('Dhonnobad.'));
      expect(message, isNot(contains('Dhonnobad,')));
    });
  });

  group('formatting', () {
    test('formats whole and fractional amounts', () {
      expect(formatMoney(6000), '৳6,000');
      expect(formatMoney(1234.5), '৳1,234.5');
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
