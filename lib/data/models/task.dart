class Task {
  final int id;
  final String title;
  final String description;
  final DateTime? reminderAt;
  final bool isDone;
  final DateTime createdAt;

  const Task({
    required this.id,
    required this.title,
    this.description = '',
    this.reminderAt,
    this.isDone = false,
    required this.createdAt,
  });

  bool get hasDescription => description.trim().isNotEmpty;

  bool isOverdue(DateTime now) {
    final at = reminderAt;
    return !isDone && at != null && !at.isAfter(now);
  }

  bool needsReminder(DateTime now) {
    final at = reminderAt;
    return !isDone && at != null && at.isAfter(now);
  }

  Task copyWith({
    String? title,
    String? description,
    DateTime? reminderAt,
    bool clearReminder = false,
    bool? isDone,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
      isDone: isDone ?? this.isDone,
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Task &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      other.reminderAt == reminderAt &&
      other.isDone == isDone &&
      other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(id, title, description, reminderAt, isDone, createdAt);

  @override
  String toString() =>
      'Task(id: $id, title: $title, reminderAt: $reminderAt, isDone: $isDone)';
}
