import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/providers/finance_provider.dart';
import 'package:lifehub/shared/models/finance_entry.dart';
import 'package:lifehub/core/constants/app_constants.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lifehub/shared/widgets/global_app_bar.dart';
import 'package:lifehub/shared/widgets/custom_dialog.dart';
import 'package:intl/intl.dart';
import 'package:lifehub/shared/providers/budget_category_provider.dart';
import 'package:lifehub/shared/providers/currency_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/theme/app_theme.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  String _selectedType = 'all';
  DateTime _selectedMonth = DateTime.now();
  static const int _pageSize = 20;
  int _visibleEntryCount = _pageSize;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_isLoadingMore) return;
    setState(() {
      _isLoadingMore = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        _visibleEntryCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(currencyProvider);
    final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);
    final budgetGroups = ref.watch(budgetCategoryProvider);
    final allEntries = ref.watch(financeProvider);

    // Filter entries for the selected month
    final entriesThisMonth = allEntries
        .where(
          (entry) =>
              entry.date.year == _selectedMonth.year &&
              entry.date.month == _selectedMonth.month,
        )
        .where((entry) {
          if (_selectedType == 'all') return true;
          if (_selectedType == 'income') return entry.isIncome;
          if (_selectedType == 'expense') return entry.isExpense;
          return true;
        })
        .toList();

    // Filter entries up to and including the selected month for running balance
    final lastDayOfSelectedMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    );
    final entriesUpToSelectedMonth = allEntries
        .where(
          (entry) => entry.date.isBefore(
            lastDayOfSelectedMonth.add(const Duration(days: 1)),
          ),
        )
        .toList();

    final monthlyIncome = entriesThisMonth
        .where((e) => e.isIncome)
        .fold(0.0, (sum, e) => sum + e.amount);
    final monthlyExpenses = entriesThisMonth
        .where((e) => e.isExpense)
        .fold(0.0, (sum, e) => sum + e.amount);
    final monthlyBalance = monthlyIncome - monthlyExpenses;

    // Calculate running balance up to selected month
    final totalIncome = entriesUpToSelectedMonth
        .where((e) => e.isIncome)
        .fold(0.0, (sum, e) => sum + e.amount);
    final totalExpenses = entriesUpToSelectedMonth
        .where((e) => e.isExpense)
        .fold(0.0, (sum, e) => sum + e.amount);
    final totalBalance = totalIncome - totalExpenses;

    final expenseByCategory = <String, double>{};
    for (final entry in entriesThisMonth.where((e) => e.isExpense)) {
      expenseByCategory[entry.category] =
          (expenseByCategory[entry.category] ?? 0.0) + entry.amount;
    }

    final recentEntries = List<FinanceEntry>.from(allEntries)
      ..sort((a, b) => b.date.compareTo(a.date));
    final recentEntriesThisMonth = recentEntries
        .where(
          (e) =>
              e.date.year == _selectedMonth.year &&
              e.date.month == _selectedMonth.month,
        )
        .where((entry) {
          if (_selectedType == 'all') return true;
          if (_selectedType == 'income') return entry.isIncome;
          if (_selectedType == 'expense') return entry.isExpense;
          return true;
        })
        .take(10)
        .toList();

    // 50-30-20 Rule Calculation
    final double needsPercent = 0.5;
    final double wantsPercent = 0.3;
    final double savingsPercent = 0.2;
    final double needsIdeal = monthlyIncome * needsPercent;
    final double wantsIdeal = monthlyIncome * wantsPercent;
    final double savingsIdeal = monthlyIncome * savingsPercent;

    // Categorize expenses
    double needsActual = 0;
    double wantsActual = 0;
    expenseByCategory.forEach((cat, amt) {
      if (budgetGroups.needs.contains(cat)) {
        needsActual += amt;
      } else if (budgetGroups.wants.contains(cat)) {
        wantsActual += amt;
      }
    });
    final savingsActual = monthlyIncome - (needsActual + wantsActual);
    final totalForPie =
        needsActual + wantsActual + (savingsActual > 0 ? savingsActual : 0);

    // Usable balance logic
    final isSavingsLocked = ref
        .watch(lockedCategoriesProvider)
        .contains('Savings');
    final lockedSavings = isSavingsLocked
        ? ref
                  .read(lockedCategoriesProvider.notifier)
                  .getLockedValue('Savings') ??
              0.0
        : 0.0;
    final usableBalance = totalBalance - lockedSavings;
    final needsAndWants = needsActual + wantsActual;

    return Scaffold(
      appBar: GlobalAppBar(
        title: 'Finance',
        showFilterMenu: true,
        filterItems: const [
          FilterMenuItem(value: 'all', label: 'All'),
          FilterMenuItem(value: 'income', label: 'Income'),
          FilterMenuItem(value: 'expense', label: 'Expenses'),
        ],
        selectedFilter: _selectedType,
        onFilterChanged: (value) {
          setState(() {
            _selectedType = value;
            _visibleEntryCount = _pageSize;
          });
        },
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Reload finance entries from Hive
          ref.read(financeProvider.notifier).fetchFinanceEntries();
          setState(() {
            _visibleEntryCount = _pageSize;
          });
        },
        child: entriesThisMonth.isEmpty
            ? const Center(child: Text('No transactions yet.'))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount:
                    entriesThisMonth.take(_visibleEntryCount).length +
                    (entriesThisMonth.length > _visibleEntryCount ? 1 : 0),
                itemBuilder: (context, index) {
                  final visibleEntries = entriesThisMonth
                      .take(_visibleEntryCount)
                      .toList();
                  if (index == visibleEntries.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final entry = visibleEntries[index];
                  return _buildTransactionCard(entry, currencySymbol);
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddFinanceDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month - 1,
                  );
                });
              },
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy').format(_selectedMonth),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _selectedMonth = DateTime(
                    _selectedMonth.year,
                    _selectedMonth.month + 1,
                  );
                });
              },
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(
    double income,
    double expenses,
    double balance,
    String currencySymbol,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Income',
                income,
                AppTheme.successColor,
                Icons.trending_up,
                currencySymbol,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'Expenses',
                expenses,
                AppTheme.errorColor,
                Icons.trending_down,
                currencySymbol,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildSummaryCard(
          'Balance',
          balance,
          balance >= 0
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.secondary,
          Icons.account_balance_wallet,
          currencySymbol,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    double amount,
    Color color,
    IconData icon,
    String currencySymbol,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 28),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$currencySymbol${amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpenseChart(Map<String, double> expenseByCategory) {
    if (expenseByCategory.isEmpty) return const SizedBox.shrink();

    final entries = expenseByCategory.entries.toList();
    final total = entries.fold(0.0, (sum, entry) => sum + entry.value);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Expenses by Category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: entries.map((entry) {
                    final percentage = (entry.value / total * 100);
                    return PieChartSectionData(
                      value: entry.value,
                      title: '${percentage.toStringAsFixed(1)}%',
                      radius: 60,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      color: _getCategoryColor(entry.key),
                    );
                  }).toList(),
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entries.map((entry) {
                final percentage = (entry.value / total * 100);
                return Chip(
                  label: Text(
                    '${entry.key} (${percentage.toStringAsFixed(1)}%)',
                  ),
                  backgroundColor: _getCategoryColor(
                    entry.key,
                  ).withOpacity(0.2),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(
    List<FinanceEntry> entries,
    String currencySymbol,
  ) {
    if (entries.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                SizedBox(height: 16),
                Text(
                  'No transactions yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Add your first income or expense to get started',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Transactions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...entries.map((entry) => _buildTransactionCard(entry, currencySymbol)),
      ],
    );
  }

  Widget _buildTransactionCard(FinanceEntry entry, String currencySymbol) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: entry.isIncome
              ? AppTheme.successColor.withOpacity(0.1)
              : AppTheme.errorColor.withOpacity(0.1),
          child: Icon(
            entry.isIncome ? Icons.trending_up : Icons.trending_down,
            color: entry.isIncome ? AppTheme.successColor : AppTheme.errorColor,
          ),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.category),
            Text(
              DateFormat('MMM dd, yyyy').format(entry.date),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            SizedBox(
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () async {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => EditFinanceDialog(entry: entry),
                      );
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      minimumSize: Size.zero,
                      padding: EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () async {
                      final deleted = entry;
                      await ref
                          .read(financeProvider.notifier)
                          .deleteFinanceEntry(entry.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Transaction deleted'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () async {
                              await ref
                                  .read(financeProvider.notifier)
                                  .addFinanceEntry(deleted);
                            },
                          ),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.isIncome ? '+' : '-'}$currencySymbol${entry.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: entry.isIncome
                    ? AppTheme.successColor
                    : AppTheme.errorColor,
              ),
            ),
            Text(
              entry.type.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).colorScheme.surface,
              ),
            ),
          ],
        ),
        onTap: () =>
            _showTransactionDetailDialog(context, entry, currencySymbol),
      ),
    );
  }

  void _showAddFinanceDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddFinanceDialog(),
    );
  }

  void _showTransactionDetailDialog(
    BuildContext context,
    FinanceEntry entry,
    String currencySymbol,
  ) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) => AlertDialog(
        title: Text(entry.title),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Amount: $currencySymbol${entry.amount.toStringAsFixed(2)}'),
            Text('Type: ${entry.type}'),
            Text('Category: ${entry.category}'),
            Text(
              'Date: ${DateFormat('EEEE, MMMM dd, yyyy').format(entry.date)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
      transitionBuilder: (context, anim1, anim2, child) => FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(anim1),
          child: child,
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    final colors = [
      Theme.of(context).colorScheme.primary,
      AppTheme.successColor,
      Theme.of(context).colorScheme.secondary,
      Theme.of(context).colorScheme.tertiary,
      AppTheme.errorColor,
      Theme.of(context).colorScheme.surface,
      Theme.of(context).colorScheme.surfaceVariant,
      Theme.of(context).colorScheme.onSurfaceVariant,
      Theme.of(context).colorScheme.surfaceVariant,
    ];

    final index = category.hashCode % colors.length;
    return colors[index];
  }

  Widget _buildPortfolioBar(
    WidgetRef ref,
    BuildContext context, {
    required String label,
    required double actual,
    required double ideal,
    required Color color,
    required String currencySymbol,
    required void Function(VoidCallback fn) setState,
  }) {
    final isLockable = label == 'Savings' && actual > 0;
    final lockedCategories = ref.watch(lockedCategoriesProvider);
    final lockedNotifier = ref.read(lockedCategoriesProvider.notifier);
    final isLocked = lockedCategories.contains(label);
    final lockedValue = lockedNotifier.getLockedValue(label);
    final displayActual = isLocked && lockedValue != null
        ? lockedValue
        : actual;
    final percent = ideal > 0 ? (displayActual / ideal).clamp(0.0, 2.0) : 0.0;
    final isSmall = MediaQuery.of(context).size.width < 370;
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            isSmall
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                          if (isLockable)
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              transitionBuilder: (child, anim) =>
                                  RotationTransition(
                                    turns: Tween<double>(
                                      begin: 0.8,
                                      end: 1,
                                    ).animate(anim),
                                    child: ScaleTransition(
                                      scale: anim,
                                      child: child,
                                    ),
                                  ),
                              child: IconButton(
                                key: ValueKey(isLocked),
                                icon: Icon(
                                  isLocked
                                      ? Icons.lock_rounded
                                      : Icons.lock_open_rounded,
                                  color: isLocked
                                      ? color
                                      : color.withOpacity(0.5),
                                  size: 20,
                                ),
                                tooltip: isLocked
                                    ? 'Unlock to allow updates from new transactions'
                                    : 'Lock to freeze this category',
                                onPressed: () {
                                  setState(() {
                                    lockedNotifier.toggleLock(label, ideal);
                                  });
                                },
                              ),
                            ),
                          if (isLocked)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Locked',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          // Text(
                          //   'Actual: ',
                          //   style: Theme.of(context).textTheme.bodySmall,
                          // ),
                          // Text(
                          //   '$currencySymbol${displayActual.toStringAsFixed(2)}',
                          //   style: TextStyle(
                          //     fontWeight: FontWeight.bold,
                          //     color: color,
                          //   ),
                          // ),
                          // const SizedBox(width: 8),
                          Text(
                            'Ideal: ',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '$currencySymbol${ideal.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: color.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                        if (isLockable)
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (child, anim) =>
                                RotationTransition(
                                  turns: Tween<double>(
                                    begin: 0.8,
                                    end: 1,
                                  ).animate(anim),
                                  child: ScaleTransition(
                                    scale: anim,
                                    child: child,
                                  ),
                                ),
                            child: IconButton(
                              key: ValueKey(isLocked),
                              icon: Icon(
                                isLocked
                                    ? Icons.lock_rounded
                                    : Icons.lock_open_rounded,
                                color: isLocked
                                    ? color
                                    : color.withOpacity(0.5),
                                size: 20,
                              ),
                              tooltip: isLocked
                                  ? 'Unlock to allow updates from new transactions'
                                  : 'Lock to freeze this category',
                              onPressed: () {
                                setState(() {
                                  lockedNotifier.toggleLock(label, ideal);
                                });
                              },
                            ),
                          ),
                        if (isLocked)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Locked',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        // Text(
                        //   'Actual: ',
                        //   style: Theme.of(context).textTheme.bodySmall,
                        // ),
                        // Text(
                        //   '$currencySymbol${displayActual.toStringAsFixed(2)}',
                        //   style: TextStyle(
                        //     fontWeight: FontWeight.bold,
                        //     color: color,
                        //   ),
                        // ),
                        // const SizedBox(width: 8),
                        Text(
                          'Ideal: ',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '$currencySymbol${ideal.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: percent > 2.0 ? 1.0 : percent,
              minHeight: 8,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
            if (percent > 1.2)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Over ideal by ${(percent * 100 - 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
        if (isLocked)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AddFinanceDialog extends ConsumerStatefulWidget {
  const AddFinanceDialog({super.key});

  @override
  ConsumerState<AddFinanceDialog> createState() => _AddFinanceDialogState();
}

class _AddFinanceDialogState extends ConsumerState<AddFinanceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedType = 'expense';
  String _selectedCategory = 'Food & Dining';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _updateCategoryOptions();
  }

  void _updateCategoryOptions() {
    setState(() {
      _selectedCategory = _selectedType == 'income'
          ? AppConstants.incomeCategories.first
          : AppConstants.expenseCategories.first;
    });
  }

  Future<void> _maybeAssignCategory(String category) async {
    final groups = ref.read(budgetCategoryProvider);
    final notifier = ref.read(budgetCategoryProvider.notifier);
    if (groups.needs.contains(category) ||
        groups.wants.contains(category) ||
        groups.savings.contains(category))
      return;
    String? group = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Assign "$category"'),
        content: const Text('Which group should this category belong to?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('Needs'),
            child: const Text('Needs'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('Wants'),
            child: const Text('Wants'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('Savings'),
            child: const Text('Savings'),
          ),
        ],
      ),
    );
    if (group != null) notifier.addCategory(group, category);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(currencyProvider);
    final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);
    return CustomDialog(
      title: 'Add Transaction',
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  border: const OutlineInputBorder(),
                  prefixText: '$currencySymbol',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'income', child: Text('Income')),
                  DropdownMenuItem(value: 'expense', child: Text('Expense')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                    _updateCategoryOptions();
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items:
                    (_selectedType == 'income'
                            ? AppConstants.incomeCategories
                            : AppConstants.expenseCategories)
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Date'),
                subtitle: Text(
                  DateFormat('MMM dd, yyyy').format(_selectedDate),
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              final user = Supabase.instance.client.auth.currentUser;
              if (user == null) return;
              await _maybeAssignCategory(_selectedCategory);
              final now = DateTime.now();
              final entry = FinanceEntry(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: _titleController.text,
                amount: double.parse(_amountController.text),
                type: _selectedType,
                category: _selectedCategory,
                date: _selectedDate,
                createdAt: now,
                updatedAt: now,
                userId: user.id,
              );
              ref.read(financeProvider.notifier).addFinanceEntry(entry);
              Navigator.of(context).pop();
              _showSnackBar(context, 'Transaction added successfully');
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

Widget _buildLegendPill(
  WidgetRef ref, {
  required Color color,
  required String label,
  required double actual,
  required double percent,
  required double ideal,
  required String currencySymbol,
  required void Function(VoidCallback fn) setState,
}) {
  final isLockable = label == 'Savings' && actual > 0;
  final lockedCategories = ref.watch(lockedCategoriesProvider);
  final lockedNotifier = ref.read(lockedCategoriesProvider.notifier);
  final isLocked = lockedCategories.contains(label);
  final lockedValue = lockedNotifier.getLockedValue(label);
  final displayActual = isLocked && lockedValue != null ? lockedValue : actual;

  return Stack(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${percent.clamp(0, 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '(${displayActual.toStringAsFixed(0)})',
              style: TextStyle(color: color.withOpacity(0.7), fontSize: 12),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Ideal: $ideal%',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isLockable)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween<double>(begin: 0.8, end: 1).animate(anim),
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: IconButton(
                  key: ValueKey(isLocked),
                  icon: Icon(
                    isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                    color: isLocked ? color : color.withOpacity(0.5),
                    size: 20,
                  ),
                  tooltip: isLocked
                      ? 'Unlock to allow updates from new transactions'
                      : 'Lock to freeze this category',
                  onPressed: () {
                    setState(() {
                      lockedNotifier.toggleLock(label, ideal);
                    });
                  },
                ),
              ),
            if (isLocked)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Locked',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

// --- EditBudgetCategoriesDialog scaffold ---
class EditBudgetCategoriesDialog extends ConsumerStatefulWidget {
  @override
  ConsumerState<EditBudgetCategoriesDialog> createState() =>
      _EditBudgetCategoriesDialogState();
}

class _EditBudgetCategoriesDialogState
    extends ConsumerState<EditBudgetCategoriesDialog> {
  final _newCategoryController = TextEditingController();
  String _selectedList = 'Needs';

  @override
  void dispose() {
    _newCategoryController.dispose();
    super.dispose();
  }

  void _addCategory() {
    final text = _newCategoryController.text.trim();
    if (text.isEmpty) return;
    ref.read(budgetCategoryProvider.notifier).addCategory(_selectedList, text);
    _newCategoryController.clear();
  }

  void _removeCategory(String list, String cat) {
    ref.read(budgetCategoryProvider.notifier).removeCategory(list, cat);
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(budgetCategoryProvider);
    final currentList = _selectedList == 'Needs'
        ? groups.needs
        : _selectedList == 'Wants'
        ? groups.wants
        : groups.savings;
    return AlertDialog(
      title: const Text('Edit Budget Categories'),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Needs'),
                    selected: _selectedList == 'Needs',
                    onSelected: (_) => setState(() => _selectedList = 'Needs'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Wants'),
                    selected: _selectedList == 'Wants',
                    onSelected: (_) => setState(() => _selectedList = 'Wants'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Savings'),
                    selected: _selectedList == 'Savings',
                    onSelected: (_) =>
                        setState(() => _selectedList = 'Savings'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newCategoryController,
                    decoration: InputDecoration(
                      labelText: 'Add to $_selectedList',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCategory,
                  child: const Icon(Icons.add),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(40, 48),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: ListView(
                children: currentList
                    .map(
                      (cat) => ListTile(
                        title: Text(cat),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _removeCategory(_selectedList, cat),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

// Add EditFinanceDialog for editing transactions
class EditFinanceDialog extends ConsumerStatefulWidget {
  final FinanceEntry entry;
  const EditFinanceDialog({super.key, required this.entry});

  @override
  ConsumerState<EditFinanceDialog> createState() => _EditFinanceDialogState();
}

class _EditFinanceDialogState extends ConsumerState<EditFinanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late String _selectedType;
  late String _selectedCategory;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.entry.title);
    _amountController = TextEditingController(
      text: widget.entry.amount.toString(),
    );
    _selectedType = widget.entry.type;
    _selectedCategory = widget.entry.category;
    _selectedDate = widget.entry.date;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(currencyProvider);
    final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);
    return CustomDialog(
      title: 'Edit Transaction',
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  border: const OutlineInputBorder(),
                  prefixText: '$currencySymbol',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'income', child: Text('Income')),
                  DropdownMenuItem(value: 'expense', child: Text('Expense')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items:
                    (_selectedType == 'income'
                            ? AppConstants.incomeCategories
                            : AppConstants.expenseCategories)
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Date'),
                subtitle: Text(
                  DateFormat('MMM dd, yyyy').format(_selectedDate),
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              final user = Supabase.instance.client.auth.currentUser;
              if (user == null) return;
              final updatedEntry = widget.entry.copyWith(
                title: _titleController.text,
                amount: double.parse(_amountController.text),
                type: _selectedType,
                category: _selectedCategory,
                date: _selectedDate,
                updatedAt: DateTime.now(),
              );
              await ref
                  .read(financeProvider.notifier)
                  .updateFinanceEntry(updatedEntry);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transaction updated')),
              );
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
