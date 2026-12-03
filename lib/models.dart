import 'package:cloud_firestore/cloud_firestore.dart';

import 'formatting.dart' show asciiDigits;

/// Sums stored decimal amounts without binary floating-point remainders.
/// Existing records with more than two decimal places retain their value;
/// new writes are separately validated to use at most two decimal places.
double sumMoneyAmounts(Iterable<num> amounts) => amounts
    .fold<_DecimalAmount>(
      _DecimalAmount.zero,
      (total, amount) => total + _DecimalAmount.from(amount),
    )
    .toDouble();

/// Decimal coefficients keep both whole poisha and legacy fractional poisha
/// exact while accumulating. Convert to double only at the display boundary.
class _DecimalAmount {
  const _DecimalAmount._(this.units, this.scale);

  static final zero = _DecimalAmount._(BigInt.zero, 0);
  static final _ten = BigInt.from(10);

  factory _DecimalAmount.from(num amount) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Must be finite.');
    }
    final parts = amount.toString().toLowerCase().split('e');
    final mantissa = parts.first;
    final exponent = parts.length == 1 ? 0 : int.parse(parts[1]);
    final point = mantissa.indexOf('.');
    final decimals = point < 0 ? 0 : mantissa.length - point - 1;
    var units = BigInt.parse(mantissa.replaceAll('.', ''));
    var scale = decimals - exponent;
    if (scale < 0) {
      units *= _ten.pow(-scale);
      scale = 0;
    }
    return _DecimalAmount._(units, scale);
  }

  final BigInt units;
  final int scale;

  bool get isPositive => units > BigInt.zero;
  bool get isNegative => units.isNegative;
  _DecimalAmount get positive => isNegative ? zero : this;
  _DecimalAmount operator -() => _DecimalAmount._(-units, scale);

  _DecimalAmount operator +(_DecimalAmount other) {
    final common = scale > other.scale ? scale : other.scale;
    return _DecimalAmount._(
      units * _ten.pow(common - scale) +
          other.units * _ten.pow(common - other.scale),
      common,
    );
  }

  double toDouble() => double.parse('${units}e-$scale');
}

// Readers for stored fields. A document written by an older version, by hand
// in the console or by a migration script can hold a field of an unexpected
// type; one such document must not throw inside a snapshot listener and take
// the whole ledger, dashboard or controller console down with it.
String? _textOrNull(Object? value) => value is String ? value : null;

String _text(Object? value) =>
    _textOrNull(value) ?? (value is num ? '$value' : '');

bool? _flag(Object? value) => value is bool ? value : null;

DateTime? _time(Object? value) => value is Timestamp ? value.toDate() : null;

/// A stored amount, or 0 when it is missing or unusable. Non-finite values
/// would otherwise throw while every balance in scope is being summed.
double _amount(Object? value) {
  final number = value is num
      ? value.toDouble()
      : value is String
          ? double.tryParse(value.trim())
          : null;
  return number != null && number.isFinite ? number : 0;
}

/// A stored amount that only means something above zero, such as a credit
/// limit: anything else reads as "not set".
double _positiveAmount(Object? value) {
  final amount = _amount(value);
  return amount > 0 ? amount : 0;
}

enum TransactionType { sell, payment }

enum AccountRole { controller, wholesaler }

enum BusinessStatus { pending, active, suspended }

/// Lifecycle of one wholesale store under a wholesaler's umbrella account.
///
/// A store is never created directly by the wholesaler: it exists only once the
/// controller approves a [StoreRequest]. [suspended] keeps the store readable so
/// outstanding dues stay visible, but blocks every write.
enum StoreStatus { pending, active, suspended }

