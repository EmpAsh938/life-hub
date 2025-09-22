import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:lifehub/shared/providers/task_provider.dart';
import 'package:lifehub/shared/providers/habit_provider.dart';
import 'package:lifehub/shared/providers/journal_provider.dart';
import 'package:lifehub/shared/providers/finance_provider.dart';
import 'package:lifehub/shared/providers/become_provider.dart';
import 'package:lifehub/shared/models/task.dart';
import 'package:lifehub/shared/models/habit.dart';
import 'package:lifehub/shared/models/journal_entry.dart';
import 'package:lifehub/shared/models/finance_entry.dart';
import 'package:lifehub/shared/models/financial_plan.dart';
import 'package:lifehub/features/become/become_identity.dart';
import 'package:intl/intl.dart';
import 'package:lifehub/shared/widgets/global_app_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifehub/core/theme/app_theme.dart';

// Add new event types
enum CalendarEventType { task, habit, journal, finance, financialPlan, become }

class CalendarEvent {
  final CalendarEventType type;
  final String title;
  final dynamic data;
  final String? reason; // 'created', 'due', 'completed', 'recurring', etc.
  CalendarEvent({
    required this.type,
    required this.title,
    this.data,
    this.reason,
  });
}

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedDay;
  late final ValueNotifier<DateTime?> _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = ValueNotifier(DateTime.now());
  }

  @override
  void dispose() {
    _selectedDay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(taskProvider);
    final habits = ref.watch(habitProvider);
    final journalEntries = ref.watch(journalProvider);
    final financeEntries = ref.watch(financeProvider);
    final financialPlans = ref.watch(financialPlanProvider);
    final becomeReflections = ref.watch(becomeReflectionProvider);

    return Scaffold(
      appBar: GlobalAppBar(title: 'Calendar'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(taskProvider.notifier).fetchTasks();
          ref.read(habitProvider.notifier).fetchHabits();
          ref.read(journalProvider.notifier).fetchJournalEntries();
          ref.read(financeProvider.notifier).fetchFinanceEntries();
          ref.read(financialPlanProvider.notifier).fetchPlans();
          ref.read(becomeReflectionProvider.notifier).fetchReflections();
        },
        child: ValueListenableBuilder<DateTime?>(
          valueListenable: _selectedDay,
          builder: (context, selectedDay, _) {
            return Column(
              children: [
                // Custom calendar header with month/year and arrows
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          setState(() {
                            _focusedDay = _getPrevPeriod(
                              _focusedDay,
                              _calendarFormat,
                            );
                          });
                        },
                      ),
                      Text(
                        DateFormat.yMMMM().format(_focusedDay),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () {
                          setState(() {
                            _focusedDay = _getNextPeriod(
                              _focusedDay,
                              _calendarFormat,
                            );
                          });
                        },
                      ),
                    ],
                  ),
                ),
                // Custom calendar format controls
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildFormatButton(
                        context,
                        CalendarFormat.month,
                        "Month",
                      ),
                      _buildFormatButton(
                        context,
                        CalendarFormat.twoWeeks,
                        "2 Weeks",
                      ),
                      _buildFormatButton(context, CalendarFormat.week, "Week"),
                    ],
                  ),
                ),
                TableCalendar(
                  headerVisible: false,
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) {
                    return isSameDay(selectedDay, day);
                  },
                  onDaySelected: (selectedDay, focusedDay) {
                    _selectedDay.value = selectedDay;
                    setState(() {
                      _focusedDay = focusedDay;
                    });
                    _showDayDetails(
                      context,
                      selectedDay,
                      tasks,
                      habits,
                      journalEntries,
                      financeEntries,
                      financialPlans,
                      becomeReflections,
                    );
                  },
                  onFormatChanged: (format) {
                    setState(() {
                      _calendarFormat = format;
                    });
                  },
                  onPageChanged: (focusedDay) {
                    _focusedDay = focusedDay;
                  },
                  eventLoader: (day) {
                    return _getEventsForDay(
                      day,
                      tasks,
                      habits,
                      journalEntries,
                      financeEntries,
                      financialPlans,
                      becomeReflections,
                    );
                  },
                  calendarStyle: CalendarStyle(
                    markersMaxCount: 3,
                    markerDecoration: const BoxDecoration(
                      color: Colors.transparent,
                    ),
                    todayDecoration: const BoxDecoration(
                      color: Colors
                          .transparent, // We'll handle today with todayBuilder
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: Colors
                          .transparent, // We'll handle selected with selectedBuilder
                      shape: BoxShape.circle,
                    ),
                  ),
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, date, events) {
                      final eventList = events.cast<CalendarEvent>();
                      if (eventList.isEmpty || isSameDay(selectedDay, date))
                        return null;
                      final List<Widget> markers = [];
                      final Set<CalendarEventType> addedTypes = {};
                      for (final type in [
                        CalendarEventType.task,
                        CalendarEventType.habit,
                        CalendarEventType.journal,
                        CalendarEventType.finance,
                        CalendarEventType.financialPlan,
                        CalendarEventType.become,
                      ]) {
                        if (eventList.any((e) => e.type == type) &&
                            !addedTypes.contains(type)) {
                          addedTypes.add(type);
                          if (type == CalendarEventType.journal) {
                            markers.add(
                              SizedBox(
                                width: 8,
                                height: 8,
                                child: _getEventIcon(
                                  CalendarEventType.journal,
                                  eventList
                                      .firstWhere(
                                        (e) =>
                                            e.type == CalendarEventType.journal,
                                      )
                                      .data,
                                ),
                              ),
                            );
                          } else if (type == CalendarEventType.task) {
                            markers.add(_buildDot(AppTheme.errorColor));
                          } else if (type == CalendarEventType.habit) {
                            markers.add(_buildDot(AppTheme.successColor));
                          } else if (type == CalendarEventType.finance) {
                            markers.add(_buildDot(AppTheme.warningColor));
                          } else if (type == CalendarEventType.financialPlan) {
                            markers.add(_buildDot(AppTheme.infoColor));
                          } else if (type == CalendarEventType.become) {
                            markers.add(_buildDot(AppTheme.successColor));
                          }
                        }
                      }
                      final showMarkers = markers.take(2).toList();
                      final hasMore = markers.length > 2;
                      return Stack(
                        children: [
                          Positioned(
                            bottom: 2,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: showMarkers,
                              ),
                            ),
                          ),
                          if (hasMore)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '+${markers.length - 2}',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                    selectedBuilder: (context, date, focusedDay) {
                      // Use a lighter or secondary color for selected day, but if today, use today color
                      final isToday =
                          DateTime.now().year == date.year &&
                          DateTime.now().month == date.month &&
                          DateTime.now().day == date.day;
                      final events = _getEventsForDay(
                        date,
                        tasks,
                        habits,
                        journalEntries,
                        financeEntries,
                        financialPlans,
                        becomeReflections,
                      );
                      final List<Widget> markers = [];
                      final Set<CalendarEventType> addedTypes = {};
                      for (final type in [
                        CalendarEventType.task,
                        CalendarEventType.habit,
                        CalendarEventType.journal,
                        CalendarEventType.finance,
                        CalendarEventType.financialPlan,
                        CalendarEventType.become,
                      ]) {
                        if (events.any((e) => e.type == type) &&
                            !addedTypes.contains(type)) {
                          addedTypes.add(type);
                          if (type == CalendarEventType.journal) {
                            markers.add(
                              SizedBox(
                                width: 8,
                                height: 8,
                                child: _getEventIcon(
                                  CalendarEventType.journal,
                                  events
                                      .firstWhere(
                                        (e) =>
                                            e.type == CalendarEventType.journal,
                                      )
                                      .data,
                                ),
                              ),
                            );
                          } else if (type == CalendarEventType.task) {
                            markers.add(_buildDot(AppTheme.errorColor));
                          } else if (type == CalendarEventType.habit) {
                            markers.add(_buildDot(AppTheme.successColor));
                          } else if (type == CalendarEventType.finance) {
                            markers.add(_buildDot(AppTheme.warningColor));
                          } else if (type == CalendarEventType.financialPlan) {
                            markers.add(_buildDot(AppTheme.infoColor));
                          } else if (type == CalendarEventType.become) {
                            markers.add(_buildDot(AppTheme.successColor));
                          }
                        }
                      }
                      final showMarkers = markers.take(2).toList();
                      final hasMore = markers.length > 2;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: Align(
                              alignment: Alignment.center,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.secondary
                                            .withOpacity(0.25),
                                  shape: BoxShape.circle,
                                ),
                                width: 50,
                                height: 50,
                                alignment: Alignment.center,
                                child: Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    color: isToday
                                        ? Theme.of(
                                            context,
                                          ).colorScheme.onPrimary
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (markers.isNotEmpty)
                            Positioned(
                              bottom: 4,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: showMarkers,
                                ),
                              ),
                            ),
                          if (hasMore)
                            Positioned(
                              top: 6,
                              right: 8,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '+${markers.length - 2}',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                    todayBuilder: (context, date, focusedDay) {
                      // Use primary color for today
                      final events = _getEventsForDay(
                        date,
                        tasks,
                        habits,
                        journalEntries,
                        financeEntries,
                        financialPlans,
                        becomeReflections,
                      );
                      final List<Widget> markers = [];
                      final Set<CalendarEventType> addedTypes = {};
                      for (final type in [
                        CalendarEventType.task,
                        CalendarEventType.habit,
                        CalendarEventType.journal,
                        CalendarEventType.finance,
                        CalendarEventType.financialPlan,
                        CalendarEventType.become,
                      ]) {
                        if (events.any((e) => e.type == type) &&
                            !addedTypes.contains(type)) {
                          addedTypes.add(type);
                          if (type == CalendarEventType.journal) {
                            markers.add(
                              SizedBox(
                                width: 8,
                                height: 8,
                                child: _getEventIcon(
                                  CalendarEventType.journal,
                                  events
                                      .firstWhere(
                                        (e) =>
                                            e.type == CalendarEventType.journal,
                                      )
                                      .data,
                                ),
                              ),
                            );
                          } else if (type == CalendarEventType.task) {
                            markers.add(_buildDot(AppTheme.errorColor));
                          } else if (type == CalendarEventType.habit) {
                            markers.add(_buildDot(AppTheme.successColor));
                          } else if (type == CalendarEventType.finance) {
                            markers.add(_buildDot(AppTheme.warningColor));
                          } else if (type == CalendarEventType.financialPlan) {
                            markers.add(_buildDot(AppTheme.infoColor));
                          } else if (type == CalendarEventType.become) {
                            markers.add(_buildDot(AppTheme.successColor));
                          }
                        }
                      }
                      final showMarkers = markers.take(2).toList();
                      final hasMore = markers.length > 2;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: Align(
                              alignment: Alignment.center,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 2,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                width: 50,
                                height: 50,
                                alignment: Alignment.center,
                                child: Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (markers.isNotEmpty)
                            Positioned(
                              bottom: 4,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: showMarkers,
                                ),
                              ),
                            ),
                          if (hasMore)
                            Positioned(
                              top: 6,
                              right: 8,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '+${markers.length - 2}',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _buildLegend(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildLegend() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _legendPill(AppTheme.errorColor, 'Tasks'),
            _legendPill(AppTheme.successColor, 'Habits'),
            _legendPill(Theme.of(context).colorScheme.primary, 'Journal'),
            _legendPill(AppTheme.warningColor, 'Finance'),
            _legendPill(AppTheme.infoColor, 'Financial Plans'),
            _legendPill(AppTheme.successColor, 'Become Reflections'),
          ],
        ),
      ),
    );
  }

  Widget _legendPill(Color color, String label) {
    return Container(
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
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: color,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  List<CalendarEvent> _getEventsForDay(
    DateTime day,
    List<Task> tasks,
    List<Habit> habits,
    List<JournalEntry> journalEntries,
    List<FinanceEntry> financeEntries,
    List<FinancialPlan> financialPlans,
    List<BecomeReflection> becomeReflections,
  ) {
    final events = <CalendarEvent>[];
    // Tasks
    for (final task in tasks) {
      bool added = false;
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final dayDate = DateTime(day.year, day.month, day.day);
      if (dayDate.isBefore(
            DateTime(
              task.createdAt.year,
              task.createdAt.month,
              task.createdAt.day,
            ),
          ) ||
          dayDate.isAfter(todayDate)) {
        continue;
      }
      // Show on creation date
      if (task.createdAt.year == day.year &&
          task.createdAt.month == day.month &&
          task.createdAt.day == day.day) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.task,
            title: task.title,
            data: task,
            reason: 'created',
          ),
        );
        added = true;
      }
      // Show on due date
      if (task.dueDate != null &&
          task.dueDate!.year == day.year &&
          task.dueDate!.month == day.month &&
          task.dueDate!.day == day.day &&
          !added) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.task,
            title: task.title,
            data: task,
            reason: 'due',
          ),
        );
        added = true;
      }
      // Show on completed dates
      final isTaskCompleted = task.completedDates.any(
        (date) =>
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day,
      );
      if (isTaskCompleted && !added) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.task,
            title: task.title,
            data: task,
            reason: 'completed',
          ),
        );
        added = true;
      }
      // Show if recurring and pending on this day
      if (task.recurrenceRule != null && !task.isCompleted && !added) {
        if (!isTaskCompleted) {
          events.add(
            CalendarEvent(
              type: CalendarEventType.task,
              title: task.title,
              data: task,
              reason: 'recurring',
            ),
          );
        }
      }
    }
    // Habits
    for (final habit in habits) {
      bool added = false;
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final dayDate = DateTime(day.year, day.month, day.day);
      if (dayDate.isBefore(
            DateTime(
              habit.createdAt.year,
              habit.createdAt.month,
              habit.createdAt.day,
            ),
          ) ||
          dayDate.isAfter(todayDate)) {
        continue;
      }
      // Show on creation date
      if (habit.createdAt.year == day.year &&
          habit.createdAt.month == day.month &&
          habit.createdAt.day == day.day) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.habit,
            title: habit.title,
            data: habit,
            reason: 'created',
          ),
        );
        added = true;
      }
      // Show on completed dates
      final isHabitCompleted = habit.completedDates.any(
        (date) =>
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day,
      );
      if (isHabitCompleted && !added) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.habit,
            title: habit.title,
            data: habit,
            reason: 'completed',
          ),
        );
        added = true;
      }
      // Show on due date (if you have a dueDate field for habits, add logic here)
      // Show if recurring and pending on this day
      final isScheduled = habit.weekDays.contains(day.weekday);
      if (isScheduled && !isHabitCompleted && !added) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.habit,
            title: habit.title,
            data: habit,
            reason: 'recurring',
          ),
        );
      }
    }
    // Journal
    for (final entry in journalEntries) {
      if (entry.date.year == day.year &&
          entry.date.month == day.month &&
          entry.date.day == day.day) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.journal,
            title: entry.title,
            data: entry,
          ),
        );
      }
    }
    // Finance transactions
    for (final entry in financeEntries) {
      if (entry.date.year == day.year &&
          entry.date.month == day.month &&
          entry.date.day == day.day) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.finance,
            title: entry.title,
            data: entry,
          ),
        );
      }
    }
    // Financial plans (show on startDate, endDate, or reminders)
    for (final plan in financialPlans) {
      if ((plan.startDate.year == day.year &&
              plan.startDate.month == day.month &&
              plan.startDate.day == day.day) ||
          (plan.endDate.year == day.year &&
              plan.endDate.month == day.month &&
              plan.endDate.day == day.day) ||
          (plan.reminders.any((rem) {
            final remDate = DateTime.tryParse(rem);
            return remDate != null &&
                remDate.year == day.year &&
                remDate.month == day.month &&
                remDate.day == day.day;
          }))) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.financialPlan,
            title: plan.title,
            data: plan,
          ),
        );
      }
    }
    // Become reflections
    for (final reflection in becomeReflections) {
      if (reflection.date.year == day.year &&
          reflection.date.month == day.month &&
          reflection.date.day == day.day) {
        events.add(
          CalendarEvent(
            type: CalendarEventType.become,
            title: 'Become Reflection',
            data: reflection,
          ),
        );
      }
    }
    return events;
  }

  void _showDayDetails(
    BuildContext context,
    DateTime day,
    List<Task> tasks,
    List<Habit> habits,
    List<JournalEntry> journalEntries,
    List<FinanceEntry> financeEntries,
    List<FinancialPlan> financialPlans,
    List<BecomeReflection> becomeReflections,
  ) {
    final events = _getEventsForDay(
      day,
      tasks,
      habits,
      journalEntries,
      financeEntries,
      financialPlans,
      becomeReflections,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat('EEEE, MMMM dd, yyyy').format(day),
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (events.isEmpty)
                Center(
                  child: Text(
                    'No events for this day',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index] as CalendarEvent;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: event.type == CalendarEventType.journal
                              ? CircleAvatar(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.1),
                                  child: _getEventIcon(event.type, event.data),
                                )
                              : _getEventIcon(event.type, event.data),
                          title: Text(
                            event.title,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            _getEventSubtitle(
                              event.type,
                              event.data,
                              event.reason,
                            ),
                          ),
                          trailing:
                              event.type == CalendarEventType.task &&
                                  event.data?.priority != null
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getPriorityColor(
                                      event.data?.priority!,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    event.data?.priority ?? '',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getEventIcon(CalendarEventType type, [dynamic data]) {
    switch (type) {
      case CalendarEventType.task:
        return Icon(Icons.task, color: AppTheme.errorColor);
      case CalendarEventType.habit:
        return Icon(Icons.check_circle, color: AppTheme.successColor);
      case CalendarEventType.journal:
        return Text(
          data?.moodEmoji ?? '📓',
          style: const TextStyle(fontSize: 22),
        );
      case CalendarEventType.finance:
        return Icon(Icons.attach_money, color: AppTheme.warningColor);
      case CalendarEventType.financialPlan:
        return Icon(Icons.event_note, color: AppTheme.infoColor);
      case CalendarEventType.become:
        return Icon(Icons.lightbulb_outline, color: AppTheme.successColor);
      default:
        return Icon(Icons.event, color: Theme.of(context).colorScheme.surface);
    }
  }

  String _getEventSubtitle(
    CalendarEventType type,
    dynamic data, [
    String? reason,
  ]) {
    if (type == CalendarEventType.task || type == CalendarEventType.habit) {
      switch (reason) {
        case 'created':
          return 'Created';
        case 'due':
          return 'Due';
        case 'completed':
          return 'Completed';
        case 'recurring':
          return 'Recurring / Pending';
        default:
          return '';
      }
    }
    switch (type) {
      case CalendarEventType.journal:
        return 'Journal Entry';
      case CalendarEventType.finance:
        return 'Finance Transaction';
      case CalendarEventType.financialPlan:
        return 'Financial Plan';
      case CalendarEventType.become:
        return 'Become Reflection';
      default:
        return 'Event';
    }
  }

  Color _getPriorityColor(String? priority) {
    if (priority == null) return Theme.of(context).colorScheme.surface;
    switch (priority.toLowerCase()) {
      case 'high':
        return AppTheme.errorColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'low':
        return AppTheme.successColor;
      default:
        return Theme.of(context).colorScheme.surface;
    }
  }

  Widget _buildFormatButton(
    BuildContext context,
    CalendarFormat format,
    String label,
  ) {
    final isSelected = _calendarFormat == format;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: isSelected
              ? Theme.of(context).colorScheme.primary
              : Colors.transparent,
          foregroundColor: isSelected
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurface,
          side: BorderSide(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
          ),
        ),
        onPressed: () {
          setState(() {
            _calendarFormat = format;
          });
        },
        child: Text(label),
      ),
    );
  }

  DateTime _getPrevPeriod(DateTime focusedDay, CalendarFormat format) {
    if (format == CalendarFormat.month) {
      return DateTime(focusedDay.year, focusedDay.month - 1, 1);
    } else if (format == CalendarFormat.twoWeeks) {
      return focusedDay.subtract(const Duration(days: 14));
    } else {
      // week
      return focusedDay.subtract(const Duration(days: 7));
    }
  }

  DateTime _getNextPeriod(DateTime focusedDay, CalendarFormat format) {
    if (format == CalendarFormat.month) {
      return DateTime(focusedDay.year, focusedDay.month + 1, 1);
    } else if (format == CalendarFormat.twoWeeks) {
      return focusedDay.add(const Duration(days: 14));
    } else {
      // week
      return focusedDay.add(const Duration(days: 7));
    }
  }
}
