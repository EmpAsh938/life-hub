import 'package:hive/hive.dart';

part 'task.g.dart';

@HiveType(typeId: 6)
class SubTask extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  bool isCompleted;

  SubTask({required this.title, this.isCompleted = false});
}

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String description;

  @HiveField(3)
  DateTime? dueDate;

  @HiveField(4)
  String priority;

  @HiveField(5)
  bool isCompleted;

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  DateTime updatedAt;

  @HiveField(8)
  String userId;

  @HiveField(9)
  List<SubTask> subTasks;

  @HiveField(10)
  List<String> tags;

  @HiveField(11)
  String? recurrenceRule; // e.g., 'DAILY', 'WEEKLY:MON,WED', 'MONTHLY:15'

  @HiveField(12)
  List<DateTime> completedDates;

  @HiveField(13)
  List<String> reminderTimes; // List of times in HH:mm format

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.dueDate,
    required this.priority,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
    this.subTasks = const [],
    this.tags = const [],
    this.recurrenceRule,
    this.completedDates = const [],
    this.reminderTimes = const [],
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    List<SubTask>? subTasks,
    List<String>? tags,
    String? recurrenceRule,
    List<DateTime>? completedDates,
    List<String>? reminderTimes,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      subTasks: subTasks ?? this.subTasks,
      tags: tags ?? this.tags,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      completedDates: completedDates ?? this.completedDates,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate?.toIso8601String(),
      'priority': priority,
      'is_completed': isCompleted,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'user_id': userId,
      'sub_tasks': subTasks
          .map((st) => {'title': st.title, 'is_completed': st.isCompleted})
          .toList(),
      'tags': tags,
      'recurrence_rule': recurrenceRule,
      'completed_dates': completedDates
          .map((d) => d.toIso8601String())
          .toList(),
      'reminder_times': reminderTimes,
    };
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    final completedDatesRaw =
        json['completedDates'] ?? json['completed_dates'] ?? [];
    return Task(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      dueDate: json['due_date'] != null
          ? DateTime.parse(json['due_date'])
          : null,
      priority: json['priority'],
      isCompleted: json['is_completed'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      userId: json['user_id'] ?? '',
      subTasks:
          (json['sub_tasks'] as List<dynamic>?)
              ?.map(
                (st) => SubTask(
                  title: st['title'],
                  isCompleted: st['is_completed'],
                ),
              )
              .toList() ??
          [],
      tags: List<String>.from(json['tags'] ?? []),
      recurrenceRule: json['recurrence_rule'],
      completedDates: (completedDatesRaw as List)
          .where((date) => date != null)
          .map((date) => DateTime.parse(date))
          .toList(),
      reminderTimes:
          (json['reminder_times'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
