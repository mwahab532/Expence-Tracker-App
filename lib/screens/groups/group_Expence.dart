import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_expence_tracker/core/theme/category_style.dart';
import 'package:flutter_expence_tracker/core/widgets/app_widgets.dart';
import 'package:flutter_expence_tracker/data/models/category_model.dart';
import 'package:flutter_expence_tracker/data/models/group_expense_model.dart';
import 'package:flutter_expence_tracker/providers/category_provider.dart';
import 'package:flutter_expence_tracker/providers/group_expense_provider.dart';
import 'package:flutter_expence_tracker/providers/group_member_provider.dart';

/// Add/Edit a group expense. Mirrors add_edit_expense_screen.dart's field
/// layout (Title, Amount, Date, Notes) with additions after Amount: a
/// Contributors multi-select dropdown, an Equal/Custom split toggle, and
/// — only in Custom mode — a per-contributor amount field so the total
/// doesn't have to be divided evenly (e.g. one person pays 2500 of a
/// 3000 total, another pays 500).
class GroupAddEditExpenseScreen extends StatefulWidget {
  final GroupExpenseModel? expense;
  const GroupAddEditExpenseScreen({super.key, this.expense});

  @override
  State<GroupAddEditExpenseScreen> createState() =>
      _GroupAddEditExpenseScreenState();
}

