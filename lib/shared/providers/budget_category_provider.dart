import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BudgetCategoryGroups {
  List<String> needs;
  List<String> wants;
  List<String> savings;

  BudgetCategoryGroups({
    required this.needs,
    required this.wants,
    required this.savings,
  });

  Map<String, dynamic> toMap() => {
    'needs': needs,
    'wants': wants,
    'savings': savings,
  };

  factory BudgetCategoryGroups.fromMap(Map<String, dynamic> map) =>
      BudgetCategoryGroups(
        needs: List<String>.from(map['needs'] ?? []),
        wants: List<String>.from(map['wants'] ?? []),
        savings: List<String>.from(map['savings'] ?? []),
      );
}

class BudgetCategoryNotifier extends StateNotifier<BudgetCategoryGroups> {
  static const String hiveBox = 'budget_categories';
  static const String hiveKey = 'groups';

  BudgetCategoryNotifier()
    : super(
        BudgetCategoryGroups(
          needs: [
            'Rent',
            'Groceries',
            'Utilities',
            'Healthcare',
            'Insurance',
            'Transport',
            'Bills',
            'Education',
            'Phone',
            'Internet',
            'Childcare',
            'Loan',
            'Medical',
            'Fuel',
            'EMI',
            'Tax',
            'Other Needs',
          ],
          wants: [
            'Dining',
            'Entertainment',
            'Shopping',
            'Travel',
            'Subscriptions',
            'Gifts',
            'Personal Care',
            'Hobbies',
            'Other Wants',
          ],
          savings: [
            'Savings',
            'Investments',
            'Emergency Fund',
            'Retirement',
            'Other Savings',
          ],
        ),
      ) {
    _load();
  }

  Future<void> _load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      // Try Supabase first
      final res = await Supabase.instance.client
          .from('budget_categories')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      if (res != null) {
        state = BudgetCategoryGroups.fromMap(res['categories'] ?? {});
        return;
      }
    }
    // Fallback to Hive/local
    final box = await Hive.openBox(hiveBox);
    final map = box.get(hiveKey);
    if (map != null) {
      state = BudgetCategoryGroups.fromMap(Map<String, dynamic>.from(map));
    }
  }

  Future<void> _save() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      // Save to Supabase
      final existing = await Supabase.instance.client
          .from('budget_categories')
          .select('id')
          .eq('user_id', user.id)
          .maybeSingle();
      if (existing != null) {
        await Supabase.instance.client
            .from('budget_categories')
            .update({'categories': state.toMap()})
            .eq('user_id', user.id);
      } else {
        await Supabase.instance.client.from('budget_categories').insert({
          'user_id': user.id,
          'categories': state.toMap(),
        });
      }
    }
    // Always save to Hive as fallback
    final box = await Hive.openBox(hiveBox);
    await box.put(hiveKey, state.toMap());
  }

  void addCategory(String group, String category) {
    if (group == 'Needs' && !state.needs.contains(category)) {
      state = BudgetCategoryGroups(
        needs: [...state.needs, category],
        wants: state.wants,
        savings: state.savings,
      );
    } else if (group == 'Wants' && !state.wants.contains(category)) {
      state = BudgetCategoryGroups(
        needs: state.needs,
        wants: [...state.wants, category],
        savings: state.savings,
      );
    } else if (group == 'Savings' && !state.savings.contains(category)) {
      state = BudgetCategoryGroups(
        needs: state.needs,
        wants: state.wants,
        savings: [...state.savings, category],
      );
    }
    _save();
  }

  void removeCategory(String group, String category) {
    if (group == 'Needs') {
      state = BudgetCategoryGroups(
        needs: state.needs.where((c) => c != category).toList(),
        wants: state.wants,
        savings: state.savings,
      );
    } else if (group == 'Wants') {
      state = BudgetCategoryGroups(
        needs: state.needs,
        wants: state.wants.where((c) => c != category).toList(),
        savings: state.savings,
      );
    } else if (group == 'Savings') {
      state = BudgetCategoryGroups(
        needs: state.needs,
        wants: state.wants,
        savings: state.savings.where((c) => c != category).toList(),
      );
    }
    _save();
  }
}

final budgetCategoryProvider =
    StateNotifierProvider<BudgetCategoryNotifier, BudgetCategoryGroups>(
      (ref) => BudgetCategoryNotifier(),
    );
