import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:lifehub/shared/models/finance_entry.dart';
import 'package:lifehub/shared/models/financial_plan.dart';
import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/shared/providers/budget_category_provider.dart';

final financeProvider =
    StateNotifierProvider<FinanceNotifier, List<FinanceEntry>>((ref) {
      return FinanceNotifier();
    });

class FinanceNotifier extends StateNotifier<List<FinanceEntry>> {
  FinanceNotifier() : super([]) {
    fetchFinanceEntries();
  }

  Future<void> fetchFinanceEntries() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('finance_entries')
        .select()
        .eq('user_id', user.id)
        .order('date', ascending: false);
    if (response is List) {
      state = response.map((json) => FinanceEntry.fromJson(json)).toList();
    }
  }

  Future<void> addFinanceEntry(FinanceEntry entry) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newEntry = entry.copyWith(userId: user.id);
    await Supabase.instance.client
        .from('finance_entries')
        .insert(newEntry.toJson());
    await fetchFinanceEntries();
  }

  Future<void> updateFinanceEntry(FinanceEntry entry) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('finance_entries')
        .update(entry.toJson())
        .eq('id', entry.id)
        .eq('user_id', user.id);
    await fetchFinanceEntries();
  }

  Future<void> deleteFinanceEntry(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('finance_entries')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchFinanceEntries();
  }

  List<FinanceEntry> getEntriesByMonth(int year, int month) {
    return state.where((entry) {
      return entry.date.year == year && entry.date.month == month;
    }).toList();
  }

  List<FinanceEntry> getEntriesByType(String type) {
    return state.where((entry) => entry.type == type).toList();
  }

  List<FinanceEntry> getEntriesByCategory(String category) {
    return state.where((entry) => entry.category == category).toList();
  }

  double getTotalIncome() {
    return state
        .where((entry) => entry.isIncome)
        .fold(0.0, (sum, entry) => sum + entry.amount);
  }

  double getTotalExpenses() {
    return state
        .where((entry) => entry.isExpense)
        .fold(0.0, (sum, entry) => sum + entry.amount);
  }

  double getBalance() {
    return getTotalIncome() - getTotalExpenses();
  }

  double getMonthlyIncome(int year, int month) {
    return getEntriesByMonth(year, month)
        .where((entry) => entry.isIncome)
        .fold(0.0, (sum, entry) => sum + entry.amount);
  }

  double getMonthlyExpenses(int year, int month) {
    return getEntriesByMonth(year, month)
        .where((entry) => entry.isExpense)
        .fold(0.0, (sum, entry) => sum + entry.amount);
  }

  double getMonthlyBalance(int year, int month) {
    return getMonthlyIncome(year, month) - getMonthlyExpenses(year, month);
  }

  Map<String, double> getExpenseByCategory() {
    final Map<String, double> categoryTotals = {};
    for (final entry in state.where((entry) => entry.isExpense)) {
      categoryTotals[entry.category] =
          (categoryTotals[entry.category] ?? 0.0) + entry.amount;
    }
    return categoryTotals;
  }

  Map<String, double> getIncomeByCategory() {
    final Map<String, double> categoryTotals = {};
    for (final entry in state.where((entry) => entry.isIncome)) {
      categoryTotals[entry.category] =
          (categoryTotals[entry.category] ?? 0.0) + entry.amount;
    }
    return categoryTotals;
  }

  List<FinanceEntry> getRecentEntries(int count) {
    final sortedEntries = List<FinanceEntry>.from(state)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sortedEntries.take(count).toList();
  }

  // TODO: Optionally sync with Hive for offline support
}

class FinancialPlanNotifier extends StateNotifier<List<FinancialPlan>> {
  FinancialPlanNotifier() : super([]) {
    fetchPlans();
  }