class _GroupAddEditExpenseScreenState extends State<GroupAddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(
    text: widget.expense?.title,
  );
  late final _amountController = TextEditingController(
    text: widget.expense?.amount.toString(),
  );
  late final _notesController = TextEditingController(
    text: widget.expense?.notes,
  );
  DateTime _date = DateTime.now();
  Set<String> _selectedContributorUids = {};
  bool _initializedContributors = false;
  CategoryModel? _selectedCategory;
  SplitType _splitType = SplitType.equal;
  bool _saving = false;

  /// One TextEditingController per contributor uid, used only in Custom
  /// mode. Created lazily as contributors are selected, disposed on
  /// removal/screen close — never recreated for a uid that already has one.
  final Map<String, TextEditingController> _customAmountControllers = {};

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    _date = widget.expense?.date ?? DateTime.now();
    _splitType = widget.expense?.splitType ?? SplitType.equal;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    for (final c in _customAmountControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Defaults to all current members selected (for a new expense), or the
  /// expense's originally-saved contributors (when editing). Only runs
  /// once — after that the user's own checkbox choices take over.
  void _initContributorsIfNeeded(List<String> allMemberUids) {
    if (_initializedContributors) return;
    _selectedContributorUids = widget.expense != null
        ? widget.expense!.contributorUids.toSet()
        : allMemberUids.toSet();
    _initializedContributors = true;
  }

  void _resolveInitialCategory(List<CategoryModel> categories) {
    if (_selectedCategory != null || widget.expense == null) return;
    for (final c in categories) {
      if (c.id == widget.expense!.categoryId) {
        _selectedCategory = c;
        break;
      }
    }
  }

  TextEditingController _controllerFor(String uid) {
    return _customAmountControllers.putIfAbsent(
      uid,
      () => TextEditingController(
        text: widget.expense?.customAmounts[uid]?.toStringAsFixed(2),
      ),
    );
  }

  /// Removes and disposes controllers for uids no longer selected, so
  /// toggling a contributor off doesn't leak a stale controller or leave
  /// its old value lingering if they're re-selected later.
  void _pruneUnselectedControllers() {
    final stale = _customAmountControllers.keys
        .where((uid) => !_selectedContributorUids.contains(uid))
        .toList();
    for (final uid in stale) {
      _customAmountControllers.remove(uid)?.dispose();
    }
  }

  double get _customAmountsSum {
    double sum = 0;
    for (final uid in _selectedContributorUids) {
      sum += double.tryParse(_customAmountControllers[uid]?.text ?? '') ?? 0;
    }
    return sum;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a category')));
      return;
    }
    if (_selectedContributorUids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one contributor')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0;
    Map<String, double> customAmounts = const {};

    if (_splitType == SplitType.custom) {
      customAmounts = {
        for (final uid in _selectedContributorUids)
          uid: double.tryParse(_customAmountControllers[uid]?.text ?? '') ?? 0,
      };
      if (customAmounts.values.any((v) => v <= 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enter an amount greater than 0 for each contributor',
            ),
          ),
        );
        return;
      }
      final sum = customAmounts.values.fold(0.0, (s, v) => s + v);
      if ((sum - amount).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Contributor amounts (Rs ${sum.toStringAsFixed(2)}) must add up '
              'to the total (Rs ${amount.toStringAsFixed(2)})',
            ),
          ),
        );
        return;
      }
    }

    setState(() => _saving = true);
    final provider = context.read<GroupExpenseProvider>();
    final now = DateTime.now();

    final expense = GroupExpenseModel(
      id: widget.expense?.id ?? '',
      title: _titleController.text.trim(),
      amount: amount,
      categoryId: _selectedCategory!.id,
      categoryName: _selectedCategory!.name,
      contributorUids: _selectedContributorUids.toList(),
      splitType: _splitType,
      customAmounts: customAmounts,
      date: _date,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: widget.expense?.createdAt ?? now,
    );

    final success = _isEditing
        ? await provider.updateExpense(expense)
        : await provider.addExpense(expense);

    if (!mounted) return;
    setState(() => _saving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Group expense updated' : 'Group expense added',
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Failed to save group expense',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = context.watch<GroupMemberProvider>().members;
    _initContributorsIfNeeded(members.map((m) => m.uid).toList());
    _pruneUnselectedControllers();

    final categories = context.watch<CategoryProvider>().categories;
    _resolveInitialCategory(categories);

    final amount = double.tryParse(_amountController.text) ?? 0;
    final perPerson = _selectedContributorUids.isEmpty
        ? 0
        : amount / _selectedContributorUids.length;
    final customSum = _customAmountsSum;
    final customBalanced = (customSum - amount).abs() <= 0.01;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final balancedColor = const Color(0xFF16A34A);
    final unbalancedColor = scheme.error;

    String nameOf(String uid) {
      final member = members.where((m) => m.uid == uid).firstOrNull;
      if (member == null) return 'Unknown';
      return member.displayName.isNotEmpty ? member.displayName : member.email;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Group Expense' : 'Add Group Expense'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: 'Rs ',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Enter a valid amount';
                return null;
              },
              onChanged: (_) =>
                  setState(() {}), // live-updates the previews below
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<CategoryModel>(
              initialValue: _selectedCategory,
              borderRadius: BorderRadius.circular(16),
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.sell_outlined),
              ),
              items: categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Row(
                        children: [
                          Icon(
                            CategoryStyle.iconFor(c.name),
                            size: 18,
                            color: CategoryStyle.colorFor(c.name),
                          ),
                          const SizedBox(width: 10),
                          Text(c.name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (c) => setState(() => _selectedCategory = c),
            ),
            const SizedBox(height: 16),
            DateField(
              value: _date,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 24),

            // ---- Contributors ----
            const FormSectionLabel('Who is splitting this?'),
            if (members.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No members in this group yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in members)
                    FilterChip(
                      label: Text(
                        m.displayName.isNotEmpty ? m.displayName : m.email,
                      ),
                      selected: _selectedContributorUids.contains(m.uid),
                      showCheckmark: true,
                      onSelected: (_) => setState(() {
                        if (_selectedContributorUids.contains(m.uid)) {
                          _selectedContributorUids.remove(m.uid);
                        } else {
                          _selectedContributorUids.add(m.uid);
                        }
                      }),
                    ),
                ],
              ),

            if (_selectedContributorUids.isNotEmpty) ...[
              const SizedBox(height: 24),
              const FormSectionLabel('Split'),
              SegmentedButton<SplitType>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)),
                ),
                segments: const [
                  ButtonSegment(
                    value: SplitType.equal,
                    label: Text('Equal'),
                    icon: Icon(Icons.balance_rounded),
                  ),
                  ButtonSegment(
                    value: SplitType.custom,
                    label: Text('Custom'),
                    icon: Icon(Icons.tune_rounded),
                  ),
                ],
                selected: {_splitType},
                onSelectionChanged: (selection) =>
                    setState(() => _splitType = selection.first),
              ),
              const SizedBox(height: 12),

              if (_splitType == SplitType.equal && amount > 0)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.groups_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Rs ${perPerson.toStringAsFixed(2)} each × ${_selectedContributorUids.length} '
                          '${_selectedContributorUids.length == 1 ? 'person' : 'people'}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_splitType == SplitType.custom) ...[
                Text(
                  'Enter exactly how much each person owes.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ..._selectedContributorUids.map((uid) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: _controllerFor(uid),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: nameOf(uid),
                        prefixText: 'Rs ',
                      ),
                      onChanged: (_) => setState(
                        () {},
                      ), // live-updates the running total below
                    ),
                  );
                }),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (customBalanced ? balancedColor : unbalancedColor)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        customBalanced
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        size: 20,
                        color: customBalanced ? balancedColor : unbalancedColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rs ${customSum.toStringAsFixed(2)} of Rs ${amount.toStringAsFixed(2)} allocated',
                          style: TextStyle(
                            color: customBalanced
                                ? balancedColor
                                : unbalancedColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 24),
            TextFormField(
              controller: _notesController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEditing ? 'Save Changes' : 'Add Group Expense'),
            ),
          ],
        ),
      ),
    );
  }
}
