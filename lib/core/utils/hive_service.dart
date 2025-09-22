import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifehub/core/constants/app_constants.dart';
import 'package:lifehub/shared/models/financial_plan.dart';
import 'package:lifehub/shared/models/task.dart';
import 'package:lifehub/shared/models/habit.dart';
import 'package:lifehub/shared/models/journal_entry.dart';
import 'package:lifehub/shared/models/finance_entry.dart';
import 'package:lifehub/features/become/become_identity.dart';

class HiveService {
  static Future<void> initialize() async {
    await Hive.initFlutter();

    // Register adapters
    Hive.registerAdapter(TaskAdapter());
    Hive.registerAdapter(SubTaskAdapter());
    Hive.registerAdapter(HabitAdapter());
    Hive.registerAdapter(HabitTypeAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(FinanceEntryAdapter());
    Hive.registerAdapter(FinancialPlanAdapter());
    Hive.registerAdapter(PlanContributionAdapter());
    Hive.registerAdapter(BecomeIdentityAdapter());
    Hive.registerAdapter(BecomeReflectionAdapter());

    // Open boxes
    await Hive.openBox<Task>(AppConstants.tasksBoxName);
    await Hive.openBox<Habit>(AppConstants.habitsBoxName);
    await Hive.openBox<JournalEntry>(AppConstants.journalBoxName);
    await Hive.openBox<FinanceEntry>(AppConstants.financeBoxName);
    await Hive.openBox(AppConstants.settingsBoxName);
  }

  static Box<Task> get tasksBox => Hive.box<Task>(AppConstants.tasksBoxName);
  static Box<Habit> get habitsBox =>
      Hive.box<Habit>(AppConstants.habitsBoxName);
  static Box<JournalEntry> get journalBox =>
      Hive.box<JournalEntry>(AppConstants.journalBoxName);
  static Box<FinanceEntry> get financeBox =>
      Hive.box<FinanceEntry>(AppConstants.financeBoxName);
  static Box get settingsBox => Hive.box(AppConstants.settingsBoxName);
}
