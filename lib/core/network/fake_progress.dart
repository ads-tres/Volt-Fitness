import 'dart:math' show pow;

/// Something the demo gym refuses, on the field it is about.
final class FakeRefusal implements Exception {
  const FakeRefusal(this.field, this.message);

  final String field;
  final String message;
}

/// One member's measurements and goals in both apps' demos, with the rules
/// and shapes of the gym platform's ADR 0074.
final class FakeProgress {
  FakeProgress(this._now, {List<FakeMeasurement> measurements = const [], List<FakeGoal> goals = const []})
    : measurements = [...measurements],
      goals = [...goals];

  final DateTime Function() _now;
  final List<FakeMeasurement> measurements;
  final List<FakeGoal> goals;

  /// The measures, as the API's Measure enum: key, label, unit, least, most
  /// and decimals.
  static const _measures = [
    ('weight', 'Weight', 'kg', 20.0, 400.0, 1),
    ('height', 'Height', 'cm', 50.0, 250.0, 1),
    ('body_fat', 'Body fat', '%', 2.0, 75.0, 1),
    ('muscle_mass', 'Muscle mass', 'kg', 5.0, 200.0, 1),
    ('waist', 'Waist', 'cm', 30.0, 250.0, 1),
    ('chest', 'Chest', 'cm', 40.0, 250.0, 1),
    ('hips', 'Hips', 'cm', 40.0, 250.0, 1),
    ('arm', 'Arm', 'cm', 10.0, 100.0, 1),
    ('thigh', 'Thigh', 'cm', 20.0, 150.0, 1),
    ('resting_heart_rate', 'Resting heart rate', 'bpm', 25.0, 220.0, 0),
  ];

  DateTime get _today => DateTime(_now().year, _now().month, _now().day);

  /// Each measure's latest and first value, with the day of each.
  Map<String, ((DateTime, double), (DateTime, double))> get _latest {
    final result = <String, ((DateTime, double), (DateTime, double))>{};
    for (final measurement in [...measurements]..sort()) {
      for (final MapEntry(:key, :value) in measurement.values.entries) {
        final first = result[key]?.$2 ?? (measurement.takenOn, value);
        result[key] = ((measurement.takenOn, value), first);
      }
    }
    return result;
  }

  /// `GET progress`.
  Map<String, Object?> overview() {
    final latest = _latest;
    return {
      'measures': [
        for (final (key, label, unit, least, most, decimals) in _measures)
          {'key': key, 'label': label, 'unit': unit, 'least': least, 'most': most, 'decimals': decimals},
      ],
      'latest': {
        for (final MapEntry(:key, value: ((takenOn, value), (firstOn, firstValue))) in latest.entries)
          key: {
            'value': value,
            'taken_on': _iso(takenOn),
            'first_value': firstValue,
            'first_taken_on': _iso(firstOn),
            'change': _rounded(value - firstValue),
          },
      },
      'bmi': _bmi(latest['weight']?.$1.$2, latest['height']?.$1.$2),
      'goals': [
        for (final goal in goals)
          if (goal.isOpen) goalJson(goal),
      ],
    };
  }

  /// `GET measurements`: newest first, or, for one [measure], the days it
  /// was measured, oldest first.
  Map<String, Object?> list({String? measure}) {
    final days = [...measurements]..sort();
    final shown = measure == null ? days.reversed : days.where((day) => day.values.containsKey(measure));
    return {
      'data': [for (final day in shown) day.toJson()],
      'meta': {'current_page': 1, 'last_page': 1, 'total': shown.length},
    };
  }

  /// `GET goals`: open first, then the newest.
  Map<String, Object?> goalList() => {
    'data': [
      for (final goal in [...goals]..sort((a, b) => a.isOpen == b.isOpen ? b.id.compareTo(a.id) : (a.isOpen ? -1 : 1)))
        goalJson(goal),
    ],
  };

  Map<String, Object?> goalJson(FakeGoal goal) {
    final latest = _latest[goal.measure]?.$1.$2;
    return {
      'id': goal.id,
      'measure': goal.measure,
      'unit': _measures.firstWhere((measure) => measure.$1 == goal.measure).$3,
      'start_value': goal.start,
      'target': goal.target,
      'latest_value': latest,
      'progress': goal.reachedAt != null
          ? 1.0
          : latest == null
          ? 0.0
          : ((latest - goal.start) / (goal.target - goal.start)).clamp(0.0, 1.0),
      'by_on': goal.byOn == null ? null : _iso(goal.byOn!),
      'status': goal.reachedAt != null
          ? 'reached'
          : goal.stoppedAt != null
          ? 'stopped'
          : goal.byOn != null && goal.byOn!.isBefore(_today)
          ? 'missed'
          : 'active',
      'set_by': goal.setBy,
      'set_at': null,
      'reached_at': goal.reachedAt?.toUtc().toIso8601String(),
      'stopped_at': goal.stoppedAt?.toUtc().toIso8601String(),
    };
  }

