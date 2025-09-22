import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/providers/habit_provider.dart';
import 'package:lifehub/shared/models/habit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifehub/shared/widgets/global_popup_menu.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/utils/notification_service.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  static const int _pageSize = 20;
  int _visibleHabitCount = _pageSize;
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
        _visibleHabitCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref
        .watch(habitProvider)
        .where((h) => !h.isArchived)
        .toList();
    final completedToday = habits.where((h) => h.isCompletedToday()).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          AnimatedScale(
            scale: 1.0,
            duration: const Duration(milliseconds: 300),
            child: IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add Habit',
              onPressed: () => _showAddHabitDialog(context),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(habitProvider.notifier).fetchHabits();
          setState(() {
            _visibleHabitCount = _pageSize;
          });
        },
        child: habits.isEmpty
            ? const Center(child: Text('No habits yet.'))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount:
                    habits.take(_visibleHabitCount).length +
                    (habits.length > _visibleHabitCount ? 1 : 0),
                itemBuilder: (context, index) {
                  final visibleHabits = habits
                      .take(_visibleHabitCount)
                      .toList();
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
                    child: _buildHabitCard(context, habit),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildHabitCard(BuildContext context, Habit habit) {
    final isCompleted = habit.isCompletedToday();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isCompleted ? Colors.green : Colors.grey,
            size: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      habit.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : null,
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
                        color: isCompleted ? Colors.green : Colors.grey,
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
                _showDeleteConfirmation(context, habit);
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

  void _showDeleteConfirmation(BuildContext context, Habit habit) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class AddHabitDialog extends ConsumerStatefulWidget {
  final Habit? habit;
  const AddHabitDialog({super.key, this.habit});

  @override
  ConsumerState<AddHabitDialog> createState() => _AddHabitDialogState();
}

class _AddHabitDialogState extends ConsumerState<AddHabitDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  HabitType _habitType = HabitType.yesNo;
  final _goalValueController = TextEditingController();
  final _goalUnitController = TextEditingController();
  List<bool> _selectedWeekDays = List.filled(7, true);
  List<String> _reminderTimes = [];

  @override
  void initState() {
    super.initState();
    if (widget.habit != null) {
      _titleController.text = widget.habit!.title;
      _habitType = widget.habit!.type;
      if (widget.habit!.type == HabitType.measurable) {
        _goalValueController.text = widget.habit!.goalValue?.toString() ?? '';
        _goalUnitController.text = widget.habit!.goalUnit ?? '';
      }
      _selectedWeekDays = List.generate(
        7,
        (i) => widget.habit!.weekDays.contains(i + 1),
      );
      _reminderTimes = List<String>.from(widget.habit!.reminderTimes);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _goalValueController.dispose();
    _goalUnitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.habit == null ? 'Add Habit' : 'Edit Habit'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Habit Title'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<HabitType>(
                value: _habitType,
                decoration: const InputDecoration(labelText: 'Habit Type'),
                items: const [
                  DropdownMenuItem(
                    value: HabitType.yesNo,
                    child: Text('Yes/No'),
                  ),
                  DropdownMenuItem(
                    value: HabitType.measurable,
                    child: Text('Measurable Goal'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _habitType = value!;
                  });
                },
              ),
              if (_habitType == HabitType.measurable) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _goalValueController,
                  decoration: const InputDecoration(labelText: 'Goal Value'),
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Enter a value' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _goalUnitController,
                  decoration: const InputDecoration(
                    labelText: 'Unit (e.g., km, pages)',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text('Repeat on'),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ToggleButtons(
                  isSelected: _selectedWeekDays,
                  onPressed: (index) {
                    setState(() {
                      _selectedWeekDays[index] = !_selectedWeekDays[index];
                    });
                  },
                  children: const [
                    Text('M'),
                    Text('T'),
                    Text('W'),
                    Text('T'),
                    Text('F'),
                    Text('S'),
                    Text('S'),
                  ],
                ),
              ),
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
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              final now = DateTime.now();
              final user = Supabase.instance.client.auth.currentUser;
              if (user == null) return;

              final weekDays = <int>[];
              for (int i = 0; i < _selectedWeekDays.length; i++) {
                if (_selectedWeekDays[i]) {
                  weekDays.add(i + 1);
                }
              }

              final habit = Habit(
                id: widget.habit?.id ?? now.millisecondsSinceEpoch.toString(),
                title: _titleController.text,
                completedDates: widget.habit?.completedDates ?? [],
                streak: widget.habit?.streak ?? 0,
                createdAt: widget.habit?.createdAt ?? now,
                updatedAt: now,
                userId: widget.habit?.userId ?? user.id,
                type: _habitType,
                goalValue: _habitType == HabitType.measurable
                    ? double.tryParse(_goalValueController.text)
                    : null,
                goalUnit: _habitType == HabitType.measurable
                    ? _goalUnitController.text
                    : null,
                weekDays: weekDays,
                isArchived: widget.habit?.isArchived ?? false,
                reminderTimes: _reminderTimes,
              );
              // Cancel old notifications if editing
              if (widget.habit != null) {
                for (final timeStr in widget.habit!.reminderTimes) {
                  await NotificationService().cancelTaskNotification(
                    '${widget.habit!.id}_$timeStr',
                  );
                }
              }
              // Schedule notifications for each reminder time
              for (final timeStr in _reminderTimes) {
                final parts = timeStr.split(":");
                int hour = int.parse(parts[0]);
                int minute = int.parse(parts[1]);
                final now = DateTime.now();
                DateTime scheduledTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  hour,
                  minute,
                );
                if (scheduledTime.isBefore(now)) {
                  scheduledTime = scheduledTime.add(const Duration(days: 1));
                }
                final duration = scheduledTime.difference(now);
                await NotificationService().scheduleNotification(
                  id: '${habit.id}_$timeStr',
                  title: habit.title,
                  days: duration.inDays,
                  hours: duration.inHours % 24,
                  minutes: duration.inMinutes % 60,
                  repeatDaily: true,
                );
              }
              if (widget.habit == null) {
                await ref.read(habitProvider.notifier).addHabit(habit);
              } else {
                await ref.read(habitProvider.notifier).updateHabit(habit);
              }
              if (context.mounted) Navigator.of(context).pop();
            }
          },
          child: Text(widget.habit == null ? 'Add' : 'Save'),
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
}
