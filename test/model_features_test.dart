import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';

Map<String, dynamic> _customerData({bool? active}) => {
      'ownerId': 'wholesaler-1',
      'shopName': 'Iqbal Store',
      'ownerName': 'Md. Iqbal',
      'location': 'Dhaka',
      'phone': '01700000000',
      'nid': '',
      'bkashNumber': '',
      'whatsappNumber': '',
      'openingBalance': 100,
      'notes': '',
      if (active != null) 'active': active,
    };

const _customer = Customer(
  id: 'customer-1',
  ownerId: 'wholesaler-1',
  shopName: 'Iqbal Store',
  ownerName: 'Md. Iqbal',
  location: 'Dhaka',
  phone: '01700000000',
);

LedgerTransaction _sale({
  String id = 'entry-1',
  String customerId = 'customer-1',
  double amount = 500,
}) =>
    LedgerTransaction(
      id: id,
      ownerId: 'wholesaler-1',
      storeId: 'store-1',
      customerId: customerId,
      type: TransactionType.sell,
      description: 'Rice x 5',
      amount: amount,
      date: DateTime(2026, 8, 8),
      createdAt: DateTime(2026, 8, 8, 10),
      updatedAt: DateTime(2026, 8, 8, 10),
    );

void main() {
  group('Customer active status', () {
    test('legacy stored customers without a status remain active', () {
      final customer = Customer.fromMap(
        id: 'customer-1',
        data: _customerData(),
      );

      expect(customer.active, isTrue);
      expect(customer.isActive, isTrue);
    });

    test('stored inactive status is parsed and survives copies', () {
      final createdAt = DateTime(2026, 8, 1);
      final updatedAt = DateTime(2026, 8, 2);
      final customer = Customer(
        id: 'customer-1',
        ownerId: 'wholesaler-1',
        shopName: 'Iqbal Store',
        ownerName: 'Md. Iqbal',
        location: 'Dhaka',
        phone: '01700000000',
        active: false,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final renamed = customer.copyWith(shopName: 'Iqbal Traders');

      expect(renamed.active, isFalse);
      expect(renamed.id, customer.id);
      expect(renamed.ownerId, customer.ownerId);
      expect(renamed.createdAt, same(createdAt));
      expect(renamed.updatedAt, same(updatedAt));
      expect(
        Customer.fromMap(id: customer.id, data: _customerData(active: false))
            .active,
        isFalse,
      );
    });

    test('create map persists status; update map leaves status and ownership',
        () {
      final customer = _customer.copyWith(active: false);

      final create = customer.toCreateMap(ownerId: customer.ownerId);
      final update = customer.toUpdateMap();

      expect(create['active'], isFalse);
      expect(update, isNot(contains('active')));
      expect(update, isNot(contains('ownerId')));
      expect(update, isNot(contains('createdAt')));
      expect(update['updatedAt'], isA<FieldValue>());
    });
  });

  group('LedgerTransaction editing', () {
    test('copyWith changes entry data but preserves immutable metadata', () {
      final original = _sale();

      final edited = original.copyWith(
        customerId: 'customer-2',
        type: TransactionType.payment,
        description: 'Payment received',
        amount: 275,
        date: DateTime(2026, 8, 7),
        paymentMethod: 'Cash',
      );

      expect(edited.id, original.id);
      expect(edited.ownerId, original.ownerId);
      expect(edited.createdAt, same(original.createdAt));
      expect(edited.updatedAt, same(original.updatedAt));
      expect(edited.customerId, 'customer-2');
      expect(edited.type, TransactionType.payment);
      expect(edited.amount, 275);
    });

    test('create and update maps include edit time but protect origin', () {
      final transaction = _sale().copyWith(description: '  Rice x 10  ');

      final create = transaction.toCreateMap(ownerId: transaction.ownerId);
      final update = transaction.toUpdateMap();

      expect(create['createdAt'], isA<FieldValue>());
      expect(create['updatedAt'], isA<FieldValue>());
      expect(update['updatedAt'], isA<FieldValue>());
      expect(update['description'], 'Rice x 10');
      expect(update, isNot(contains('ownerId')));
      expect(update, isNot(contains('createdAt')));
      expect(update, isNot(contains('id')));
    });

    test('updatedAt is read from stored entry data', () {
      final createdAt = DateTime(2026, 8, 8, 10);
      final updatedAt = DateTime(2026, 8, 8, 12);

      final transaction = LedgerTransaction.fromMap(
        id: 'entry-1',
        data: {
          'ownerId': 'wholesaler-1',
          'customerId': 'customer-1',
          'type': 'sell',
          'description': 'Rice x 5',
          'amount': 500,
          'date': Timestamp.fromDate(DateTime(2026, 8, 8)),
          'paymentMethod': '',
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': Timestamp.fromDate(updatedAt),
        },
      );

      expect(transaction.createdAt, createdAt);
      expect(transaction.updatedAt, updatedAt);
    });

    test('replacing an entry updates balances once instead of double-counting',
        () {
      const secondCustomer = Customer(
        id: 'customer-2',
        ownerId: 'wholesaler-1',
        shopName: 'Rahman Store',
        ownerName: 'Mr. Rahman',
        location: 'Dhaka',
        phone: '01800000000',
      );
      final original = _sale(amount: 500);
      final edited = original.copyWith(
        customerId: secondCustomer.id,
        type: TransactionType.payment,
        description: 'Payment received',
        amount: 200,
        paymentMethod: 'Cash',
      );
      final entries = [
        for (final item in [original])
          if (item.id == edited.id) edited else item,
      ];
      final balances = LedgerBalances(
        [
          const StoreCustomer(storeId: 'store-1', customerId: 'customer-1'),
          StoreCustomer(storeId: 'store-1', customerId: secondCustomer.id),
        ],
        entries,
      );

      expect(entries, hasLength(1));
      expect(balances.balanceOf(_customer.id), 0);
      expect(balances.balanceOf(secondCustomer.id), -200);
      expect(balances.totalDue, 0);
    });
  });

  test('active ledger view removes inactive customers and their entries', () {
    final inactive = _customer.copyWith(
      id: 'customer-inactive',
      shopName: 'Archived Store',
      active: false,
    );
    final activeSale = _sale(amount: 500);
    final inactiveSale = _sale(
      id: 'inactive-entry',
      customerId: inactive.id,
      amount: 9000,
    );

    final view = LedgerView(
      stores: const [
        Store(
          id: 'store-1',
          storeName: 'Khan Glass',
          ownerName: 'Khan',
          location: 'Dhaka',
          phone: '01700000000',
          status: StoreStatus.active,
        ),
      ],
      customers: [_customer, inactive],
      accounts: [
        const StoreCustomer(storeId: 'store-1', customerId: 'customer-1'),
        StoreCustomer(storeId: 'store-1', customerId: inactive.id),
      ],
      transactions: [inactiveSale, activeSale],
      activeOnly: true,
    );

    expect(view.customers.map((item) => item.id), [_customer.id]);
    expect(view.transactions.map((item) => item.id), [activeSale.id]);
    expect(view.balances.totalDue, 500);
  });
}
