import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/models/financial_plan.dart';
import 'package:lifehub/shared/providers/finance_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifehub/shared/widgets/custom_dialog.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lifehub/core/constants/app_constants.dart';
import 'package:lifehub/shared/providers/currency_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FinancialPlansScreen extends ConsumerStatefulWidget {
  const FinancialPlansScreen({super.key});

  @override
  ConsumerState<FinancialPlansScreen> createState() =>
      _FinancialPlansScreenState();
}

class _FinancialPlansScreenState extends ConsumerState<FinancialPlansScreen> {
  static const int _pageSize = 20;
  Set<String> _selectedPlans = {};
  bool _isSelectionMode = false;

  void _openPlanDetail(BuildContext context, FinancialPlan plan) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FinancialPlanDetailScreen(plan: plan),
      ),
    );
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedPlans.clear();
      }
    });
  }

  void _togglePlanSelection(String planId) {
    setState(() {
      if (_selectedPlans.contains(planId)) {
        _selectedPlans.remove(planId);
      } else {
        _selectedPlans.add(planId);
      }
    });
  }

  void _selectAllPlans(List<FinancialPlan> plans) {
    setState(() {
      _selectedPlans = plans.map((p) => p.id).toSet();
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedPlans.clear();
    });
  }

  void _deleteSelectedPlans() async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Delete Selected Plans'),
        content: Text(
          'Are you sure you want to delete ${_selectedPlans.length} plan(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final notifier = ref.read(financialPlanProvider.notifier);
      for (final planId in _selectedPlans) {
        await notifier.deletePlan(planId);
      }
      setState(() {
        _selectedPlans.clear();
        _isSelectionMode = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(filteredFinancialPlansProvider);
    final selectedCurrency = ref.watch(currencyProvider);
    final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text('${_selectedPlans.length} selected')
            : const Text('Financial Plans'),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: () => _selectAllPlans(plans),
              tooltip: 'Select All',
            ),
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearSelection,
              tooltip: 'Clear Selection',
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _selectedPlans.isNotEmpty
                  ? _deleteSelectedPlans
                  : null,
              tooltip: 'Delete Selected',
            ),
          ],
          IconButton(
            icon: Icon(_isSelectionMode ? Icons.close : Icons.checklist),
            onPressed: _toggleSelectionMode,
            tooltip: _isSelectionMode ? 'Exit Selection' : 'Select Plans',
          ),
        ],
      ),
      body: plans.isEmpty
          ? const Center(child: Text('No financial plans yet.'))
          : Column(
              children: [
                _buildSearchAndFilterSection(context, ref, plans),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildAnalyticsSection(
                          context,
                          ref,
                          plans,
                          currencySymbol,
                        ),
                        _PaginatedPlansList(
                          plans: plans,
                          currencySymbol: currencySymbol,
                          isSelectionMode: _isSelectionMode,
                          selectedPlans: _selectedPlans,
                          onPlanSelectionChanged: _togglePlanSelection,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton(
              onPressed: () => _showAddOrEditPlanDialog(context, ref),
              tooltip: 'Add Financial Plan',
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildSearchAndFilterSection(
    BuildContext context,
    WidgetRef ref,
    List<FinancialPlan> plans,
  ) {
    return Consumer(
      builder: (context, ref, child) {
        final searchQuery = ref.watch(financialPlanSearchProvider);
        final selectedCategory = ref.watch(financialPlanCategoryFilterProvider);
        final selectedStatus = ref.watch(financialPlanStatusFilterProvider);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Search Bar
              TextField(
                onChanged: (value) =>
                    ref.read(financialPlanSearchProvider.notifier).state =
                        value,
                decoration: InputDecoration(
                  hintText: 'Search plans...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () =>
                              ref
                                      .read(
                                        financialPlanSearchProvider.notifier,
                                      )
                                      .state =
                                  '',
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                ),
              ),
              const SizedBox(height: 16),
              // Category and Status Dropdowns
              Row(
                children: [
                  // Category Dropdown
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCategory,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          hint: const Text('Category'),
                          items: [
                            const DropdownMenuItem(
                              value: 'All',
                              child: Text('All Categories'),
                            ),
                            const DropdownMenuItem(
                              value: 'Needs',
                              child: Text('Needs'),
                            ),
                            const DropdownMenuItem(
                              value: 'Wants',
                              child: Text('Wants'),
                            ),
                            const DropdownMenuItem(
                              value: 'Savings',
                              child: Text('Savings'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              ref
                                      .read(
                                        financialPlanCategoryFilterProvider
                                            .notifier,
                                      )
                                      .state =
                                  value;
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Status Dropdown
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withOpacity(0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedStatus,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          hint: const Text('Status'),
                          items: [
                            const DropdownMenuItem(
                              value: 'All',
                              child: Text('All Status'),
                            ),
                            const DropdownMenuItem(
                              value: 'In Progress',
                              child: Text('In Progress'),
                            ),
                            const DropdownMenuItem(
                              value: 'Completed',
                              child: Text('Completed'),
                            ),
                            const DropdownMenuItem(
                              value: 'Overdue',
                              child: Text('Overdue'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              ref
                                      .read(
                                        financialPlanStatusFilterProvider
                                            .notifier,
                                      )
                                      .state =
                                  value;
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalyticsSection(
    BuildContext context,
    WidgetRef ref,
    List<FinancialPlan> plans,
    String currencySymbol,
  ) {
    // Group plans by category
    final needsPlans = plans.where((p) => p.group == 'Needs').toList();
    final wantsPlans = plans.where((p) => p.group == 'Wants').toList();
    final savingsPlans = plans.where((p) => p.group == 'Savings').toList();

    // Calculate totals
    final needsTotal = needsPlans.fold(0.0, (sum, p) => sum + p.currentAmount);
    final wantsTotal = wantsPlans.fold(0.0, (sum, p) => sum + p.currentAmount);
    final savingsTotal = savingsPlans.fold(
      0.0,
      (sum, p) => sum + p.currentAmount,
    );
    final totalAmount = needsTotal + wantsTotal + savingsTotal;

    // Calculate actual balance from finance entries
    final allEntries = ref.watch(financeProvider);
    final totalIncome = allEntries
        .where((e) => e.isIncome)
        .fold(0.0, (sum, e) => sum + e.amount);
    final totalExpenses = allEntries
        .where((e) => e.isExpense)
        .fold(0.0, (sum, e) => sum + e.amount);
    final actualBalance = totalIncome - totalExpenses;

    // Calculate total planned amount and funding analysis
    final totalPlannedAmount = plans.fold(
      0.0,
      (sum, p) => sum + p.targetAmount,
    );
    final totalCurrentAmount = plans.fold(
      0.0,
      (sum, p) => sum + p.currentAmount,
    );
    final neededAmount = totalPlannedAmount - actualBalance;
    final fundingStatus = actualBalance >= totalPlannedAmount
        ? 'Fully Funded'
        : 'Needs Funding';
    final completionPercentage = totalPlannedAmount > 0
        ? (totalCurrentAmount / totalPlannedAmount) * 100
        : 0.0;
    final remainingToSave = totalPlannedAmount - totalCurrentAmount;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics Overview',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          // Actual Balance Card
          Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:
                          (actualBalance >= 0
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.secondary)
                              .withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.account_balance_wallet,
                      color: actualBalance >= 0
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.secondary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Actual Balance',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: actualBalance >= 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        Text(
                          '$currencySymbol${actualBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: actualBalance >= 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                        Text(
                          'From all transactions',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Funding Analysis Cards
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.6,
                  child: _buildFundingCard(
                    context,
                    'Total Planned',
                    '$currencySymbol${totalPlannedAmount.toStringAsFixed(0)}',
                    '${plans.length} plans',
                    Icons.flag,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.6,
                  child: _buildFundingCard(
                    context,
                    'Needed Amount',
                    '$currencySymbol${neededAmount.toStringAsFixed(0)}',
                    neededAmount <= 0 ? 'Surplus' : 'To reach goals',
                    neededAmount <= 0 ? Icons.check_circle : Icons.trending_up,
                    neededAmount <= 0
                        ? Colors.green
                        : Theme.of(context).colorScheme.secondary,
                  ),
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.6,
                  child: _buildFundingCard(
                    context,
                    'Progress',
                    '${completionPercentage.toStringAsFixed(1)}%',
                    'Completed',
                    Icons.pie_chart,
                    completionPercentage >= 100
                        ? Colors.green
                        : Theme.of(context).colorScheme.tertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Funding Status and Recommendations
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        neededAmount <= 0 ? Icons.check_circle : Icons.warning,
                        color: neededAmount <= 0 ? Colors.green : Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Funding Status: $fundingStatus',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: neededAmount <= 0
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (neededAmount > 0) ...[
                    Text(
                      'You need $currencySymbol${neededAmount.toStringAsFixed(2)} more to fully fund all your plans.',
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Consider prioritizing high-value plans or increasing your savings rate.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Great! You have sufficient funds to cover all your planned goals.',
                      style: TextStyle(fontSize: 14, color: Colors.green[700]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Consider adding more ambitious financial goals.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Summary Cards
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.5,
                  child: _buildCategoryCard(
                    context,
                    'Needs',
                    needsTotal,
                    needsPlans.length,
                    currencySymbol,
                    Icons.home,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.5,

                  child: _buildCategoryCard(
                    context,
                    'Wants',
                    wantsTotal,
                    wantsPlans.length,
                    currencySymbol,
                    Icons.shopping_bag,
                    Theme.of(context).colorScheme.secondary,
                  ),
                ),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.5,

                  child: _buildCategoryCard(
                    context,
                    'Savings',
                    savingsTotal,
                    savingsPlans.length,
                    currencySymbol,
                    Icons.savings,
                    Theme.of(context).colorScheme.tertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Pie Chart
          if (totalAmount > 0)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Distribution by Category',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 200,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: PieChart(
                              PieChartData(
                                sections: [
                                  if (needsTotal > 0)
                                    PieChartSectionData(
                                      value: needsTotal,
                                      title:
                                          '${((needsTotal / totalAmount) * 100).toStringAsFixed(0)}%',
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      radius: 60,
                                      titleStyle: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (wantsTotal > 0)
                                    PieChartSectionData(
                                      value: wantsTotal,
                                      title:
                                          '${((wantsTotal / totalAmount) * 100).toStringAsFixed(0)}%',
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.secondary,
                                      radius: 60,
                                      titleStyle: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (savingsTotal > 0)
                                    PieChartSectionData(
                                      value: savingsTotal,
                                      title:
                                          '${((savingsTotal / totalAmount) * 100).toStringAsFixed(0)}%',
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.tertiary,
                                      radius: 60,
                                      titleStyle: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                ],
                                centerSpaceRadius: 40,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLegendItem(
                                  context,
                                  'Needs',
                                  needsTotal,
                                  totalAmount,
                                  currencySymbol,
                                  Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 8),
                                _buildLegendItem(
                                  context,
                                  'Wants',
                                  wantsTotal,
                                  totalAmount,
                                  currencySymbol,
                                  Theme.of(context).colorScheme.secondary,
                                ),
                                const SizedBox(height: 8),
                                _buildLegendItem(
                                  context,
                                  'Savings',
                                  savingsTotal,
                                  totalAmount,
                                  currencySymbol,
                                  Theme.of(context).colorScheme.tertiary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFundingCard(
    BuildContext context,
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    String title,
    double amount,
    int count,
    String currencySymbol,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$currencySymbol${amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$count plans',
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(
    BuildContext context,
    String label,
    double amount,
    double total,
    String currencySymbol,
    Color color,
  ) {
    final percentage = total > 0 ? (amount / total) * 100 : 0.0;
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$currencySymbol${amount.toStringAsFixed(0)} (${percentage.toStringAsFixed(1)}%)',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddOrEditPlanDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddOrEditFinancialPlanDialog(),
    );
  }
}

class _PaginatedPlansList extends StatefulWidget {
  final List<FinancialPlan> plans;
  final String currencySymbol;
  final bool isSelectionMode;
  final Set<String> selectedPlans;
  final Function(String) onPlanSelectionChanged;
  const _PaginatedPlansList({
    required this.plans,
    required this.currencySymbol,
    required this.isSelectionMode,
    required this.selectedPlans,
    required this.onPlanSelectionChanged,
  });

  @override
  State<_PaginatedPlansList> createState() => _PaginatedPlansListState();
}

class _PaginatedPlansListState extends State<_PaginatedPlansList> {
  static const int _pageSize = 20;
  int _visibleCount = _pageSize;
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
        _visibleCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final visiblePlans = widget.plans.take(_visibleCount).toList();
    return Column(
      children: [
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visiblePlans.length,
          key: const ValueKey('plans_list'),
          onReorder: (oldIndex, newIndex) {
            // Handle reordering logic here
            // For now, just show a snackbar
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Plan "${visiblePlans[oldIndex].title}" moved to position ${newIndex + 1}',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          itemBuilder: (context, index) {
            final plan = visiblePlans[index];
            final groupColor = plan.group == 'Needs'
                ? Theme.of(context).colorScheme.primary
                : plan.group == 'Wants'
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).colorScheme.tertiary;
            final progress = plan.targetAmount > 0
                ? (plan.currentAmount / plan.targetAmount).clamp(0.0, 1.0)
                : 0.0;
            return GestureDetector(
              key: ValueKey(plan.id),
              onHorizontalDragEnd: (details) {
                // Detect left to right swipe for edit
                if (details.primaryVelocity! > 0) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          AddOrEditFinancialPlanDialog(plan: plan),
                    ),
                  );
                }
              },
              child: Dismissible(
                key: ValueKey('dismissible_${plan.id}'),
                direction: DismissDirection
                    .endToStart, // Only right to left for delete
                confirmDismiss: (direction) async {
                  return await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Plan'),
                      content: Text(
                        'Are you sure you want to delete "${plan.title}"?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                },
                onDismissed: (direction) {
                  final notifier = ProviderScope.containerOf(
                    context,
                  ).read(financialPlanProvider.notifier);
                  notifier.deletePlan(plan.id);
                },
                background:
                    Container(), // Empty background required when secondaryBackground is provided
                secondaryBackground: Container(
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                child: GestureDetector(
                  onTap: () {
                    if (widget.isSelectionMode) {
                      widget.onPlanSelectionChanged(plan.id);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              FinancialPlanDetailScreen(plan: plan),
                        ),
                      );
                    }
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (widget.isSelectionMode) ...[
                                Checkbox(
                                  value: widget.selectedPlans.contains(plan.id),
                                  onChanged: (value) {
                                    widget.onPlanSelectionChanged(plan.id);
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],
                              // Drag handle
                              if (!widget.isSelectionMode) ...[
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  child: const Icon(
                                    Icons.drag_handle,
                                    color: Colors.grey,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: groupColor.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Hero(
                                  tag: 'plan-icon-${plan.id}',
                                  child: Icon(
                                    plan.group == 'Needs'
                                        ? Icons.home
                                        : plan.group == 'Wants'
                                        ? Icons.shopping_bag
                                        : Icons.savings,
                                    color: groupColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Hero(
                                      tag: 'plan-title-${plan.id}',
                                      child: Material(
                                        color: Colors.transparent,
                                        child: Text(
                                          plan.title,
                                          style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      plan.category ?? '',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                widget.currencySymbol,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                plan.targetAmount.toStringAsFixed(2),
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: groupColor.withOpacity(0.1),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              groupColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Progress: ${(progress * 100).toStringAsFixed(1)}%',
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (widget.plans.length > _visibleCount)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}

class AddOrEditFinancialPlanDialog extends ConsumerStatefulWidget {
  final FinancialPlan? plan;
  const AddOrEditFinancialPlanDialog({super.key, this.plan});

  @override
  ConsumerState<AddOrEditFinancialPlanDialog> createState() =>
      _AddOrEditFinancialPlanDialogState();
}

class _AddOrEditFinancialPlanDialogState
    extends ConsumerState<AddOrEditFinancialPlanDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _targetAmountController;
  late TextEditingController _currentAmountController;
  late TextEditingController _recurringController;
  late TextEditingController _notesController;
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedGroup = 'Needs';
  String _planType = 'Saving';
  String _category = '';
  String _frequency = 'Monthly';
  List<double> _milestones = [0.25, 0.5, 0.75];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.plan?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.plan?.description ?? '',
    );
    _targetAmountController = TextEditingController(
      text: widget.plan?.targetAmount.toString() ?? '',
    );
    _currentAmountController = TextEditingController(
      text: widget.plan?.currentAmount.toString() ?? '',
    );
    _recurringController = TextEditingController(
      text: widget.plan?.recurringContribution.toString() ?? '',
    );
    _notesController = TextEditingController(text: widget.plan?.notes ?? '');
    _startDate = widget.plan?.startDate ?? DateTime.now();
    _endDate =
        widget.plan?.endDate ?? DateTime.now().add(const Duration(days: 30));
    _selectedGroup = widget.plan?.group ?? 'Needs';
    _planType = widget.plan?.planType ?? 'Saving';
    _category = widget.plan?.category ?? '';
    _frequency = widget.plan?.contributionFrequency ?? 'Monthly';
    _milestones = widget.plan?.milestones ?? [0.25, 0.5, 0.75];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetAmountController.dispose();
    _currentAmountController.dispose();
    _recurringController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCurrency = ref.watch(currencyProvider);
    final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);
    final target = double.tryParse(_targetAmountController.text) ?? 0;
    final current = double.tryParse(_currentAmountController.text) ?? 0;
    final recurring = double.tryParse(_recurringController.text) ?? 0;
    final daysLeft = _endDate != null && _startDate != null
        ? _endDate!.difference(DateTime.now()).inDays
        : 0;
    final toGo = (target - current).clamp(0, target);
    final pacing = daysLeft > 0 ? toGo / daysLeft : 0;
    return CustomDialog(
      title: widget.plan == null ? 'Add Financial Plan' : 'Edit Financial Plan',
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedGroup,
                decoration: const InputDecoration(
                  labelText: 'Group (50-30-20)',
                ),
                items: const [
                  DropdownMenuItem(value: 'Needs', child: Text('Needs (50%)')),
                  DropdownMenuItem(value: 'Wants', child: Text('Wants (30%)')),
                  DropdownMenuItem(
                    value: 'Savings',
                    child: Text('Savings (20%)'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedGroup = value!;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _planType,
                decoration: const InputDecoration(labelText: 'Plan Type'),
                items: const [
                  DropdownMenuItem(value: 'Saving', child: Text('Saving')),
                  DropdownMenuItem(
                    value: 'Investing',
                    child: Text('Investing'),
                  ),
                  DropdownMenuItem(
                    value: 'Debt Payoff',
                    child: Text('Debt Payoff'),
                  ),
                  DropdownMenuItem(value: 'Goal', child: Text('Goal')),
                ],
                onChanged: (value) {
                  setState(() {
                    _planType = value!;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetAmountController,
                decoration: const InputDecoration(labelText: 'Target Amount'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value == null ||
                        value.isEmpty ||
                        double.tryParse(value) == null
                    ? 'Enter a valid amount'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _currentAmountController,
                decoration: const InputDecoration(labelText: 'Current Amount'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null ||
                      value.isEmpty ||
                      double.tryParse(value) == null) {
                    return 'Enter a valid amount';
                  }
                  final current = double.tryParse(value) ?? 0;
                  final target =
                      double.tryParse(_targetAmountController.text) ?? 0;
                  if (target > 0 && current > target) {
                    return 'Current amount cannot be greater than target amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _recurringController,
                decoration: const InputDecoration(
                  labelText: 'Recurring Contribution',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _frequency,
                decoration: const InputDecoration(
                  labelText: 'Contribution Frequency',
                ),
                items: const [
                  DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                  DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
                  DropdownMenuItem(
                    value: 'Quarterly',
                    child: Text('Quarterly'),
                  ),
                  DropdownMenuItem(value: 'Yearly', child: Text('Yearly')),
                ],
                onChanged: (value) {
                  setState(() {
                    _frequency = value!;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Notes'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Start Date'),
                subtitle: Text(
                  _startDate != null
                      ? _startDate!.toLocal().toString().split(' ')[0]
                      : '',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _startDate = picked);
                },
              ),
              ListTile(
                title: const Text('End Date'),
                subtitle: Text(
                  _endDate != null
                      ? _endDate!.toLocal().toString().split(' ')[0]
                      : '',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        _endDate ??
                        DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _endDate = picked);
                },
              ),
              const SizedBox(height: 12),
              // Milestones
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Milestones:'),
                    const SizedBox(width: 8),
                    ..._milestones.map(
                      (m) =>
                          Chip(label: Text('${(m * 100).toStringAsFixed(0)}%')),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: 'Add Milestone',
                      onPressed: () async {
                        final controller = TextEditingController();
                        final result = await showDialog<double>(
                          context: context,
                          barrierDismissible: false,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Add Milestone'),
                            content: TextField(
                              controller: controller,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Milestone (%)',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  final val = double.tryParse(controller.text);
                                  if (val != null && val > 0 && val < 100) {
                                    Navigator.of(ctx).pop(val / 100);
                                  }
                                },
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                        );
                        if (result != null) {
                          setState(() {
                            _milestones = [..._milestones, result]..sort();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Countdown and pacing
              if (_endDate != null && _startDate != null)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Icon(Icons.hourglass_bottom, size: 18),
                      const SizedBox(width: 6),
                      Text('Days left: $daysLeft'),
                      const SizedBox(width: 16),
                      const Icon(Icons.trending_up, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Daily to-go: ${AppConstants.getCurrencySymbol(selectedCurrency)}${pacing.toStringAsFixed(2)}',
                      ),
                    ],
                  ),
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
            if (_formKey.currentState!.validate() &&
                _startDate != null &&
                _endDate != null) {
              final user = Supabase.instance.client.auth.currentUser;
              if (user == null) return;
              final plan = FinancialPlan(
                id:
                    widget.plan?.id ??
                    DateTime.now().millisecondsSinceEpoch.toString(),
                title: _titleController.text,
                description: _descriptionController.text,
                targetAmount: double.parse(_targetAmountController.text),
                currentAmount: double.parse(_currentAmountController.text),
                startDate: _startDate!,
                endDate: _endDate!,
                createdAt: widget.plan?.createdAt ?? DateTime.now(),
                group: _selectedGroup,
                planType: _planType,
                category: _category,
                milestones: _milestones,
                recurringContribution: recurring,
                contributionFrequency: _frequency,
                notes: _notesController.text,
                reminders: widget.plan?.reminders ?? [],
                activityLog: widget.plan?.activityLog ?? [],
                linkedTransactionIds: widget.plan?.linkedTransactionIds ?? [],
                userId: widget.plan?.userId ?? user.id,
              );
              if (widget.plan == null) {
                await ref.read(financialPlanProvider.notifier).addPlan(plan);
              } else {
                await ref.read(financialPlanProvider.notifier).updatePlan(plan);
              }
              if (context.mounted) Navigator.of(context).pop();
            }
          },
          child: Text(widget.plan == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

class FinancialPlanDetailScreen extends StatelessWidget {
  final FinancialPlan plan;
  const FinancialPlanDetailScreen({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final selectedCurrency = ref.watch(currencyProvider);
        final currencySymbol = AppConstants.getCurrencySymbol(selectedCurrency);
        final groupColor = plan.group == 'Needs'
            ? Theme.of(context).colorScheme.primary
            : plan.group == 'Wants'
            ? Theme.of(context).colorScheme.secondary
            : Theme.of(context).colorScheme.tertiary;
        final progress = plan.targetAmount > 0
            ? (plan.currentAmount / plan.targetAmount).clamp(0.0, 1.0)
            : 0.0;
        final daysLeft = plan.endDate.difference(DateTime.now()).inDays;
        final toGo = (plan.targetAmount - plan.currentAmount).clamp(
          0,
          plan.targetAmount,
        );
        final pacing = daysLeft > 0 ? toGo / daysLeft : 0;
        final updatedPlan = ref
            .watch(financialPlanProvider)
            .firstWhere((p) => p.id == plan.id, orElse: () => plan);
        final allTransactions = ref.watch(financeProvider);
        final linkedTransactions = allTransactions
            .where(
              (t) => (updatedPlan.linkedTransactionIds ?? []).contains(t.id),
            )
            .toList();
        final unlinkedTransactions = allTransactions
            .where(
              (t) => !(updatedPlan.linkedTransactionIds ?? []).contains(t.id),
            )
            .toList();
        final suggestedTransactions = unlinkedTransactions.where((tx) {
          // Suggest if transaction category matches plan category, or group matches, or date is within plan range
          final matchesCategory =
              plan.category.isNotEmpty &&
              tx.category.toLowerCase().contains(plan.category.toLowerCase());
          final matchesGroup =
              plan.group == 'Needs' &&
                  tx.category.toLowerCase().contains('need') ||
              plan.group == 'Wants' &&
                  tx.category.toLowerCase().contains('want') ||
              plan.group == 'Savings' &&
                  tx.category.toLowerCase().contains('saving');
          final inDateRange =
              tx.date.isAfter(
                plan.startDate.subtract(const Duration(days: 1)),
              ) &&
              tx.date.isBefore(plan.endDate.add(const Duration(days: 1)));
          return matchesCategory || matchesGroup || inDateRange;
        }).toList();
        return Scaffold(
          appBar: AppBar(
            title: Hero(
              tag: 'plan-title-${plan.id}',
              child: Material(
                color: Colors.transparent,
                child: Text(
                  plan.title,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Hero(
                      tag: 'plan-icon-${plan.id}',
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: groupColor.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          plan.group == 'Needs'
                              ? Icons.home
                              : plan.group == 'Wants'
                              ? Icons.shopping_bag
                              : Icons.savings,
                          color: groupColor,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.planType ?? '',
                            style: TextStyle(
                              color: groupColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            plan.category ?? '',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  plan.description,
                  style: GoogleFonts.poppins(fontSize: 15),
                ),
                const SizedBox(height: 16),
                // Progress chart
                SizedBox(
                  height: 180,
                  child: PieChart(
                    PieChartData(
                      sections: [
                        PieChartSectionData(
                          value: plan.currentAmount > 0
                              ? plan.currentAmount
                              : 0.01,
                          color: groupColor,
                          title: '${((progress) * 100).toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          radius: 60,
                        ),
                        PieChartSectionData(
                          value: plan.targetAmount - plan.currentAmount > 0
                              ? plan.targetAmount - plan.currentAmount
                              : 0.01,
                          color: Colors.grey[300],
                          title: '',
                          radius: 60,
                        ),
                      ],
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: groupColor.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(groupColor),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.hourglass_bottom, size: 18),
                    const SizedBox(width: 6),
                    Text('Days left: $daysLeft'),
                    const SizedBox(width: 16),
                    const Icon(Icons.trending_up, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Daily to-go: ${AppConstants.getCurrencySymbol(selectedCurrency)}${pacing.toStringAsFixed(2)}',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Milestones
                Wrap(
                  spacing: 8,
                  children: updatedPlan.milestones.map((m) {
                    final double milestone = m is double
                        ? m
                        : double.parse(m.toString());
                    final hit = progress >= milestone;
                    return Chip(
                      label: Text('${(milestone * 100).toStringAsFixed(0)}%'),
                      backgroundColor: hit ? groupColor : Colors.grey[200],
                      labelStyle: TextStyle(
                        color: hit ? Colors.white : Colors.black,
                      ),
                      avatar: hit
                          ? const Icon(
                              Icons.celebration,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Recurring contribution
                if (plan.recurringContribution > 0)
                  Row(
                    children: [
                      const Icon(Icons.repeat, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Recurring: ${AppConstants.getCurrencySymbol(selectedCurrency)}${plan.recurringContribution.toStringAsFixed(2)} / ${plan.contributionFrequency}',
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                // Notes
                if (plan.notes.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notes:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(plan.notes),
                      const SizedBox(height: 16),
                    ],
                  ),
                // Contribution history
                const Text(
                  'Contributions:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (updatedPlan.contributions.isEmpty)
                  const Text('No contributions yet.'),
                ...updatedPlan.contributions.map(
                  (c) => ListTile(
                    leading: const Icon(Icons.add_circle, color: Colors.green),
                    title: Text('${c.amount.toStringAsFixed(2)}'),
                    subtitle: Text(
                      '${c.date.toLocal().toString().split(' ')[0]}${c.note.isNotEmpty ? ' - ${c.note}' : ''}',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Add contribution
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Contribution'),
                  onPressed: () async {
                    final amountController = TextEditingController();
                    final noteController = TextEditingController();
                    final result = await showDialog<PlanContribution>(
                      context: context,
                      barrierDismissible: false,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Add Contribution'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextFormField(
                              controller: amountController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Amount',
                              ),
                            ),
                            TextFormField(
                              controller: noteController,
                              decoration: const InputDecoration(
                                labelText: 'Note (optional)',
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              final amt = double.tryParse(
                                amountController.text,
                              );
                              if (amt != null && amt > 0) {
                                Navigator.of(ctx).pop(
                                  PlanContribution(
                                    amount: amt,
                                    date: DateTime.now(),
                                    note: noteController.text,
                                  ),
                                );
                              }
                            },
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    );
                    if (result != null) {
                      ref
                          .read(financialPlanProvider.notifier)
                          .addContribution(plan.id, result);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Contribution added!')),
                      );
                    }
                  },
                ),
                const SizedBox(height: 16),
                // Activity log
                const Text(
                  'Activity Log:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (updatedPlan.activityLog.isEmpty)
                  const Text('No activity yet.'),
                ...updatedPlan.activityLog.map(
                  (a) => ListTile(
                    leading: const Icon(Icons.history, color: Colors.blue),
                    title: Text(a),
                  ),
                ),
                const SizedBox(height: 16),
                // Linked Transactions
                const Text(
                  'Linked Transactions:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (linkedTransactions.isEmpty)
                  const Text('No transactions linked.'),
                ...linkedTransactions.map(
                  (tx) => ListTile(
                    leading: Icon(
                      tx.isIncome ? Icons.trending_up : Icons.trending_down,
                      color: tx.isIncome ? Colors.green : Colors.red,
                    ),
                    title: Text(tx.title),
                    subtitle: Text(
                      '${AppConstants.getCurrencySymbol(selectedCurrency)}${tx.amount.toStringAsFixed(2)} • ${tx.category} • ${tx.date.toLocal().toString().split(' ')[0]}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.link_off),
                      tooltip: 'Unlink',
                      onPressed: () {
                        ref
                            .read(financialPlanProvider.notifier)
                            .unlinkTransaction(plan.id, tx.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Transaction unlinked')),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Link new transaction
                ExpansionTile(
                  title: const Text('Link a Transaction'),
                  children: [
                    if (suggestedTransactions.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.0),
                        child: Text(
                          'Suggested for this plan:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      ...suggestedTransactions
                          .take(5)
                          .map(
                            (tx) => ListTile(
                              leading: Icon(
                                tx.isIncome
                                    ? Icons.trending_up
                                    : Icons.trending_down,
                                color: tx.isIncome ? Colors.green : Colors.red,
                              ),
                              title: Text(tx.title),
                              subtitle: Text(
                                '${AppConstants.getCurrencySymbol(selectedCurrency)}${tx.amount.toStringAsFixed(2)} • ${tx.category} • ${tx.date.toLocal().toString().split(' ')[0]}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.link),
                                tooltip: 'Link',
                                onPressed: () {
                                  ref
                                      .read(financialPlanProvider.notifier)
                                      .linkTransaction(plan.id, tx.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Transaction linked'),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      const Divider(),
                    ],
                    if (unlinkedTransactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text('No available transactions.'),
                      ),
                    ...unlinkedTransactions
                        .take(10)
                        .map(
                          (tx) => ListTile(
                            leading: Icon(
                              tx.isIncome
                                  ? Icons.trending_up
                                  : Icons.trending_down,
                              color: tx.isIncome ? Colors.green : Colors.red,
                            ),
                            title: Text(tx.title),
                            subtitle: Text(
                              '${AppConstants.getCurrencySymbol(selectedCurrency)}${tx.amount.toStringAsFixed(2)} • ${tx.category} • ${tx.date.toLocal().toString().split(' ')[0]}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.link),
                              tooltip: 'Link',
                              onPressed: () {
                                ref
                                    .read(financialPlanProvider.notifier)
                                    .linkTransaction(plan.id, tx.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Transaction linked'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
