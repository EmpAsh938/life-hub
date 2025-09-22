import 'package:hive/hive.dart';

part 'habit.g.dart';

@HiveType(typeId: 10)
enum HabitType {
  @HiveField(0)
  yesNo,
  @HiveField(1)
  measurable,
}

@HiveType(typeId: 1)
class Habit extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  List<DateTime> completedDates;

  @HiveField(3)
  int streak;

  @HiveField(4)
  DateTime createdAt;

  @HiveField(5)
  DateTime updatedAt;

  @HiveField(6)
  String userId;

  @HiveField(7)
  HabitType type;

  @HiveField(8)
  double? goalValue;

  @HiveField(9)
  String? goalUnit;

  @HiveField(10)
  List<int> weekDays; // 1 for Monday, 7 for Sunday

  @HiveField(11)
  bool isArchived;

  @HiveField(12)
  List<String> reminderTimes; // List of times in HH:mm format

  Habit({
    required this.id,
    required this.title,
    this.completedDates = const [],
    this.streak = 1,
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
    this.type = HabitType.yesNo,
    this.goalValue,
    this.goalUnit,
    this.weekDays = const [1, 2, 3, 4, 5, 6, 7],
    this.isArchived = false,
    this.reminderTimes = const [],
  });

  bool isCompletedToday() {
    final today = DateTime.now();
    return completedDates.any(
      (date) =>
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day,
    );
  }

  void toggleToday() {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (isCompletedToday()) {
      completedDates.removeWhere(
        (date) =>
            date.year == today.year &&
            date.month == today.month &&
            date.day == today.day,
      );
    } else {
      completedDates.add(todayDate);
    }

    updateStreak();
    updatedAt = DateTime.now();
  }

  void updateStreak() {
    if (completedDates.isEmpty) {
      streak = 0;
      return;
    }
    // Sort completedDates descending
    final completedList =
        completedDates.map((d) => DateTime(d.year, d.month, d.day)).toList()
          ..sort((a, b) => b.compareTo(a));
    final completedSet = completedList.toSet();
    final latestCompleted = completedList.first;
    final earliestCompleted = completedList.last;
    int currentStreak = 0;
    DateTime day = latestCompleted;
    while (true) {
      final isScheduled = weekDays.contains(day.weekday);
      final dateOnly = DateTime(day.year, day.month, day.day);
      final isCompleted = completedSet.contains(dateOnly);
      if (isScheduled) {
        if (isCompleted) {
          currentStreak++;
        } else {
          break;
        }
      }
      day = day.subtract(const Duration(days: 1));
      if (day.isBefore(earliestCompleted)) {
        break;
      }
    }
    streak = currentStreak;
  }

  Habit copyWith({
    String? id,
    String? title,
    List<DateTime>? completedDates,
    int? streak,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    HabitType? type,
    double? goalValue,
    String? goalUnit,
    List<int>? weekDays,
    bool? isArchived,
    List<String>? reminderTimes,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      completedDates: completedDates ?? this.completedDates,
      streak: streak ?? this.streak,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      goalValue: goalValue ?? this.goalValue,
      goalUnit: goalUnit ?? this.goalUnit,
      weekDays: weekDays ?? this.weekDays,
      isArchived: isArchived ?? this.isArchived,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'completed_dates': completedDates
          .map((date) => date.toIso8601String())
          .toList(),
      'streak': streak,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'user_id': userId,
      'type': type.toString(),
      'goal_value': goalValue,
      'goal_unit': goalUnit,
      'week_days': weekDays,
      'is_archived': isArchived,
      'reminder_times': reminderTimes,
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    final completedDatesRaw =
        json['completedDates'] ?? json['completed_dates'] ?? [];
    return Habit(
      id: json['id'],
      title: json['title'],
      completedDates: (completedDatesRaw as List)
          .where((date) => date != null)
          .map((date) => DateTime.parse(date))
          .toList(),
      streak: json['streak'],
      createdAt: DateTime.parse(json['createdAt'] ?? json['created_at']),
      updatedAt: DateTime.parse(json['updatedAt'] ?? json['updated_at']),
      userId: json['user_id'] ?? '',
      type: (json['type'] as String?) == 'HabitType.measurable'
          ? HabitType.measurable
          : HabitType.yesNo,
      goalValue: (json['goal_value'] as num?)?.toDouble(),
      goalUnit: json['goal_unit'],
      weekDays: List<int>.from(json['week_days'] ?? [1, 2, 3, 4, 5, 6, 7]),
      isArchived: json['is_archived'] ?? false,
      reminderTimes:
          (json['reminder_times'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
