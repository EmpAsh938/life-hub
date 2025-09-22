import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/providers/task_provider.dart';
import 'package:lifehub/shared/models/task.dart';
import 'package:lifehub/core/constants/app_constants.dart';

import 'package:lifehub/shared/providers/habit_provider.dart';
import 'package:lifehub/shared/models/habit.dart';

import 'package:lifehub/shared/widgets/global_app_bar.dart';
import 'package:lifehub/shared/widgets/custom_dialog.dart';
import 'package:lifehub/shared/widgets/global_popup_menu.dart';
import 'package:lifehub/features/habits/habits_screen.dart' show AddHabitDialog;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/theme/app_theme.dart';
import 'package:lifehub/core/utils/notification_service.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String _selectedFilter = 'all';
  String _viewType = 'tasks'; // 'tasks', 'habits', or 'all'

  static const int _pageSize = 20;
  int _visibleTaskCount = _pageSize;
  int _visibleHabitCount = _pageSize;
  bool _isLoadingMoreTasks = false;
  bool _isLoadingMoreHabits = false;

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
      if (_viewType == 'tasks' || _viewType == 'all') _loadMoreTasks();
      if (_viewType == 'habits' || _viewType == 'all') _loadMoreHabits();
    }
  }

  void _loadMoreTasks() {
    if (_isLoadingMoreTasks) return;
    setState(() {
      _isLoadingMoreTasks = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        _visibleTaskCount += _pageSize;
        _isLoadingMoreTasks = false;
      });
    });
  }

  void _loadMoreHabits() {
    if (_isLoadingMoreHabits) return;
    setState(() {
      _isLoadingMoreHabits = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        _visibleHabitCount += _pageSize;
        _isLoadingMoreHabits = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = ref.watch(taskProvider);
    final allHabits = ref.watch(habitProvider);
    final filteredTasks = _selectedFilter == 'all'
        ? allTasks
        : _selectedFilter == 'today'
        ? allTasks.where((task) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            if (task.dueDate == null) return false;
            final dueDate = DateTime(
              task.dueDate!.year,
              task.dueDate!.month,
              task.dueDate!.day,
            );
            return dueDate.isAtSameMomentAs(today);
          }).toList()
        : _selectedFilter == 'upcoming'
        ? allTasks.where((task) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            if (task.dueDate == null) return false;
            final dueDate = DateTime(
              task.dueDate!.year,
              task.dueDate!.month,
              task.dueDate!.day,
            );
            return dueDate.isAfter(today);
          }).toList()
        : allTasks;
    final habits = allHabits;

    Widget buildTasksList() {
      if (filteredTasks.isEmpty) return _buildEmptyState();
      final visibleTasks = filteredTasks.take(_visibleTaskCount).toList();
      return ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount:
            visibleTasks.length +
            (filteredTasks.length > visibleTasks.length ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == visibleTasks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final task = visibleTasks[index];
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Duration(milliseconds: 300 + index * 60),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: child,
              ),
            ),
            child: _buildTaskCard(task),
          );
        },
      );
    }

    Widget buildHabitsList() {
      if (habits.isEmpty) return const Center(child: Text('No habits yet.'));
      final visibleHabits = habits.take(_visibleHabitCount).toList();
      return ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount:
            visibleHabits.length +
            (habits.length > visibleHabits.length ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == visibleHabits.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final habit = visibleHabits[index];
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Duration(milliseconds: 300 + index * 60),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: child,
              ),
            ),
            child: _buildHabitCard(context, habit, ref),
          );
        },
      );
    }

    Widget buildUnifiedList() {
      // For 'all' view, show both lists in a column, each paginated
      return ListView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Tasks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (filteredTasks.isEmpty)
            _buildEmptyState()
          else ...[
            ...List.generate(filteredTasks.take(_visibleTaskCount).length, (
              index,
            ) {
              final task = filteredTasks[index];
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + index * 60),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                ),
                child: _buildTaskCard(task),
              );
            }),
            if (filteredTasks.length > _visibleTaskCount)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Habits',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (habits.isEmpty)
            const Center(child: Text('No habits yet.'))
          else ...[
            ...List.generate(habits.take(_visibleHabitCount).length, (index) {
              final habit = habits[index];
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + index * 60),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                ),
                child: _buildHabitCard(context, habit, ref),
              );
            }),
            if (habits.length > _visibleHabitCount)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: GlobalAppBar(
        title: 'Tasks & Habits',
        showFilterMenu: true,
        filterItems: const [
          FilterMenuItem(value: 'all', label: 'All Tasks'),
          FilterMenuItem(value: 'today', label: 'Today'),
          FilterMenuItem(value: 'upcoming', label: 'Upcoming'),
        ],
        selectedFilter: _selectedFilter,
        onFilterChanged: (value) {
          setState(() {
            _selectedFilter = value;
          });
        },
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Tasks'),
                  selected: _viewType == 'tasks',
                  onSelected: (_) => setState(() => _viewType = 'tasks'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Habits'),
                  selected: _viewType == 'habits',
                  onSelected: (_) => setState(() => _viewType = 'habits'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('All'),
                  selected: _viewType == 'all',
                  onSelected: (_) => setState(() => _viewType = 'all'),
                ),
              ],
            ),
          ),
          if (_viewType != 'habits') // Only show progress for task views
            _buildProgressIndicator(filteredTasks),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.read(taskProvider.notifier).fetchTasks();
                ref.read(habitProvider.notifier).fetchHabits();
                setState(() {
                  _visibleTaskCount = _pageSize;
                  _visibleHabitCount = _pageSize;
                });
              },
              child: _viewType == 'tasks'
                  ? buildTasksList()
                  : _viewType == 'habits'
                  ? buildHabitsList()
                  : buildUnifiedList(),
            ),
          ),
        ],
      ),
      floatingActionButton: AnimatedScale(
        scale: 1.0,
        duration: const Duration(milliseconds: 300),
        child: FloatingActionButton(
          onPressed: () {
            if (_viewType == 'habits') {
              _showAddHabitDialog(context);
            } else {
              _showAddTaskDialog(context);
            }
          },
          child: Icon(_viewType == 'habits' ? Icons.repeat : Icons.add),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.task_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.surface,
          ),
          const SizedBox(height: 16),
          Text(
            'No tasks found',
            style: TextStyle(
              fontSize: 18,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first task to get started',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(Task task) {
    final hasSubTasks = task.subTasks.isNotEmpty;
    final completedSubTasks = task.subTasks
        .where((st) => st.isCompleted)
        .length;
    final totalSubTasks = task.subTasks.length;
    final priorityColor = _getPriorityColor(task.priority);
    final dimmedPriorityColor = _isCompletedToday(task)
        ? priorityColor.withOpacity(0.2)
        : priorityColor;
    final isCompletedToday = _isCompletedToday(task);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: dimmedPriorityColor, width: 3),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showTaskDetailDialog(context, task),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: isCompletedToday,
                    onChanged: (value) async {
                      await ref
                          .read(taskProvider.notifier)
                          .toggleTaskCompletion(task.id);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  decoration: isCompletedToday
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            if (task.tags.isNotEmpty)
                              Wrap(
                                spacing: 4,
                                children: task.tags
                                    .map(
                                      (tag) => Chip(
                                        label: Text(
                                          tag,
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                        backgroundColor: Theme.of(
                                          context,
                                        ).colorScheme.primary.withOpacity(0.12),
                                        labelStyle: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                        padding: EdgeInsets.zero,
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                        if (hasSubTasks)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.checklist,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$completedSubTasks/$totalSubTasks sub-tasks',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: totalSubTasks == 0
                                        ? 0
                                        : completedSubTasks / totalSubTasks,
                                    minHeight: 4,
                                    backgroundColor: Theme.of(
                                      context,
                                    ).colorScheme.surfaceVariant,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      priorityColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (task.dueDate != null ||
                            (task.recurrenceRule != null &&
                                task.recurrenceRule!.isNotEmpty))
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Row(
                              children: [
                                if (task.dueDate != null) ...[
                                  Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    _formatDate(task.dueDate!),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                                if (task.recurrenceRule != null &&
                                    task.recurrenceRule!.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.repeat,
                                    size: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    task.recurrenceRule!,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        // After the due date/recurrence row, show completed dates if any
                        if (task.completedDates.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.history,
                                  size: 14,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  child: Text(
                                    'Completed: ' +
                                        task.completedDates
                                            .map(
                                              (d) =>
                                                  '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
                                            )
                                            .join(', '),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  GlobalPopupMenu(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showEditTaskDialog(context, task);
                      } else if (value == 'delete') {
                        _showDeleteConfirmation(context, task);
                      }
                    },
                    items: const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                    icon: Icons.more_vert,
                    tooltip: 'More',
                  ),
                ],
              ),
              if (hasSubTasks)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0, left: 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: task.subTasks.asMap().entries.map((entry) {
                      final i = entry.key;
                      final subTask = entry.value;
                      return Row(
                        children: [
                          Checkbox(
                            value: subTask.isCompleted,
                            onChanged: (val) async {
                              final updatedSubTasks = List<SubTask>.from(
                                task.subTasks,
                              );
                              updatedSubTasks[i] = SubTask(
                                title: subTask.title,
                                isCompleted: val!,
                              );
                              final allCompleted = updatedSubTasks.every(
                                (st) => st.isCompleted,
                              );
                              final anyUnchecked = updatedSubTasks.any(
                                (st) => !st.isCompleted,
                              );
                              final updatedTask = task.copyWith(
                                subTasks: updatedSubTasks,
                                isCompleted: allCompleted
                                    ? true
                                    : (anyUnchecked ? false : task.isCompleted),
                              );
                              await ref
                                  .read(taskProvider.notifier)
                                  .updateTask(updatedTask);
                            },
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          Expanded(
                            child: Text(
                              subTask.title,
                              style: TextStyle(
                                fontSize: 13,
                                decoration: subTask.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: subTask.isCompleted ? Colors.grey : null,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _calculateProgress(List<Task> tasks) {
    if (tasks.isEmpty) return 0;
    final completed = tasks.where((task) => task.isCompleted).length;
    return completed / tasks.length;
  }

  Widget _buildProgressIndicator(List<Task> tasks) {
    final progress = _calculateProgress(tasks);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Progress',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            backgroundColor: Theme.of(context).colorScheme.surface,
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitCard(BuildContext context, Habit habit, WidgetRef ref) {
    final isCompleted = habit.isCompletedToday();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppTheme.successColor.withOpacity(0.08)
            : AppTheme.successColor.withOpacity(0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? AppTheme.successColor
              : AppTheme.successColor.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () {
              ref.read(habitProvider.notifier).toggleHabitToday(habit.id);
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: isCompleted
                  ? Icon(
                      Icons.check_circle,
                      color: AppTheme.successColor,
                      key: const ValueKey('done'),
                    )
                  : Icon(
                      Icons.radio_button_unchecked,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      key: const ValueKey('notdone'),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      habit.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: isCompleted ? AppTheme.successColor : null,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (habit.type == HabitType.measurable &&
                        habit.goalValue != null &&
                        habit.goalUnit != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${habit.goalValue} ${habit.goalUnit}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Streak: ${habit.streak}',
                      style: TextStyle(
                        color: isCompleted
                            ? AppTheme.successColor
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (habit.type == HabitType.measurable)
                      const Icon(Icons.flag, size: 16, color: Colors.orange),
                    if (habit.type == HabitType.yesNo)
                      const Icon(Icons.check, size: 16, color: Colors.blue),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.repeat, size: 14, color: Colors.purple),
                    const SizedBox(width: 2),
                    Text(
                      habit.weekDays.map((d) => 'MTWTFSS'[d - 1]).join(''),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GlobalPopupMenu(
            onSelected: (value) {
              if (value == 'edit') {
                _showEditHabitDialog(context, habit);
              } else if (value == 'delete') {
                _showDeleteHabitConfirmation(context, habit);
              } else if (value == 'archive') {
                ref.read(habitProvider.notifier).archiveHabit(habit.id);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Habit archived')));
              }
            },
            items: const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'archive', child: Text('Archive')),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            ],
            icon: Icons.more_vert,
            tooltip: 'More',
          ),
        ],
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddTaskDialog(),
      barrierDismissible: false,
    );
  }

  void _showEditTaskDialog(BuildContext context, Task task) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddTaskDialog(task: task),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Task task) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CustomAlertDialog(
        title: 'Delete Task',
        content: 'Are you sure you want to delete "${task.title}"?',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(taskProvider.notifier).deleteTask(task.id);
              Navigator.of(context).pop();
              _showSnackBar(context, 'Task deleted successfully');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(date.year, date.month, date.day);

    if (taskDate.isAtSameMomentAs(today)) {
      return 'Today';
    } else if (taskDate.isAtSameMomentAs(today.add(const Duration(days: 1)))) {
      return 'Tomorrow';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  bool _isOverdue(DateTime dueDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return taskDate.isBefore(today);
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return AppTheme.errorColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'low':
        return AppTheme.successColor;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  bool _isCompletedToday(Task task) {
    final now = DateTime.now();
    return task.completedDates.contains(DateTime(now.year, now.month, now.day));
  }

  void _showTaskDetailDialog(BuildContext context, Task task) {
    List<SubTask> subTasks = List<SubTask>.from(
      task.subTasks.map(
        (st) => SubTask(title: st.title, isCompleted: st.isCompleted),
      ),
    );
    final descriptionController = TextEditingController(text: task.description);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(task.title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (task.description.isNotEmpty) ...[
                  TextField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      // Optionally update description in real time
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                if (task.dueDate != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 16),
                      const SizedBox(width: 4),
                      Text(_formatDate(task.dueDate!)),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                if (task.recurrenceRule != null &&
                    task.recurrenceRule!.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(Icons.repeat, size: 16),
                      const SizedBox(width: 4),
                      Text(task.recurrenceRule!),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                if (task.tags.isNotEmpty) ...[
                  Wrap(
                    spacing: 4,
                    children: task.tags
                        .map((tag) => Chip(label: Text(tag)))
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                ],
                if (subTasks.isNotEmpty) ...[
                  const Text(
                    'Sub-tasks:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  ...subTasks.asMap().entries.map((entry) {
                    final i = entry.key;
                    final st = entry.value;
                    return Row(
                      children: [
                        Checkbox(
                          value: st.isCompleted,
                          onChanged: (val) {
                            setState(() {
                              subTasks[i] = SubTask(
                                title: st.title,
                                isCompleted: val!,
                              );
                            });
                          },
                        ),
                        Expanded(
                          child: TextFormField(
                            initialValue: st.title,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            style: TextStyle(
                              decoration: st.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: st.isCompleted ? Colors.grey : null,
                            ),
                            onChanged: (val) {
                              setState(() {
                                subTasks[i] = SubTask(
                                  title: val,
                                  isCompleted: st.isCompleted,
                                );
                              });
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () {
                            setState(() {
                              subTasks.removeAt(i);
                            });
                          },
                        ),
                      ],
                    );
                  }),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Add a sub-task',
                          ),
                          onSubmitted: (val) {
                            if (val.isNotEmpty) {
                              setState(() {
                                subTasks.add(SubTask(title: val));
                              });
                            }
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          // This is handled by onSubmitted
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedTask = task.copyWith(
                  description: descriptionController.text,
                  subTasks: subTasks,
                );
                await ref.read(taskProvider.notifier).updateTask(updatedTask);
                if (context.mounted) Navigator.of(context).pop();
                _showSnackBar(context, 'Task updated');
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class AddTaskDialog extends ConsumerStatefulWidget {
  final Task? task;

  const AddTaskDialog({super.key, this.task});

  @override
  ConsumerState<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends ConsumerState<AddTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedPriority = 'Medium';
  DateTime? _selectedDateTime;
  String? _recurrenceRule;
  List<String> _tags = [];
  final _tagController = TextEditingController();
  List<SubTask> _subTasks = [];
  final _subTaskController = TextEditingController();
  List<String> _reminderTimes = [];

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _descriptionController.text = widget.task!.description;
      _selectedPriority = widget.task!.priority;
      _selectedDateTime = widget.task!.dueDate;
      _recurrenceRule = widget.task!.recurrenceRule;
      _tags = List<String>.from(widget.task!.tags);
      _subTasks = List<SubTask>.from(
        widget.task!.subTasks.map(
          (st) => SubTask(title: st.title, isCompleted: st.isCompleted),
        ),
      );
      _reminderTimes = List<String>.from(widget.task!.reminderTimes);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _subTaskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomDialog(
      title: widget.task == null ? 'Add Task' : 'Edit Task',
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
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              _buildSubTasksSection(),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedPriority,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                  border: OutlineInputBorder(),
                ),
                items: AppConstants.taskPriorities
                    .map(
                      (priority) => DropdownMenuItem(
                        value: priority,
                        child: Text(priority),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPriority = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Due Date & Time'),
                subtitle: Text(
                  _selectedDateTime == null
                      ? 'No due date/time'
                      : '${_selectedDateTime!.day}/${_selectedDateTime!.month}/${_selectedDateTime!.year} ${_selectedDateTime!.hour.toString().padLeft(2, '0')}:${_selectedDateTime!.minute.toString().padLeft(2, '0')}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_selectedDateTime != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _selectedDateTime = null;
                          });
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.event),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDateTime ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (date != null) {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: _selectedDateTime != null
                                ? TimeOfDay.fromDateTime(_selectedDateTime!)
                                : TimeOfDay.now(),
                          );
                          if (time != null) {
                            setState(() {
                              _selectedDateTime = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                time.hour,
                                time.minute,
                              );
                            });
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _recurrenceRule,
                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Never')),
                  DropdownMenuItem(value: 'DAILY', child: Text('Daily')),
                  DropdownMenuItem(value: 'WEEKLY', child: Text('Weekly')),
                  DropdownMenuItem(value: 'MONTHLY', child: Text('Monthly')),
                ],
                onChanged: (value) {
                  setState(() {
                    _recurrenceRule = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              _buildTagsSection(),
              const SizedBox(height: 16),
              _buildReminderTimesSection(),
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
          onPressed: _saveTask,
          child: Text(widget.task == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }

  Widget _buildSubTasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sub-tasks', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (_subTasks.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _subTasks.length,
            itemBuilder: (context, index) {
              return Row(
                children: [
                  Checkbox(
                    value: _subTasks[index].isCompleted,
                    onChanged: (val) {
                      setState(() {
                        _subTasks[index].isCompleted = val!;
                      });
                    },
                  ),
                  Expanded(child: Text(_subTasks[index].title)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      setState(() {
                        _subTasks.removeAt(index);
                      });
                    },
                  ),
                ],
              );
            },
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _subTaskController,
                decoration: const InputDecoration(labelText: 'Add a sub-task'),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                if (_subTaskController.text.isNotEmpty) {
                  setState(() {
                    _subTasks.add(SubTask(title: _subTaskController.text));
                    _subTaskController.clear();
                  });
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tags', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: _tags
              .map(
                (tag) => Chip(
                  label: Text(tag),
                  onDeleted: () {
                    setState(() {
                      _tags.remove(tag);
                    });
                  },
                ),
              )
              .toList(),
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _tagController,
                decoration: const InputDecoration(labelText: 'Add a tag'),
                onSubmitted: (value) {
                  if (value.isNotEmpty && !_tags.contains(value)) {
                    setState(() {
                      _tags.add(value);
                      _tagController.clear();
                    });
                  }
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                if (_tagController.text.isNotEmpty &&
                    !_tags.contains(_tagController.text)) {
                  setState(() {
                    _tags.add(_tagController.text);
                    _tagController.clear();
                  });
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReminderTimesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Remind me at:', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _reminderTimes
              .map(
                (time) => Chip(
                  label: Text(time),
                  onDeleted: () {
                    setState(() {
                      _reminderTimes.remove(time);
                    });
                  },
                ),
              )
              .toList(),
        ),
        TextButton.icon(
          icon: const Icon(Icons.add_alarm),
          label: const Text('Add Time'),
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.now(),
            );
            if (picked != null) {
              final formatted =
                  picked.hour.toString().padLeft(2, '0') +
                  ':' +
                  picked.minute.toString().padLeft(2, '0');
              if (!_reminderTimes.contains(formatted)) {
                setState(() {
                  _reminderTimes.add(formatted);
                });
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _saveTask() async {
    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final task = Task(
        id: widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text,
        description: _descriptionController.text,
        dueDate: _selectedDateTime,
        priority: _selectedPriority,
        isCompleted: widget.task?.isCompleted ?? false,
        createdAt: widget.task?.createdAt ?? now,
        updatedAt: now,
        userId: widget.task?.userId ?? user.id,
        recurrenceRule: _recurrenceRule,
        tags: _tags,
        subTasks: _subTasks,
        reminderTimes: _reminderTimes,
      );

      // Cancel old notifications if editing
      if (widget.task != null) {
        for (final timeStr in widget.task!.reminderTimes) {
          await NotificationService().cancelTaskNotification(
            '${widget.task!.id}_$timeStr',
          );
        }
      }
      // Schedule notifications for each reminder time
      for (final timeStr in _reminderTimes) {
        final parts = timeStr.split(":");
        int hour = int.parse(parts[0]);
        int minute = int.parse(parts[1]);
        final now = DateTime.now();
        DateTime scheduledTime = _selectedDateTime != null
            ? DateTime(
                _selectedDateTime!.year,
                _selectedDateTime!.month,
                _selectedDateTime!.day,
                hour,
                minute,
              )
            : DateTime(now.year, now.month, now.day, hour, minute);
        if (scheduledTime.isBefore(now)) {
          scheduledTime = scheduledTime.add(const Duration(days: 1));
        }
        final duration = scheduledTime.difference(now);
        await NotificationService().scheduleNotification(
          id: '${task.id}_$timeStr',
          title: task.title,
          days: duration.inDays,
          hours: duration.inHours % 24,
          minutes: duration.inMinutes % 60,
          repeatDaily: true,
        );
      }

      if (widget.task == null) {
        await ref.read(taskProvider.notifier).addTask(task);
        if (context.mounted) {
          Navigator.of(context).pop();
          _showSnackBar(context, 'Task added successfully');
        }
      } else {
        await ref.read(taskProvider.notifier).updateTask(task);
        if (context.mounted) {
          Navigator.of(context).pop();
          _showSnackBar(context, 'Task updated successfully');
        }
      }
    }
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

void _showAddHabitDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => const AddHabitDialog(),
    barrierDismissible: false,
  );
}

void _showEditHabitDialog(BuildContext context, Habit habit) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AddHabitDialog(habit: habit),
  );
}

void _showDeleteHabitConfirmation(BuildContext context, Habit habit) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Consumer(
      builder: (context, ref, _) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text(
          'Are you sure you want to delete the habit "${habit.title}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(habitProvider.notifier).deleteHabit(habit.id);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    ),
  );
}
