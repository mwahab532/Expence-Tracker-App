import 'package:flutter/material.dart';
import 'package:flutter_expence_tracker/providers/Buget_provider.dart';
import 'package:flutter_expence_tracker/providers/category_provider.dart';
import 'package:flutter_expence_tracker/providers/expense_provider.dart';
import 'package:flutter_expence_tracker/providers/payback_provider.dart';
import 'package:flutter_expence_tracker/providers/group_provider.dart';
import 'package:flutter_expence_tracker/providers/auth_provider.dart';
import 'package:flutter_expence_tracker/screens/groups/group_detail_screen.dart';
import 'package:flutter_expence_tracker/screens/payback/payback_list_screen.dart';
import 'package:flutter_expence_tracker/core/theme/app_theme.dart';
import 'package:flutter_expence_tracker/core/theme/category_style.dart';
import 'package:flutter_expence_tracker/core/widgets/app_widgets.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DashboardHome extends StatelessWidget {
  const DashboardHome({super.key});

  static const _accentColors = [
    Colors.indigo,
    Colors.teal,
    Colors.orange,
    Colors.purple,
  ];

  // ---------------------------------------------------------------------------
  // Dialogs / actions
  // ---------------------------------------------------------------------------

  Future<bool> _confirmClearBudget(BuildContext context) {
    return showConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Clear Budget?',
      message:
          'This removes your monthly budget. You can set a new one anytime.',
      confirmLabel: 'Clear',
      destructive: true,
    );
  }

  Future<void> _clearBudget(
    BuildContext context,
    BudgetProvider budgetProvider,
  ) async {
    if (!await _confirmClearBudget(context)) return;
    final success = await budgetProvider.clearBudget();
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(budgetProvider.errorMessage ?? 'Failed to clear budget'),
        ),
      );
    }
  }

  Future<void> _showSetBudgetDialog(
    BuildContext context,
    BudgetProvider budgetProvider,
  ) async {
    final controller = TextEditingController(
      text: budgetProvider.monthlyBudget > 0
          ? budgetProvider.monthlyBudget.toStringAsFixed(2)
          : '',
    );
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.savings_outlined),
        title: const Text('Monthly Budget'),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Amount',
            prefixText: 'Rs ',
          ),
        ),
        actions: [
          if (budgetProvider.isSet)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _clearBudget(context, budgetProvider);
              },
              child: Text(
                'Clear',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(controller.text);
              if (amount == null || amount < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Enter a valid amount')),
                );
                return;
              }
              final success = await budgetProvider.setMonthlyBudget(amount);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      budgetProvider.errorMessage ?? 'Failed to save budget',
                    ),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    GroupProvider groupProvider,
    dynamic group,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete Group?',
      message: 'Remove "${group.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed) groupProvider.deleteGroup(group.id);
  }

  void _openGroup(BuildContext context, dynamic group) {
    final ownerUid = context.read<AuthProvider>().user!.uid;
    final categoryProvider = context.read<CategoryProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: categoryProvider,
          child: GroupDetailScreen(
            groupId: group.id,
            groupName: group.name,
            ownerUid: ownerUid,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenseProvider = context.watch<ExpenseProvider>();
    final budgetProvider = context.watch<BudgetProvider>();
    final paybackProvider = context.watch<PaybackProvider>();
    final groupProvider = context.watch<GroupProvider>();
    final currency = NumberFormat.currency(symbol: 'Rs ');

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final displayName = (context.watch<AuthProvider>().user?.displayName ?? '')
        .trim();
    final firstName = displayName.isEmpty ? '' : displayName.split(' ').first;

    final remaining = budgetProvider.remainingWithPaybacks(
      expenseProvider.thisMonthExpenses,
      paybackProvider.thisMonthNet,
    );
    final overBudget = budgetProvider.isOverBudgetWithPaybacks(
      expenseProvider.thisMonthExpenses,
      paybackProvider.thisMonthNet,
    );

    final stats = [
      _StatData(
        'Total Expenses',
        currency.format(expenseProvider.totalExpenses),
        Icons.account_balance_wallet_outlined,
        Colors.indigo,
      ),
      _StatData(
        "Today",
        currency.format(expenseProvider.todayExpenses),
        Icons.today_outlined,
        Colors.teal,
      ),
      _StatData(
        'This Month',
        currency.format(expenseProvider.thisMonthExpenses),
        Icons.calendar_month_outlined,
        Colors.orange,
      ),
      _StatData(
        'Transactions',
        '${expenseProvider.totalTransactions}',
        Icons.receipt_long_outlined,
        Colors.purple,
      ),
    ];

    return RefreshIndicator(
      onRefresh: () => Future.wait([
        expenseProvider.refresh(),
        budgetProvider.refresh(),
        context.read<CategoryProvider>().refresh(),
        groupProvider.refresh(),
      ]),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            centerTitle: false,
            toolbarHeight: 68,
            backgroundColor: theme.colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  greeting,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  firstName.isEmpty ? 'Dashboard' : firstName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton.filledTonal(
                icon: const Icon(Icons.sync_alt_rounded),
                tooltip: 'Paybacks',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: paybackProvider,
                      child: const PaybackListScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          if (expenseProvider.isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // Budget
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverToBoxAdapter(
                child: budgetProvider.isSet
                    ? _BudgetCard(
                        overBudget: overBudget,
                        remaining: remaining,
                        budget: budgetProvider.monthlyBudget,
                        currency: currency,
                        onEdit: () =>
                            _showSetBudgetDialog(context, budgetProvider),
                        onClear: () => _clearBudget(context, budgetProvider),
                      )
                    : _NoBudgetCard(
                        onTap: () =>
                            _showSetBudgetDialog(context, budgetProvider),
                      ),
              ),
            ),

            // Overview
            const SliverToBoxAdapter(child: _SectionHeader(title: 'Overview')),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.45,
                ),
                delegate: SliverChildBuilderDelegate(
                  childCount: stats.length,
                  (context, i) => _StatCard(data: stats[i]),
                ),
              ),
            ),

            // Recent activity
            if (expenseProvider.expenses.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: _SectionHeader(title: 'Recent activity'),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Card(
                    child: Column(
                      children: [
                        for (var i = 0;
                            i < expenseProvider.expenses.length && i < 5;
                            i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 72),
                          _RecentRow(
                            title: expenseProvider.expenses[i].title,
                            category: expenseProvider.expenses[i].categoryName,
                            date: expenseProvider.expenses[i].date,
                            amount: currency.format(
                              expenseProvider.expenses[i].amount,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],

            // Groups
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Groups',
                count: groupProvider.groups.length,
                hint: groupProvider.groups.isEmpty
                    ? null
                    : 'Long-press to delete',
              ),
            ),
            if (groupProvider.groups.isEmpty)
              const SliverToBoxAdapter(child: _EmptyGroups())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    childCount: groupProvider.groups.length,
                    (context, i) {
                      final g = groupProvider.groups[i];
                      return _GroupCard(
                        name: g.name,
                        color: _accentColors[i % _accentColors.length],
                        onTap: () => _openGroup(context, g),
                        onLongPress: () =>
                            _confirmDeleteGroup(context, groupProvider, g),
                      );
                    },
                  ),
                ),
              ),
            if (groupProvider.groups.isEmpty)
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// Private widgets
// =============================================================================

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.count, this.hint});

  final String title;
  final int? count;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (count != null && count! > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (hint != null)
            Text(
              hint!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.overBudget,
    required this.remaining,
    required this.budget,
    required this.currency,
    required this.onEdit,
    required this.onClear,
  });

  final bool overBudget;
  final double remaining;
  final double budget;
  final NumberFormat currency;
  final VoidCallback onEdit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spent = budget - remaining;
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final percent = (progress * 100).round();

    final colors = overBudget
        ? [const Color(0xFFB91C1C), const Color(0xFFEF4444)]
        : [theme.colorScheme.primary, theme.colorScheme.tertiary];
    const onColor = Colors.white;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                overBudget
                    ? Icons.warning_amber_rounded
                    : Icons.savings_outlined,
                color: onColor.withValues(alpha: 0.9),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                overBudget ? 'Over Budget' : 'Remaining Budget',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: onColor.withValues(alpha: 0.9),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: onColor,
                tooltip: 'Edit budget',
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                color: onColor,
                tooltip: 'Clear budget',
                onPressed: onClear,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currency.format(remaining.abs()),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: onColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: onColor.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(onColor),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${currency.format(spent < 0 ? 0 : spent)} spent · $percent% used',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onColor.withValues(alpha: 0.9),
                      ),
                    ),
                    Text(
                      'of ${currency.format(budget)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onColor.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoBudgetCard extends StatelessWidget {
  const _NoBudgetCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No budget set',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Set a monthly budget to track your spending',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.add_circle_outline, color: theme.colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatData {
  const _StatData(this.label, this.value, this.icon, this.color);

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: data.color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, color: data.color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  data.value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.name,
    required this.color,
    required this.onTap,
    required this.onLongPress,
  });

  final String name;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.70)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_outward_rounded,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 20,
                    ),
                  ],
                ),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.4,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.groups_outlined,
                size: 34,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Groups Yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first expense group to split bills and track shared expenses with friends and family.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
  });

  final String title;
  final String category;
  final DateTime date;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = CategoryStyle.colorFor(category);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconBadge(icon: CategoryStyle.iconFor(category), color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '$category · ${DateFormat.MMMd().format(date)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppTheme.expense(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
