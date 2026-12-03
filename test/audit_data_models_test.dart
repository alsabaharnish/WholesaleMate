import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/models.dart';

void main() {
  group('legacy and malformed documents', () {
    test('a field of the wrong type does not throw while parsing', () {
      final entry = LedgerTransaction.fromMap(id: 'bad', data: {
        'ownerId': 'owner',
        'storeId': 'store',
        'customerId': 42,
        'type': 'payment',
        'description': null,
        'amount': '1250.50',
        'date': '2026-01-01',
        'paymentMethod': 7,
        'createdAt': 'yesterday',
      });
      expect(entry.amount, 1250.5);
      expect(entry.customerId, '42');
      expect(entry.description, '');
      expect(entry.createdAt, isNull);

      final customer = Customer.fromMap(id: 'c', data: {
        'shopName': 'Shop',
        'phone': 1711381637,
        'active': 'yes',
        'createdAt': 123,
      });
      expect(customer.phone, '1711381637');
      expect(customer.isActive, isTrue);

      final store = Store.fromMap(id: 's', data: {'status': 1});
      expect(store.status, StoreStatus.pending);
      final request = StoreRequest.fromMap(id: 'r', data: {'status': true});
      expect(request.status, StoreRequestStatus.pending);
    });

    test('an unusable stored amount cannot take every balance down with it',
        () {
      final account = StoreCustomer.fromMap({
        'storeId': 'store',
        'customerId': 'customer',
        'openingBalance': double.nan,
      });
      final entries = [
        LedgerTransaction.fromMap(id: 'a', data: {
          'storeId': 'store',
          'customerId': 'customer',
          'type': 'sell',
          'amount': double.infinity,
        }),
        LedgerTransaction.fromMap(id: 'b', data: {
          'storeId': 'store',
          'customerId': 'customer',
          'type': 'sell',
          'amount': 300,
        }),
      ];
      final balances = LedgerBalances([account], entries);
      expect(balances.dueOfAccount('store', 'customer'), 300);
    });

    test('an entry without a business date keeps its write date', () {
      final written = DateTime(2025, 6, 1, 14, 30);
      final entry = LedgerTransaction.fromMap(id: 'old', data: {
        'amount': 10,
        'createdAt': Timestamp.fromDate(written),
      });
      expect(entry.date, written);
    });
  });

  group('Bangla digits in saved numbers', () {
    test('search finds a number saved with Bangla digits', () {
      const customer = Customer(
        id: 'c',
        shopName: 'Bondon Store',
        ownerName: 'Owner',
        location: 'Dhaka',
        phone: '০১৭১১-৩৮১৬৩৭',
      );
      expect(customer.matches(normalizeSearchQuery('01711381637')), isTrue);
      expect(customer.matches(normalizeSearchQuery('০১৭১১৩৮১')), isTrue);
    });

    test('search finds a name or place written with Bangla digits', () {
      const customer = Customer(
        id: 'c',
        shopName: 'রহিম স্টোর ২',
        ownerName: 'Rahim',
        location: 'রোড ৫, মিরপুর',
        phone: '01711381637',
      );
      expect(customer.matches(normalizeSearchQuery('স্টোর ২')), isTrue);
      expect(customer.matches(normalizeSearchQuery('রোড ৫')), isTrue);
    });

    test('a name with a number in it does not match every phone', () {
      const customer = Customer(
        id: 'c',
        shopName: 'Bondon Store',
        ownerName: 'Owner',
        location: 'Dhaka',
        phone: '01722222222',
      );
      // "2" is in the phone, but the query is a name, not a number.
      expect(customer.matches(normalizeSearchQuery('Road 2')), isFalse);
      expect(customer.matches(normalizeSearchQuery('Bondon Store 2')), isFalse);
      // A number with separators still matches the stored number.
      expect(customer.matches(normalizeSearchQuery('0172-2222')), isTrue);
      expect(customer.matches(normalizeSearchQuery('01722 222')), isTrue);
    });

    test('message links work for numbers saved with Bangla digits', () {
      expect(normalizeBangladeshPhone('০১৭১১-৩৮১৬৩৭'), '8801711381637');
    });

    test('a 00 international prefix is read like +', () {
      expect(normalizeBangladeshPhone('00880 1711-381637'), '8801711381637');
      expect(normalizeBangladeshPhone('+880 1711-381637'), '8801711381637');
      expect(normalizeBangladeshPhone('01711381637'), '8801711381637');
    });

    test('a trunk 0 typed after the country code is dropped', () {
      expect(normalizeBangladeshPhone('+880 01711-381637'), '8801711381637');
      expect(normalizeBangladeshPhone('0088001711381637'), '8801711381637');
    });

    test('a number abroad keeps its own country code', () {
      // "1…" without a plus is a local mobile missing its trunk 0.
      expect(normalizeBangladeshPhone('1711381637'), '8801711381637');
      // With one, it is a complete number in another country.
      expect(normalizeBangladeshPhone('+1 415 555 2671'), '14155552671');
      expect(normalizeBangladeshPhone('001 415 555 2671'), '14155552671');
      expect(normalizeBangladeshPhone('+91 98765 43210'), '919876543210');
      expect(normalizeBangladeshPhone('+৯৭১ ৫০ ১২৩ ৪৫৬৭'), '971501234567');
      // A stray plus before a local number is still a local number.
      expect(normalizeBangladeshPhone('+01711381637'), '8801711381637');
    });
  });

  test('day labels count calendar days, not 24-hour periods', () {
    // Each pair is one calendar day apart. In a zone with daylight saving the
    // first spans a 23-hour day and the second a 25-hour day; in any zone the
    // labels must not depend on that.
    expect(
      formatDayLabel(DateTime(2026, 3, 8, 12),
          now: DateTime(2026, 3, 9, 0, 30)),
      'Yesterday',
    );
    expect(
      formatDayLabel(DateTime(2026, 3, 29, 9), now: DateTime(2026, 3, 30, 8)),
      'Yesterday',
    );
    expect(
      formatDayLabel(DateTime(2026, 11, 1, 9), now: DateTime(2026, 11, 2, 23)),
      'Yesterday',
    );
    expect(
      formatDayLabel(DateTime(2026, 11, 2, 1), now: DateTime(2026, 11, 2, 23)),
      'Today',
    );
  });
}
