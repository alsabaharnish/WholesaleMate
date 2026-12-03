import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';

import 'l10n/l10n.dart';
import 'theme.dart';

/// The WholesaleMate mark: a bound ledger with its spine on the left and three
/// lines of entries, the last one shorter.
///
/// The geometry is the Android launcher icon's
/// (`android/app/src/main/res/drawable/ic_launcher_foreground.xml`), so the
/// mark inside the app is the one on the home screen and in the store.
class LedgerGlyph extends StatelessWidget {
  const LedgerGlyph({
    required this.height,
    this.color = Colors.white,
    super.key,
  });

  /// Height of the book. Its width follows the drawing's 44:48 proportion.
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(height * 44 / 48, height),
      painter: _LedgerGlyphPainter(color),
    );
  }
}

class _LedgerGlyphPainter extends CustomPainter {
  const _LedgerGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // One unit of the launcher drawing, whose book is 44 wide and 48 tall.
    final u = size.height / 48;
    Rect bar(double left, double top, double width, double height) =>
        Rect.fromLTWH(left * u, top * u, width * u, height * u);
    // Even-odd fill cuts the spine and the three entry lines out of the book.
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(
        RRect.fromRectAndRadius(bar(0, 0, 44, 48), Radius.circular(5 * u)),
      )
      ..addRect(bar(7, 0, 4, 48))
      ..addRect(bar(17, 11, 19, 4))
      ..addRect(bar(17, 21, 19, 4))
      ..addRect(bar(17, 31, 13, 4));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_LedgerGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The logo tile: the white ledger on flat Ledger Violet, with corners at 29%
/// of its side. [glow] adds the soft violet shadow used only for the large
/// tile on the sign-in and splash screens.
class BrandTile extends StatelessWidget {
  const BrandTile({this.size = 38, this.glow = false, super.key});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.brandSolid,
        borderRadius: BorderRadius.circular(size * AppTheme.radiusTileRatio),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: palette.brandSolid.withValues(alpha: 0.24),
                  blurRadius: size * 0.43,
                  offset: Offset(0, size * 0.18),
                ),
              ]
            : null,
      ),
      child: LedgerGlyph(height: size * 0.6),
    );
  }
}

/// [pending] means the change is safely on the device but the server has not
/// confirmed it yet, so it must not be reported as a completed save.
enum MessageTone { neutral, success, pending, danger }

/// Single entry point for user feedback so every screen gets the same
/// floating snack bar treatment.
void showAppMessage(
  BuildContext context,
  String message, {
  MessageTone tone = MessageTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  // Callers often report the outcome of an await; by then the page that
  // started the work may be gone, and looking up its messenger would throw.
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final palette = context.palette;
  final (Color background, IconData icon) = switch (tone) {
    MessageTone.success => (palette.payment, Icons.check_circle_outline),
    MessageTone.pending => (palette.warning, Icons.cloud_upload_outlined),
    MessageTone.danger => (context.colors.error, Icons.error_outline),
    MessageTone.neutral => (palette.navSurface, Icons.info_outline),
  };
  final foreground = onAccent(background);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: background,
        // Material 3 makes snack bars with actions persistent by default.
        // Keep the action available while still respecting our duration.
        persist: false,
        duration: duration ??
            Duration(
              seconds: switch (tone) {
                // Failures and unsynced writes both need reading time.
                MessageTone.danger || MessageTone.pending => 6,
                MessageTone.success || MessageTone.neutral => 3,
              },
            ),
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: foreground,
                onPressed: onAction,
              ),
        content: Row(
          children: [
            Icon(icon, color: foreground, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
}

/// Title + subtitle + trailing actions used at the top of every page.
class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    required this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 620;
        final heading = Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // A flat Ledger Violet accent rule; the brand uses no gradients
            // or glows outside the large logo tile.
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: palette.brandSolid,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? context.texts.headlineSmall
                        : context.texts.headlineMedium,
                  ),
                  const SizedBox(height: AppSpace.s1),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodyMedium?.copyWith(
                      color: palette.subtle,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        if (actions.isEmpty) return heading;
        final actionRow = Wrap(
          spacing: AppSpace.s3,
          runSpacing: AppSpace.s3,
          children: actions,
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heading, const SizedBox(height: 16), actionRow],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 20),
            actionRow,
          ],
        );
      },
    );
  }
}

