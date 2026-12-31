import '../time/local_date.dart';

/// Something the gym can measure (the gym platform's ADR 0074), such as
/// weight in kg, with the limits the API accepts.
final class Measure {
  const Measure({
    required this.key,
    required this.label,
    required this.unit,
    required this.least,
    required this.most,
    this.decimals = 1,
  });

  /// `weight`, `waist`, `resting_heart_rate` and the like.
  final String key;

  /// In the app's language, from the API.
  final String label;
  final String unit;
  final double least;
  final double most;
  final int decimals;

  /// "79.1 kg", "62 bpm", "24.5%".
  String format(double value) => unit == '%' ? '${number(value)}%' : '${number(value)} $unit';

  /// "79.1", "62", and "76" rather than "76.0".
  String number(double value) {
    final text = value.toStringAsFixed(decimals);
    return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
  }

  /// "+1.5 kg", "−2.0 cm"; "±0" sign for no change.
  String change(double change) => switch (change) {
    > 0 => '+${format(change)}',
    < 0 => '−${format(-change)}',
    _ => format(0),
  };
}

/// The latest value of a measure, and how far it moved since the first.
final class LatestValue {
  const LatestValue({
    required this.value,
    required this.takenOn,
    required this.firstValue,
    required this.firstTakenOn,
    required this.change,
  });

  final double value;
  final LocalDate takenOn;
  final double firstValue;
  final LocalDate firstTakenOn;
  final double change;
}

enum GoalStatus { active, reached, missed, stopped, unknown }

/// A target for a measure, by a day or not, set by the member or by staff.
final class Goal {
  const Goal({
    required this.id,
    required this.measure,
    required this.unit,
    required this.startValue,
    required this.target,
    required this.progress,
    required this.status,
    this.latestValue,
    this.byOn,
    this.setBy,
  });

  final String id;

  /// The measure's key.
  final String measure;
  final String unit;
  final double startValue;
  final double target;
  final double? latestValue;

  /// From 0 to 1.
  final double progress;
  final LocalDate? byOn;
  final GoalStatus status;

  /// The staff member who set it; null when the member did.
  final String? setBy;

  /// Neither reached nor stopped. One whose day passed still is: a later
  /// measurement can reach it, and there is no new goal for its measure
  /// until it is stopped.
  bool get isOpen => status == GoalStatus.active || status == GoalStatus.missed;
}

/// Where the member stands: the measures there are, the latest of each
/// measured, the BMI and the open goals.
final class ProgressOverview {
  const ProgressOverview({
    required this.measures,
    required this.latest,
    this.bmi,
    this.goals = const [],
    this.canRecord = true,
  });

  final List<Measure> measures;

  /// Keyed by measure; only those measured.
  final Map<String, LatestValue> latest;
  final double? bmi;
  final List<Goal> goals;

  /// False at a gym that no longer has progress (ADR 0081): what is there is
  /// shown, and nothing is recorded or set as a goal.
  final bool canRecord;

  Measure? measure(String key) => measures.where((measure) => measure.key == key).firstOrNull;

  /// The measures measured, in the API's order.
  List<Measure> get measured => [
    for (final measure in measures)
      if (latest.containsKey(measure.key)) measure,
  ];
}

/// A day's measurements, by the member or by staff at the gym.
final class Measurement {
  const Measurement({
    required this.id,
    required this.takenOn,
    required this.values,
    this.bmi,
    this.note,
    this.recordedBy,
    this.recordedById,
  });

  final String id;
  final LocalDate takenOn;

  /// Keyed by measure; only those measured.
  final Map<String, double> values;
  final double? bmi;
  final String? note;

  /// The staff member who recorded it, and their staff id; null when the
  /// member did.
  final String? recordedBy;
  final int? recordedById;

  bool get isByMember => recordedBy == null;
}