  Future<void> fetchPlans() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('financial_plans')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    if (response is List) {
      state = response.map((json) => FinancialPlan.fromJson(json)).toList();
    }
  }

  Future<void> addPlan(FinancialPlan plan) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newPlan = plan.copyWith(userId: user.id);
    await Supabase.instance.client
        .from('financial_plans')
        .insert(newPlan.toJson());
    await fetchPlans();
  }

  Future<void> updatePlan(FinancialPlan plan) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('financial_plans')
        .update(plan.toJson())
        .eq('id', plan.id)
        .eq('user_id', user.id);
    await fetchPlans();
  }

  Future<void> deletePlan(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('financial_plans')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchPlans();
  }

  Future<void> addContribution(
    String planId,
    PlanContribution contribution,
  ) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    FinancialPlan? plan;
    try {
      plan = state.firstWhere((p) => p.id == planId);
    } catch (_) {
      plan = null;
    }
    if (plan == null) return;
    final newCurrent = plan.currentAmount + contribution.amount;
    final newLog = [
      ...plan.activityLog,
      'Added ${contribution.amount.toStringAsFixed(2)} on ${contribution.date.toLocal().toString().split(' ')[0]}${contribution.note.isNotEmpty ? ' - ${contribution.note}' : ''}',
    ];
    final updatedPlan = plan.copyWith(
      currentAmount: newCurrent,
      activityLog: newLog,
    );
    await Supabase.instance.client
        .from('financial_plans')
        .update(updatedPlan.toJson())
        .eq('id', planId)
        .eq('user_id', user.id);
    await fetchPlans();
  }

  Future<void> linkTransaction(String planId, String transactionId) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    FinancialPlan? plan;
    try {
      plan = state.firstWhere((p) => p.id == planId);
    } catch (_) {
      plan = null;
    }
    if (plan == null || plan.linkedTransactionIds.contains(transactionId))
      return;
    final updatedPlan = plan.copyWith(
      linkedTransactionIds: [...plan.linkedTransactionIds, transactionId],
      activityLog: [
        ...plan.activityLog,
        'Linked transaction $transactionId on ${DateTime.now().toLocal().toString().split(' ')[0]}',
      ],
    );
    await Supabase.instance.client
        .from('financial_plans')
        .update(updatedPlan.toJson())
        .eq('id', planId)
        .eq('user_id', user.id);
    await fetchPlans();
  }

  Future<void> unlinkTransaction(String planId, String transactionId) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    FinancialPlan? plan;
    try {
      plan = state.firstWhere((p) => p.id == planId);
    } catch (_) {
      plan = null;
    }
    if (plan == null || !plan.linkedTransactionIds.contains(transactionId))
      return;
    final updatedPlan = plan.copyWith(
      linkedTransactionIds: plan.linkedTransactionIds
          .where((id) => id != transactionId)
          .toList(),
      activityLog: [
        ...plan.activityLog,
        'Unlinked transaction $transactionId on ${DateTime.now().toLocal().toString().split(' ')[0]}',
      ],
    );
    await Supabase.instance.client
        .from('financial_plans')
        .update(updatedPlan.toJson())
        .eq('id', planId)
        .eq('user_id', user.id);
    await fetchPlans();
  }

  // TODO: Optionally sync with Hive for offline support
}

final financialPlanProvider =
    StateNotifierProvider<FinancialPlanNotifier, List<FinancialPlan>>(
      (ref) => FinancialPlanNotifier(),
    );

final lockedCategoriesProvider =
    StateNotifierProvider<LockedCategoriesNotifier, Set<String>>((ref) {
      return LockedCategoriesNotifier(ref);
    });

class LockedCategoriesNotifier extends StateNotifier<Set<String>> {
  final Ref ref;
  LockedCategoriesNotifier(this.ref) : super({}) {
    _load();
  }

  Map<String, double> _lockedValues = {}; // Store locked value at lock time
  Map<String, DateTime> _lockedAt = {};

