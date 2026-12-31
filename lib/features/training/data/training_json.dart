import '../../../core/fees/missed_fees.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/network/json.dart';
import '../../../core/time/local_date.dart';
import '../domain/training.dart';

/// Reads the members-app contract's training shapes. Unknown statuses read
/// as `unknown`, so the API can add some.
Training trainingFromJson(Map<String, dynamic> json) {
  final sessions = json.field<Map<String, dynamic>>('sessions');
  return Training(
    id: '${json.field<Object>('id')}',
    packageId: '${json.field<Map<String, dynamic>>('package').field<Object>('id')}',
    packageName: json.field<Map<String, dynamic>>('package').field<String>('name'),
    trainerName: json.optional<Map<String, dynamic>>('trainer')?.optional<String>('name') ?? '',
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
    status: switch (json.optional<String>('status')) {
      'upcoming' => TrainingStatus.upcoming,
      'active' => TrainingStatus.active,
      'used_up' => TrainingStatus.usedUp,
      'expired' => TrainingStatus.expired,
      'cancelled' => TrainingStatus.cancelled,
      _ => TrainingStatus.unknown,
    },
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: LocalDate.parse(json.field<String>('ends_on')),
    sessionsCount: sessions.field<int>('count'),
    sessionsUsed: sessions.optional<int>('used') ?? 0,
    sessionsBooked: sessions.optional<int>('booked') ?? 0,
    leftToBook: sessions.optional<int>('left_to_book') ?? 0,
    sessionLengths: switch (json.optional<List<dynamic>>('session_lengths')) {
      final lengths? when lengths.whereType<int>().isNotEmpty => lengths.whereType<int>().toList(),
      _ => const [60],
    },
    fees: missedFeesFromJson(json),
    price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
    amountPaid: _money(json.optional<Map<String, dynamic>>('amount_paid')),
    balanceDue: _money(json.optional<Map<String, dynamic>>('balance_due')),
    parts: agreedPartsFromJson(json),
    sessions: switch (json.optional<List<dynamic>>('session_list')) {
      final list? => [
        for (final session in list)
          if (session is Map<String, dynamic>) trainingSessionFromJson(session),
      ],
      null => null,
    },
  );
}

TrainingSession trainingSessionFromJson(Map<String, dynamic> json) => TrainingSession(
  id: '${json.field<Object>('id')}',
  trainingId: '${json.field<Object>('training_pack_id')}',
  startsAt: GymTime.parse(json.field<String>('starts_at')),
  minutes: json.field<int>('minutes'),
  status: switch (json.optional<String>('status')) {
    'requested' => TrainingSessionStatus.requested,
    'booked' => TrainingSessionStatus.booked,
    'done' => TrainingSessionStatus.done,
    'no_show' => TrainingSessionStatus.noShow,
    'cancelled' => TrainingSessionStatus.cancelled,
    'declined' => TrainingSessionStatus.declined,
    _ => TrainingSessionStatus.unknown,
  },
  askedInApp: json.optional<bool>('asked_for_in_the_app') ?? false,
  canCancel: json.optional<bool>('can_cancel') ?? false,
  cancelUntil: switch (json.optional<String>('cancel_until')) {
    final until? => GymTime.parse(until),
    null => null,
  },
  fees: missedFeesFromJson(json),
  cancelFeeNow: feeFromJson(json, 'cancel_fee_now'),
);

/// `GET training-packages`: `can_buy` beside the packages.
TrainingShop trainingShopFromJson(Map<String, dynamic> json) => TrainingShop(
  canBuy: json.optional<bool>('can_buy') ?? false,
  packages: [for (final package in json.objects('data')) trainingPackageFromJson(package)],
);

TrainingPackage trainingPackageFromJson(Map<String, dynamic> json) => TrainingPackage(
  id: '${json.field<Object>('id')}',
  name: json.field<String>('name'),
  description: switch (json.optional<String>('description')) {
    final text? when text.trim().isNotEmpty => text.trim(),
    _ => null,
  },
  sessionsCount: json.field<int>('sessions_count'),
  validDays: json.field<int>('valid_days'),
  price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
  pricePerSession: _money(json.optional<Map<String, dynamic>>('price_per_session')),
  yourPrice: _money(json.optional<Map<String, dynamic>>('your_price')),
  discountName: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('name'),
  discountFromCode: json.optional<Map<String, dynamic>>('your_discount')?.optional<String>('source') == 'promo_code',
  branches: [
    for (final branch in json.objects('branches'))
      TrainingBranch(
        id: '${branch.field<Object>('id')}',
        name: branch.field<String>('name'),
        trainers: [
          for (final trainer in branch.objects('trainers'))
            Trainer(id: '${trainer.field<Object>('id')}', name: trainer.field<String>('name')),
        ],
      ),
  ],
);

Money? _money(Map<String, dynamic>? json) => json == null ? null : Money.fromJson(json);
