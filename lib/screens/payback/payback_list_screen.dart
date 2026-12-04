import 'package:flutter/material.dart';
import 'package:flutter_expence_tracker/data/models/payback_model.dart';
import 'package:flutter_expence_tracker/providers/payback_provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

enum PaybackFilter { all, received, given }

class PaybackListScreen extends StatefulWidget {
  const PaybackListScreen({super.key});

  @override
  State<PaybackListScreen> createState() => _PaybackListScreenState();
}

class _PaybackListScreenState extends State<PaybackListScreen> {
  PaybackFilter _selectedFilter = PaybackFilter.all;

  Future<void> _delete(
    BuildContext context,
    PaybackProvider provider,
    PaybackModel payback,
  ) async {
    final success = await provider.deletePayback(payback.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '"${payback.personName}" removed'
              : (provider.errorMessage ?? 'Failed to delete'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PaybackProvider>();

    final currency = NumberFormat.currency(
      symbol: 'Rs ',
      decimalDigits: 2,
    );

    // Apply filter
    List<PaybackModel> paybacks = List.from(provider.paybacks);

    switch (_selectedFilter) {
      case PaybackFilter.received:
        paybacks = paybacks
            .where((e) => e.type == PaybackType.received)
            .toList();
        break;

      case PaybackFilter.given:
        paybacks = paybacks
            .where((e) => e.type == PaybackType.given)
            .toList();
        break;

      case PaybackFilter.all:
        break;
    }

    final received = provider.paybacks
        .where((e) => e.type == PaybackType.received)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final given = provider.paybacks
        .where((e) => e.type == PaybackType.given)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final incomeColor = AppTheme.income(context);
    final expenseColor = AppTheme.expense(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Paybacks')),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                // Totals
                Row(
                  children: [
                    Expanded(
                      child: _TotalTile(
                        label: 'Received',
                        value: currency.format(received),
                        icon: Icons.south_west_rounded,
                        color: incomeColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TotalTile(
                        label: 'Given',
                        value: currency.format(given),
                        icon: Icons.north_east_rounded,
                        color: expenseColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Filter
                SegmentedButton<PaybackFilter>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: PaybackFilter.all, label: Text('All')),
                    ButtonSegment(
                      value: PaybackFilter.received,
                      label: Text('Received'),
                    ),
                    ButtonSegment(
                      value: PaybackFilter.given,
                      label: Text('Given'),
                    ),
                  ],
                  selected: {_selectedFilter},
                  onSelectionChanged: (s) =>
                      setState(() => _selectedFilter = s.first),
                ),
                const SizedBox(height: 16),

                if (paybacks.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: EmptyState(
                      icon: Icons.sync_alt_rounded,
                      title: 'No paybacks found',
                      message: 'Money you give or receive back will show here.',
                    ),
                  )
                else
                  for (final p in paybacks) ...[
                    _buildRow(context, provider, p, currency),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    PaybackProvider provider,
    PaybackModel p,
    NumberFormat currency,
  ) {
    final theme = Theme.of(context);
    final isReceived = p.type == PaybackType.received;
    final color = isReceived
        ? AppTheme.income(context)
        : AppTheme.expense(context);

    return Dismissible(
      key: ValueKey(p.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(context, provider, p),
      background: const SwipeDeleteBackground(),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBadge(
                icon: isReceived
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                color: color,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.personName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat.yMMMd().format(p.date),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (p.notes != null && p.notes!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        p.notes!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${isReceived ? '+' : '-'}${currency.format(p.amount)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalTile extends StatelessWidget {
  const _TotalTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color, size: 38),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
