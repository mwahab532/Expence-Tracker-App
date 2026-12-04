import 'package:flutter/material.dart';
import 'package:flutter_expence_tracker/screens/statistics/Statistics_body.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/app_widgets.dart';
import 'expense_statistics.dart';
import '../../providers/expense_provider.dart';

class StatisticsScreen extends StatelessWidget {
  final bool embedded;
  const StatisticsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseProvider>().expenses;
    final stats = ExpenseStatistics.fromExpenses(expenses);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: stats == null
          ? const EmptyState(
              icon: Icons.pie_chart_rounded,
              title: 'Nothing to show yet',
              message: 'Add some expenses to see your spending insights.',
            )
          : StatisticsBody(stats: stats),
    );
  }
}
