import 'package:hive/hive.dart';
import 'package:todo/data/models/task.dart';

class TaskAdapter extends TypeAdapter<Task> {
  static const typeIdValue = 1;

  @override
  final int typeId = typeIdValue;

  @override
  Task read(BinaryReader reader) {
    final count = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < count; i++) reader.readByte(): reader.read(),
    };

    final reminderMs = fields[3] as int?;
    final createdMs = fields[5] as int?;

    return Task(
      id: fields[0] as int,
      title: fields[1] as String? ?? '',
      description: fields[2] as String? ?? '',
      reminderAt: reminderMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(reminderMs),
      isDone: fields[4] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs ?? 0),
    );
  }

  @override
  void write(BinaryWriter writer, Task obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.reminderAt?.millisecondsSinceEpoch)
      ..writeByte(4)
      ..write(obj.isDone)
      ..writeByte(5)
      ..write(obj.createdAt.millisecondsSinceEpoch);
  }
}