  /// Records what [body] holds, by staff or, with no [by], the member. Every
  /// open goal it reaches is marked and handed to [onReached], with what the
  /// member is told. Throws a [FakeRefusal].
  FakeMeasurement record(
    Map<String, dynamic> body, {
    required int Function() nextId,
    Map<String, Object?>? by,
    void Function(FakeGoal goal, String message)? onReached,
  }) {
    final day = DateTime.tryParse('${body['taken_on']}');
    if (day == null) throw const FakeRefusal('taken_on', 'The taken on field must match the format Y-m-d.');
    if (day.isAfter(_today)) throw const FakeRefusal('taken_on', "A measurement can't be dated in the future.");
    final values = <String, double>{};
    for (final measure in _measures) {
      final (key, _, _, _, _, decimals) = measure;
      final value = body[key];
      if (value == null) continue;
      if (value is! num) throw FakeRefusal(key, 'The $key field must be a number.');
      _checkRange(measure, value, field: key);
      values[key] = double.parse(value.toStringAsFixed(decimals));
    }
    if (values.isEmpty) throw const FakeRefusal('measures', 'Enter at least one measurement.');
    final measurement = FakeMeasurement(nextId(), day, values, note: body['note'] as String?, recordedBy: by);
    measurements.add(measurement);
    for (final goal in goals.where((goal) => goal.isOpen)) {
      final value = values[goal.measure];
      if (value == null || !(goal.target < goal.start ? value <= goal.target : value >= goal.target)) continue;
      goal.reachedAt = _now();
      final (_, label, unit, _, _, decimals) = _measures.firstWhere((measure) => measure.$1 == goal.measure);
      onReached?.call(
        goal,
        'You reached your ${label.toLowerCase()} goal of ${goal.target.toStringAsFixed(decimals)} $unit. Well done!',
      );
    }
    return measurement;
  }

  /// Sets the goal [body] describes, from the measure's latest value.
  /// Throws a [FakeRefusal].
  FakeGoal setGoal(Map<String, dynamic> body, {required int Function() nextId, Map<String, Object?>? by}) {
    final measure = _measures.where((measure) => measure.$1 == body['measure']).firstOrNull;
    if (measure == null) throw const FakeRefusal('measure', 'The selected measure is invalid.');
    final (key, label, _, _, _, decimals) = measure;
    final latest = _latest[key]?.$1.$2;
    if (latest == null) {
      throw FakeRefusal('measure', "Record the member's ${label.toLowerCase()} first, to set a goal from it.");
    }
    final target = body['target'];
    if (target is! num) throw const FakeRefusal('target', 'The target field must be a number.');
    _checkRange(measure, target, field: 'target');
    if (double.parse(target.toStringAsFixed(decimals)) == latest) {
      throw const FakeRefusal('target', 'The target is where the member is now. Choose another.');
    }
    final byOn = body['by_on'] == null ? null : DateTime.tryParse('${body['by_on']}');
    if (byOn != null && byOn.isBefore(_today)) {
      throw const FakeRefusal('by_on', "The goal's day can't be before today.");
    }
    if (goals.any((goal) => goal.isOpen && goal.measure == key)) {
      throw FakeRefusal('measure', 'There is already a goal for ${label.toLowerCase()}. Stop it first.');
    }
    final goal = FakeGoal(nextId(), key, latest, target.toDouble(), byOn: byOn, setBy: by);
    goals.add(goal);
    return goal;
  }

  /// Stops an open goal. Throws a [FakeRefusal].
  void stop(FakeGoal goal) {
    if (!goal.isOpen) throw const FakeRefusal('goal', 'This goal is already reached or stopped.');
    goal.stoppedAt = _now();
  }

  static void _checkRange((String, String, String, double, double, int) measure, num value, {required String field}) {
    final (_, label, unit, least, most, _) = measure;
    if (value >= least && value <= most) return;
    throw FakeRefusal(field, '$label must be from ${least.toStringAsFixed(0)} to ${most.toStringAsFixed(0)} $unit.');
  }
}

/// A day's measurements in the demos, by staff or, with no [recordedBy],
/// the member.
final class FakeMeasurement implements Comparable<FakeMeasurement> {
  const FakeMeasurement(this.id, this.takenOn, this.values, {this.note, this.recordedBy});

  final int id;
  final DateTime takenOn;
  final Map<String, double> values;
  final String? note;

  /// `id` and `name` of the staff member.
  final Map<String, Object?>? recordedBy;

  /// Oldest first, by day then by id.
  @override
  int compareTo(FakeMeasurement other) {
    final byDay = takenOn.compareTo(other.takenOn);
    return byDay != 0 ? byDay : id.compareTo(other.id);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'taken_on': _iso(takenOn),
    'values': values,
    'bmi': _bmi(values['weight'], values['height']),
    'note': note,
    'recorded_by': recordedBy,
    'created_at': takenOn.toUtc().toIso8601String(),
  };
}

/// A goal in the demos: from [start] to [target], set by staff or not.
final class FakeGoal {
  FakeGoal(this.id, this.measure, this.start, this.target, {this.byOn, this.setBy, this.reachedAt});

  final int id;
  final String measure;
  final double start;
  final double target;
  final DateTime? byOn;
  final Map<String, Object?>? setBy;
  DateTime? reachedAt;
  DateTime? stoppedAt;

  /// Also when its day passed: it can still be reached.
  bool get isOpen => reachedAt == null && stoppedAt == null;
}

String _iso(DateTime day) => day.toIso8601String().substring(0, 10);

double _rounded(num value) => double.parse(value.toStringAsFixed(1));

double? _bmi(double? weight, double? height) =>
    weight == null || height == null ? null : _rounded(weight / pow(height / 100, 2));
