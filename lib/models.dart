import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { sell, payment }

class Customer {
  const Customer({
    required this.id,
    required this.shopName,
    required this.ownerName,
    required this.location,
    required this.phone,
    this.nid = '',
    this.bkashNumber = '',
    this.whatsappNumber = '',
    this.openingBalance = 0,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String shopName;
  final String ownerName;
  final String location;
  final String phone;
  final String nid;
  final String bkashNumber;
  final String whatsappNumber;
  final double openingBalance;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Customer.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Customer(
      id: doc.id,
      shopName: data['shopName'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      location: data['location'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      nid: data['nid'] as String? ?? '',
      bkashNumber: data['bkashNumber'] as String? ?? '',
      whatsappNumber: data['whatsappNumber'] as String? ?? '',
      openingBalance: (data['openingBalance'] as num?)?.toDouble() ?? 0,
      notes: data['notes'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'nid': nid.trim(),
        'bkashNumber': bkashNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'openingBalance': openingBalance,
        'notes': notes.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> toUpdateMap() => {
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'nid': nid.trim(),
        'bkashNumber': bkashNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'openingBalance': openingBalance,
        'notes': notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Customer copyWith({
    String? id,
    String? shopName,
    String? ownerName,
    String? location,
    String? phone,
    String? nid,
    String? bkashNumber,
    String? whatsappNumber,
    double? openingBalance,
    String? notes,
  }) =>
      Customer(
        id: id ?? this.id,
        shopName: shopName ?? this.shopName,
        ownerName: ownerName ?? this.ownerName,
        location: location ?? this.location,
        phone: phone ?? this.phone,
        nid: nid ?? this.nid,
        bkashNumber: bkashNumber ?? this.bkashNumber,
        whatsappNumber: whatsappNumber ?? this.whatsappNumber,
        openingBalance: openingBalance ?? this.openingBalance,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.customerId,
    required this.type,
    required this.description,
    required this.amount,
    required this.date,
    this.paymentMethod = '',
    this.createdAt,
  });

  final String id;
  final String customerId;
  final TransactionType type;
  final String description;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final DateTime? createdAt;

  factory LedgerTransaction.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return LedgerTransaction(
      id: doc.id,
      customerId: data['customerId'] as String? ?? '',
      type: data['type'] == 'payment'
          ? TransactionType.payment
          : TransactionType.sell,
      description: data['description'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: data['paymentMethod'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'customerId': customerId,
        'type': type.name,
        'description': description.trim(),
        'amount': amount,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'paymentMethod': paymentMethod.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };
}

double customerDue(Customer customer, Iterable<LedgerTransaction> transactions) {
  final movement = transactions
      .where((item) => item.customerId == customer.id)
      .fold<double>(
        0,
        (sum, item) => sum +
            (item.type == TransactionType.sell ? item.amount : -item.amount),
      );
  final due = customer.openingBalance + movement;
  return due < 0 ? 0 : due;
}

