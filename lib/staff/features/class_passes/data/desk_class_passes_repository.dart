import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/sale_price.dart';
import '../domain/desk_class_pass.dart';

/// A pass type from the staff API (`GET class-pass-types`).
DeskClassPassType deskClassPassTypeFromJson(Map<String, dynamic> json) => DeskClassPassType(
  id: json.field<int>('id'),
  name: json.field<String>('name'),
  classesCount: json.field<int>('classes_count'),
  validDays: json.field<int>('valid_days'),
  price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
  coversEveryClass: json.optional<bool>('covers_every_class') ?? true,
  classTypes: [
    for (final type in json.objects('class_types')) (id: type.field<int>('id'), name: type.field<String>('name')),
  ],
);

/// A member's pass, as the staff API's `ClassPassResource` describes it.
DeskClassPass deskClassPassFromJson(Map<String, dynamic> json) {
  final member = json.field<Map<String, dynamic>>('member');
  final classes = json.field<Map<String, dynamic>>('classes');
  return DeskClassPass(
    id: json.field<int>('id'),
    memberId: member.field<int>('id'),
    memberName: member.optional<String>('full_name') ?? '',
    memberPhone: member.optional<String>('phone') ?? '',
    name: json.field<Map<String, dynamic>>('pass_type').field<String>('name'),
    status: DeskClassPassStatus.values.firstWhere(
      (status) => status.api == json.optional<String>('status'),
      orElse: () => DeskClassPassStatus.unknown,
    ),
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: LocalDate.parse(json.field<String>('ends_on')),
    classesCount: classes.field<int>('count'),
    classesUsed: classes.field<int>('used'),
    classesBooked: classes.field<int>('booked'),
    classesLeftToBook: classes.field<int>('left_to_book'),
    price: Money.fromJson(json.field<Map<String, dynamic>>('price')),
    amountPaid: Money.fromJson(json.field<Map<String, dynamic>>('amount_paid')),
    balanceDue: Money.fromJson(json.field<Map<String, dynamic>>('balance_due')),
    parts: agreedPartsFromJson(json),
    coversEveryClass: json.optional<bool>('covers_every_class') ?? true,
    classNames: [for (final type in json.objects('class_types')) type.field<String>('name')],
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
    discountReason: json.optional<String>('discount_reason'),
    cancelReason: json.optional<Map<String, dynamic>>('cancelled')?.optional<String>('reason'),
  );
}

/// Class passes at the desk (the gym platform's ADR 0057): those on sale, a
/// member's, selling and cancelling one. Payments go through the payment
/// sheet. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s.
final class DeskClassPassesRepository {
  const DeskClassPassesRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  int get _branchId => switch (_session()) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// The passes sold at the desk's branch, cheapest first.
  Future<List<DeskClassPassType>> onSale() async {
    final response = await _api.get(_path('/class-pass-types'), query: {'branch_id': _branchId});
    return readResponse(
      () => [for (final type in (response! as Map<String, dynamic>).objects('data')) deskClassPassTypeFromJson(type)],
    );
  }

  /// Every pass of the member, newest first.
  Future<List<DeskClassPass>> of(int memberId) async {
    final response = await _api.get(_path('/class-passes'), query: {'member_id': memberId});
    return readResponse(
      () => [for (final pass in (response! as Map<String, dynamic>).objects('data')) deskClassPassFromJson(pass)],
    );
  }

  /// Sells the member a pass at the desk's branch, running from today.
  Future<DeskClassPass> sell(
    int memberId,
    int passTypeId, {
    String? promoCode,
    String? discount,
    String? discountReason,
  }) async => _read(
    await _api.post(
      _path('/class-passes'),
      body: {
        'member_id': memberId,
        'class_pass_type_id': passTypeId,
        'branch_id': _branchId,
        ...salePriceToApi(promoCode: promoCode, discount: discount, discountReason: discountReason),
      },
    ),
  );

  /// Cancels a pass, for owners and managers. Places booked with it stay.
  Future<DeskClassPass> cancel(int passId, {required String reason}) async =>
      _read(await _api.post(_path('/class-passes/$passId/cancel'), body: {'reason': reason.trim()}));

  DeskClassPass _read(Object? response) {
    final data = dataObject(response);
    return readResponse(() => deskClassPassFromJson(data));
  }
}

final deskClassPassesRepositoryProvider = Provider<DeskClassPassesRepository>(
  (ref) => DeskClassPassesRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// The passes on sale at the desk's branch.
final deskClassPassTypesProvider = FutureProvider.autoDispose<List<DeskClassPassType>>(
  (ref) => ref.read(deskClassPassesRepositoryProvider).onSale(),
);

/// One member's passes.
final memberClassPassesProvider = FutureProvider.autoDispose.family<List<DeskClassPass>, int>(
  (ref, memberId) => ref.read(deskClassPassesRepositoryProvider).of(memberId),
);