/// Consistent section heading for information cards and long lists.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.brand.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Icon(icon, size: 20, color: palette.brand),
          ),
          const SizedBox(width: AppSpace.s3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.texts.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: context.texts.bodySmall?.copyWith(
                    color: palette.subtle,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          // Kept to the right edge. A bare Flexible beside the Expanded title
          // took half the row and left the action floating in its middle.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: trailing!,
          ),
        ],
      ],
    );
  }
}

/// Search field with a debounce so list filtering does not run on every
/// keystroke, plus a clear button once there is text.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    required this.hintText,
    required this.onChanged,
    this.controller,
    this.debounce = const Duration(milliseconds: 220),
    super.key,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final Duration debounce;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late TextEditingController _controller;
  late bool _ownsController;
  Timer? _timer;
  bool _hasText = false;
  String _lastValue = '';

  @override
  void initState() {
    super.initState();
    _attachController(widget.controller);
  }

  void _attachController(TextEditingController? controller) {
    _ownsController = controller == null;
    _controller = controller ?? TextEditingController();
    _hasText = _controller.text.isNotEmpty;
    _lastValue = _controller.text;
    _controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    _timer?.cancel();
    _controller.removeListener(_handleControllerChange);
    if (_ownsController) _controller.dispose();
    _attachController(widget.controller);
  }

  /// Listening to the controller, rather than only [TextField.onChanged], keeps
  /// the filtered results in sync when a parent clears or replaces the search
  /// value programmatically (for example, after switching stores).
  void _handleControllerChange() {
    final value = _controller.text;
    final hasText = value.isNotEmpty;
    if (mounted && hasText != _hasText) setState(() => _hasText = hasText);
    if (value == _lastValue) return;
    _lastValue = value;
    _timer?.cancel();
    _timer = Timer(widget.debounce, () {
      if (mounted) widget.onChanged(value);
    });
  }

  /// Pressing the keyboard's search key should show results at once rather
  /// than waiting out the debounce.
  void _submit(String value) {
    _timer?.cancel();
    _lastValue = value;
    widget.onChanged(value);
  }

  void _clear() {
    _timer?.cancel();
    // Suppress the controller listener's debounced callback; a clear action is
    // intentional and should update the result list immediately.
    _lastValue = '';
    _controller.clear();
    widget.onChanged('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.removeListener(_handleControllerChange);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: _submit,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _hasText
            ? IconButton(
                onPressed: _clear,
                tooltip: context.l10n.widgetClearSearch,
                icon: const Icon(Icons.close, size: 18),
              )
            : null,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: palette.brand),
            ),
            const SizedBox(height: AppSpace.s5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: context.texts.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.texts.bodyMedium
                    ?.copyWith(color: palette.subtle, height: 1.5),
              ),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Friendly failure view. Firestore permission failures get a dedicated
/// explanation because they are almost always a rules or approval problem.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({required this.error, this.onRetry, super.key});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Prefer the structured Firebase code; fall back to the message text for
    // plain exceptions and strings.
    final code = error is FirebaseException
        ? (error as FirebaseException).code.toLowerCase()
        : '';
    final text = '$code ${error.toString().toLowerCase()}';
    final isPermission = code == 'permission-denied' ||
        code == 'unauthenticated' ||
        text.contains('permission');
    final isOffline = !isPermission &&
        (code == 'unavailable' ||
            code == 'deadline-exceeded' ||
            code == 'network-request-failed' ||
            text.contains('unavailable') ||
            text.contains('network'));

    final l10n = context.l10n;
    final title = isPermission
        ? l10n.widgetErrorNoAccessTitle
        : isOffline
            ? l10n.widgetErrorOfflineTitle
            : l10n.widgetErrorLoadTitle;
    final message = isPermission
        ? l10n.widgetErrorNoAccessMessage
        : isOffline
            ? l10n.widgetErrorOfflineMessage
            : l10n.widgetErrorLoadMessage;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.s5),
                decoration: BoxDecoration(
                  color: context.colors.errorContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isOffline ? Icons.wifi_off_outlined : Icons.report_outlined,
                  size: 32,
                  color: context.colors.error,
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.texts.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.texts.bodyMedium
                    ?.copyWith(color: palette.subtle, height: 1.5),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.commonTryAgain),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmer-free skeleton placeholder shown while the first snapshot loads.
