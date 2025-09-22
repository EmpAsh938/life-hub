import 'package:flutter/material.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/models/habit.dart';
import 'package:lifehub/shared/providers/habit_provider.dart';

class HabitStatsScreen extends ConsumerStatefulWidget {
  const HabitStatsScreen({super.key});

  @override
  ConsumerState<HabitStatsScreen> createState() => _HabitStatsScreenState();
}

class _HabitStatsScreenState extends ConsumerState<HabitStatsScreen> {
  Habit? _selectedHabit;

  @override
  Widget build(BuildContext context) {
    final habits = ref
        .watch(habitProvider)
        .where((h) => !h.isArchived)
        .toList();
    _selectedHabit ??= habits.isNotEmpty ? habits.first : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Habit Statistics')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (habits.isNotEmpty)
              DropdownButton<Habit>(
                value: _selectedHabit,
                isExpanded: true,
                items: habits
                    .map(
                      (habit) => DropdownMenuItem(
                        value: habit,
                        child: Text(habit.title),
                      ),
                    )
                    .toList(),
                onChanged: (habit) {
                  setState(() {
                    _selectedHabit = habit;
                  });
                },
              ),
            const SizedBox(height: 16),
            if (_selectedHabit != null) _buildHeatMap(context, _selectedHabit!),
            if (_selectedHabit == null)
              const Center(child: Text('No habits to show.')),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatMap(BuildContext context, Habit habit) {
    final datasets = <DateTime, int>{};
    for (final date in habit.completedDates) {
      datasets[DateTime(date.year, date.month, date.day)] = 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(habit.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        HeatMapCalendar(
          datasets: datasets,
          colorMode: ColorMode.color,
          colorsets: const {1: Colors.green},
          onClick: (date) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Completed on $date')));
          },
        ),
      ],
    );
  }
}
