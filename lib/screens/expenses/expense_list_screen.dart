import 'package:flutter/material.dart';
import 'package:flutter_expence_tracker/screens/expenses/expence_details_screen.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/category_style.dart';
import '../../core/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository_imp.dart';
import '../../providers/category_provider.dart';
import '../../providers/expense_provider.dart';

class ExpenseListScreen extends StatefulWidget {
  final bool embedded;
  const ExpenseListScreen({super.key, this.embedded = false});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final currency = NumberFormat.currency(symbol: 'Rs ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search by title',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchController.clear();
                                _applySearch(provider, '');
                              },
                            ),
                    ),
                    onChanged: (q) => _applySearch(provider, q),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  icon: const Icon(Icons.swap_vert_rounded),
                  tooltip: 'Sort',
                  onPressed: () => _showSortSheet(context, provider),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : provider.expenses.isEmpty
          ? EmptyState(
              icon: Icons.receipt_long_rounded,
              title: _searchController.text.isEmpty
                  ? 'No expenses yet'
                  : 'No matches found',
              message: _searchController.text.isEmpty
                  ? 'Tap the Add button to log your first expense.'
                  : 'Try a different search term.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: provider.expenses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final e = provider.expenses[i];
                final color = CategoryStyle.colorFor(e.categoryName);
                return Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: const SwipeDeleteBackground(),
                  confirmDismiss: (_) => _confirmDelete(context, e.title),
                  onDismissed: (_) => _deleteExpense(context, provider, e),
                  child: Card(
                    child: InkWell(
                      onTap: () {
                        final categoryProvider = context
                            .read<CategoryProvider>();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MultiProvider(
                              providers: [
                                ChangeNotifierProvider.value(value: provider),
                                ChangeNotifierProvider.value(
                                  value: categoryProvider,
                                ),
                              ],
                              child: ExpenseDetailScreen(expense: e),
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            IconBadge(
                              icon: CategoryStyle.iconFor(e.categoryName),
                              color: color,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${e.categoryName} • ${DateFormat.yMMMd().format(e.date)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              currency.format(e.amount),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.expense(context),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _applySearch(ExpenseProvider provider, String q) {
    provider.updateFilter(
      ExpenseFilter(
        categoryId: provider.filter.categoryId,
        startDate: provider.filter.startDate,
        endDate: provider.filter.endDate,
        sortBy: provider.filter.sortBy,
        searchQuery: q,
      ),
    );
    setState(() {});
  }

  Future<bool> _confirmDelete(BuildContext context, String title) {
    return showConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: 'Delete Expense',
      message: 'Delete "$title"? This can\'t be undone once confirmed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
  }

  Future<void> _deleteExpense(
    BuildContext context,
    ExpenseProvider provider,
    ExpenseModel e,
  ) async {
    final success = await provider.deleteExpense(
      e.id,
      receiptImageUrl: e.receiptImageUrl,
    );
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('"${e.title}" deleted')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to delete expense'),
        ),
      );
    }
  }

  void _showSortSheet(BuildContext context, ExpenseProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Sort by',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              for (final entry in {
                SortBy.dateDesc: 'Newest first',
                SortBy.dateAsc: 'Oldest first',
                SortBy.amountDesc: 'Amount: high to low',
                SortBy.amountAsc: 'Amount: low to high',
              }.entries)
                ListTile(
                  title: Text(entry.value),
                  selected: provider.filter.sortBy == entry.key,
                  trailing: provider.filter.sortBy == entry.key
                      ? const Icon(Icons.check_circle_rounded)
                      : null,
                  onTap: () {
                    provider.updateFilter(
                      ExpenseFilter(
                        categoryId: provider.filter.categoryId,
                        startDate: provider.filter.startDate,
                        endDate: provider.filter.endDate,
                        searchQuery: provider.filter.searchQuery,
                        sortBy: entry.key,
                      ),
                    );
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