/// It keeps the page layout stable instead of flashing a bare spinner.
class LoadingListSkeleton extends StatelessWidget {
  const LoadingListSkeleton(
      {this.itemCount = 5, this.showTiles = true, super.key});

  final int itemCount;
  final bool showTiles;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget block(double height, {double? width, double radius = 10}) =>
        Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: palette.hairline,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    return IgnorePointer(
      child: Semantics(
        label: context.l10n.widgetLoading,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            if (showTiles) ...[
              Row(
                children: [
                  Expanded(child: block(96)),
                  const SizedBox(width: 12),
                  Expanded(child: block(96)),
                ],
              ),
              const SizedBox(height: 16),
            ],
            for (var i = 0; i < itemCount; i++) ...[
              Row(
                children: [
                  block(44, width: 44, radius: 22),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        block(12, width: 160),
                        const SizedBox(height: 8),
                        block(10, width: 220),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.s3),
                  block(12, width: 64),
                ],
              ),
              const SizedBox(height: AppSpace.s6),
            ],
          ],
        ),
      ),
    );
  }
}

/// Headline number card used on both dashboards.
class StatCard extends StatefulWidget {
  const StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.helper,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final String? helper;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  State<StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<StatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered && widget.onTap != null ? 1.012 : 1,
        duration: context.motionFast,
        curve: Curves.easeOutCubic,
        child: Card(
          elevation: _hovered && widget.onTap != null ? 3 : null,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.all(
                context.isCompact ? AppSpace.s4 : AppSpace.s5,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // The badge repeats the label's meaning in its colour: brand for
                      // dues, sell for sales, payment for payments.
                      final badge = Container(
                        padding: const EdgeInsets.all(AppSpace.s2),
                        decoration: BoxDecoration(
                          color: widget.color.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSmall),
                        ),
                        child: Icon(widget.icon, size: 20, color: widget.color),
                      );
                      final label = Text(
                        widget.label,
                        style: context.texts.bodySmall?.copyWith(
                          color: palette.subtle,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      );
                      final arrow = widget.onTap == null
                          ? null
                          : AnimatedSlide(
                              offset: _hovered
                                  ? const Offset(0.12, 0)
                                  : Offset.zero,
                              duration: context.motionFast,
                              child: Icon(
                                Icons.arrow_forward,
                                size: 18,
                                color: palette.subtle,
                              ),
                            );
                      // On a narrow card the label gets the full width under the badge,
                      // so words never break part-way.
                      if (constraints.maxWidth < 150) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              badge,
                              const Spacer(),
                              if (arrow != null) arrow
                            ]),
                            const SizedBox(height: AppSpace.s3),
                            label,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          badge,
                          const SizedBox(width: AppSpace.s3),
                          Expanded(child: label),
                          if (arrow != null) arrow,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpace.s4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.value,
                      style: context.texts.headlineSmall,
                    ),
                  ),
                  if (widget.helper != null) ...[
                    const SizedBox(height: AppSpace.s1),
                    Text(
                      widget.helper!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall?.copyWith(
                        color: palette.subtle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Coloured pill used for account status and transaction type.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    super.key,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // StatusTag: 28px tall, chip corners, 12px bold, sentence case. The
    // label always names the state; the tint only repeats it.
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: AppSpace.s1),
          ],
          // Flexible so a long Bangla label or large text ellipsises inside
          // a narrow row instead of overflowing it.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                height: 1.33,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A responsive grid that lays cards out at a target width instead of a fixed
/// column count, so it adapts to any window size.
class AdaptiveCardGrid extends StatelessWidget {
  const AdaptiveCardGrid({
    required this.children,
    this.minItemWidth = 240,
    this.spacing = 12,
    super.key,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final columns =
            (maxWidth / minItemWidth).floor().clamp(1, children.length);
        final itemWidth = (maxWidth - (columns - 1) * spacing) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

/// Asks for confirmation before an action the user cannot undo from the UI.
///
/// [cancelLabel] defaults to the translated "Cancel".
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: destructive
              ? dialogContext.colors.errorContainer
              : dialogContext.colors.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          destructive ? Icons.warning_amber_outlined : Icons.help_outline,
          color: destructive
              ? dialogContext.colors.error
              : dialogContext.colors.primary,
        ),
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.5),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel ?? dialogContext.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: dialogContext.palette.sell,
                  foregroundColor: onAccent(dialogContext.palette.sell),
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// The flat Ledger Violet headline panel: the dashboard's due and the dues
/// total sit on it in white.
///
/// Its only ornament is the brand's own: faint ruled lines and a margin, as on
/// a ledger page, with the ledger mark watermarked in the corner. Everything
/// is flat; the brand uses no gradients or glows.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s6),
    this.watermark = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Draws the large ledger mark in the bottom corner.
  final bool watermark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.hero,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: CustomPaint(
          painter: _LedgerRulesPainter(watermark: watermark),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _LedgerRulesPainter extends CustomPainter {
  const _LedgerRulesPainter({required this.watermark});

  final bool watermark;

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    // Ruled lines across the right side only, so the figure on the left sits
    // on a clean ground.
    final start = size.width * 0.62;
    for (var y = 28.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(start, y), Offset(size.width, y), rule);
    }
    // The ledger's double margin rule.
    final margin = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(start, 0), Offset(start, size.height), margin);
    canvas.drawLine(
      Offset(start + 5, 0),
      Offset(start + 5, size.height),
      margin,
    );

    if (!watermark) return;
    // The mark, large and faint, bleeding off the top-right corner where the
    // panel's text is shortest.
    final height = math.min(size.height * 0.8, 150.0);
    canvas.save();
    canvas.translate(
      size.width - height * 44 / 48 * 0.62,
      -height * 0.28,
    );
    _LedgerGlyphPainter(Colors.white.withValues(alpha: 0.07))
        .paint(canvas, Size(height * 44 / 48, height));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LedgerRulesPainter oldDelegate) =>
      oldDelegate.watermark != watermark;
}

/// A square shortcut: an icon on its own soft tint above a short label.
///
/// Used in a row for the actions a wholesaler takes many times a day. The
/// label always names the action; the tint only repeats its meaning.
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
    this.tooltip,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color background;

  /// Null shows the tile disabled.
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onTap != null;
    final tile = Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: AppSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: enabled ? background : palette.hairline,
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: enabled ? color : palette.subtle,
                ),
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: enabled ? context.colors.onSurface : palette.subtle,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: tooltip == null ? tile : Tooltip(message: tooltip!, child: tile),
    );
  }
}

/// The ground behind the sign-in, registration and account-state screens:
/// the canvas with a flat Ledger Violet band across the top, ruled like a
/// ledger page, that the centred card overlaps.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({required this.child, this.safeTop = true, super.key});

  final Widget child;

  /// Whether the child keeps clear of the status bar.
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final height = math.min(MediaQuery.sizeOf(context).height * 0.34, 300.0);
    return ColoredBox(
      color: palette.canvas,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: height,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.hero,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppSpace.s8),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(AppSpace.s8),
                  ),
                  child: CustomPaint(
                    painter: const _LedgerRulesPainter(watermark: true),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(child: SafeArea(top: safeTop, child: child)),
        ],
      ),
    );
  }
}
