import 'local_date.dart';

/// A moment as the gym's clock shows it, such as a session at 18:00. The API
/// sends it with the gym's offset (`2026-12-03T18:00:00+03:00`); the app
/// shows that hour and minute whatever the phone's time zone, and sends
/// [iso] back unchanged.
final class GymTime implements Comparable<GymTime> {
  const GymTime({required this.date, required this.hour, required this.minute, required this.iso});

  /// Reads the date, hour and minute as written, ignoring the offset.
  factory GymTime.parse(String iso) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})').firstMatch(iso);
    if (match == null) throw FormatException('Not a date and time: $iso');
    return GymTime(
      date: LocalDate(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!)),
      hour: int.parse(match[4]!),
      minute: int.parse(match[5]!),
      iso: iso,
    );
  }

  final LocalDate date;
  final int hour;
  final int minute;

  /// As the API sent it, offset included.
  final String iso;

  /// The gym's wall-clock time as a local [DateTime], to format.
  DateTime get wallClock => DateTime(date.year, date.month, date.day, hour, minute);

  @override
  int compareTo(GymTime other) => wallClock.compareTo(other.wallClock);
}
