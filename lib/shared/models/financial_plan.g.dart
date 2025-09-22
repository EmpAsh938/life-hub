// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'financial_plan.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FinancialPlanAdapter extends TypeAdapter<FinancialPlan> {
  @override
  final int typeId = 4;

  @override
  FinancialPlan read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FinancialPlan(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String,
      targetAmount: fields[3] as double,
      currentAmount: fields[4] as double,
      startDate: fields[5] as DateTime,
      endDate: fields[6] as DateTime,
      createdAt: fields[7] as DateTime,
      group: fields[8] as String,
      planType: fields[9] as String,
      category: fields[10] as String,
      milestones: (fields[11] as List).cast<double>(),
      recurringContribution: fields[12] as double,
      contributionFrequency: fields[13] as String,
      notes: fields[14] as String,
      contributions: (fields[15] as List).cast<PlanContribution>(),
      reminders: (fields[16] as List).cast<String>(),
      activityLog: (fields[17] as List).cast<String>(),
      linkedTransactionIds: (fields[18] as List).cast<String>(),
      userId: fields[19] as String,
    );
  }

  @override
  void write(BinaryWriter writer, FinancialPlan obj) {
    writer
      ..writeByte(20)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.targetAmount)
      ..writeByte(4)
      ..write(obj.currentAmount)
      ..writeByte(5)
      ..write(obj.startDate)
      ..writeByte(6)
      ..write(obj.endDate)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.group)
      ..writeByte(9)
      ..write(obj.planType)
      ..writeByte(10)
      ..write(obj.category)
      ..writeByte(11)
      ..write(obj.milestones)
      ..writeByte(12)
      ..write(obj.recurringContribution)
      ..writeByte(13)
      ..write(obj.contributionFrequency)
      ..writeByte(14)
      ..write(obj.notes)
      ..writeByte(15)
      ..write(obj.contributions)
      ..writeByte(16)
      ..write(obj.reminders)
      ..writeByte(17)
      ..write(obj.activityLog)
      ..writeByte(18)
      ..write(obj.linkedTransactionIds)
      ..writeByte(19)
      ..write(obj.userId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinancialPlanAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlanContributionAdapter extends TypeAdapter<PlanContribution> {
  @override
  final int typeId = 5;

  @override
  PlanContribution read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlanContribution(
      amount: fields[0] as double,
      date: fields[1] as DateTime,
      note: fields[2] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PlanContribution obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.amount)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.note);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanContributionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
