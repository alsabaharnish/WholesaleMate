import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Keep these disclosures aligned with web/privacy.html and the Play listing.
abstract final class PrivacyInfo {
  static const supportEmail = 'connect@impact-sol.com';

  static const sections = <(String, String)>[
    (
      'Data used by WholesaleMate',
      'WholesaleMate stores your sign-in email, account identifier, business '
          'and store details, and the customer and ledger information you '
          'enter. Customer information can include names, phone numbers, '
          'addresses, optional national ID and payment contact numbers, '
          'notes, sales, payments and balances. Only enter information you '
          'are authorised to use; optional identity fields can be left blank.'
    ),
    (
      'Purpose and access',
      'This information supports sign-in, account approval, store management '
          'and bookkeeping. Your business can access its records. The '
          'WholesaleMate system controller can access business and customer '
          'records to administer the service. This app does not integrate '
          'advertising or sell customer information.'
    ),
    (
      'Storage and service providers',
      'Google Firebase Authentication manages sign-in and Cloud Firestore '
          'stores account and business records. Data is transmitted using '
          'encrypted connections. Firebase Authentication also processes IP '
          'addresses, app identifiers and SDK/device platform information '
          'to run the service and prevent abuse. Firestore may cache records on your device '
          'for offline use. Use a device screen lock and clear this app’s '
          'storage before giving your device to someone else.'
    ),
    (
      'Crash reports',
      'When the Android app crashes or hits an unexpected error, Google '
          'Firebase Crashlytics receives a crash report so the problem can be '
          'found and fixed. A report contains the error description and stack '
          'trace, the app version, device model and operating system version, '
          'app session timing and other technical details at the time of the '
          'crash, and a random installation identifier used to count affected '
          'installations. WholesaleMate does not attach your account, customer '
          'or ledger records to crash reports, and they are not used for '
          'advertising. Crashlytics keeps crash reports and their identifiers '
          'for 90 days.'
    ),
    (
      'App lock',
      'If you turn on app lock, Android checks your fingerprint, face or '
          'screen lock before WholesaleMate opens. WholesaleMate only learns '
          'whether unlocking succeeded and never receives biometric data. The '
          'setting is stored on your device.'
    ),
    (
      'Messages you choose to share',
      'If you open a WhatsApp reminder, the selected customer’s phone number '
          'and prepared reminder are passed to WhatsApp. You decide whether '
          'to send it. Opening support or deletion email passes your drafted '
          'message to your email app. Those services handle messages under '
          'their own privacy policies.'
    ),
    (
      'Retention and deletion',
      'Records are retained while your account is in use. Inactive customer '
          'records and suspended accounts keep their ledger history; making '
          'an account inactive does not delete its data. You can request '
          'deletion of your account and associated data below. Requests are '
          'handled manually after verifying account ownership. If a legal '
          'obligation requires retaining particular records, support will '
          'explain which records, the reason and the applicable period.'
    ),
    (
      'Children',
      'WholesaleMate is a business bookkeeping tool for adult business '
          'operators. It is not directed to children, and accounts are only '
          'created through a business invitation.'
    ),
    (
      'Changes to this policy',
      'If these practices change, this policy and its updated date will be '
          'revised in the app and on the WholesaleMate website.'
    ),
    (
      'Privacy contact',
      'For privacy questions, corrections, access or deletion requests, '
          'contact connect@impact-sol.com. WholesaleMate is a product of '
          'Impact Sol.'
    ),
  ];

  static const updated = 'Updated 23 November 2026';

  static String deletionMessage(String? email) =>
      'I request deletion of my WholesaleMate account and its associated data.\n\n'
      'Account email: ${email?.trim().isNotEmpty == true ? email!.trim() : '(enter your account email)'}\n\n'
      'Please verify my ownership and confirm when deletion is complete. '
      'If any records must be retained by law, explain the records, reason '
      'and retention period.\n\n'
      'I understand deletion removes access to my stores and ledger history.';

  static Uri deletionEmail(String? email) => Uri(
        scheme: 'mailto',
        path: supportEmail,
        query:
            'subject=${Uri.encodeComponent('WholesaleMate account deletion')}'
            '&body=${Uri.encodeComponent(deletionMessage(email))}',
      );
}

class PrivacyMenuButton extends StatelessWidget {
  const PrivacyMenuButton({this.accountEmail, this.iconColor, super.key});

