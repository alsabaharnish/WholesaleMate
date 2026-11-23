import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/l10n.dart';

/// Keep these disclosures aligned with web/privacy.html and the Play listing.
abstract final class PrivacyInfo {
  static const supportEmail = 'connect@impact-sol.com';

  /// The policy in the reader's language. The English text in
  /// lib/l10n/src/auth_en.arb (the `privacy*` keys) is the one kept in step
  /// with web/privacy.html; there is no second English copy here to drift.
  static List<(String, String)> localizedSections(AppLocalizations l10n) => [
        (l10n.privacyDataTitle, l10n.privacyDataBody),
        (l10n.privacyPurposeTitle, l10n.privacyPurposeBody),
        (l10n.privacyStorageTitle, l10n.privacyStorageBody),
        (l10n.privacyCrashTitle, l10n.privacyCrashBody),
        (l10n.privacyLockTitle, l10n.privacyLockBody),
        (l10n.privacySharingTitle, l10n.privacySharingBody),
        (l10n.privacyRetentionTitle, l10n.privacyRetentionBody),
        (l10n.privacyChildrenTitle, l10n.privacyChildrenBody),
        (l10n.privacyChangesTitle, l10n.privacyChangesBody),
        (l10n.privacyContactTitle, l10n.privacyContactBody),
      ];

  /// When the policy last changed, in the reader's language.
  static String localizedUpdated(AppLocalizations l10n) => l10n.privacyUpdated;

  /// The request is sent to the support mailbox, so it stays in English
  /// whatever language the app shows.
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
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.privacyMenuTooltip,
      icon: Icon(Icons.privacy_tip_outlined, color: iconColor),
      onSelected: (value) {
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => value == 'delete'
              ? AccountDeletionScreen(accountEmail: accountEmail)
              : PrivacyScreen(accountEmail: accountEmail),
        ));
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'privacy', child: Text(l10n.privacyPolicy)),
        PopupMenuItem(
          value: 'delete',
          child: Text(l10n.privacyRequestDeletion),
        ),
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
    final l10n = context.l10n;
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
          label: Text(l10n.privacyPolicy),
        ),
        TextButton.icon(
          style: style,
          onPressed: () =>
              _open(context, AccountDeletionScreen(accountEmail: accountEmail)),
          icon: const Icon(Icons.person_remove_outlined, size: 18),
          label: Text(l10n.privacyDeleteAccount),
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
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicy)),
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
                  Text(PrivacyInfo.localizedUpdated(l10n)),
                  for (final section
                      in PrivacyInfo.localizedSections(l10n)) ...[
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
                    label: Text(l10n.privacyRequestDeletion),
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
    final l10n = context.l10n;
    setState(() {
      _opening = false;
      _notice = opened
          ? l10n.privacyEmailOpened
          : l10n.privacyEmailNotOpened(PrivacyInfo.supportEmail);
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
      setState(() => _notice =
          context.l10n.privacyRequestCopied(PrivacyInfo.supportEmail));
    } catch (_) {
      if (!mounted) return;
      setState(() => _notice = context.l10n.privacyCopyFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyRequestDeletion)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.privacyDeleteTitle,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Text(l10n.privacyDeleteIntro),
                  const SizedBox(height: 16),
                  Text(l10n.privacyDeleteHandling),
                  const SizedBox(height: 16),
                  Text(l10n.privacyDeleteRetention),
                  const SizedBox(height: 16),
                  const SelectableText(PrivacyInfo.supportEmail),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _opening ? null : _request,
                    icon: const Icon(Icons.email_outlined),
                    label: Text(
                      _opening
                          ? l10n.privacyOpeningEmail
                          : l10n.privacyEmailRequest,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_outlined),
                    label: Text(l10n.privacyCopyRequest),
                  ),
                  if (_notice != null) ...[
                    const SizedBox(height: 16),
                    Semantics(liveRegion: true, child: Text(_notice!)),
                  ],
                  const SizedBox(height: 24),
                  Text(l10n.privacyRequestText,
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
