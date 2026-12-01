import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

/// How a reminder or receipt reaches a customer.
///
/// WhatsApp alone leaves out every retailer on a button phone, so SMS sits
/// beside it, and copy/share cover anything else the wholesaler uses.
enum MessageChannel { whatsApp, sms, copy, share }

/// [raw] in international form without the plus, e.g. `8801712345678`.
///
/// Numbers saved before the phone fields converted Bangla digits, or pasted
/// with the `00` international prefix (`00880…`), would otherwise lose every
/// digit or gain a second country code, and the message would go nowhere.
String _internationalNumber(String raw) {
  var digits = asciiDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  return normalizeBangladeshPhone(digits);
}

/// The number WhatsApp messages go to: the saved WhatsApp number, or the
/// mobile number when none is saved. Empty when the customer has neither.
String whatsAppNumberOf(Customer customer) => _internationalNumber(
      _hasDigits(customer.whatsappNumber)
          ? customer.whatsappNumber
          : customer.phone,
    );

/// The number text messages go to, in international form. Empty when the
/// customer has no mobile number.
String smsNumberOf(Customer customer) => _internationalNumber(customer.phone);

/// A WhatsApp field holding only spaces or punctuation is treated as empty,
/// so the mobile number is used instead of sending to nobody.
bool _hasDigits(String value) =>
    asciiDigits(value).contains(RegExp(r'[0-9]'));

/// The link that opens [channel] with [message] ready to send to [customer],
/// or null when the channel has no link or the customer has no number for it.
Uri? customerMessageUri(
  MessageChannel channel,
  Customer customer,
  String message, {
  TargetPlatform? platform,
}) {
  final text = Uri.encodeComponent(message);
  switch (channel) {
    case MessageChannel.whatsApp:
      final phone = whatsAppNumberOf(customer);
      return phone.isEmpty
          ? null
          : Uri.parse('https://wa.me/$phone?text=$text');
    case MessageChannel.sms:
      final phone = smsNumberOf(customer);
      if (phone.isEmpty) return null;
      // iOS expects the body after `&`; every other platform after `?`.
      final separator =
          (platform ?? defaultTargetPlatform) == TargetPlatform.iOS ? '&' : '?';
      return Uri.parse('sms:+$phone${separator}body=$text');
    case MessageChannel.copy:
    case MessageChannel.share:
      return null;
  }
}

/// Shows [message] and the ways to send it. Returns the chosen channel, or
/// null when the sheet is dismissed.
Future<MessageChannel?> showCustomerMessageSheet(
  BuildContext context, {
  required String title,
  required String message,
  required Customer customer,
}) {
  return showModalBottomSheet<MessageChannel>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      final palette = sheetContext.palette;
      final canWhatsApp = whatsAppNumberOf(customer).isNotEmpty;
      final canSms = smsNumberOf(customer).isNotEmpty;

      Widget option(
        MessageChannel channel,
        IconData icon,
        String label, {
        bool enabled = true,
        Color? color,
      }) =>
          ListTile(
            enabled: enabled,
            leading: Icon(icon, color: enabled ? color : null),
            title: Text(label),
            subtitle: enabled ? null : Text(l10n.msgNoNumber),
            onTap: () => Navigator.pop(sheetContext, channel),
          );

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
                  child: Text(title, style: sheetContext.texts.titleLarge),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Text(
                    l10n.msgTo(customer.shopName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sheetContext.texts.bodySmall
                        ?.copyWith(color: palette.subtle),
                  ),
                ),
                // The exact text that will be sent, so nothing goes to a
                // customer unread.
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    border: Border.all(color: palette.hairline),
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                  child: Text(message, style: sheetContext.texts.bodyMedium),
                ),
                const SizedBox(height: 8),
                option(
                  MessageChannel.whatsApp,
                  Icons.chat_outlined,
                  l10n.msgWhatsApp,
                  enabled: canWhatsApp,
                  color: palette.payment,
                ),
                option(
                  MessageChannel.sms,
                  Icons.sms_outlined,
                  l10n.msgSms,
                  enabled: canSms,
                  color: palette.brand,
                ),
                option(MessageChannel.copy, Icons.copy_outlined, l10n.msgCopy),
                option(
                  MessageChannel.share,
                  Icons.ios_share_outlined,
                  l10n.msgShare,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Lets the wholesaler choose how to send [message] to [customer], then
/// hands it to that app. Nothing is sent without the wholesaler pressing
/// send there.
Future<void> sendCustomerMessage(
  BuildContext context, {
  required String title,
  required String message,
  required Customer customer,
}) async {
  final channel = await showCustomerMessageSheet(
    context,
    title: title,
    message: message,
    customer: customer,
  );
  if (channel == null || !context.mounted) return;
  final l10n = context.l10n;

  switch (channel) {
    case MessageChannel.copy:
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) {
        showAppMessage(context, l10n.msgCopied, tone: MessageTone.success);
      }
    case MessageChannel.share:
      final box = context.findRenderObject();
      final origin = box is RenderBox && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      try {
        await SharePlus.instance.share(
          ShareParams(text: message, sharePositionOrigin: origin),
        );
      } catch (_) {
        if (context.mounted) {
          showAppMessage(
            context,
            l10n.statementShareFailed,
            tone: MessageTone.danger,
          );
        }
      }
    case MessageChannel.whatsApp:
    case MessageChannel.sms:
      final uri = customerMessageUri(channel, customer, message);
      var launched = false;
      if (uri != null) {
        try {
          launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } catch (_) {
          launched = false;
        }
      }
      if (!launched && context.mounted) {
        showAppMessage(
          context,
          channel == MessageChannel.whatsApp
              ? l10n.homeCouldNotOpenWhatsApp
              : l10n.msgCouldNotOpenSms,
          tone: MessageTone.danger,
        );
      }
  }
}
