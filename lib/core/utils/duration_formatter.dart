/// Formatting utilities for durations and dates without external dependencies.
class DurationFormatter {
  DurationFormatter._();

  /// Formats [duration] as `HH:MM:SS` with zero-padded components.
  static String clock(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60);
    final seconds = safe.inSeconds.remainder(60);
    return '${_two(hours)}:${_two(minutes)}:${_two(seconds)}';
  }

  /// Formats [duration] concisely for summaries, e.g. `2h 15m`, `45m`, or `30s`.
  static String compact(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60);
    final seconds = safe.inSeconds.remainder(60);

    if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h';
    if (minutes > 0) return '${minutes}m';
    return '${seconds}s';
  }

  static String timeOfDay(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour24 = local.hour;
    final minute = _two(local.minute);
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:$minute $period';
  }

  static String shortWeekday(DateTime dateTime) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[dateTime.weekday - 1];
  }

  static String fullWeekdayAndDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[local.weekday - 1]}, ${local.day} ${months[local.month - 1]} ${local.year}';
  }

  static String dayLabel(DateTime date, DateTime now) {
    final localDate = DateTime(date.year, date.month, date.day);
    final localToday = DateTime(now.year, now.month, now.day);
    final diff = localToday.difference(localDate).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[localDate.month - 1]} ${localDate.day}';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
