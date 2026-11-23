import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/privacy_screen.dart';

void main() {
  test('deletion email safely encodes the account and request', () {
    final uri = PrivacyInfo.deletionEmail('owner+store@example.com');
    expect(uri.scheme, 'mailto');
    expect(uri.path, PrivacyInfo.supportEmail);
    expect(uri.queryParameters['subject'], 'WholesaleMate account deletion');
    expect(uri.queryParameters['body'], contains('owner+store@example.com'));
    expect(uri.query, isNot(contains('+')));
  });

  testWidgets('missing email app offers a complete copyable request',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(
        home: AccountDeletionScreen(
      accountEmail: 'owner@example.com',
      openEmail: (_) async => false,
    )));
    await tester.tap(find.text('Email deletion request'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open an email app.'), findsOneWidget);
    await tester.ensureVisible(find.text('Copy deletion request'));
    await tester.tap(find.text('Copy deletion request'));
    await tester.pumpAndSettle();
    expect(copied, contains(PrivacyInfo.supportEmail));
    expect(copied, contains('owner@example.com'));
    expect(copied, contains('associated data'));
  });

  testWidgets('opening email does not claim deletion or submission',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: AccountDeletionScreen(
      openEmail: (_) async => true,
    )));
    await tester.tap(find.text('Email deletion request'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your account has not been deleted.'),
        findsOneWidget);
    expect(find.textContaining('Send the email in your email app'),
        findsOneWidget);
  });

  testWidgets('privacy and deletion are available without signing in',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(appBar: null, body: PrivacyMenuButton()),
    ));
    await tester.tap(find.byTooltip('Privacy and account deletion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('Data used by WholesaleMate'), findsOneWidget);
    await tester.ensureVisible(find.text('Request account deletion'));
    await tester.tap(find.text('Request account deletion'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your WholesaleMate account'), findsOneWidget);
  });

  testWidgets('deletion request remains usable at 320px and 2x text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: AccountDeletionScreen(openEmail: (_) async => false),
    ));
    await tester.ensureVisible(find.text('Email deletion request'));
    await tester.tap(find.text('Email deletion request'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open an email app.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('labelled links open privacy and deletion without signing in',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: PrivacyLinks())),
    ));
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your WholesaleMate account'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('Data used by WholesaleMate'), findsOneWidget);
    expect(find.text('Children'), findsOneWidget);
  });

  test('public privacy page matches the in-app policy headings and date', () {
    final html = File('web/privacy.html').readAsStringSync();
    final english = lookupAppLocalizations(const Locale('en'));
    expect(html, contains(PrivacyInfo.localizedUpdated(english)));
    for (final (title, _) in PrivacyInfo.localizedSections(english)) {
      expect(html, contains('<h2>$title</h2>'), reason: title);
    }
    expect(html, contains(PrivacyInfo.supportEmail));
  });
}
