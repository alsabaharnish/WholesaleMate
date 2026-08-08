import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { sell, payment }

enum AccountRole { controller, wholesaler }

enum BusinessStatus { pending, active, suspended }

class AppUserProfile {
  const AppUserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.active,
    this.status = 'active',
    this.businessId = '',
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final AccountRole role;
  final bool active;
  final String status;
  final String businessId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isController => role == AccountRole.controller;
  bool get isWholesaler => role == AccountRole.wholesaler;
  bool get isPending => status == 'pending';
  bool get isSuspended => status == 'suspended';

  factory AppUserProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final active = data['active'] as bool? ?? false;
    return AppUserProfile(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      role: data['role'] == 'controller'
          ? AccountRole.controller
          : AccountRole.wholesaler,
      active: active,
      status: data['status'] as String? ?? (active ? 'active' : 'suspended'),
      businessId: data['businessId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

class BusinessAccount {
  const BusinessAccount({
    required this.id,
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.status,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
  final BusinessStatus status;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == BusinessStatus.active;
  bool get isPending => status == BusinessStatus.pending;
  bool get isSuspended => status == BusinessStatus.suspended;

  /// [query] is expected to be trimmed and lower-cased by the caller.
  bool matches(String query) {
    if (query.isEmpty) return true;
    return [businessName, ownerName, email, phone]
        .any((value) => value.toLowerCase().contains(query));
  }

  factory BusinessAccount.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawStatus = data['status'] as String? ?? 'active';
    final status = switch (rawStatus) {
      'active' => BusinessStatus.active,
      'suspended' => BusinessStatus.suspended,
      _ => BusinessStatus.pending,
    };
    return BusinessAccount(
      id: doc.id,
      businessName: data['businessName'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      status: status,
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

class WholesalerInvite {
  const WholesalerInvite({
    required this.id,
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.status,
    this.createdBy = '',
    this.claimedBy = '',
    this.createdAt,
    this.updatedAt,
    this.registeredAt,
  });

  final String id;
  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
  final String status;
  final String createdBy;
  final String claimedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? registeredAt;

  bool get isWaiting => status == 'invited';

  factory WholesalerInvite.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return WholesalerInvite(
      id: doc.id,
      businessName: data['businessName'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      status: data['status'] as String? ?? 'invited',
      createdBy: data['createdBy'] as String? ?? '',
      claimedBy: data['claimedBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      registeredAt: (data['registeredAt'] as Timestamp?)?.toDate(),
    );
  }
}

class Customer {
  const Customer({
    required this.id,
    required this.shopName,
    required this.ownerName,
    required this.location,
    required this.phone,
    this.ownerId = '',
    this.nid = '',
    this.bkashNumber = '',
    this.whatsappNumber = '',
    this.openingBalance = 0,
    this.notes = '',
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String shopName;
  final String ownerName;
  final String location;
  final String phone;
  final String nid;
  final String bkashNumber;
  final String whatsappNumber;
  final double openingBalance;
  final String notes;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => active;

  /// Case-insensitive match used by the customer and due search fields.
  /// [query] is expected to be trimmed and lower-cased by the caller.
  ///
  /// Covers the shop and owner name, every stored contact number, the
  /// location, the notes/description and the ID number, so one search box
  /// finds a shop by whatever the user happens to remember about it. Digits
  /// are also matched against the numbers with separators stripped, so
  /// "01711381637" finds a customer saved as "01711-381637".
  bool matches(String query) {
    if (query.isEmpty) return true;
    final matchedText = [
      shopName,
      ownerName,
      phone,
      location,
      whatsappNumber,
      bkashNumber,
      notes,
      nid,
    ].any((value) => value.toLowerCase().contains(query));
    if (matchedText) return true;

    final digits = query.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return false;
    return [phone, whatsappNumber, bkashNumber].any(
      (value) => value.replaceAll(RegExp(r'\D'), '').contains(digits),
    );
  }

  factory Customer.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Customer.fromMap(id: doc.id, data: data);
  }

  /// Creates a customer from stored data without requiring a document object.
  ///
  /// Customers created before account statuses were introduced have no
  /// `active` field. Treating a missing value as active keeps those existing
  /// stores visible and usable until the wholesaler explicitly deactivates one.
  factory Customer.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return Customer(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      shopName: data['shopName'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      location: data['location'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      nid: data['nid'] as String? ?? '',
      bkashNumber: data['bkashNumber'] as String? ?? '',
      whatsappNumber: data['whatsappNumber'] as String? ?? '',
      openingBalance: (data['openingBalance'] as num?)?.toDouble() ?? 0,
      notes: data['notes'] as String? ?? '',
      active: data['active'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap({required String ownerId}) => {
        'ownerId': ownerId,
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'nid': nid.trim(),
        'bkashNumber': bkashNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'openingBalance': openingBalance,
        'notes': notes.trim(),
        'active': active,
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
        'active': active,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Customer copyWith({
    String? id,
    String? ownerId,
    String? shopName,
    String? ownerName,
    String? location,
    String? phone,
    String? nid,
    String? bkashNumber,
    String? whatsappNumber,
    double? openingBalance,
    String? notes,
    bool? active,
  }) =>
      Customer(
        id: id ?? this.id,
        ownerId: ownerId ?? this.ownerId,
        shopName: shopName ?? this.shopName,
        ownerName: ownerName ?? this.ownerName,
        location: location ?? this.location,
        phone: phone ?? this.phone,
        nid: nid ?? this.nid,
        bkashNumber: bkashNumber ?? this.bkashNumber,
        whatsappNumber: whatsappNumber ?? this.whatsappNumber,
        openingBalance: openingBalance ?? this.openingBalance,
        notes: notes ?? this.notes,
        active: active ?? this.active,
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
    this.ownerId = '',
    this.paymentMethod = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String customerId;
  final TransactionType type;
  final String description;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isSell => type == TransactionType.sell;

  /// Sales increase the receivable, payments reduce it.
  double get signedAmount => isSell ? amount : -amount;

  /// Newest first, using the business date and falling back to the write time
  /// so backdated entries land in the right place in the history.
  static int byNewest(LedgerTransaction a, LedgerTransaction b) {
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    final aCreated = a.createdAt;
    final bCreated = b.createdAt;
    if (aCreated == null && bCreated == null) {
      return b.id.compareTo(a.id);
    }
    if (aCreated == null) return 1;
    if (bCreated == null) return -1;
    final byCreated = bCreated.compareTo(aCreated);
    return byCreated != 0 ? byCreated : b.id.compareTo(a.id);
  }

  factory LedgerTransaction.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return LedgerTransaction.fromMap(id: doc.id, data: data);
  }

  factory LedgerTransaction.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return LedgerTransaction(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      customerId: data['customerId'] as String? ?? '',
      type: data['type'] == 'payment'
          ? TransactionType.payment
          : TransactionType.sell,
      description: data['description'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentMethod: data['paymentMethod'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap({required String ownerId}) => {
        'ownerId': ownerId,
        'customerId': customerId,
        'type': type.name,
        'description': description.trim(),
        'amount': amount,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'paymentMethod': paymentMethod.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// Fields that may be changed after an entry is created.
  ///
  /// The document id, owner and creation timestamp are deliberately omitted so
  /// an edit cannot move an entry to another business or rewrite its origin.
  Map<String, dynamic> toUpdateMap() => {
        'customerId': customerId,
        'type': type.name,
        'description': description.trim(),
        'amount': amount,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'paymentMethod': paymentMethod.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// Copies editable entry data while preserving immutable document metadata.
  LedgerTransaction copyWith({
    String? customerId,
    TransactionType? type,
    String? description,
    double? amount,
    DateTime? date,
    String? paymentMethod,
  }) =>
      LedgerTransaction(
        id: id,
        ownerId: ownerId,
        customerId: customerId ?? this.customerId,
        type: type ?? this.type,
        description: description ?? this.description,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

/// The signed ledger balance. Positive means the customer owes money,
/// negative means the customer has paid in advance.
double customerBalance(
  Customer customer,
  Iterable<LedgerTransaction> transactions,
) {
  final movement = transactions
      .where((item) => item.customerId == customer.id)
      .fold<double>(0, (total, item) => total + item.signedAmount);
  return customer.openingBalance + movement;
}

/// The outstanding due shown in the UI. Advance payments never render as a
/// negative due; use [customerBalance] when the credit itself matters.
double customerDue(
    Customer customer, Iterable<LedgerTransaction> transactions) {
  final balance = customerBalance(customer, transactions);
  return balance < 0 ? 0 : balance;
}

/// Credit a customer holds after paying more than they owe.
double customerAdvance(
  Customer customer,
  Iterable<LedgerTransaction> transactions,
) {
  final balance = customerBalance(customer, transactions);
  return balance < 0 ? -balance : 0;
}

/// Sum of the outstanding dues of every customer.
double totalOutstandingDue(
  Iterable<Customer> customers,
  Iterable<LedgerTransaction> transactions,
) =>
    LedgerBalances(customers, transactions).totalDue;

/// Every customer's balance, computed in a single pass over the ledger.
///
/// [customerBalance] rescans the whole transaction list per customer, so using
/// it inside a sort comparator or a list builder costs
/// O(customers x transactions) on every rebuild. Build this once per frame and
/// look balances up instead.
class LedgerBalances {
  LedgerBalances(
    Iterable<Customer> customers,
    Iterable<LedgerTransaction> transactions,
  ) : _balances = {
          for (final customer in customers)
            customer.id: customer.openingBalance,
        } {
    for (final item in transactions) {
      final current = _balances[item.customerId];
      // Entries whose customer no longer exists are ignored, matching
      // customerDue's per-customer filter.
      if (current != null) {
        _balances[item.customerId] = current + item.signedAmount;
      }
    }
  }

  final Map<String, double> _balances;

  /// Signed balance: positive is a due, negative is an advance.
  double balanceOf(String customerId) => _balances[customerId] ?? 0;

  /// Outstanding due, never negative.
  double dueOf(String customerId) {
    final balance = balanceOf(customerId);
    return balance < 0 ? 0 : balance;
  }

  /// Sum of the outstanding dues, clamped per customer so one shop's advance
  /// cannot mask another shop's debt.
  double get totalDue => _balances.values
      .fold<double>(0, (total, balance) => total + (balance < 0 ? 0 : balance));

  int get accountsWithDue =>
      _balances.values.where((balance) => balance > 0).length;

  /// Dues keyed by customer id, for widgets that take a plain map.
  Map<String, double> get duesById => {
        for (final entry in _balances.entries)
          entry.key: entry.value < 0 ? 0 : entry.value,
      };

  /// Highest due first.
  int compareByDueDescending(Customer a, Customer b) =>
      dueOf(b.id).compareTo(dueOf(a.id));
}

/// A consistent dashboard-only view that excludes inactive customers and all
/// ledger entries linked to them. Keeping this filtering in one model helper
/// prevents counts, recent activity and financial totals from drifting apart.
class ActiveLedgerView {
  factory ActiveLedgerView(
    Iterable<Customer> customers,
    Iterable<LedgerTransaction> transactions,
  ) {
    final activeCustomers =
        customers.where((customer) => customer.isActive).toList();
    final activeIds = {for (final customer in activeCustomers) customer.id};
    final activeTransactions = transactions
        .where((transaction) => activeIds.contains(transaction.customerId))
        .toList();
    return ActiveLedgerView._(activeCustomers, activeTransactions);
  }

  ActiveLedgerView._(this.customers, this.transactions)
      : balances = LedgerBalances(customers, transactions);

  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final LedgerBalances balances;
}
