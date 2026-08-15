import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';

/// A store exists only because a controller approved a request. These tests
/// pin down the shape of what the client writes, because the Firestore rules
/// validate every field and reject the document outright on a mismatch.

Map<String, dynamic> _requestData({
  String status = 'pending',
  String reviewedBy = '',
  String storeId = '',
  String rejectionReason = '',
}) =>
    {
      'ownerId': 'khan-trade',
      'storeName': 'Khan Glass',
      'ownerName': 'Khan',
      'location': 'Dhaka',
      'phone': '01700000000',
      'notes': 'Opening next month',
      'status': status,
      'rejectionReason': rejectionReason,
      'reviewedBy': reviewedBy,
      'storeId': storeId,
      'reviewedAt': null,
      'createdAt': Timestamp.fromDate(DateTime(2026, 8, 1)),
      'updatedAt': Timestamp.fromDate(DateTime(2026, 8, 1)),
    };

void main() {
  group('StoreRequest', () {
    test('a new request carries exactly the fields the rules require', () {
      const request = StoreRequest(
        id: '',
        storeName: '  Khan Glass  ',
        ownerName: 'Khan',
        location: 'Dhaka',
        phone: '01700000000',
        notes: ' Opening next month ',
        status: StoreRequestStatus.pending,
      );
      final map = request.toCreateMap(ownerId: 'khan-trade');

      expect(map.keys.toSet(), {
        'ownerId',
        'storeName',
        'ownerName',
        'location',
        'phone',
        'notes',
        'status',
        'rejectionReason',
        'reviewedBy',
        'storeId',
        'reviewedAt',
        'createdAt',
        'updatedAt',
      });
      // A client can only ever file a pending request; the review fields must
      // start empty or the rules reject the write.
      expect(map['status'], 'pending');
      expect(map['reviewedBy'], '');
      expect(map['storeId'], '');
      expect(map['reviewedAt'], isNull);
      expect(map['rejectionReason'], '');
      expect(map['ownerId'], 'khan-trade');
      expect(map['storeName'], 'Khan Glass');
      expect(map['notes'], 'Opening next month');
    });

    test('reads back each review state', () {
      final pending = StoreRequest.fromMap(id: 'r1', data: _requestData());
      expect(pending.isPending, isTrue);
      expect(pending.isApproved, isFalse);

      final approved = StoreRequest.fromMap(
        id: 'r1',
        data: _requestData(
          status: 'approved',
          reviewedBy: 'controller-1',
          storeId: 'store-9',
        ),
      );
      expect(approved.isApproved, isTrue);
      expect(approved.storeId, 'store-9');

      final rejected = StoreRequest.fromMap(
        id: 'r1',
        data: _requestData(
          status: 'rejected',
          reviewedBy: 'controller-1',
          rejectionReason: 'Duplicate of Khan Crockeries',
        ),
      );
      expect(rejected.isRejected, isTrue);
      expect(rejected.rejectionReason, 'Duplicate of Khan Crockeries');
      // A rejected request never points at a store.
      expect(rejected.storeId, isEmpty);
    });

    test('an unknown status is treated as pending rather than approved', () {
      final request =
          StoreRequest.fromMap(id: 'r1', data: _requestData(status: 'weird'));
      expect(request.isPending, isTrue);
      expect(request.isApproved, isFalse);
    });

    test('the store it becomes starts active and inherits the details', () {
      final request = StoreRequest.fromMap(id: 'r1', data: _requestData());
      final store = request.toStore();

      expect(store.storeName, 'Khan Glass');
      expect(store.ownerId, 'khan-trade');
      expect(store.location, 'Dhaka');
      expect(store.status, StoreStatus.active);
      expect(store.isActive, isTrue);
    });
  });

  group('Store', () {
    const active = Store(
      id: 'khan-glass',
      ownerId: 'khan-trade',
      storeName: 'Khan Glass',
      ownerName: 'Khan',
      location: 'Dhaka',
      phone: '01700000000',
      status: StoreStatus.active,
    );

    test('only an active store accepts writes', () {
      expect(active.acceptsWrites, isTrue);
      expect(active.copyWith(status: StoreStatus.suspended).acceptsWrites,
          isFalse);
      expect(
          active.copyWith(status: StoreStatus.pending).acceptsWrites, isFalse);
    });

    test('a suspended store is still readable, which is the whole point', () {
      final suspended = active.copyWith(status: StoreStatus.suspended);
      expect(suspended.isSuspended, isTrue);
      expect(suspended.isActive, isFalse);
      // Its identity survives so its ledger and dues stay on screen.
      expect(suspended.storeName, 'Khan Glass');
      expect(suspended.id, 'khan-glass');
    });

    test('a wholesaler edit cannot touch the name or the status', () {
      final map = active.toUpdateMap();
      expect(map.containsKey('storeName'), isFalse);
      expect(map.containsKey('status'), isFalse);
      expect(map.containsKey('ownerId'), isFalse);
      expect(map.keys.toSet(), {
        'ownerName',
        'location',
        'phone',
        'notes',
        'updatedAt',
      });
    });

    test('creation records who approved it', () {
      final map = active.toCreateMap(
        ownerId: 'khan-trade',
        createdBy: 'khan-trade',
        approvedBy: 'controller-1',
      );
      expect(map['approvedBy'], 'controller-1');
      expect(map['ownerId'], 'khan-trade');
      expect(map['status'], 'active');
    });

    test('an unknown stored status is treated as pending, not active', () {
      expect(Store.statusFrom(null), StoreStatus.pending);
      expect(Store.statusFrom('nonsense'), StoreStatus.pending);
      expect(Store.statusFrom('active'), StoreStatus.active);
      expect(Store.statusFrom('suspended'), StoreStatus.suspended);
    });
  });

  group('StoreCustomer link identity', () {
    test('the document id is derived from both ends of the link', () {
      const account = StoreCustomer(
        storeId: 'khan-glass',
        customerId: 'bondon',
        openingBalance: 5000,
      );
      expect(account.id, 'khan-glass_bondon');
      expect(StoreCustomer.idFor('khan-glass', 'bondon'), account.id);
    });

    test('an edit cannot move the link to another store or customer', () {
      const account = StoreCustomer(
        storeId: 'khan-glass',
        customerId: 'bondon',
        openingBalance: 5000,
      );
      final map = account.toUpdateMap();
      expect(map.containsKey('storeId'), isFalse);
      expect(map.containsKey('customerId'), isFalse);
      expect(map.containsKey('ownerId'), isFalse);
      expect(map.keys.toSet(), {
        'openingBalance',
        'notes',
        'active',
        'updatedAt',
      });
    });
  });
}