  final String? accountEmail;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Privacy and account deletion',
      icon: Icon(Icons.privacy_tip_outlined, color: iconColor),
      onSelected: (value) {
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => value == 'delete'
              ? AccountDeletionScreen(accountEmail: accountEmail)
              : PrivacyScreen(accountEmail: accountEmail),
        ));
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'privacy', child: Text('Privacy policy')),
        PopupMenuItem(value: 'delete', child: Text('Request account deletion')),
      ],
    );
  }
}

/// Labelled privacy and deletion links for screens without an app bar, so the
/// account deletion path is visible without guessing what an icon means.
class PrivacyLinks extends StatelessWidget {
  const PrivacyLinks({this.accountEmail, super.key});

  final String? accountEmail;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        TextButton.icon(
          style: style,
          onPressed: () =>
              _open(context, PrivacyScreen(accountEmail: accountEmail)),
          icon: const Icon(Icons.privacy_tip_outlined, size: 18),
          label: const Text('Privacy policy'),
        ),
        TextButton.icon(
          style: style,
          onPressed: () =>
              _open(context, AccountDeletionScreen(accountEmail: accountEmail)),
          icon: const Icon(Icons.person_remove_outlined, size: 18),
          label: const Text('Delete account'),
        ),
      ],
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({this.accountEmail, super.key});

  final String? accountEmail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('WholesaleMate',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  const Text(PrivacyInfo.updated),
                  for (final section in PrivacyInfo.sections) ...[
                    const SizedBox(height: 24),
                    Text(section.$1,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(section.$2),
                  ],
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AccountDeletionScreen(accountEmail: accountEmail),
                      ),
                    ),
                    icon: const Icon(Icons.person_remove_outlined),
                    label: const Text('Request account deletion'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AccountDeletionScreen extends StatefulWidget {
  const AccountDeletionScreen({
    this.accountEmail,
    this.openEmail,
    super.key,
  });

  final String? accountEmail;
  final Future<bool> Function(Uri)? openEmail;

  @override
  State<AccountDeletionScreen> createState() => _AccountDeletionScreenState();
}

class _AccountDeletionScreenState extends State<AccountDeletionScreen> {
  bool _opening = false;
  String? _notice;

  Future<void> _request() async {
    if (_opening) return;
    setState(() => _opening = true);
    var opened = false;
    try {
      final uri = PrivacyInfo.deletionEmail(widget.accountEmail);
      opened = await (widget.openEmail?.call(uri) ??
          launchUrl(uri, mode: LaunchMode.externalApplication));
    } catch (_) {
      // The address and copyable request remain available without a mail app.
    }
    if (!mounted) return;
    setState(() {
      _opening = false;
      _notice = opened
          ? 'Send the email in your email app to submit your request. '
              'Your account has not been deleted.'
          : 'Could not open an email app. Copy the request below and email '
              'it to ${PrivacyInfo.supportEmail}.';
    });
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(
        text: 'To: ${PrivacyInfo.supportEmail}\n'
            'Subject: WholesaleMate account deletion\n\n'
            '${PrivacyInfo.deletionMessage(widget.accountEmail)}',
      ));
      if (!mounted) return;
      setState(() => _notice = 'Request copied. Email it to '
          '${PrivacyInfo.supportEmail} to submit it.');
    } catch (_) {
      if (!mounted) return;
      setState(
          () => _notice = 'Could not copy. Select the request text below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request account deletion')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delete your WholesaleMate account',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  const Text('Request permanent deletion of your sign-in '
                      'account and associated business, store, customer and '
                      'ledger data. You will lose access to these records '
                      'when deletion is completed. Save any records you need '
                      'before submitting your request.'),
                  const SizedBox(height: 16),
                  const Text('Requests are handled manually. Send the email '
                      'from your account’s email address so support can verify '
                      'ownership. You can also request deletion by email '
                      'without signing in or installing the app. Never '
                      'include a password or national ID document.'),
                  const SizedBox(height: 16),
                  const Text('If particular records must be retained by law, '
                      'support will explain which records, why, and for how '
                      'long. Suspending an account is not deletion. Support '
                      'will confirm when your request is completed.'),
                  const SizedBox(height: 16),
                  const SelectableText(PrivacyInfo.supportEmail),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _opening ? null : _request,
                    icon: const Icon(Icons.email_outlined),
                    label: Text(
                        _opening ? 'Opening email…' : 'Email deletion request'),
                  ),
                  TextButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy deletion request'),
                  ),
                  if (_notice != null) ...[
                    const SizedBox(height: 16),
                    Semantics(liveRegion: true, child: Text(_notice!)),
                  ],
                  const SizedBox(height: 24),
                  Text('Request text',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SelectableText(
                      PrivacyInfo.deletionMessage(widget.accountEmail)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
