import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'formatting.dart';
import 'l10n/l10n.dart';
import 'models.dart';
import 'reports.dart';
import 'statement.dart';
import 'theme.dart';
import 'widgets.dart';

/// Shares a CSV export as a file through the system share sheet.
Future<void> shareCsvFile(
  BuildContext context, {
  required String kind,
  required String csv,
}) async {
  final name = exportFileName(kind, DateTime.now(), 'csv');
  final l10n = context.l10n;
  try {
    await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(utf8.encode(csv)),
          mimeType: 'text/csv',
          name: name,
        ),
      ],
      fileNameOverrides: [name],
      subject: l10n.statementExportSubject(kind),
    ));
  } catch (error) {
    if (kDebugMode) debugPrint('CSV export failed: $error');
    if (context.mounted) {
      showAppMessage(
        context,
        l10n.statementExportFailed,
        tone: MessageTone.danger,
      );
    }
  }
}

/// A4 in PDF points; statement pages are laid out at this logical size.
const _pageSize = Size(595, 842);
const _firstPageRows = 20;
const _pageRows = 31;

/// Splits statement lines into printed pages.
@visibleForTesting
List<List<StatementLine>> paginateStatement(List<StatementLine> lines) {
  if (lines.length <= _firstPageRows) return [lines];
  final pages = [lines.sublist(0, _firstPageRows)];
  for (var start = _firstPageRows; start < lines.length; start += _pageRows) {
    pages.add(lines.sublist(start, (start + _pageRows).clamp(0, lines.length)));
  }
  return pages;
}

/// Preview and share a customer's statement at one store.
class StatementScreen extends StatefulWidget {
  const StatementScreen({
    required this.customer,
    required this.store,
    required this.businessName,
    required this.openingBalance,
    required this.transactions,
    this.now,
    super.key,
  });

  final Customer customer;
  final Store store;
  final String businessName;
  final double openingBalance;
  final List<LedgerTransaction> transactions;
  final DateTime Function()? now;

  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  /// Null shows the whole account history.
  ReportPeriod? _period;
  DayRange? _custom;
  bool _busy = false;
  final _pageKeys = <GlobalKey>[];

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  DayRange? get _range =>
      _period == ReportPeriod.custom ? _custom : _period?.rangeAt(_now);

  CustomerStatement get _statement => CustomerStatement.build(
        customer: widget.customer,
        store: widget.store,
        businessName: widget.businessName,
        openingBalance: widget.openingBalance,
        transactions: widget.transactions,
        generatedAt: _now,
        range: _range,
      );

