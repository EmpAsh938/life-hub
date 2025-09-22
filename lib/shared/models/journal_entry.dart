import 'package:hive/hive.dart';

part 'journal_entry.g.dart';

@HiveType(typeId: 2)
class JournalEntry extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String content;

  @HiveField(3)
  String moodEmoji;

  @HiveField(4)
  DateTime date;

  @HiveField(5)
  List<String> tags;

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  DateTime updatedAt;

  @HiveField(8)
  String userId;

  @HiveField(9)
  String? imageUrl;

  JournalEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.moodEmoji,
    required this.date,
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
    this.imageUrl,
  });

  JournalEntry copyWith({
    String? id,
    String? title,
    String? content,
    String? moodEmoji,
    DateTime? date,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    String? imageUrl,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      moodEmoji: moodEmoji ?? this.moodEmoji,
      date: date ?? this.date,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'mood_emoji': moodEmoji,
      'date': date.toIso8601String(),
      'tags': tags,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'user_id': userId,
      'image_url': imageUrl,
    };
  }

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      moodEmoji: json['mood_emoji'],
      date: DateTime.parse(json['date']),
      tags: List<String>.from(json['tags']),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      userId: json['user_id'] ?? '',
      imageUrl: json['image_url'],
    );
  }
}
