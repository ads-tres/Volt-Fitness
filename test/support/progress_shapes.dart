/// A goal as the API's ProgressGoalResource describes it.
Map<String, Object?> goalOf({Map<String, Object?> extra = const {}}) => {
  'id': 41,
  'member_id': 9,
  'measure': 'weight',
  'unit': 'kg',
  'start_value': 82,
  'target': 76,
  'latest_value': 79.1,
  'progress': 0.483,
  'by_on': '2027-02-20',
  'status': 'active',
  'set_by': {'id': 3, 'name': 'Dawit Tesfaye'},
  'set_at': '2026-10-25T09:00:00+03:00',
  'reached_at': null,
  'stopped_at': null,
  ...extra,
};

/// A day's measurements as the API's MeasurementResource describes them.
Map<String, Object?> measurementOf({int id = 303, Map<String, Object?> extra = const {}}) => {
  'id': id,
  'member_id': 9,
  'taken_on': '2026-12-19',
  'values': {'weight': 79.1, 'resting_heart_rate': 62},
  'bmi': 25.8,
  'note': null,
  'recorded_by': null,
  'created_at': '2026-12-19T09:00:00+03:00',
  ...extra,
};
