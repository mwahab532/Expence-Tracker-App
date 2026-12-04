import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flutter_expence_tracker/core/theme/app_theme.dart';
import 'package:flutter_expence_tracker/core/theme/category_style.dart';
import 'package:flutter_expence_tracker/core/widgets/app_widgets.dart';
import 'package:flutter_expence_tracker/domain/Repositries.dart';
import 'package:flutter_expence_tracker/data/models/group_expense_model.dart';
import 'package:flutter_expence_tracker/data/models/group_member_model.dart';
import 'package:flutter_expence_tracker/providers/group_member_provider.dart';
import 'package:flutter_expence_tracker/providers/group_expense_provider.dart';
import 'package:flutter_expence_tracker/providers/category_provider.dart';
import 'package:flutter_expence_tracker/screens/groups/add_member_screen.dart';
import 'package:flutter_expence_tracker/screens/groups/group_Expence.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String ownerUid;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.ownerUid,
  });

  @override
  Widget build(BuildContext context) {
    // Scoped locally to this group/screen — these providers only make
    // sense for the lifetime of viewing one specific group, not app-wide.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (ctx) => GroupMemberProvider(
            memberRepository: ctx.read<GroupMemberRepository>(),
            userDirectoryRepository: ctx.read<UserDirectoryRepository>(),
            ownerUid: ownerUid,
            groupId: groupId,
          ),
        ),
        ChangeNotifierProvider(
          create: (ctx) => GroupExpenseProvider(
            groupExpenseRepository: ctx.read<GroupExpenseRepository>(),
            ownerUid: ownerUid,
            groupId: groupId,
          ),
        ),
      ],
      child: _GroupDetailBody(groupName: groupName),
    );
  }
}

class _GroupDetailBody extends StatefulWidget {
  final String groupName;
  const _GroupDetailBody({required this.groupName});

  @override
  State<_GroupDetailBody> createState() => _GroupDetailBodyState();
}

class _GroupDetailBodyState extends State<_GroupDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openAddMember(BuildContext context) async {
    final memberProvider = context.read<GroupMemberProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: memberProvider,
          child: const AddMemberScreen(),
        ),
      ),
    );
  }

  Future<void> _openAddGroupExpense(
    BuildContext context, {
    GroupExpenseModel? expense,
  }) async {
    final expenseProvider = context.read<GroupExpenseProvider>();
    final memberProvider = context.read<GroupMemberProvider>();
    final categoryProvider = context.read<CategoryProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: expenseProvider),
            ChangeNotifierProvider.value(value: memberProvider),
            ChangeNotifierProvider.value(value: categoryProvider),
          ],
          child: GroupAddEditExpenseScreen(expense: expense),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final memberProvider = context.watch<GroupMemberProvider>();
    final expenseProvider = context.watch<GroupExpenseProvider>();
    final currency = NumberFormat.currency(symbol: 'Rs ');
    final isMembersTab = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Members'),
            Tab(text: 'Expenses'),
          ],
        ),
        actions: [
          if (isMembersTab)
            IconButton(
              onPressed: () => _openAddMember(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              tooltip: 'Add Member',
            ),
        ],
      ),
      floatingActionButton: isMembersTab
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openAddGroupExpense(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Expense'),
            ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // --- Members tab ---
          memberProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : memberProvider.members.isEmpty
              ? EmptyState(
                  icon: Icons.group_add_rounded,
                  title: 'No members yet',
                  message: 'Add people to this group to start splitting bills.',
                  action: FilledButton.icon(
                    onPressed: () => _openAddMember(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Add member'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  itemCount: memberProvider.members.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final m = memberProvider.members[i];
                    final owed = expenseProvider.totalsByMember[m.uid] ?? 0;
                    final label = m.displayName.isNotEmpty
                        ? m.displayName
                        : m.email;
                    final theme = Theme.of(context);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: CategoryStyle.colorAt(
                                i,
                              ).withValues(alpha: 0.18),
                              child: Text(
                                label.isEmpty ? '?' : label[0].toUpperCase(),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: CategoryStyle.colorAt(i),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (m.displayName.isNotEmpty)
                                    Text(
                                      m.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            if (owed > 0)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Text(
                                  currency.format(owed),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            IconButton(
                              icon: Icon(
                                Icons.person_remove_outlined,
                                color: theme.colorScheme.error,
                              ),
                              tooltip: 'Remove from group',
                              onPressed: () async {
                                final success = await memberProvider
                                    .removeMember(m.uid);
                                if (!context.mounted) return;
                                if (!success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        memberProvider.errorMessage ??
                                            'Failed to remove member',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

          // --- Expenses tab ---
          expenseProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : expenseProvider.expenses.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No group expenses yet',
                  message: 'Tap Add Expense to log the first shared bill.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: expenseProvider.expenses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final e = expenseProvider.expenses[i];
                    final theme = Theme.of(context);
                    return Dismissible(
                      key: ValueKey(e.id),
                      direction: DismissDirection.endToStart,
                      background: const SwipeDeleteBackground(),
                      onDismissed: (_) => expenseProvider.deleteExpense(e.id),
                      child: Card(
                        child: Theme(
                          data: theme.copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            shape: const Border(),
                            collapsedShape: const Border(),
                            leading: IconBadge(
                              icon: CategoryStyle.iconFor(e.categoryName),
                              color: CategoryStyle.colorFor(e.categoryName),
                            ),
                            title: Text(
                              e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            subtitle: Text(
                              '${e.categoryName} • ${DateFormat.MMMd().format(e.date)} • '
                              '${e.splitType == SplitType.custom ? "custom split" : "split ${e.contributorUids.length} ways"}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  currency.format(e.amount),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.expense(context),
                                  ),
                                ),
                                if (e.splitType == SplitType.equal)
                                  Text(
                                    '${currency.format(e.perPersonAmount)} each',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              12,
                            ),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Divider(height: 1),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    'Contributors',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => _openAddGroupExpense(
                                      context,
                                      expense: e,
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                ],
                              ),
                              for (final uid in e.contributorUids)
                                _ContributorRow(
                                  uid: uid,
                                  owedAmount: e.amountOwedBy(uid),
                                  members: memberProvider.members,
                                  currency: currency,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

/// Resolves a contributor's uid to their name/email from the current
/// member list and shows what they owe for one expense. Falls back
/// gracefully if the member was later removed from the group — the
/// expense still remembers who was a contributor at the time even if
/// they're no longer listed under the Members tab.
class _ContributorRow extends StatelessWidget {
  final String uid;
  final double owedAmount;
  final List<GroupMemberModel> members;
  final NumberFormat currency;

  const _ContributorRow({
    required this.uid,
    required this.owedAmount,
    required this.members,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final member = members.where((m) => m.uid == uid).firstOrNull;
    final label = member == null
        ? 'Former member'
        : (member.displayName.isNotEmpty ? member.displayName : member.email);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            Icons.person_outline_rounded,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          Text(
            currency.format(owedAmount),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
