import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';

void main() {
  test('sales increase due and payments reduce due', () {
    const customer = Customer(
      id: 'customer-1',
      shopName: 'Iqbal Store',
      ownerName: 'Md. Iqbal',
      location: 'Dhaka',
      phone: '01700000000',
      openingBalance: 5000,
    );
    final transactions = [
      LedgerTransaction(
        id: 'sale-1',
        customerId: customer.id,
        type: TransactionType.sell,
        description: 'Rice 50kg',
        amount: 2000,
        date: DateTime(2026, 8, 1),
      ),
      LedgerTransaction(
        id: 'payment-1',
        customerId: customer.id,
        type: TransactionType.payment,
        description: 'Payment received',
        amount: 1000,
        date: DateTime(2026, 8, 2),
        paymentMethod: 'Cash',
      ),
    ];

    expect(customerDue(customer, transactions), 6000);
  });

  test('customer due does not display a negative value', () {
    const customer = Customer(
      id: 'customer-1',
      shopName: 'Iqbal Store',
      ownerName: 'Md. Iqbal',
      location: 'Dhaka',
      phone: '01700000000',
    );
    final transactions = [
      LedgerTransaction(
        id: 'payment-1',
        customerId: customer.id,
        type: TransactionType.payment,
        description: 'Advance payment',
        amount: 1000,
        date: DateTime(2026, 8, 2),
        paymentMethod: 'Cash',
      ),
    ];

    expect(customerDue(customer, transactions), 0);
  });
}

