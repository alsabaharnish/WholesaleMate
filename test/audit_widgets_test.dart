import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/theme.dart';
import 'package:wholesalemate/widgets.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('a Firestore unavailable error is shown as offline',
      (tester) async {
    await tester.pumpWidget(
      _host(
        ErrorStateView(
          error: FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable',
            message: 'The service is currently unavailable.',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.wifi_off_outlined), findsOneWidget);
  });

  testWidgets('a permission error is never mistaken for being offline',
      (tester) async {
    await tester.pumpWidget(
      _host(
        ErrorStateView(
          error: FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'Network policy denied access.',
          ),
        ),
      ),
    );

    expect(find.text('You do not have access to this data'), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_outlined), findsNothing);
  });

  testWidgets('showAppMessage is a no-op once the caller has unmounted',
      (tester) async {
    late BuildContext stale;
    await tester.pumpWidget(
      _host(Builder(builder: (context) {
        stale = context;
        return const SizedBox();
      })),
    );
    await tester.pumpWidget(_host(const Text('replaced')));

    showAppMessage(stale, 'Saved');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('submitting a search skips the debounce', (tester) async {
    final queries = <String>[];
    await tester.pumpWidget(
      _host(
        AppSearchField(
          hintText: 'Search',
          debounce: const Duration(seconds: 5),
          onChanged: queries.add,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'bondon');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(queries, ['bondon']);

    // The pending debounce was cancelled, so it does not fire a duplicate.
    await tester.pump(const Duration(seconds: 6));
    expect(queries, ['bondon']);
  });

  testWidgets('a long status pill label ellipsises instead of overflowing',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 120,
          child: Row(
            children: [
              Flexible(
                child: StatusPill(
                  label: 'অনুমোদনের অপেক্ষায় থাকা অ্যাকাউন্ট',
                  color: Colors.orange,
                  background: Colors.white,
                  icon: Icons.schedule,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