enum StoreRequestStatus { pending, approved, rejected }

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
    final active = _flag(data['active']) ?? false;
    return AppUserProfile(
      uid: doc.id,
      email: _text(data['email']),
      displayName: _text(data['displayName']),
      role: data['role'] == 'controller'
          ? AccountRole.controller
          : AccountRole.wholesaler,
      active: active,
      status: _textOrNull(data['status']) ?? (active ? 'active' : 'suspended'),
      businessId: _text(data['businessId']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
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
    // The query arrives with ASCII digits; a phone saved with Bangla digits
    // must be compared the same way or it can never be found.
    return [businessName, ownerName, email, phone]
        .any((value) => asciiDigits(value).toLowerCase().contains(query));
  }

  factory BusinessAccount.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawStatus = _textOrNull(data['status']) ?? 'active';
    final status = switch (rawStatus) {
      'active' => BusinessStatus.active,
      'suspended' => BusinessStatus.suspended,
      _ => BusinessStatus.pending,
    };
    return BusinessAccount(
      id: doc.id,
      businessName: _text(data['businessName']),
      ownerName: _text(data['ownerName']),
      email: _text(data['email']),
      phone: _text(data['phone']),
      status: status,
      createdBy: _text(data['createdBy']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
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
      businessName: _text(data['businessName']),
      ownerName: _text(data['ownerName']),
      email: _text(data['email']),
      phone: _text(data['phone']),
      status: _textOrNull(data['status']) ?? 'invited',
      createdBy: _text(data['createdBy']),
      claimedBy: _text(data['claimedBy']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
      registeredAt: _time(data['registeredAt']),
    );
  }
}

/// One wholesale store operating under a wholesaler's umbrella account.
///
/// `Khan Trade` is the umbrella (`businesses/{uid}`); `Khan Glass` and
/// `Khan Musical` are stores. Every customer account, transaction and ledger
/// belongs to exactly one store, which is what keeps their money separate.
class Store {
  const Store({
    required this.id,
    required this.storeName,
    required this.ownerName,
    required this.location,
    required this.phone,
    required this.status,
    this.ownerId = '',
    this.notes = '',
    this.createdBy = '',
    this.approvedBy = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String storeName;
  final String ownerName;
  final String location;
  final String phone;
  final String notes;
  final StoreStatus status;
  final String createdBy;
  final String approvedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == StoreStatus.active;
  bool get isPending => status == StoreStatus.pending;
  bool get isSuspended => status == StoreStatus.suspended;

  /// Whether new entries may be recorded against this store.
  ///
  /// A suspended store stays fully readable — the wholesaler still needs to see
  /// who owes what — but accepts no writes. Firestore rules enforce the same
  /// rule server-side; this getter only keeps the UI honest.
  bool get acceptsWrites => isActive;

  /// [query] is expected to be trimmed and lower-cased by the caller.
  bool matches(String query) {
    if (query.isEmpty) return true;
    return [storeName, ownerName, location, phone]
        .any((value) => asciiDigits(value).toLowerCase().contains(query));
  }

  static StoreStatus statusFrom(String? raw) => switch (raw) {
        'active' => StoreStatus.active,
        'suspended' => StoreStatus.suspended,
        _ => StoreStatus.pending,
      };

  factory Store.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Store.fromMap(id: doc.id, data: doc.data() ?? <String, dynamic>{});

  factory Store.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return Store(
      id: id,
      ownerId: _text(data['ownerId']),
      storeName: _text(data['storeName']),
      ownerName: _text(data['ownerName']),
      location: _text(data['location']),
      phone: _text(data['phone']),
      notes: _text(data['notes']),
      status: statusFrom(_textOrNull(data['status'])),
      createdBy: _text(data['createdBy']),
      approvedBy: _text(data['approvedBy']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap({
    required String ownerId,
    required String createdBy,
    required String approvedBy,
  }) =>
      {
        'ownerId': ownerId,
        'storeName': storeName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'notes': notes.trim(),
        'status': status.name,
        'createdBy': createdBy,
        'approvedBy': approvedBy,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// Fields a wholesaler may change on their own store.
  ///
  /// The name and the status are deliberately absent: the controller approved
  /// this store under this name, and only the controller may suspend or
  /// reactivate it.
  Map<String, dynamic> toUpdateMap() => {
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'notes': notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Store copyWith({
    String? storeName,
    String? ownerName,
    String? location,
    String? phone,
    String? notes,
    StoreStatus? status,
  }) =>
      Store(
        id: id,
        ownerId: ownerId,
        storeName: storeName ?? this.storeName,
        ownerName: ownerName ?? this.ownerName,
        location: location ?? this.location,
        phone: phone ?? this.phone,
        notes: notes ?? this.notes,
        status: status ?? this.status,
        createdBy: createdBy,
        approvedBy: approvedBy,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

/// A wholesaler's application to open a new store, awaiting controller review.
///
/// The request itself carries no authority: approving it is what creates the
/// [Store] document, and only the controller may do that.
class StoreRequest {
  const StoreRequest({
    required this.id,
    required this.storeName,
    required this.ownerName,
    required this.location,
    required this.phone,
    required this.status,
    this.ownerId = '',
    this.notes = '',
    this.rejectionReason = '',
    this.reviewedBy = '',
    this.storeId = '',
    this.reviewedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String storeName;
  final String ownerName;
  final String location;
  final String phone;
  final String notes;
  final StoreRequestStatus status;
  final String rejectionReason;
  final String reviewedBy;

  /// Set when the request is approved, pointing at the store it created.
  final String storeId;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPending => status == StoreRequestStatus.pending;
  bool get isApproved => status == StoreRequestStatus.approved;
  bool get isRejected => status == StoreRequestStatus.rejected;

  factory StoreRequest.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      StoreRequest.fromMap(id: doc.id, data: doc.data() ?? <String, dynamic>{});

  factory StoreRequest.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return StoreRequest(
      id: id,
      ownerId: _text(data['ownerId']),
      storeName: _text(data['storeName']),
      ownerName: _text(data['ownerName']),
      location: _text(data['location']),
      phone: _text(data['phone']),
      notes: _text(data['notes']),
      status: switch (_textOrNull(data['status'])) {
        'approved' => StoreRequestStatus.approved,
        'rejected' => StoreRequestStatus.rejected,
        _ => StoreRequestStatus.pending,
      },
      rejectionReason: _text(data['rejectionReason']),
      reviewedBy: _text(data['reviewedBy']),
      storeId: _text(data['storeId']),
      reviewedAt: _time(data['reviewedAt']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap({required String ownerId}) => {
        'ownerId': ownerId,
        'storeName': storeName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'notes': notes.trim(),
        'status': StoreRequestStatus.pending.name,
        'rejectionReason': '',
        'reviewedBy': '',
        'storeId': '',
        'reviewedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// The store this request becomes once the controller approves it.
  Store toStore() => Store(
        id: '',
        ownerId: ownerId,
        storeName: storeName,
        ownerName: ownerName,
        location: location,
        phone: phone,
        notes: notes,
        status: StoreStatus.active,
      );
}

/// A customer's account within one store.
///
/// The customer's identity is shared across the whole wholesaler account, but
/// everything financial lives here: Bondon Store can owe Khan Glass ৳20,000 and
/// Khan Musical ৳8,000 without the two ever touching. One of these documents is
/// what makes a customer a customer *of a given store*.
class StoreCustomer {
  const StoreCustomer({
    required this.storeId,
    required this.customerId,
    this.ownerId = '',
    this.openingBalance = 0,
    this.notes = '',
    this.active = true,
    this.creditLimit = 0,
    this.promiseDate,
    this.createdAt,
    this.updatedAt,
  });

  final String ownerId;
  final String storeId;
  final String customerId;

  /// What the customer already owed this store when it started tracking them.
  final double openingBalance;

  /// The most this store lets the customer owe, or 0 when no limit is set.
  /// A sale that takes the due past it is warned about, never refused: the
  /// wholesaler decides whom to trust.
  final double creditLimit;

  /// The day the customer said they would pay this store, or null. Only the
  /// calendar day matters. It is ignored once the account owes nothing.
  final DateTime? promiseDate;

  bool get hasCreditLimit => creditLimit > 0;

  /// Notes that apply only to this store's relationship with the customer.
  final String notes;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The document id is derived, not random, so a customer cannot be linked to
  /// the same store twice and the rules can check membership with one
  /// `exists()` call.
  String get id => idFor(storeId, customerId);

  static String idFor(String storeId, String customerId) =>
      '${storeId}_$customerId';

  bool get isActive => active;

  factory StoreCustomer.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      StoreCustomer.fromMap(doc.data() ?? <String, dynamic>{});

  factory StoreCustomer.fromMap(Map<String, dynamic> data) {
    return StoreCustomer(
      ownerId: _text(data['ownerId']),
      storeId: _text(data['storeId']),
      customerId: _text(data['customerId']),
      openingBalance: _amount(data['openingBalance']),
      notes: _text(data['notes']),
      active: _flag(data['active']) ?? true,
      // Both are absent on accounts saved before account terms existed, and
      // a negative limit written by hand means no limit rather than "owes
      // nothing allowed".
      creditLimit: _positiveAmount(data['creditLimit']),
      promiseDate: _time(data['promiseDate']),
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
    );
  }

  /// The account terms are left out: a new account has none, and omitting
  /// them keeps the document acceptable to rules deployed before they existed.
  Map<String, dynamic> toCreateMap({required String ownerId}) => {
        'ownerId': ownerId,
        'storeId': storeId,
        'customerId': customerId,
        'openingBalance': openingBalance,
        'notes': notes.trim(),
        'active': active,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// The store link is the document's identity, so neither end of it — nor the
  /// owning wholesaler — can be rewritten by an edit.
  ///
  /// The credit limit and promised date are deliberately absent too: they
  /// have their own write ([toTermsMap]), so saving the customer form on one
  /// phone cannot undo terms agreed on another.
  Map<String, dynamic> toUpdateMap() => {
        'openingBalance': openingBalance,
        'notes': notes.trim(),
        'active': active,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// The credit limit and the promised payment date, written on their own.
  /// The promised day is stored at local midnight, like an entry's date.
  Map<String, dynamic> toTermsMap() {
    final promised = promiseDate;
    return {
      'creditLimit': creditLimit,
      'promiseDate': promised == null
          ? null
          : Timestamp.fromDate(
              DateTime(promised.year, promised.month, promised.day),
            ),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// [promiseDate] is replaced even by null, so a promise can be cleared;
  /// pass the current value to keep it.
  StoreCustomer withTerms({
    required double creditLimit,
    required DateTime? promiseDate,
  }) =>
      StoreCustomer(
        ownerId: ownerId,
        storeId: storeId,
        customerId: customerId,
        openingBalance: openingBalance,
        notes: notes,
        active: active,
        creditLimit: creditLimit,
        promiseDate: promiseDate,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  StoreCustomer copyWith({
    double? openingBalance,
    String? notes,
    bool? active,
  }) =>
      StoreCustomer(
        ownerId: ownerId,
        storeId: storeId,
        customerId: customerId,
        openingBalance: openingBalance ?? this.openingBalance,
        notes: notes ?? this.notes,
        active: active ?? this.active,
        creditLimit: creditLimit,
        promiseDate: promiseDate,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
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

  /// General notes about the customer. Anything that applies to only one store
  /// belongs on that store's [StoreCustomer] instead.
  final String notes;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => active;

  /// Case-insensitive match used by the customer and due search fields.
  /// [query] is expected to be trimmed, lower-cased and written with ASCII
  /// digits by the caller (see `normalizeSearchQuery`).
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
      // The query arrives with ASCII digits, so "রোড ৫" must be compared as
      // "রোড 5" or it can never be found.
    ].any((value) => asciiDigits(value).toLowerCase().contains(query));
    if (matchedText) return true;

    // The separator-free number match is only for a query that is itself a
    // number. "Road 5" or "Store 2" would otherwise fall back to the digit
    // "5" or "2" and match almost every customer's phone.
    if (!RegExp(r'^[\d\s+\-().]+$').hasMatch(query)) return false;
    final digits = query.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return false;
    // Numbers saved before Bangla digits were converted on entry still hold
    // ০–৯, which `\D` would strip.
    return [phone, whatsappNumber, bkashNumber].any(
      (value) =>
          asciiDigits(value).replaceAll(RegExp(r'\D'), '').contains(digits),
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
      ownerId: _text(data['ownerId']),
      shopName: _text(data['shopName']),
      ownerName: _text(data['ownerName']),
      location: _text(data['location']),
      phone: _text(data['phone']),
      nid: _text(data['nid']),
      bkashNumber: _text(data['bkashNumber']),
      whatsappNumber: _text(data['whatsappNumber']),
      notes: _text(data['notes']),
      active: _flag(data['active']) ?? true,
      createdAt: _time(data['createdAt']),
      updatedAt: _time(data['updatedAt']),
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
        'notes': notes.trim(),
        'active': active,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// The profile fields the edit form changes.
  ///
  /// `active` is deliberately absent: the form never changes it, and the
  /// status has its own write. Copying the value the form opened with would
  /// silently undo a status change made on another device in the meantime.
  Map<String, dynamic> toUpdateMap() => {
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'location': location.trim(),
        'phone': phone.trim(),
        'nid': nid.trim(),
        'bkashNumber': bkashNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'notes': notes.trim(),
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
        notes: notes ?? this.notes,
        active: active ?? this.active,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.storeId,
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

  /// The store whose ledger this entry belongs to. Immutable once written: an
  /// entry can be corrected, but never moved to another store's books.
  final String storeId;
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
    return LedgerTransaction.fromMap(
      id: doc.id,
      data: data,
      // An entry saved offline has no server createdAt yet. It is the newest
      // write on this device, so estimate it locally instead of sorting it
      // with legacy entries that never had a write time.
      pendingWriteTime: doc.metadata.hasPendingWrites ? DateTime.now() : null,
    );
  }

  factory LedgerTransaction.fromMap({
    required String id,
    required Map<String, dynamic> data,
    DateTime? pendingWriteTime,
  }) {
    final createdAt = _time(data['createdAt']) ?? pendingWriteTime;
    return LedgerTransaction(
      id: id,
      ownerId: _text(data['ownerId']),
      storeId: _text(data['storeId']),
      customerId: _text(data['customerId']),
      type: data['type'] == 'payment'
          ? TransactionType.payment
          : TransactionType.sell,
      description: _text(data['description']),
      amount: _amount(data['amount']),
      // An entry without a business date falls back to when it was written,
      // not to "now", which would move it to today on every rebuild.
      date: _time(data['date']) ?? createdAt ?? DateTime.now(),
      paymentMethod: _text(data['paymentMethod']),
      createdAt: createdAt,
      updatedAt: _time(data['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap({required String ownerId}) => {
        'ownerId': ownerId,
        'storeId': storeId,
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
  /// The document id, owner, store and creation timestamp are deliberately
  /// omitted so an edit cannot move an entry to another business or store, or
  /// rewrite its origin. Correcting which store an entry belongs to means
  /// reversing it and re-recording it, which is what an audit would expect.
  ///
  /// [date] is written exactly as given, not re-read as midnight on this
  /// device. The entry form passes a date the wholesaler did not change back
  /// as it was stored, so an edit made on a device in another time zone than
  /// the one the entry was recorded in cannot move it to a different day.
  /// A newly chosen day arrives already at local midnight.
  Map<String, dynamic> toUpdateMap() => {
        'customerId': customerId,
        'type': type.name,
        'description': description.trim(),
        'amount': amount,
        'date': Timestamp.fromDate(date),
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
        storeId: storeId,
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

/// The signed balance of one customer's account at one store. Positive means
/// the customer owes that store money, negative means they are in credit there.
double storeAccountBalance(
  StoreCustomer account,
  Iterable<LedgerTransaction> transactions,
) {
  final movement = transactions
      .where((item) =>
          item.storeId == account.storeId &&
          item.customerId == account.customerId)
      .map((item) => item.signedAmount);
  return sumMoneyAmounts([account.openingBalance, ...movement]);
}

/// The outstanding due shown in the UI. Advance payments never render as a
/// negative due; use [storeAccountBalance] when the credit itself matters.
double storeAccountDue(
  StoreCustomer account,
  Iterable<LedgerTransaction> transactions,
) {
  final balance = storeAccountBalance(account, transactions);
  return balance < 0 ? 0 : balance;
}

/// Credit a customer holds at one store after paying more than they owe.
double storeAccountAdvance(
  StoreCustomer account,
  Iterable<LedgerTransaction> transactions,
) {
  final balance = storeAccountBalance(account, transactions);
  return balance < 0 ? -balance : 0;
}

/// Sum of the outstanding dues across every account in scope.
double totalOutstandingDue(
  Iterable<StoreCustomer> accounts,
  Iterable<LedgerTransaction> transactions,
) =>
    LedgerBalances(accounts, transactions).totalDue;

/// Every store account's balance, computed in a single pass over the ledger.
///
/// The unit of a balance is the *store account*, not the customer: Bondon Store
/// owes Khan Glass and Khan Musical separately, and those two numbers must
/// never be netted against each other. Customer-level accessors are provided
/// for the UI, and they clamp each store's balance before summing so one
/// store's advance can never hide another store's debt.
///
/// [storeAccountBalance] rescans the whole transaction list per account, so
/// using it inside a sort comparator or a list builder costs
/// O(accounts x transactions) on every rebuild. Build this once per frame and
/// look balances up instead.
class LedgerBalances {
  LedgerBalances(
    Iterable<StoreCustomer> accounts,
    Iterable<LedgerTransaction> transactions,
  ) {
    for (final account in accounts) {
      _balances[account.id] = _DecimalAmount.from(account.openingBalance);
      _accountIdsByCustomer
          .putIfAbsent(account.customerId, () => <String>[])
          .add(account.id);
      _storeIdByAccount[account.id] = account.storeId;
      if (account.openingBalance > 0) _openingDueAccounts.add(account.id);
    }
    for (final item in transactions) {
      final key = StoreCustomer.idFor(item.storeId, item.customerId);
      final current = _balances[key];
      // Entries with no matching account — a customer removed from the store,
      // or a store outside this scope — are ignored, so the totals always match
      // the accounts actually on screen.
      if (current != null) {
        _balances[key] = current + _DecimalAmount.from(item.signedAmount);
      }
    }
  }

  final Map<String, _DecimalAmount> _balances = {};
  final Map<String, List<String>> _accountIdsByCustomer = {};
  final Map<String, String> _storeIdByAccount = {};
  final Set<String> _openingDueAccounts = {};

  /// Whether the customer's account at [storeId] was opened with a due
  /// carried in from before WholesaleMate. That debt is older than any entry.
  bool hasOpeningDue(String storeId, String customerId) =>
      _openingDueAccounts.contains(StoreCustomer.idFor(storeId, customerId));

  /// Signed balance of one customer at one store.
  double balanceOfAccount(String storeId, String customerId) =>
      (_balances[StoreCustomer.idFor(storeId, customerId)] ??
              _DecimalAmount.zero)
          .toDouble();

  /// Outstanding due of one customer at one store, never negative.
  double dueOfAccount(String storeId, String customerId) =>
      (_balances[StoreCustomer.idFor(storeId, customerId)] ??
              _DecimalAmount.zero)
          .positive
          .toDouble();

  /// Stores in scope where [customerId] holds an account.
  Iterable<String> storeIdsOf(String customerId) =>
      (_accountIdsByCustomer[customerId] ?? const <String>[])
          .map((accountId) => _storeIdByAccount[accountId]!);

  /// Signed balance of a customer across every store in scope.
  ///
  /// This one *does* net advances against dues, because it answers "what is our
  /// overall position with this customer". Use [dueOf] for money owed.
  double balanceOf(String customerId) => _sumForCustomer(customerId).toDouble();

  _DecimalAmount _sumForCustomer(String customerId,
          {bool due = false, bool advance = false}) =>
      (_accountIdsByCustomer[customerId] ?? const <String>[])
          .fold<_DecimalAmount>(
        _DecimalAmount.zero,
        (total, id) {
          final amount = _balances[id] ?? _DecimalAmount.zero;
          return total +
              (due
                  ? amount.positive
                  : advance
                      ? (-amount).positive
                      : amount);
        },
      );

  /// What a customer owes across every store in scope, clamped per store first.
  double dueOf(String customerId) =>
      _sumForCustomer(customerId, due: true).toDouble();

  /// Credit a customer holds across every store in scope.
  double advanceOf(String customerId) =>
      _sumForCustomer(customerId, advance: true).toDouble();

  /// What one store is owed in total.
  double dueOfStore(String storeId) => _balances.entries
      .fold<_DecimalAmount>(
        _DecimalAmount.zero,
        (total, entry) => _storeIdByAccount[entry.key] == storeId
            ? total + entry.value.positive
            : total,
      )
      .toDouble();

  /// Sum of outstanding dues, clamped per store account so neither one shop's
  /// advance nor one store's credit can mask another's debt.
  double get totalDue => _balances.values
      .fold<_DecimalAmount>(
        _DecimalAmount.zero,
        (total, amount) => total + amount.positive,
      )
      .toDouble();

  /// Store accounts owing money, counting a customer at two stores twice.
  int get accountsWithDue => _balances.values.where((b) => b.isPositive).length;

  /// Distinct customers owing money anywhere in scope.
  int get customersWithDue =>
      _accountIdsByCustomer.keys.where((id) => dueOf(id) > 0).length;

  /// Highest due first.
  int compareByDueDescending(Customer a, Customer b) =>
      dueOf(b.id).compareTo(dueOf(a.id));
}

/// What one store contributed, for the combined dashboard's store-wise cards.
class StorePerformance {
  const StorePerformance({
    required this.store,
    required this.customerCount,
    required this.sales,
    required this.payments,
    required this.due,
  });

  final Store store;
  final int customerCount;
  final double sales;
  final double payments;
  final double due;
}

/// The ledger narrowed to a scope: one store, or every active store combined.
///
/// This is the single place that decides what "in scope" means, so customer
/// counts, recent activity and financial totals can never drift apart. It
/// replaces the old dashboard-only view and adds the store dimension.
class LedgerView {
  /// [storeId] selects a single store — including a suspended one, which stays
  /// readable. Passing null combines every *active* store, which is what the
  /// combined dashboard shows.
  ///
  /// [activeOnly] additionally drops deactivated customers, along with every
  /// entry belonging to them. A deactivated store account of an active
  /// customer stays in: whatever it still owes is owed, and the dues list
  /// counts it, so every "outstanding due" figure must too.
  factory LedgerView({
    required Iterable<Store> stores,
    required Iterable<Customer> customers,
    required Iterable<StoreCustomer> accounts,
    required Iterable<LedgerTransaction> transactions,
    String? storeId,
    bool activeOnly = false,
  }) {
    final scopedStores = (storeId == null
            ? stores.where((store) => store.isActive)
            : stores.where((store) => store.id == storeId))
        .toList();
    return LedgerView._filter(
      scopedStores,
      customers,
      accounts,
      transactions,
      activeOnly,
    );
  }

  factory LedgerView._filter(
    List<Store> scopedStores,
    Iterable<Customer> customers,
    Iterable<StoreCustomer> accounts,
    Iterable<LedgerTransaction> transactions,
    bool activeOnly,
  ) {
    final storeIds = {for (final store in scopedStores) store.id};

    final customersById = {
      for (final customer in customers) customer.id: customer,
    };

    final scopedAccounts = accounts.where((account) {
      if (!storeIds.contains(account.storeId)) return false;
      final customer = customersById[account.customerId];
      if (customer == null) return false;
      return !activeOnly || customer.isActive;
    }).toList();

    final accountKeys = {for (final account in scopedAccounts) account.id};
    final scopedCustomerIds = {
      for (final account in scopedAccounts) account.customerId,
    };
    // Keep the order the customers arrived in (newest first), not the order
    // of their store links, which Firestore returns by document id. Lists
    // sorted by "recently added" rely on it.
    final scopedCustomers = [
      for (final customer in customersById.values)
        if (scopedCustomerIds.contains(customer.id)) customer,
    ];
    final scopedTransactions = transactions
        .where((item) => accountKeys.contains(
              StoreCustomer.idFor(item.storeId, item.customerId),
            ))
        .toList();

    return LedgerView._(
      scopedStores,
      scopedCustomers,
      scopedAccounts,
      scopedTransactions,
      activeOnly,
    );
  }

  LedgerView._(
    this.stores,
    this.customers,
    this.accounts,
    this.transactions,
    this.excludesInactive,
  ) : balances = LedgerBalances(accounts, transactions);

  /// Whether deactivated customers are already filtered out.
  final bool excludesInactive;

  /// The same scope with deactivated customers removed, along with every
  /// entry belonging to them. Their active customers' deactivated store
  /// accounts stay, so a debt left on one is still counted as owed.
  ///
  /// This is what the dashboard counts, so its totals, its customer count and
  /// its recent activity can never disagree with one another.
  LedgerView get activeOnly => excludesInactive
      ? this
      : LedgerView._filter(stores, customers, accounts, transactions, true);

  /// Stores in scope: one, or every active store.
  final List<Store> stores;

  /// Distinct customer identities with at least one account in scope.
  final List<Customer> customers;
  final List<StoreCustomer> accounts;
  final List<LedgerTransaction> transactions;
  final LedgerBalances balances;

  double get totalSales => sumMoneyAmounts(
      transactions.where((item) => item.isSell).map((item) => item.amount));

  double get totalPayments => sumMoneyAmounts(
      transactions.where((item) => !item.isSell).map((item) => item.amount));

  /// Per-store rollups, computed in one pass, ordered by highest due first.
  List<StorePerformance> get storePerformance {
    final sales = <String, _DecimalAmount>{};
    final payments = <String, _DecimalAmount>{};
    for (final item in transactions) {
      if (item.isSell) {
        sales[item.storeId] = (sales[item.storeId] ?? _DecimalAmount.zero) +
            _DecimalAmount.from(item.amount);
      } else {
        payments[item.storeId] =
            (payments[item.storeId] ?? _DecimalAmount.zero) +
                _DecimalAmount.from(item.amount);
      }
    }
    final customerCounts = <String, int>{};
    for (final account in accounts) {
      customerCounts[account.storeId] =
          (customerCounts[account.storeId] ?? 0) + 1;
    }
    final rows = [
      for (final store in stores)
        StorePerformance(
          store: store,
          customerCount: customerCounts[store.id] ?? 0,
          sales: sales[store.id]?.toDouble() ?? 0,
          payments: payments[store.id]?.toDouble() ?? 0,
          due: balances.dueOfStore(store.id),
        ),
    ]..sort((a, b) => b.due.compareTo(a.due));
    return rows;
  }

  /// The accounts belonging to one customer within this scope.
  List<StoreCustomer> accountsFor(String customerId) =>
      accounts.where((account) => account.customerId == customerId).toList();
}
