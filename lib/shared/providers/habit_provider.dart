import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:lifehub/shared/models/habit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/utils/notification_service.dart';
import 'package:hive/hive.dart';

final habitProvider = StateNotifierProvider<HabitNotifier, List<Habit>>((ref) {
  return HabitNotifier();
});

final String _streakMigrationKey = 'streak_migration_done';

class HabitNotifier extends StateNotifier<List<Habit>> {
  HabitNotifier() : super([]) {
    fetchHabits();
  }

  Future<void> fetchHabits() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('habits')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    if (response is List) {
      state = response.map((json) => Habit.fromJson(json)).toList();
      // await _runStreakMigrationIfNeeded();
    }
  }

  Future<void> _runStreakMigrationIfNeeded() async {
    final box = await Hive.openBox('settings');
    final migrated = box.get(_streakMigrationKey, defaultValue: false);
    // print('migration $migrated');
    if (migrated == true) return;
    bool anyUpdated = false;
    for (final habit in state) {
      final oldStreak = habit.streak;
      habit.updateStreak(); // Uses the improved logic (now public)
      if (habit.streak != oldStreak) {
        anyUpdated = true;
        await Supabase.instance.client
            .from('habits')
            .update({'streak': habit.streak})
            .eq('id', habit.id)
            .eq('user_id', habit.userId);
      }
    }
    if (anyUpdated) {
      await fetchHabits(); // Refresh state if any were updated
    }
    await box.put(_streakMigrationKey, true);
  }

  Future<void> addHabit(Habit habit) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newHabit = habit.copyWith(userId: user.id, streak: 1);
    await Supabase.instance.client.from('habits').insert(newHabit.toJson());
    await fetchHabits();
    // Schedule a daily repeating notification for the habit at 8:00 AM
    final now = DateTime.now();
    final next8am = DateTime(now.year, now.month, now.day, 8, 0);
    final firstTrigger = next8am.isAfter(now)
        ? next8am
        : next8am.add(const Duration(days: 1));
    final duration = firstTrigger.difference(now);
    await NotificationService().scheduleNotification(
      id: newHabit.id,
      title: newHabit.title,
      days: duration.inDays,
      hours: duration.inHours % 24,
      minutes: duration.inMinutes % 60,
      seconds: duration.inSeconds % 60,
      repeatDaily: true,
    );
  }

  Future<void> updateHabit(Habit habit) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('habits')
        .update(habit.toJson())
        .eq('id', habit.id)
        .eq('user_id', user.id);
    await fetchHabits();
    // Schedule a daily repeating notification for the habit at 8:00 AM
    final now = DateTime.now();
    final next8am = DateTime(now.year, now.month, now.day, 8, 0);
    final firstTrigger = next8am.isAfter(now)
        ? next8am
        : next8am.add(const Duration(days: 1));
    final duration = firstTrigger.difference(now);
    await NotificationService().scheduleNotification(
      id: habit.id,
      title: habit.title,
      days: duration.inDays,
      hours: duration.inHours % 24,
      minutes: duration.inMinutes % 60,
      seconds: duration.inSeconds % 60,
      repeatDaily: true,
    );
  }

  Future<void> deleteHabit(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('habits')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchHabits();
  }

  Future<void> archiveHabit(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final habit = state.firstWhere((h) => h.id == id);
    final updatedHabit = habit.copyWith(isArchived: true);
    await Supabase.instance.client
        .from('habits')
        .update(updatedHabit.toJson())
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchHabits();
    await NotificationService().cancelTaskNotification(id);
  }

  Future<void> toggleHabitToday(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    Habit? habit;
    try {
      habit = state.firstWhere((h) => h.id == id);
    } catch (_) {
      habit = null;
    }
    if (habit == null) return;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    List<DateTime> updatedDates = List.from(habit.completedDates);
    print(
      'Before toggle: completedDates = ${habit.completedDates.map((d) => d.toIso8601String()).toList()}',
    );
    if (habit.isCompletedToday()) {
      updatedDates.removeWhere(
        (date) =>
            date.year == today.year &&
            date.month == today.month &&
            date.day == today.day,
      );
      print('Unchecking today');
    } else {
      updatedDates.add(todayDate);
      print('Checking today');
    }
    print(
      'Before updateStreak: completedDates = ${updatedDates.map((d) => d.toIso8601String()).toList()}',
    );
    // Always recalculate streak after toggling
    var updatedHabit = habit.copyWith(
      completedDates: updatedDates,
      updatedAt: DateTime.now(),
    );
    updatedHabit.updateStreak();
    print(
      'After toggle: completedDates = ${updatedHabit.completedDates.map((d) => d.toIso8601String()).toList()}',
    );
    print('New streak: ${updatedHabit.streak}');
    await Supabase.instance.client
        .from('habits')
        .update(updatedHabit.toJson())
        .eq('id', id)
        .eq('user_id', user.id);
    // Optimistically update local state for instant UI feedback
    state = [
      for (final h in state)
        if (h.id == id) updatedHabit else h,
    ];
  }

  List<Habit> getTodayHabits() {
    return state;
  }

  int getCompletedTodayCount() {
    return state.where((habit) => habit.isCompletedToday()).length;
  }

  int getTotalHabitsCount() {
    return state.length;
  }

  // TODO: Optionally sync with Hive for offline support
}