  Future<void> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('locked_categories')
        .select()
        .eq('user_id', user.id);
    if (response is List) {
      final locked = <String>{};
      final lockedValues = <String, double>{};
      final lockedAt = <String, DateTime>{};
      for (final row in response) {
        final category = row['category'] as String;
        final value = (row['locked_value'] as num?)?.toDouble() ?? 0.0;
        final lockedAtStr = row['locked_at'] as String?;
        locked.add(category);
        lockedValues[category] = value;
        if (lockedAtStr != null) {
          lockedAt[category] = DateTime.parse(lockedAtStr);
        }
      }
      state = locked;
      _lockedValues = lockedValues;
      _lockedAt = lockedAt;
    }
  }

  Future<void> toggleLock(String category, double lockAmount) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    if (state.contains(category)) {
      // Unlock: delete from Supabase
      await Supabase.instance.client
          .from('locked_categories')
          .delete()
          .eq('user_id', user.id)
          .eq('category', category);
      state = {...state}..remove(category);
      _lockedValues.remove(category);
      _lockedAt.remove(category);
    } else {
      // Lock: store current calculated value and timestamp
      final now = DateTime.now().toUtc();
      // double valueToLock = 0.0;
      if (category == 'Savings') {
        // Calculate current savings: income - needs - wants
        // final entries = ref.read(financeProvider);
        // final groups = ref.read(budgetCategoryProvider);
        // double income = 0.0;
        // final expenseByCategory = <String, double>{};
        // for (final entry in entries) {
        //   if (entry.isIncome) {
        //     income += entry.amount;
        //   } else if (entry.isExpense) {
        //     final catKey = entry.category.toLowerCase().trim();
        //     expenseByCategory[catKey] =
        //         (expenseByCategory[catKey] ?? 0.0) + entry.amount;
        //   }
        // }
        // double needs = 0.0;
        // double wants = 0.0;
        // for (final cat in groups.needs) {
        //   final catKey = cat.toLowerCase().trim();
        //   needs += expenseByCategory[catKey] ?? 0.0;
        // }
        // for (final cat in groups.wants) {
        //   final catKey = cat.toLowerCase().trim();
        //   wants += expenseByCategory[catKey] ?? 0.0;
        // }
        // valueToLock = income - needs - wants;
      }
      final existing = await Supabase.instance.client
          .from('locked_categories')
          .select()
          .eq('user_id', user.id)
          .eq('category', category)
          .maybeSingle();
      if (existing == null) {
        final response = await Supabase.instance.client
            .from('locked_categories')
            .insert({
              'user_id': user.id,
              'category': category,
              'locked_value': lockAmount,
              'locked_at': now.toIso8601String(),
            });
      } else {
        final response = await Supabase.instance.client
            .from('locked_categories')
            .update({
              'locked_value': lockAmount,
              'locked_at': now.toIso8601String(),
            })
            .eq('user_id', user.id)
            .eq('category', category);
      }
      state = {...state, category};
      _lockedValues[category] = lockAmount;
      _lockedAt[category] = now;
    }
    state = {...state}; // Force Riverpod to notify listeners
  }

  bool isLocked(String category) => state.contains(category);

  double? getLockedValue(String category) {
    return _lockedValues[category];
  }

  DateTime? getLockedAt(String category) => _lockedAt[category];
}

// Financial Plan Filter Providers
final financialPlanSearchProvider = StateProvider<String>((ref) => '');

final financialPlanCategoryFilterProvider = StateProvider<String>((ref) => 'All');

final financialPlanStatusFilterProvider = StateProvider<String>((ref) => 'All');

// Filtered Financial Plans Provider
final filteredFinancialPlansProvider = Provider<List<FinancialPlan>>((ref) {
  final plans = ref.watch(financialPlanProvider);
  final searchQuery = ref.watch(financialPlanSearchProvider);
  final categoryFilter = ref.watch(financialPlanCategoryFilterProvider);
  final statusFilter = ref.watch(financialPlanStatusFilterProvider);

  return plans.where((plan) {
    // Search filter
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      if (!plan.title.toLowerCase().contains(query) &&
          !plan.description.toLowerCase().contains(query)) {
        return false;
      }
    }

    // Category filter
    if (categoryFilter != 'All' && plan.group != categoryFilter) {
      return false;
    }

    // Status filter
    if (statusFilter != 'All') {
      final isCompleted = plan.currentAmount >= plan.targetAmount;
      final isOverdue = plan.endDate.isBefore(DateTime.now()) && !isCompleted;
      
      switch (statusFilter) {
        case 'Completed':
          if (!isCompleted) return false;
          break;
        case 'In Progress':
          if (isCompleted || isOverdue) return false;
          break;
        case 'Overdue':
          if (!isOverdue) return false;
          break;
      }
    }

    return true;
  }).toList();
});
