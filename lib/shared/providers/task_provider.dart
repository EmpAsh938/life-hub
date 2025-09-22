import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:lifehub/shared/models/task.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/utils/notification_service.dart';

final taskProvider = StateNotifierProvider<TaskNotifier, List<Task>>((ref) {
  return TaskNotifier();
});

class TaskNotifier extends StateNotifier<List<Task>> {
  TaskNotifier() : super([]) {
    fetchTasks();
  }

  bool _isInCurrentRecurrencePeriod(Task task) {
    if (task.recurrenceRule == null || task.recurrenceRule == 'never')
      return true;
    if (task.completedDates.isEmpty) return false;
    final lastCompleted = task.completedDates.reduce(
      (a, b) => a.isAfter(b) ? a : b,
    );
    final now = DateTime.now();
    if (task.recurrenceRule == 'DAILY') {
      return lastCompleted.year == now.year &&
          lastCompleted.month == now.month &&
          lastCompleted.day == now.day;
    } else if (task.recurrenceRule!.startsWith('WEEKLY')) {
      // Assume week starts on Monday
      final nowWeek = DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1),
      );
      final lastWeek = DateTime(
        lastCompleted.year,
        lastCompleted.month,
        lastCompleted.day - (lastCompleted.weekday - 1),
      );
      return nowWeek == lastWeek;
    } else if (task.recurrenceRule!.startsWith('MONTHLY')) {
      return lastCompleted.year == now.year && lastCompleted.month == now.month;
    }
    // Default: treat as daily
    return lastCompleted.year == now.year &&
        lastCompleted.month == now.month &&
        lastCompleted.day == now.day;
  }

  // Helper to check if a task is completed today
  bool _isCompletedToday(Task task) {
    final today = DateTime.now();
    return task.completedDates.any(
      (d) =>
          d.year == today.year && d.month == today.month && d.day == today.day,
    );
  }

  Future<void> fetchTasks() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('tasks')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    if (response is List) {
      var tasks = response.map((json) => Task.fromJson(json)).toList();
      final now = DateTime.now();
      for (int i = 0; i < tasks.length; i++) {
        final t = tasks[i];
        // For recurring tasks, remove today from completedDates if not in current period
        if (t.recurrenceRule != null && t.recurrenceRule != 'never') {
          if (!_isInCurrentRecurrencePeriod(t)) {
            // Remove today's date if present
            final today = DateTime(now.year, now.month, now.day);
            final newDates = t.completedDates
                .where(
                  (d) =>
                      !(d.year == today.year &&
                          d.month == today.month &&
                          d.day == today.day),
                )
                .toList();
            final updated = t.copyWith(
              completedDates: newDates,
              updatedAt: now,
            );
            await Supabase.instance.client
                .from('tasks')
                .update(updated.toJson())
                .eq('id', t.id)
                .eq('user_id', t.userId);
            tasks[i] = updated;
          }
        }
      }
      state = tasks;
    }
  }

  Future<void> addTask(Task task) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newTask = task.copyWith(userId: user.id);
    await Supabase.instance.client.from('tasks').insert(newTask.toJson());
    await fetchTasks();
    // Schedule notification if dueDate exists and task is not completed
    if (newTask.dueDate != null && !newTask.isCompleted) {
      final now = DateTime.now();
      final due = newTask.dueDate!;
      final duration = due.difference(now);
      await NotificationService().scheduleNotification(
        id: newTask.id,
        title: newTask.title,
        days: duration.inDays,
        hours: duration.inHours % 24,
        minutes: duration.inMinutes % 60,
        seconds: duration.inSeconds % 60,
      );
    }
  }

  Future<void> updateTask(Task task) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('tasks')
        .update(task.toJson())
        .eq('id', task.id)
        .eq('user_id', user.id);
    await fetchTasks();
    // Cancel any previous notification for this task
    await NotificationService().cancelTaskNotification(task.id);
    // Schedule new notification if dueDate exists and task is not completed
    if (task.dueDate != null && !task.isCompleted) {
      final now = DateTime.now();
      final due = task.dueDate!;
      final duration = due.difference(now);
      await NotificationService().scheduleNotification(
        id: task.id,
        title: task.title,
        days: duration.inDays,
        hours: duration.inHours % 24,
        minutes: duration.inMinutes % 60,
        seconds: duration.inSeconds % 60,
      );
    }
  }

  Future<void> deleteTask(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('tasks')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchTasks();
    // Cancel notification for this task
    await NotificationService().cancelTaskNotification(id);
  }

  Future<void> toggleTaskCompletion(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    Task? task;
    try {
      task = state.firstWhere((t) => t.id == id);
    } catch (_) {
      task = null;
    }
    if (task == null) return;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    List<DateTime> updatedDates = List.from(task.completedDates);
    if (_isCompletedToday(task)) {
      // Unmark: remove today's date
      updatedDates.removeWhere(
        (d) =>
            d.year == todayDate.year &&
            d.month == todayDate.month &&
            d.day == todayDate.day,
      );
    } else {
      // Mark as completed: add today's date if not present
      if (!updatedDates.any(
        (d) =>
            d.year == todayDate.year &&
            d.month == todayDate.month &&
            d.day == todayDate.day,
      )) {
        updatedDates.add(todayDate);
      }
    }
    final updatedTask = task.copyWith(
      completedDates: updatedDates,
      updatedAt: DateTime.now(),
    );
    await Supabase.instance.client
        .from('tasks')
        .update(updatedTask.toJson())
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchTasks();
  }

  List<Task> getTasksByFilter(String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (filter) {
      case 'today':
        return state.where((task) {
          if (task.dueDate == null) return false;
          final dueDate = DateTime(
            task.dueDate!.year,
            task.dueDate!.month,
            task.dueDate!.day,
          );
          return dueDate.isAtSameMomentAs(today);
        }).toList();
      case 'upcoming':
        return state.where((task) {
          if (task.dueDate == null) return false;
          final dueDate = DateTime(
            task.dueDate!.year,
            task.dueDate!.month,
            task.dueDate!.day,
          );
          return dueDate.isAfter(today);
        }).toList();
      case 'all':
      default:
        return state;
    }
  }

  List<Task> getIncompleteTasks() {
    return state.where((task) => !_isCompletedToday(task)).toList();
  }

  // TODO: Optionally sync with Hive for offline support
}
