import 'package:intl/intl.dart';

String formatReminder(DateTime at, DateTime now) {
  final time = DateFormat.jm().format(at).replaceAll(' ', ' ');
  final day = DateTime(at.year, at.month, at.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = day.difference(today).inDays;

  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Tomorrow, $time';
  if (diff == -1) return 'Yesterday, $time';

  final date = at.year == now.year
      ? DateFormat('EEE, d MMM').format(at)
      : DateFormat('d MMM y').format(at);
  return '$date, $time';
}
