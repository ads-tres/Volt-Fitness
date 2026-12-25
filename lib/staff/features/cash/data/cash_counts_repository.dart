import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../core/desk_session.dart';
import '../../payments/data/desk_payments_repository.dart';

/// The cash the staff member should have in their drawer at one branch
/// since their last count there: the branch's opening float and what they
/// took, less what they paid out and handed over (the API's ADR 0067 and
/// 0070).
final class ExpectedCash {
  const ExpectedCash({
    required this.branchId,
    required this.branchName,
    required this.expected,
    required this.float,
    required this.taken,
    required this.paidOut,
    required this.handedOver,
  });

  final int branchId;
  final String branchName;
  final Money expected;
  final Money float;
  final Money taken;
  final Money paidOut;
  final Money handedOver;

  /// Whether more than the cash taken makes up [expected].
  bool get hasParts => float.amountMinor != 0 || paidOut.amountMinor != 0 || handedOver.amountMinor != 0;
}

/// A closed count of the cash drawer (the API's ADR 0046).
final class CashCount {
  const CashCount({
    required this.id,
    required this.branchName,
    required this.staffName,
    required this.expected,
    required this.counted,
    required this.difference,
    required this.closedAt,
    required this.checked,
    required this.float,
    required this.paidOut,
    required this.handedOver,
    this.staffId,
    this.note,
    this.checkNote,
  });

  final int id;
  final String branchName;
  final int? staffId;
  final String staffName;
  final Money expected;
  final Money counted;

  /// Counted less expected: negative when short.
  final Money difference;

  /// What [expected] took in besides the cash taken.
  final Money float;
  final Money paidOut;
  final Money handedOver;
  final String? note;

  /// In UTC.
  final DateTime closedAt;
  final bool checked;
  final String? checkNote;
}

Money _money(Map<String, dynamic> json, String key) => Money.fromJson(json.field<Map<String, dynamic>>(key));

/// An amount an older API leaves out, as nothing.
Money _orNothing(Map<String, dynamic> json, String key) => switch (json.optional<Map<String, dynamic>>(key)) {
  final money? => Money.fromJson(money),
  null => Money(0, _money(json, 'expected').currency),
};

CashCount cashCountFromJson(Map<String, dynamic> json) => CashCount(
  id: json.field<int>('id'),
  branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
  staffId: json.optional<Map<String, dynamic>>('staff')?.optional<int>('id'),
  staffName: json.optional<Map<String, dynamic>>('staff')?.optional<String>('name') ?? '',
  expected: _money(json, 'expected'),
  counted: _money(json, 'counted'),
  difference: _money(json, 'difference'),
  note: json.optional<String>('note'),
  closedAt: DateTime.parse(json.field<String>('closed_at')).toUtc(),
  checked: json.optional<bool>('checked') ?? false,
  float: _orNothing(json, 'float'),
  paidOut: _orNothing(json, 'paid_out'),
  handedOver: _orNothing(json, 'handed_over'),
  checkNote: json.optional<String>('check_note'),
);

/// End-of-shift cash counts at the desk (`cash-counts`, the API's ADR
/// 0046). Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s on the field they are about (`counted`, `note`,
/// `count`).
final class CashCountsRepository {
  const CashCountsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  Future<List<ExpectedCash>> expected() async {
    final response = await _api.get(_path('/cash-counts/expected'));
    return readResponse(
      () => [
        for (final entry in (response! as Map<String, dynamic>).objects('data'))
          ExpectedCash(
            branchId: entry.field<Map<String, dynamic>>('branch').field<int>('id'),
            branchName: entry.field<Map<String, dynamic>>('branch').optional<String>('name') ?? '',
            expected: _money(entry, 'expected'),
            float: _orNothing(entry, 'float'),
            taken: _orNothing(entry, 'taken'),
            paidOut: _orNothing(entry, 'paid_out'),
            handedOver: _orNothing(entry, 'handed_over'),
          ),
      ],
    );
  }

  Future<CashCount> close(int branchId, {required Money counted, String? note}) async {
    final text = note?.trim() ?? '';
    final response = await _api.post(
      _path('/cash-counts'),
      body: {'branch_id': branchId, 'counted': DeskPaymentsRepository.amountText(counted), if (text.isNotEmpty) 'note': text},
    );
    return readResponse(() => cashCountFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
  }

  /// Newest first; [checked] narrows to checked or not.
  Future<List<CashCount>> counts({bool? checked}) async {
    final response = await _api.get(_path('/cash-counts'), query: {'checked': ?(checked == null ? null : (checked ? 1 : 0))});
    return readResponse(
      () => [for (final count in (response! as Map<String, dynamic>).objects('data')) cashCountFromJson(count)],
    );
  }

  Future<void> check(int id, {String? note}) {
    final text = note?.trim() ?? '';
    return _api.post(_path('/cash-counts/$id/check'), body: {if (text.isNotEmpty) 'note': text});
  }
}

final cashCountsRepositoryProvider = Provider<CashCountsRepository>(
  (ref) => CashCountsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

final expectedCashProvider = FutureProvider.autoDispose<List<ExpectedCash>>(
  (ref) => ref.watch(cashCountsRepositoryProvider).expected(),
);

/// The counts, all or only those still to check.
final cashCountsProvider = FutureProvider.autoDispose.family<List<CashCount>, bool>(
  (ref, onlyToCheck) => ref.watch(cashCountsRepositoryProvider).counts(checked: onlyToCheck ? false : null),
);
