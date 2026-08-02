import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

enum MessageTone { neutral, success, danger }

/// Single entry point for user feedback so every screen gets the same
/// floating snack bar treatment.
void showAppMessage(
  BuildContext context,
  String message, {
  MessageTone tone = MessageTone.neutral,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final palette = context.palette;
  final (Color background, IconData icon) = switch (tone) {
    MessageTone.success => (palette.payment, Icons.check_circle_outline),
    MessageTone.danger => (palette.sell, Icons.error_outline),
    MessageTone.neutral => (palette.navSurface, Icons.info_outline),
  };
  final foreground = onAccent(background);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: background,
        duration: Duration(seconds: tone == MessageTone.danger ? 6 : 3),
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
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: context.texts.headlineSmall),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: context.texts.bodyMedium
                  ?.copyWith(color: context.palette.subtle),
            ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(spacing: 10, runSpacing: 10, children: actions),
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
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  Timer? _timer;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    final hasText = value.isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
    _timer?.cancel();
    _timer = Timer(widget.debounce, () => widget.onChanged(value));
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    setState(() => _hasText = false);
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _handleChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _hasText
            ? IconButton(
                onPressed: _clear,
                tooltip: 'Clear search',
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
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: palette.hairline),
              ),
              child: Icon(icon, size: 32, color: palette.subtle),
            ),
            const SizedBox(height: 18),
            Text(title, style: context.texts.titleMedium),
            const SizedBox(height: 6),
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
    final text = error.toString();
    final isPermission = text.toLowerCase().contains('permission');
    final isOffline = text.toLowerCase().contains('unavailable') ||
        text.toLowerCase().contains('network');

    final title = isPermission
        ? 'You do not have access to this data'
        : isOffline
            ? 'No connection to Firebase'
            : 'Could not load business data';
    final message = isPermission
        ? 'Firestore rejected the request. Make sure the account is active and '
            'that firestore.rules has been deployed for this project.'
        : isOffline
            ? 'Check the internet connection. The ledger reloads automatically '
                'once the connection returns.'
            : text;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: palette.sellContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isOffline ? Icons.wifi_off_outlined : Icons.report_outlined,
                  size: 32,
                  color: palette.sell,
                ),
              ),
              const SizedBox(height: 18),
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
                  label: const Text('Try again'),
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
  const LoadingListSkeleton({this.itemCount = 5, this.showTiles = true, super.key});

  final int itemCount;
  final bool showTiles;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget block(double height, {double? width, double radius = 10}) => Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: palette.hairline,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    return IgnorePointer(
      child: Semantics(
        label: 'Loading',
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
                  const SizedBox(width: 14),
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
                  const SizedBox(width: 14),
                  block(12, width: 64),
                ],
              ),
              const SizedBox(height: 22),
            ],
          ],
        ),
      ),
    );
  }
}

/// Headline number card used on both dashboards.
class StatCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 19, color: color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: context.texts.bodySmall
                          ?.copyWith(color: palette.subtle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: palette.subtle,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: context.texts.headlineSmall?.copyWith(fontSize: 24),
                ),
              ),
              if (helper != null) ...[
                const SizedBox(height: 2),
                Text(
                  helper!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall
                      ?.copyWith(color: palette.subtle, fontSize: 11.5),
                ),
              ],
            ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final columns =
            (maxWidth / minItemWidth).floor().clamp(1, children.length);
        final itemWidth =
            (maxWidth - (columns - 1) * spacing) / columns;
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
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message, style: const TextStyle(height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel),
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
