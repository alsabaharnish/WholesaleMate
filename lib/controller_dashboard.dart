import 'package:flutter/material.dart';

import 'formatting.dart';
import 'models.dart';
import 'services.dart';
import 'theme.dart';
import 'widgets.dart';

class ControllerDashboard extends StatefulWidget {
  const ControllerDashboard({
    required this.profile,
    required this.authService,
    required this.controllerService,
    super.key,
  });

  final AppUserProfile profile;
  final AuthService authService;
  final SystemControllerService controllerService;

  @override
  State<ControllerDashboard> createState() => _ControllerDashboardState();
}

class _ControllerDashboardState extends State<ControllerDashboard> {
  String _query = '';
  BusinessStatus? _statusFilter;

  /// Created once. Rebuilding these in `build` would drop and re-open four
  /// Firestore listeners on every keystroke in the search field.
  late final Stream<List<BusinessAccount>> _businesses =
      widget.controllerService.watchBusinesses();
  late final Stream<List<WholesalerInvite>> _invites =
      widget.controllerService.watchInvites();
  late final Stream<List<Customer>> _customers =
      widget.controllerService.watchAllCustomers();
  late final Stream<List<LedgerTransaction>> _transactions =
      widget.controllerService.watchAllTransactions();

  Future<void> _addWholesaler() async {
    final input = await showDialog<_InviteInput>(
      context: context,
      builder: (_) => const _AddInviteDialog(),
    );
    if (input == null || !mounted) return;
    try {
      await widget.controllerService.createWholesalerInvite(
        businessName: input.businessName,
        ownerName: input.ownerName,
        email: input.email,
        phone: input.phone,
      );
      if (!mounted) return;
      showAppMessage(
        context,
        'Invitation created for ${input.email}. Ask them to open the app and '
        'select "Complete wholesaler invitation".',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _editWholesaler(BusinessAccount business) async {
    final input = await showDialog<_ProfileInput>(
      context: context,
      builder: (_) => _EditWholesalerDialog(business: business),
    );
    if (input == null || !mounted) return;
    try {
      await widget.controllerService.updateWholesaler(
        uid: business.id,
        businessName: input.businessName,
        ownerName: input.ownerName,
        phone: input.phone,
      );
      if (!mounted) return;
      showAppMessage(
        context,
        '${input.businessName} updated.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _changeStatus(BusinessAccount business) async {
    final next =
        business.isActive ? BusinessStatus.suspended : BusinessStatus.active;
    final activating = next == BusinessStatus.active;
    final confirmed = await confirmAction(
      context,
      title: activating ? 'Activate wholesaler?' : 'Suspend wholesaler?',
      message: activating
          ? '${business.businessName} will regain access to its dashboard and '
              'business data immediately.'
          : '${business.businessName} will be blocked from all business data '
              'until you reactivate the account. Nothing is deleted.',
      confirmLabel: activating ? 'Activate' : 'Suspend',
      destructive: !activating,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.setWholesalerStatus(business.id, next);
      if (!mounted) return;
      showAppMessage(
        context,
        '${business.businessName} is now ${next.name}.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _sendPasswordReset(BusinessAccount business) async {
    final confirmed = await confirmAction(
      context,
      title: 'Send password reset email?',
      message:
          'Firebase sends a secure reset link to ${business.email}. You will '
          'not see or choose the new password.',
      confirmLabel: 'Send reset email',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.sendPasswordReset(business.email);
      if (!mounted) return;
      showAppMessage(
        context,
        'Password reset email sent to ${business.email}.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _cancelInvite(WholesalerInvite invite) async {
    final confirmed = await confirmAction(
      context,
      title: 'Cancel invitation?',
      message: '${invite.email} will no longer be able to register. You can '
          'create a new invitation for the same email later.',
      confirmLabel: 'Cancel invitation',
      cancelLabel: 'Keep invitation',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.controllerService.cancelInvite(invite.email);
      if (!mounted) return;
      showAppMessage(
        context,
        'Invitation cancelled.',
        tone: MessageTone.success,
      );
    } on ControllerFailure catch (error) {
      if (!mounted) return;
      showAppMessage(context, error.message, tone: MessageTone.danger);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await confirmAction(
      context,
      title: 'Sign out of the control center?',
      message: 'You will need your controller credentials to sign back in.',
      confirmLabel: 'Sign out',
    );
    if (confirmed) await widget.authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BusinessAccount>>(
      stream: _businesses,
      builder: (context, businessSnapshot) {
        return StreamBuilder<List<WholesalerInvite>>(
          stream: _invites,
          builder: (context, inviteSnapshot) {
            return StreamBuilder<List<Customer>>(
              stream: _customers,
              builder: (context, customerSnapshot) {
                return StreamBuilder<List<LedgerTransaction>>(
                  stream: _transactions,
                  builder: (context, transactionSnapshot) {
                    final error = businessSnapshot.error ??
                        inviteSnapshot.error ??
                        customerSnapshot.error ??
                        transactionSnapshot.error;
                    final loading = error == null &&
                        [
                          businessSnapshot.data,
                          inviteSnapshot.data,
                          customerSnapshot.data,
                          transactionSnapshot.data,
                        ].any((data) => data == null);

                    return Scaffold(
                      appBar: AppBar(
                        titleSpacing: 16,
                        title: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: context.palette.brandSolid,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.admin_panel_settings_outlined,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Flexible(
                              child: Text(
                                'Control Center',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          if (MediaQuery.sizeOf(context).width >= 560)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Center(
                                child: Text(
                                  widget.profile.email,
                                  style: context.texts.bodySmall?.copyWith(
                                    color: context.palette.subtle,
                                  ),
                                ),
                              ),
                            ),
                          IconButton(
                            onPressed: _signOut,
                            tooltip: 'Sign out',
                            icon: const Icon(Icons.logout, size: 20),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ),
                      body: error != null
                          ? ErrorStateView(error: error)
                          : loading
                              ? const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: LoadingListSkeleton(),
                                )
                              : _ControllerBody(
                                  businesses: businessSnapshot.data!,
                                  invites: inviteSnapshot.data!,
                                  customers: customerSnapshot.data!,
                                  transactions: transactionSnapshot.data!,
                                  query: _query,
                                  statusFilter: _statusFilter,
                                  onQueryChanged: (value) =>
                                      setState(() => _query = value),
                                  onStatusFilterChanged: (value) =>
                                      setState(() => _statusFilter = value),
                                  onAdd: _addWholesaler,
                                  onEdit: _editWholesaler,
                                  onStatus: _changeStatus,
                                  onPasswordReset: _sendPasswordReset,
                                  onCancelInvite: _cancelInvite,
                                ),
                      floatingActionButton: error != null || loading
                          ? null
                          : FloatingActionButton.extended(
                              onPressed: _addWholesaler,
                              icon: const Icon(Icons.mark_email_unread_outlined),
                              label: const Text('Invite wholesaler'),
                            ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ControllerBody extends StatelessWidget {
  const _ControllerBody({
    required this.businesses,
    required this.invites,
    required this.customers,
    required this.transactions,
    required this.query,
    required this.statusFilter,
    required this.onQueryChanged,
    required this.onStatusFilterChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onStatus,
    required this.onPasswordReset,
    required this.onCancelInvite,
  });

  final List<BusinessAccount> businesses;
  final List<WholesalerInvite> invites;
  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final String query;
  final BusinessStatus? statusFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<BusinessStatus?> onStatusFilterChanged;
  final VoidCallback onAdd;
  final ValueChanged<BusinessAccount> onEdit;
  final ValueChanged<BusinessAccount> onStatus;
  final ValueChanged<BusinessAccount> onPasswordReset;
  final ValueChanged<WholesalerInvite> onCancelInvite;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = businesses.where((item) => item.isActive).length;
    final pending = businesses.where((item) => item.isPending).length;
    final waitingInvites = invites.where((item) => item.isWaiting).toList();
    final totalDue = totalOutstandingDue(customers, transactions);

    final normalized = query.trim().toLowerCase();
    final filtered = businesses
        .where((business) => business.matches(normalized))
        .where(
          (business) =>
              statusFilter == null || business.status == statusFilter,
        )
        .toList();

    // Index the per-tenant data once instead of scanning the full collections
    // for every business card.
    final customersByOwner = <String, List<Customer>>{};
    for (final customer in customers) {
      customersByOwner.putIfAbsent(customer.ownerId, () => []).add(customer);
    }
    final transactionsByOwner = <String, List<LedgerTransaction>>{};
    for (final item in transactions) {
      transactionsByOwner.putIfAbsent(item.ownerId, () => []).add(item);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 1000 ? 32.0 : 18.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(horizontal, 22, horizontal, 100),
          children: [
            PageHeader(
              title: 'System controller',
              subtitle: 'Invite, approve, monitor and suspend wholesalers.',
              actions: [
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                  label: const Text('Invite wholesaler'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AdaptiveCardGrid(
              minItemWidth: 176,
              children: [
                StatCard(
                  label: 'Registered wholesalers',
                  value: '${businesses.length}',
                  helper: pending == 0
                      ? 'All accounts reviewed'
                      : '$pending waiting for approval',
                  icon: Icons.storefront_outlined,
                  color: palette.brand,
                ),
                StatCard(
                  label: 'Active accounts',
                  value: '$active',
                  helper: '${businesses.length - active} inactive',
                  icon: Icons.verified_user_outlined,
                  color: palette.payment,
                ),
                StatCard(
                  label: 'Waiting invitations',
                  value: '${waitingInvites.length}',
                  helper: 'Not registered yet',
                  icon: Icons.mark_email_unread_outlined,
                  color: palette.warning,
                ),
                StatCard(
                  label: 'Combined outstanding due',
                  value: formatCompactMoney(totalDue),
                  helper: '${customers.length} retail customers tracked',
                  icon: Icons.account_balance_wallet_outlined,
                  color: palette.sell,
                ),
              ],
            ),
            if (waitingInvites.isNotEmpty) ...[
              const SizedBox(height: 26),
              Row(
                children: [
                  Text('Waiting invitations', style: context.texts.titleLarge),
                  const SizedBox(width: 8),
                  StatusPill(
                    label: '${waitingInvites.length}',
                    color: palette.warning,
                    background: palette.warningContainer,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final invite in waitingInvites)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _InviteCard(
                    invite: invite,
                    onCancel: () => onCancelInvite(invite),
                  ),
                ),
            ],
            const SizedBox(height: 26),
            Text('Wholesaler accounts', style: context.texts.titleLarge),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, inner) {
                final searchField = AppSearchField(
                  hintText: context.isCompact
                      ? 'Search wholesalers'
                      : 'Search business, owner, email or phone',
                  onChanged: onQueryChanged,
                );
                final filters = _StatusFilters(
                  value: statusFilter,
                  onChanged: onStatusFilterChanged,
                );
                if (inner.maxWidth < 640) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      searchField,
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: filters,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    filters,
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            if (businesses.isEmpty)
              EmptyState(
                icon: Icons.storefront_outlined,
                title: 'No wholesaler accounts yet',
                message:
                    'Invite a wholesaler by email. They create their own '
                    'password, then you activate the account here.',
                action: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                  label: const Text('Send the first invitation'),
                ),
              )
            else if (filtered.isEmpty)
              const EmptyState(
                icon: Icons.search_off,
                title: 'No matching accounts',
                message: 'Try a different search term or status filter.',
              )
            else
              for (final business in filtered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Builder(
                    builder: (context) {
                      final businessCustomers =
                          customersByOwner[business.id] ?? const <Customer>[];
                      final businessTransactions =
                          transactionsByOwner[business.id] ??
                              const <LedgerTransaction>[];
                      final due = totalOutstandingDue(
                        businessCustomers,
                        businessTransactions,
                      );
                      final sales = businessTransactions
                          .where((item) => item.isSell)
                          .fold<double>(
                            0,
                            (total, item) => total + item.amount,
                          );
                      return _BusinessCard(
                        business: business,
                        customerCount: businessCustomers.length,
                        transactionCount: businessTransactions.length,
                        totalDue: due,
                        totalSales: sales,
                        onEdit: () => onEdit(business),
                        onStatus: () => onStatus(business),
                        onPasswordReset: () => onPasswordReset(business),
                      );
                    },
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _StatusFilters extends StatelessWidget {
  const _StatusFilters({required this.value, required this.onChanged});

  final BusinessStatus? value;
  final ValueChanged<BusinessStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget chip(String label, BusinessStatus? status, Color color) {
      final selected = value == status;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => onChanged(status),
          selectedColor: color.withValues(alpha: 0.14),
          side: BorderSide(color: selected ? color : palette.hairline),
          labelStyle: TextStyle(
            color: selected ? color : palette.subtle,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        chip('All', null, palette.brand),
        chip('Active', BusinessStatus.active, palette.payment),
        chip('Pending', BusinessStatus.pending, palette.warning),
        chip('Suspended', BusinessStatus.suspended, palette.sell),
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.invite, required this.onCancel});

  final WholesalerInvite invite;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 12,
          children: [
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 620 ? double.infinity : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: palette.warningContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.mark_email_unread_outlined,
                      color: palette.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          invite.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${invite.ownerName} • ${invite.email}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall
                              ?.copyWith(color: palette.subtle),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          invite.createdAt == null
                              ? 'Waiting for registration'
                              : 'Invited ${formatDate(invite.createdAt!)} • waiting for registration',
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onCancel,
              style: TextButton.styleFrom(foregroundColor: palette.sell),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.business,
    required this.customerCount,
    required this.transactionCount,
    required this.totalDue,
    required this.totalSales,
    required this.onEdit,
    required this.onStatus,
    required this.onPasswordReset,
  });

  final BusinessAccount business;
  final int customerCount;
  final int transactionCount;
  final double totalDue;
  final double totalSales;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onPasswordReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (Color statusColor, Color statusSurface, IconData statusIcon) =
        switch (business.status) {
      BusinessStatus.active => (
          palette.payment,
          palette.paymentContainer,
          Icons.check_circle_outline,
        ),
      BusinessStatus.pending => (
          palette.warning,
          palette.warningContainer,
          Icons.hourglass_top,
        ),
      BusinessStatus.suspended => (
          palette.sell,
          palette.sellContainer,
          Icons.pause_circle_outline,
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.navSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    initialOf(business.businessName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            business.businessName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          StatusPill(
                            label: business.status.name.toUpperCase(),
                            color: statusColor,
                            background: statusSurface,
                            icon: statusIcon,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${business.ownerName} • ${business.email}'
                        '${business.phone.isEmpty ? '' : ' • ${business.phone}'}',
                        style: context.texts.bodySmall
                            ?.copyWith(color: palette.subtle),
                      ),
                      if (business.createdAt != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Joined ${formatDate(business.createdAt!)}',
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Manage ${business.businessName}',
                  position: PopupMenuPosition.under,
                  onSelected: (value) => switch (value) {
                    'edit' => onEdit(),
                    'status' => onStatus(),
                    'password' => onPasswordReset(),
                    _ => null,
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined, size: 19),
                        title: Text('Edit profile'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'status',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          business.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 19,
                          color: business.isActive ? palette.sell : palette.payment,
                        ),
                        title: Text(
                          business.isActive
                              ? 'Suspend account'
                              : 'Activate account',
                        ),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'password',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.lock_reset_outlined, size: 19),
                        title: Text('Send password reset'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.hairline),
              ),
              child: Wrap(
                spacing: 26,
                runSpacing: 12,
                children: [
                  _InlineMetric(
                    label: 'Retail customers',
                    value: '$customerCount',
                  ),
                  _InlineMetric(
                    label: 'Transactions',
                    value: '$transactionCount',
                  ),
                  _InlineMetric(
                    label: 'Sales recorded',
                    value: formatMoney(totalSales),
                  ),
                  _InlineMetric(
                    label: 'Outstanding due',
                    value: formatMoney(totalDue),
                    color: totalDue > 0 ? palette.sell : null,
                  ),
                ],
              ),
            ),
            if (business.isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 15, color: palette.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This wholesaler is waiting for activation.',
                      style: context.texts.bodySmall
                          ?.copyWith(color: palette.warning),
                    ),
                  ),
                  FilledButton(
                    onPressed: onStatus,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.payment,
                      foregroundColor: onAccent(palette.payment),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text('Activate'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.texts.bodySmall?.copyWith(
              color: context.palette.subtle,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _InviteInput {
  const _InviteInput({
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
  });

  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
}

class _AddInviteDialog extends StatefulWidget {
  const _AddInviteDialog();

  @override
  State<_AddInviteDialog> createState() => _AddInviteDialogState();
}

class _AddInviteDialogState extends State<_AddInviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _owner = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();

  static final RegExp _emailPattern = RegExp(r'^[^\s@/]+@[^\s@/]+\.[^\s@/]+$');

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _InviteInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        email: _email.text.trim().toLowerCase(),
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      title: const Text('Invite a wholesaler'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Business name',
                    prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                  ),
                  validator: (value) => _required(value, 'Business name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Owner name',
                    prefixIcon: Icon(Icons.person_outline, size: 19),
                  ),
                  validator: (value) => _required(value, 'Owner name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Login email',
                    prefixIcon: Icon(Icons.mail_outline, size: 19),
                    helperText: 'The wholesaler must register with this exact '
                        'address.',
                    helperMaxLines: 2,
                  ),
                  validator: (value) {
                    final missing = _required(value, 'Email');
                    if (missing != null) return missing;
                    if (!_emailPattern.hasMatch(value!.trim().toLowerCase())) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.call_outlined, size: 19),
                  ),
                  validator: (value) => _required(value, 'Phone number'),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        size: 16,
                        color: palette.subtle,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No temporary password needed. The wholesaler sets '
                          'their own password with this email, then waits for '
                          'your approval.',
                          style: context.texts.bodySmall?.copyWith(
                            color: palette.subtle,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
          label: const Text('Create invitation'),
        ),
      ],
    );
  }
}

class _ProfileInput {
  const _ProfileInput({
    required this.businessName,
    required this.ownerName,
    required this.phone,
  });

  final String businessName;
  final String ownerName;
  final String phone;
}

class _EditWholesalerDialog extends StatefulWidget {
  const _EditWholesalerDialog({required this.business});

  final BusinessAccount business;

  @override
  State<_EditWholesalerDialog> createState() => _EditWholesalerDialogState();
}

class _EditWholesalerDialogState extends State<_EditWholesalerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _business =
      TextEditingController(text: widget.business.businessName);
  late final TextEditingController _owner =
      TextEditingController(text: widget.business.ownerName);
  late final TextEditingController _phone =
      TextEditingController(text: widget.business.phone);

  @override
  void dispose() {
    _business.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _ProfileInput(
        businessName: _business.text.trim(),
        ownerName: _owner.text.trim(),
        phone: _phone.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit wholesaler profile'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _business,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Business name',
                    prefixIcon: Icon(Icons.storefront_outlined, size: 19),
                  ),
                  validator: (value) => _required(value, 'Business name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Owner name',
                    prefixIcon: Icon(Icons.person_outline, size: 19),
                  ),
                  validator: (value) => _required(value, 'Owner name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.business.email,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Login email',
                    prefixIcon: Icon(Icons.lock_outline, size: 19),
                    helperText:
                        'The authentication email cannot be changed on the '
                        'free plan.',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.call_outlined, size: 19),
                  ),
                  validator: (value) => _required(value, 'Phone number'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save changes')),
      ],
    );
  }
}