  Future<void> _choose(ReportPeriod? period) async {
    if (period != ReportPeriod.custom) {
      setState(() => _period = period);
      return;
    }
    final now = _now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: context.l10n.statementPeriodHelp,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = DayRange(picked.start, picked.end);
      _period = ReportPeriod.custom;
    });
  }

  // File names stay ASCII and English whatever the app language. A shop name
  // written only in Bangla has no ASCII left, so it falls back to a word
  // rather than leaving the name to start with a hyphen.
  String get _fileStem {
    final name = widget.customer.shopName
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final date =
        DateFormat('dd MMM yyyy', 'en_US').format(_now).replaceAll(' ', '-');
    return '${name.isEmpty ? 'customer' : name}-statement-$date';
  }

  Future<void> _run(Future<void> Function() task, String failure) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } catch (error) {
      if (kDebugMode) debugPrint('Statement share failed: $error');
      if (mounted) {
        showAppMessage(context, failure, tone: MessageTone.danger);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf(CustomerStatement statement) => _run(() async {
        final l10n = context.l10n;
        await WidgetsBinding.instance.endOfFrame;
        // Each page is compressed as soon as it is captured. Raw pixels are
        // about 8 MB a page, so holding a long statement uncompressed — and
        // copying it again into the PDF isolate — could exhaust a phone's
        // memory. The period chips are disabled while this runs, so the keys
        // cannot change underneath the loop.
        final pages = <Uint8List>[];
        for (final key in List.of(_pageKeys)) {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          try {
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            pages.add(data!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        }
        final bytes = await compute(
          buildStatementPdf,
          (
            pages: pages,
            title: l10n.statementPdfTitle(statement.customer.shopName),
            author: statement.businessName,
          ),
        );
        await SharePlus.instance.share(ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: '$_fileStem.pdf',
            ),
          ],
          fileNameOverrides: ['$_fileStem.pdf'],
          subject: l10n.statementTitleFor(statement.customer.shopName),
          sharePositionOrigin: _shareOrigin(),
        ));
      }, context.l10n.statementPdfFailed);

  Future<void> _shareText(CustomerStatement statement) => _run(
        () => SharePlus.instance.share(ShareParams(
          text: statement.toText(),
          subject: context.l10n.statementTitleFor(statement.customer.shopName),
          sharePositionOrigin: _shareOrigin(),
        )),
        context.l10n.statementShareFailed,
      );

  Future<void> _sendWhatsApp(CustomerStatement statement) async {
    final customer = statement.customer;
    final phone = normalizeBangladeshPhone(
      customer.whatsappNumber.trim().isEmpty
          ? customer.phone
          : customer.whatsappNumber,
    );
    if (phone.isEmpty) {
      showAppMessage(
        context,
        context.l10n.statementNoWhatsApp,
        tone: MessageTone.danger,
      );
      return;
    }
    final text = Uri.encodeComponent(statement.toText(maxEntries: 10));
    var launched = false;
    try {
      launched = await launchUrl(
        Uri.parse('https://wa.me/$phone?text=$text'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      showAppMessage(context, context.l10n.statementWhatsAppFailed,
          tone: MessageTone.danger);
    }
  }

  Rect? _shareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final statement = _statement;
    final pages = paginateStatement(statement.lines);
    while (_pageKeys.length < pages.length) {
      _pageKeys.add(GlobalKey());
    }
    _pageKeys.length = pages.length;

    final l10n = context.l10n;
    final periods = <(ReportPeriod?, String)>[
      (null, l10n.statementAllEntries),
      for (final period in ReportPeriod.values)
        if (period != ReportPeriod.today)
          (
            period,
            period == ReportPeriod.custom
                ? l10n.reportPeriodCustomPick
                : period.label
          ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.statementTitle),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final (period, label) in periods) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: _period == period,
                    // Changing the period mid-export would mix pages from
                    // two statements in one PDF.
                    onSelected: _busy ? null : (_) => _choose(period),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: context.palette.canvas,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(maxWidth: _pageSize.width * 1.2),
                    child: Column(
                      children: [
                        for (var i = 0; i < pages.length; i++) ...[
                          Material(
                            elevation: 2,
                            child: FittedBox(
                              child: RepaintBoundary(
                                key: _pageKeys[i],
                                child: StatementPage(
                                  statement: statement,
                                  lines: pages[i],
                                  pageNumber: i + 1,
                                  pageCount: pages.length,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _sharePdf(statement),
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.statementSharePdf),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _shareText(statement),
                    icon: const Icon(Icons.ios_share),
                    label: Text(l10n.statementShareText),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _sendWhatsApp(statement),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(l10n.statementSendWhatsApp),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds the PDF from rendered page images. Runs off the UI thread through
/// `compute`, so it only takes sendable data.
@visibleForTesting
Future<Uint8List> buildStatementPdf(
  ({
    List<Uint8List> pages,
    String title,
    String author,
  }) input,
) async {
  final document = pw.Document(
    title: input.title,
    author: input.author,
    creator: 'WholesaleMate',
  );
  for (final png in input.pages) {
    final image = pw.MemoryImage(png);
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Image(image, fit: pw.BoxFit.fill),
    ));
  }
  return document.save();
}

/// One printed A4 page, always in the light paper style and at a fixed text
/// size so every phone produces the same document.
class StatementPage extends StatelessWidget {
  const StatementPage({
    required this.statement,
    required this.lines,
    required this.pageNumber,
    required this.pageCount,
    super.key,
  });

  final CustomerStatement statement;
  final List<StatementLine> lines;
  final int pageNumber;
  final int pageCount;

  static const _ink = Color(0xFF17213A);
  static const _muted = Color(0xFF5B6478);
  static const _rule = Color(0xFFDCE0EA);
  static const _sale = Color(0xFFB4283A);
  static const _payment = Color(0xFF0E7352);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final first = pageNumber == 1;
    final last = pageNumber == pageCount;
    final store = statement.store;
    final customer = statement.customer;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Theme(
        data: AppTheme.light(),
        child: DefaultTextStyle(
          style: const TextStyle(fontSize: 9, color: _ink, height: 1.3),
          child: Container(
            width: _pageSize.width,
            height: _pageSize.height,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(36, 34, 36, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (first) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statement.businessName.trim().isEmpty
                                  ? store.storeName
                                  : statement.businessName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                store.storeName,
                                store.location,
                                store.phone,
                              ].where((s) => s.trim().isNotEmpty).join(' · '),
                              style: const TextStyle(color: _muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            l10n.statementHeading,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: Color(0xFF493AC4),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(statement.periodLabel,
                              style: const TextStyle(color: _muted)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F6FA),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.statementFor,
                            style: const TextStyle(
                                fontSize: 7.5,
                                color: _muted,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(customer.shopName,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800)),
                        Text(
                          [
                            customer.ownerName,
                            customer.phone,
                            customer.location,
                          ].where((s) => s.trim().isNotEmpty).join(' · '),
                          style: const TextStyle(color: _muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SummaryBox(
                          l10n.statementBroughtForward,
                          CustomerStatement.describeBalance(
                              statement.broughtForward)),
                      const SizedBox(width: 8),
                      _SummaryBox(
                          l10n.commonSales, formatMoney(statement.sales)),
                      const SizedBox(width: 8),
                      _SummaryBox(
                          l10n.commonPayments, formatMoney(statement.payments)),
                      const SizedBox(width: 8),
                      _SummaryBox(
                        l10n.statementBalance,
                        CustomerStatement.describeBalance(statement.closing),
                        strong: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Text(
                    l10n.statementContinued(
                      '${customer.shopName} · ${store.storeName} · '
                      '${statement.periodLabel}',
                    ),
                    style: const TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 10),
                ],
                _TableRow(
                  date: l10n.statementColumnDate,
                  details: l10n.statementColumnDetails,
                  sale: l10n.commonSale,
                  payment: l10n.commonPayment,
                  balance: l10n.statementBalance,
                  header: true,
                ),
                if (first && statement.range != null)
                  _TableRow(
                    date: formatDate(statement.range!.start),
                    details: l10n.statementBalanceBroughtForward,
                    sale: '',
                    payment: '',
                    balance: CustomerStatement.describeBalance(
                        statement.broughtForward),
                  ),
                if (first && statement.range == null)
                  _TableRow(
                    date: '',
                    details: l10n.statementOpeningBalance,
                    sale: '',
                    payment: '',
                    balance: CustomerStatement.describeBalance(
                        statement.broughtForward),
                  ),
                for (final line in lines)
                  _TableRow(
                    date: formatDate(line.entry.date),
                    details: [
                      line.entry.description,
                      if (line.entry.paymentMethod.trim().isNotEmpty)
                        paymentMethodLabel(l10n, line.entry.paymentMethod),
                    ].join(' · '),
                    sale:
                        line.entry.isSell ? formatMoney(line.entry.amount) : '',
                    payment:
                        line.entry.isSell ? '' : formatMoney(line.entry.amount),
                    balance: CustomerStatement.describeBalance(line.balance),
                  ),
                if (statement.lines.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(l10n.statementNoEntries,
                        style: const TextStyle(color: _muted)),
                  ),
                if (last)
                  _TableRow(
                    date: '',
                    details: l10n.statementClosingBalance,
                    sale: formatMoney(statement.sales),
                    payment: formatMoney(statement.payments),
                    balance:
                        CustomerStatement.describeBalance(statement.closing),
                    header: true,
                  ),
                const Spacer(),
                const Divider(color: _rule, height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.statementFooter(formatDate(statement.generatedAt)),
                        style: const TextStyle(fontSize: 7.5, color: _muted),
                      ),
                    ),
                    Text(
                        l10n.statementPageOf(
                          formatCount(pageNumber),
                          formatCount(pageCount),
                        ),
                        style: const TextStyle(fontSize: 7.5, color: _muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(
            color: strong ? const Color(0xFF493AC4) : StatementPage._rule,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 7.5, color: StatementPage._muted)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.date,
    required this.details,
    required this.sale,
    required this.payment,
    required this.balance,
    this.header = false,
  });

  final String date;
  final String details;
  final String sale;
  final String payment;
  final String balance;
  final bool header;

  @override
  Widget build(BuildContext context) {
    final weight = header ? FontWeight.w800 : FontWeight.w400;
    Widget cell(String text, int flex,
            {TextAlign align = TextAlign.start, Color? color}) =>
        Expanded(
          flex: flex,
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: TextStyle(fontWeight: weight, color: color),
          ),
        );
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: header ? const Color(0xFFF5F6FA) : null,
        border: const Border(
          bottom: BorderSide(color: StatementPage._rule, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          cell(date, 14),
          cell(details, 30),
          cell(sale, 14,
              align: TextAlign.end, color: header ? null : StatementPage._sale),
          cell(payment, 14,
              align: TextAlign.end,
              color: header ? null : StatementPage._payment),
          cell(balance, 18, align: TextAlign.end),
        ],
      ),
    );
  }
}
