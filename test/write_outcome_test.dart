import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/services.dart';

/// Firestore applies a write to its local cache immediately but only completes
/// the returned future once the server commits it. On Android and iOS that
/// cache is on by default, so an unreachable server leaves the future pending
/// forever while the UI already shows the new value. These tests pin down the
/// three outcomes the UI has to tell apart.
void main() {
  const timeout = Duration(milliseconds: 30);

  test('a write the server confirms reports as synced', () async {
    final outcome = await acknowledgeWrite(
      Future<void>.value(),
      timeout: timeout,
    );
    expect(outcome, WriteOutcome.synced);
  });

  test('a write still in flight at the timeout reports as pending', () async {
    final write = Completer<void>();
    final outcome = await acknowledgeWrite(write.future, timeout: timeout);
    expect(outcome, WriteOutcome.pending);

    // The write was not cancelled: it is still queued and can land later.
    expect(write.isCompleted, isFalse);
    write.complete();
  });

  test('a rejected write surfaces the error instead of a false success',
      () async {
    final write = Completer<void>();
    final future = acknowledgeWrite(write.future, timeout: timeout);
    write.completeError(StateError('permission-denied'));
    await expectLater(future, throwsStateError);
  });

  test('a rejection arriving after the timeout is reported and not unhandled',
      () async {
    final errors = <Object>[];
    final lateErrors = <Object>[];
    await runZonedGuarded(
      () async {
        final write = Completer<void>();
        final outcome = await acknowledgeWrite(
          write.future,
          timeout: timeout,
          onLateError: (error, _) => lateErrors.add(error),
        );
        expect(outcome, WriteOutcome.pending);

        write.completeError(StateError('rejected after we stopped waiting'));
        // Give the queued error a turn to escape if nothing consumed it.
        await Future<void>.delayed(timeout);
      },
      (error, stack) => errors.add(error),
    );
    expect(errors, isEmpty);
    expect(lateErrors, hasLength(1));
    expect(lateErrors.single, isStateError);
  });
}
