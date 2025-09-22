import 'package:hive/hive.dart';

part 'financial_plan.g.dart';

@HiveType(typeId: 4)
class FinancialPlan extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String description;
  @HiveField(3)
  final double targetAmount;
  @HiveField(4)
  final double currentAmount;
  @HiveField(5)
  final DateTime startDate;
  @HiveField(6)
  final DateTime endDate;
  @HiveField(7)
  final DateTime createdAt;
  @HiveField(8)
  final String group; // Needs, Wants, Savings
  @HiveField(9)
  final String planType; // e.g., Saving, Investing, Debt Payoff, Goal
  @HiveField(10)
  final String category; // e.g., Vacation, Car, Emergency Fund
  @HiveField(11)
  final List<double> milestones; // e.g., [0.25, 0.5, 0.75]
  @HiveField(12)
  final double recurringContribution; // e.g., 1000.0
  @HiveField(13)
  final String contributionFrequency; // e.g., Monthly, Weekly
  @HiveField(14)
  final String notes;
  @HiveField(15)
  final List<PlanContribution> contributions; // history
  @HiveField(16)
  final List<String> reminders; // e.g., ['2024-07-01', ...]
  @HiveField(17)
  final List<String> activityLog; // e.g., ['Added ₹1000 on 2024-06-01']
  @HiveField(18)
  final List<String> linkedTransactionIds; // IDs of linked FinanceEntry
  @HiveField(19)
  final String userId;

  FinancialPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.targetAmount,
    required this.currentAmount,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
    required this.group,
    this.planType = '',
    this.category = '',
    this.milestones = const [0.25, 0.5, 0.75],
    this.recurringContribution = 0.0,
    this.contributionFrequency = '',
    this.notes = '',
    this.contributions = const [],
    this.reminders = const [],
    this.activityLog = const [],
    this.linkedTransactionIds = const [],
    this.userId = '',
  });

  FinancialPlan copyWith({
    String? id,
    String? title,
    String? description,
    double? targetAmount,
    double? currentAmount,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    String? group,
    String? planType,
    String? category,
    List<double>? milestones,
    double? recurringContribution,
    String? contributionFrequency,
    String? notes,
    List<PlanContribution>? contributions,
    List<String>? reminders,
    List<String>? activityLog,
    List<String>? linkedTransactionIds,
    String? userId,
  }) {
    return FinancialPlan(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      group: group ?? this.group,
      planType: planType ?? this.planType,
      category: category ?? this.category,
      milestones: milestones ?? this.milestones,
      recurringContribution:
          recurringContribution ?? this.recurringContribution,
      contributionFrequency:
          contributionFrequency ?? this.contributionFrequency,
      notes: notes ?? this.notes,
      contributions: contributions ?? this.contributions,
      reminders: reminders ?? this.reminders,
      activityLog: activityLog ?? this.activityLog,
      linkedTransactionIds: linkedTransactionIds ?? this.linkedTransactionIds,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'group': group,
      'plan_type': planType,
      'category': category,
      'milestones': milestones,
      'recurring_contribution': recurringContribution,
      'contribution_frequency': contributionFrequency,
      'notes': notes,
      'reminders': reminders,
      'activity_log': activityLog,
      'linked_transaction_ids': linkedTransactionIds,
      'user_id': userId,
    };
  }

  factory FinancialPlan.fromJson(Map<String, dynamic> json) {
    return FinancialPlan(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      targetAmount: (json['target_amount'] ?? 0).toDouble(),
      currentAmount: (json['current_amount'] ?? 0).toDouble(),
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      createdAt: DateTime.parse(json['created_at'] ?? json['createdAt']),
      group: json['group'],
      planType: json['plan_type'] ?? '',
      category: json['category'] ?? '',
      milestones: (json['milestones'] ?? [])
          .map<double>((e) => e is double ? e : double.parse(e.toString()))
          .toList(),
      recurringContribution: (json['recurring_contribution'] ?? 0).toDouble(),
      contributionFrequency: json['contribution_frequency'] ?? '',
      notes: json['notes'] ?? '',
      contributions: const [], // Not syncing contributions for now
      reminders: (json['reminders'] ?? []).cast<String>(),
      activityLog: (json['activity_log'] ?? []).cast<String>(),
      linkedTransactionIds: (json['linked_transaction_ids'] ?? [])
          .cast<String>(),
      userId: json['user_id'] ?? '',
    );
  }
}

@HiveType(typeId: 5)
class PlanContribution extends HiveObject {
  @HiveField(0)
  final double amount;
  @HiveField(1)
  final DateTime date;
  @HiveField(2)
  final String note;

  PlanContribution({required this.amount, required this.date, this.note = ''});
}
