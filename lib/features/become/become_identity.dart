// BecomeIdentity model
import 'package:hive/hive.dart';

part 'become_identity.g.dart';

@HiveType(typeId: 20)
class BecomeIdentity extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  String title;
  @HiveField(2)
  String? category;
  @HiveField(3)
  String? emoji;
  @HiveField(4)
  DateTime createdAt;

  BecomeIdentity({
    required this.id,
    required this.title,
    this.category,
    this.emoji,
    required this.createdAt,
  });

  factory BecomeIdentity.fromJson(Map<String, dynamic> json) => BecomeIdentity(
    id: json['id'] as String,
    title: json['title'] as String,
    category: json['category'] as String?,
    emoji: json['emoji'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  Map<String, dynamic> toJson({String? userId}) => {
    'id': id,
    'title': title,
    'category': category,
    'emoji': emoji,
    'created_at': createdAt.toIso8601String(),
    if (userId != null) 'user_id': userId,
  };
}

// BecomeReflection model
@HiveType(typeId: 21)
class BecomeReflection extends HiveObject {
  @HiveField(0)
  String id;
  @HiveField(1)
  String identityId;
  @HiveField(2)
  DateTime date;
  @HiveField(3)
  int score; // 2 = Yes, 1 = Kinda, 0 = No
  @HiveField(4)
  String? note;

  BecomeReflection({
    required this.id,
    required this.identityId,
    required this.date,
    required this.score,
    this.note,
  });

  factory BecomeReflection.fromJson(Map<String, dynamic> json) =>
      BecomeReflection(
        id: json['id'] as String,
        identityId: json['identity_id'] as String,
        date: DateTime.parse(json['date'] as String),
        score: json['score'] as int,
        note: json['note'] as String?,
      );

  Map<String, dynamic> toJson({String? userId}) => {
    'id': id,
    'identity_id': identityId,
    'date': date.toIso8601String(),
    'score': score,
    'note': note,
    if (userId != null) 'user_id': userId,
  };
}
