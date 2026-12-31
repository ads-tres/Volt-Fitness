import '../network/json.dart';
import '../time/local_date.dart';
import 'progress.dart';

/// Reads the API's progress shapes (the gym platform's ADR 0074), the same
/// for the member and for staff. Numbers may come as whole or decimal;
/// unknown statuses read as `unknown`.
ProgressOverview progressFromJson(Map<String, dynamic> json) => ProgressOverview(
  measures: [
    for (final measure in json.objects('measures'))
      Measure(
        key: measure.field<String>('key'),
        label: measure.field<String>('label'),
        unit: measure.optional<String>('unit') ?? '',
        least: _number(measure['least']) ?? 0,
        most: _number(measure['most']) ?? double.infinity,
        decimals: measure.optional<int>('decimals') ?? 1,
      ),
  ],
  latest: {
    for (final MapEntry(:key, :value) in (json.optional<Map<String, dynamic>>('latest') ?? const {}).entries)
      if (value is Map<String, dynamic>)
        key: LatestValue(
          value: _number(value['value'])!,
          takenOn: LocalDate.parse(value.field<String>('taken_on')),
          firstValue: _number(value['first_value']) ?? _number(value['value'])!,
          firstTakenOn: LocalDate.parse(value.optional<String>('first_taken_on') ?? value.field<String>('taken_on')),
          change: _number(value['change']) ?? 0,
        ),
  },
  bmi: _number(json['bmi']),
  goals: [for (final goal in json.objects('goals')) goalFromJson(goal)],
  canRecord: json.optional<bool>('can_record') ?? true,
);

Goal goalFromJson(Map<String, dynamic> json) => Goal(
  id: '${json.field<Object>('id')}',
  measure: json.field<String>('measure'),
  unit: json.optional<String>('unit') ?? '',
  startValue: _number(json['start_value'])!,
  target: _number(json['target'])!,
  latestValue: _number(json['latest_value']),
  progress: (_number(json['progress']) ?? 0).clamp(0, 1).toDouble(),
  byOn: _date(json.optional<String>('by_on')),
  status: switch (json.optional<String>('status')) {
    'active' => GoalStatus.active,
    'reached' => GoalStatus.reached,
    'missed' => GoalStatus.missed,
    'stopped' => GoalStatus.stopped,
    _ => GoalStatus.unknown,
  },
  setBy: json.optional<Map<String, dynamic>>('set_by')?.optional<String>('name'),
);

Measurement measurementFromJson(Map<String, dynamic> json) => Measurement(
  id: '${json.field<Object>('id')}',
  takenOn: LocalDate.parse(json.field<String>('taken_on')),
  values: {
    for (final MapEntry(:key, :value) in (json.optional<Map<String, dynamic>>('values') ?? const {}).entries)
      key: ?_number(value),
  },
  bmi: _number(json['bmi']),
  note: switch (json.optional<String>('note')?.trim()) {
    final note? when note.isNotEmpty => note,
    _ => null,
  },
  recordedBy: switch (json.optional<Map<String, dynamic>>('recorded_by')) {
    final staff? => staff.optional<String>('name') ?? '',
    null => null,
  },
  recordedById: json.optional<Map<String, dynamic>>('recorded_by')?.optional<int>('id'),
);

double? _number(Object? value) => switch (value) {
  final num number => number.toDouble(),
  final String text => double.tryParse(text),
  _ => null,
};

LocalDate? _date(String? text) => text == null ? null : LocalDate.parse(text);
