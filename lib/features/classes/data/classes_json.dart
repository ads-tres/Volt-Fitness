import '../../../core/fees/missed_fees.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/network/json.dart';
import '../../../core/time/local_date.dart';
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
    cancelUntil: switch (json.optional<String>('cancel_until')) {
      final until? => GymTime.parse(until),
      null => null,
    },
    fees: missedFeesFromJson(json),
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
  fees: missedFeesFromJson(json),
  cancelFeeNow: feeFromJson(json, 'cancel_fee_now'),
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

ClassPass classPassFromJson(Map<String, dynamic> json) => ClassPass(
  id: '${json.field<Object>('id')}',
  name: json.field<String>('name'),
  status: switch (json.optional<String>('status')) {
    'active' => ClassPassStatus.active,
    'used_up' => ClassPassStatus.usedUp,
    'expired' => ClassPassStatus.expired,
    'cancelled' => ClassPassStatus.cancelled,
    _ => ClassPassStatus.unknown,
  },
  classesCount: json.field<int>('classes_count'),
  classesLeft: json.optional<int>('classes_left') ?? 0,
  classesBooked: json.optional<int>('classes_booked') ?? 0,
  startsOn: LocalDate.parse(json.field<String>('starts_on')),
  endsOn: LocalDate.parse(json.field<String>('ends_on')),
  coversEveryClass: json.optional<bool>('covers_every_class') ?? true,
  classTypes: _names(json),
  branchName: _text(json.optional<Map<String, dynamic>>('branch')?.optional<String>('name')),
  price: _money(json.optional<Map<String, dynamic>>('price')),
  amountPaid: _money(json.optional<Map<String, dynamic>>('amount_paid')),
  balanceDue: _money(json.optional<Map<String, dynamic>>('balance_due')),
  parts: agreedPartsFromJson(json),
);

/// `GET class-pass-types`: `can_buy` beside the passes on sale.
ClassPassShop classPassShopFromJson(Map<String, dynamic> json) => ClassPassShop(
  canBuy: json.optional<bool>('can_buy') ?? false,
  types: [for (final type in json.objects('data')) classPassTypeFromJson(type)],
);

ClassPassType classPassTypeFromJson(Map<String, dynamic> json) => ClassPassType(
  id: '${json.field<Object>('id')}',
  name: json.field<String>('name'),
  description: _text(json.optional<String>('description')),
  classesCount: json.field<int>('classes_count'),
  validDays: json.field<int>('valid_days'),
  price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
  pricePerClass: _money(json.optional<Map<String, dynamic>>('price_per_class')),
  yourPrice: _money(json.optional<Map<String, dynamic>>('your_price')),
  discountName: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('name'),
  discountFromCode: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('source') == 'promo_code',
  coversEveryClass: json.optional<bool>('covers_every_class') ?? true,
  classTypes: _names(json),
  branches: [
    for (final branch in json.objects('branches'))
      PassBranch(id: '${branch.field<Object>('id')}', name: branch.field<String>('name')),
  ],
);

/// The classes a pass covers, when not every class.
List<String> _names(Map<String, dynamic> json) => [
  if (json.optional<bool>('covers_every_class') == false)
    for (final type in json.objects('class_types')) ?_text(type.optional<String>('name')),
];

Money? _money(Map<String, dynamic>? json) => json == null ? null : Money.fromJson(json);
