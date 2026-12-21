import '../../../core/network/json.dart';
import '../domain/classes.dart';

/// Reads the members-app contract's group class shapes. Unknown statuses
/// read as `unknown`, so the API can add some.
GroupClass groupClassFromJson(Map<String, dynamic> json) {
  final type = json.field<Map<String, dynamic>>('class_type');
  final mine = json.optional<Map<String, dynamic>>('my_booking');
  return GroupClass(
    id: '${json.field<Object>('id')}',
    name: type.field<String>('name'),
    description: _text(type.optional<String>('description')),
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
    trainer: _text(json.optional<String>('trainer')),
    startsAt: GymTime.parse(json.field<String>('starts_at')),
    minutes: json.field<int>('minutes'),
    room: _text(json.optional<String>('room')),
    capacity: json.optional<int>('capacity') ?? 0,
    cancelled: json.optional<bool>('cancelled') ?? false,
    placesLeft: json.optional<int>('places_left') ?? 0,
    waiting: json.optional<int>('waiting') ?? 0,
    myPlace: mine == null
        ? null
        : MyPlace(
            bookingId: '${mine.field<Object>('id')}',
            status: _status(mine.optional<String>('status')),
            bookedWith: _source(mine.optional<Map<String, dynamic>>('booked_with')),
          ),
    canBook: json.optional<bool>('can_book') ?? false,
    whyNot: _text(json.optional<String>('why_not')),
    booksWith: switch (json.optional<Map<String, dynamic>>('books_with')) {
      final source? => _source(source),
      null => null,
    },
  );
}

ClassBooking classBookingFromJson(Map<String, dynamic> json) => ClassBooking(
  id: '${json.field<Object>('id')}',
  status: _status(json.optional<String>('status')),
  bookedWith: _source(json.optional<Map<String, dynamic>>('booked_with')),
  canCancel: json.optional<bool>('can_cancel') ?? false,
  groupClass: switch (json.optional<Map<String, dynamic>>('class')) {
    final groupClass? => groupClassFromJson(groupClass),
    null => null,
  },
);

ClassBookingStatus _status(String? status) => switch (status) {
  'booked' => ClassBookingStatus.booked,
  'waiting' => ClassBookingStatus.waiting,
  'cancelled' => ClassBookingStatus.cancelled,
  'attended' => ClassBookingStatus.attended,
  'no_show' => ClassBookingStatus.noShow,
  _ => ClassBookingStatus.unknown,
};

/// `{"kind": "plan"}` or `{"kind": "class_pass", "class_pass": {"name"}}`.
ClassPlaceSource _source(Map<String, dynamic>? json) =>
    switch (json?.optional<Map<String, dynamic>>('class_pass')?.optional<String>('name')) {
      final name? when json?.optional<String>('kind') == 'class_pass' => ClassPlaceSource.pass(name),
      _ => const ClassPlaceSource.plan(),
    };

String? _text(String? text) => switch (text?.trim()) {
  final trimmed? when trimmed.isNotEmpty => trimmed,
  _ => null,
};
