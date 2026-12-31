import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../../core/staff_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../domain/drawer.dart';
import 'cash_counts_repository.dart';

CashPerson? _person(Map<String, dynamic>? json) =>
    json == null ? null : (id: json.field<int>('id'), name: json.optional<String>('name') ?? '');

String? _text(Map<String, dynamic> json, String key) {
  final text = json.optional<String>(key)?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// A handover from the staff API's `CashHandoverResource`.
CashHandover cashHandoverFromJson(Map<String, dynamic> json) => CashHandover(
  id: json.field<int>('id'),
  status: HandoverStatus.values.firstWhere(
    (status) => status.api == json.optional<String>('status'),
    orElse: () => HandoverStatus.unknown,
  ),
  amount: Money.fromJson(json.field<Map<String, dynamic>>('amount')),
  branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
  from: _person(json.field<Map<String, dynamic>>('from'))!,
  to: _person(json.optional('to')),
  bankReference: _text(json, 'bank_reference'),
  slipUrl: _text(json, 'slip_url'),
  note: _text(json, 'note'),
  handedAt: DateTime.parse(json.field<String>('handed_at')).toUtc(),
  confirmedAt: switch (json.optional<String>('confirmed_at')) {
    final at? => DateTime.parse(at).toUtc(),
    null => null,
  },
  cancelReason: _text(json, 'cancel_reason'),
  counted: json.optional<bool>('counted') ?? false,
  isLate: json.optional<bool>('flagged_unconfirmed') ?? false,
);

/// An expense from the staff API's `ExpenseResource`.
CashExpense cashExpenseFromJson(Map<String, dynamic> json) => CashExpense(
  id: json.field<int>('id'),
  category: json.field<Map<String, dynamic>>('category').optional<String>('name') ?? '',
  amount: Money.fromJson(json.field<Map<String, dynamic>>('amount')),
  paidOn: LocalDate.parse(json.field<String>('paid_on')),
  fromDrawer: json.optional<bool>('from_drawer') ?? false,
  branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
  payee: _text(json, 'payee'),
  note: _text(json, 'note'),
  receiptUrl: _text(json, 'receipt_url'),
  recordedBy: _person(json.optional('recorded_by'))?.name,
  voided: json.optional<bool>('voided') ?? false,
  voidReason: _text(json, 'void_reason'),
  isStaffPay: json.optional<Map<String, dynamic>>('staff_pay') != null,
);

/// Cash that leaves the staff member's drawer before its count: paid out
/// for the gym (the gym platform's ADR 0067 and 0068), handed to someone or
/// banked (ADR 0070). Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s.
final class DrawerRepository {
  const DrawerRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// Who is signed in, as the API names them now.
  Future<({String name, String phone})> me() async {
    final data = dataObject(await _api.get('/me'));
    return readResponse(() {
      final user = data.field<Map<String, dynamic>>('user');
      return (name: user.optional<String>('name') ?? '', phone: user.optional<String>('phone') ?? '');
    });
  }

  /// What the gym spends on, by name.
  Future<List<({int id, String name})>> categories() async {
    final response = await _api.get(_path('/expense-categories'));
    return readResponse(
      () => [
        for (final category in (response! as Map<String, dynamic>).objects('data'))
          (id: category.field<int>('id'), name: category.optional<String>('name') ?? ''),
      ],
    );
  }

  /// The gym's cash expenses the staff member sees, the latest first and 50
  /// a page: for receptionists, those they paid from their own drawer.
  Future<DeskPage<CashExpense>> expenses({int page = 1}) async => deskPageFromJson(
    await _api.get(_path('/expenses'), query: {'method': 'cash', 'page': page}),
    cashExpenseFromJson,
  );

  /// Records cash paid today from the staff member's drawer at [branchId],
  /// with a photo of its [receipt] if there is one.
  Future<CashExpense> pay({
    required int branchId,
    required int categoryId,
    required Money amount,
    String payee = '',
    String note = '',
    PickedPhoto? receipt,
  }) async {
    final response = await _api.post(
      _path('/expenses'),
      body: _withPhoto(
        {
          'expense_category_id': categoryId,
          'amount': DeskPaymentsRepository.amountText(amount),
          'method': 'cash',
          'branch_id': branchId,
          // 1 rather than true, which a form can't say.
          'from_drawer': 1,
          if (payee.trim().isNotEmpty) 'payee': payee.trim(),
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
        'receipt',
        receipt,
      ),
    );
    return readResponse(() => cashExpenseFromJson(dataObject(response)));
  }

  /// Voids an expense recorded by mistake: it stays listed and no longer
  /// counts. Receptionists void theirs until it is in a closed count.
  Future<void> voidExpense(int expenseId, {required String reason}) =>
      _api.post(_path('/expenses/$expenseId/void'), body: {'reason': reason.trim()});

  /// Handovers the staff member sees, the latest first and 50 a page:
  /// every one for owners and accountants, their branches' for managers, and
  /// those they gave or were given for the others.
  Future<DeskPage<CashHandover>> handovers({HandoverStatus? status, int page = 1}) async => deskPageFromJson(
    await _api.get(_path('/cash-handovers'), query: {'status': ?status?.api, 'page': page}),
    cashHandoverFromJson,
  );

  Future<CashHandover> handover(int handoverId) async => _read(await _api.get(_path('/cash-handovers/$handoverId')));

  /// Hands cash from the staff member's drawer to someone, who is told and
  /// confirms it.
  Future<CashHandover> handTo(int staffId, {required int branchId, required Money amount, String note = ''}) async =>
      _read(
        await _api.post(
          _path('/cash-handovers'),
          body: {
            'branch_id': branchId,
            'amount': DeskPaymentsRepository.amountText(amount),
            'kind': 'to_staff',
            'to_staff_id': staffId,
            if (note.trim().isNotEmpty) 'note': note.trim(),
          },
        ),
      );

  /// Records cash from the staff member's drawer as banked, with a photo of
  /// the deposit [slip] if there is one.
  Future<CashHandover> bank({
    required int branchId,
    required Money amount,
    required String reference,
    String note = '',
    PickedPhoto? slip,
  }) async => _read(
    await _api.post(
      _path('/cash-handovers'),
      body: _withPhoto(
        {
          'branch_id': branchId,
          'amount': DeskPaymentsRepository.amountText(amount),
          'kind': 'banked',
          'bank_reference': reference.trim(),
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
        'slip',
        slip,
      ),
    ),
  );

  /// Confirms the staff member got the cash handed to them, once.
  Future<CashHandover> confirm(int handoverId) async =>
      _read(await _api.post(_path('/cash-handovers/$handoverId/confirm')));

  /// Cancels a handover recorded by mistake, until it is confirmed or
  /// counted.
  Future<CashHandover> cancel(int handoverId, {required String reason}) async =>
      _read(await _api.post(_path('/cash-handovers/$handoverId/cancel'), body: {'reason': reason.trim()}));

  /// Every other owner, manager and accountant, by name, for those who may
  /// list the staff.
  Future<List<CashPerson>> whoTakesCash() async {
    final myPhone = (await me()).phone;
    return _byName([
      for (final staff in await readStaff(_api, _session()))
        if (const {'owner', 'manager', 'accountant'}.contains(staff.role) && staff.phone != myPhone)
          (id: staff.id, name: staff.name),
    ]);
  }

  /// Those handed cash lately, among the handovers the staff member sees,
  /// by name.
  Future<List<CashPerson>> whoWasHandedCash() async {
    final myName = (await me()).name;
    final seen = await handovers();
    return _byName(
      {
        for (final handover in seen.items)
          if (handover.to case final to? when to.name != myName) to,
      }.toList(),
    );
  }

  static List<CashPerson> _byName(List<CashPerson> people) => people..sort((a, b) => a.name.compareTo(b.name));

  /// [fields] as JSON, or as a form with the [photo].
  static Object _withPhoto(Map<String, Object> fields, String name, PickedPhoto? photo) => photo == null
      ? fields
      : FormData.fromMap({...fields, name: MultipartFile.fromBytes(photo.bytes, filename: photo.name)});

  CashHandover _read(Object? response) => readResponse(() => cashHandoverFromJson(dataObject(response)));
}

final drawerRepositoryProvider = Provider<DrawerRepository>(
  (ref) => DrawerRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

final expenseCategoriesProvider = FutureProvider.autoDispose<List<({int id, String name})>>(
  (ref) => ref.read(drawerRepositoryProvider).categories(),
);

final class CashExpensePages extends PagedNotifier<CashExpense> {
  @override
  Future<DeskPage<CashExpense>> fetch(int page) => ref.read(drawerRepositoryProvider).expenses(page: page);
}

final cashExpensesProvider = NotifierProvider.autoDispose<CashExpensePages, PagedList<CashExpense>>(
  CashExpensePages.new,
);

final class HandoverPages extends PagedNotifier<CashHandover> {
  HandoverPages(this.status);

  /// Null for all of them.
  final HandoverStatus? status;

  @override
  Future<DeskPage<CashHandover>> fetch(int page) =>
      ref.read(drawerRepositoryProvider).handovers(status: status, page: page);
}

final cashHandoversProvider = NotifierProvider.autoDispose
    .family<HandoverPages, PagedList<CashHandover>, HandoverStatus?>(HandoverPages.new);

/// One handover, and whether it was handed to the staff member or by them.
/// The API doesn't say their staff id, so they are told by their name; it
/// refuses anyone else who confirms.
typedef MyHandover = ({CashHandover handover, bool toMe, bool fromMe});

final cashHandoverProvider = FutureProvider.autoDispose.family<MyHandover, int>((ref, handoverId) async {
  final drawer = ref.read(drawerRepositoryProvider);
  final handover = await drawer.handover(handoverId);
  final me = await drawer.me();
  return (handover: handover, toMe: handover.to?.name == me.name, fromMe: handover.from.name == me.name);
});

/// How many handovers wait for the staff member to confirm.
final handoversToConfirmProvider = FutureProvider.autoDispose<int>((ref) async {
  final drawer = ref.read(drawerRepositoryProvider);
  final waiting = await drawer.handovers(status: HandoverStatus.waiting);
  if (waiting.items.isEmpty) return 0;
  final me = await drawer.me();
  return waiting.items.where((handover) => handover.to?.name == me.name).length;
});

final cashRecipientsProvider = FutureProvider.autoDispose<CashRecipients>((ref) async {
  final drawer = ref.read(drawerRepositoryProvider);
  final listsStaff = ref.watch(deskRolesProvider).mayManageTrainers;
  return (people: await (listsStaff ? drawer.whoTakesCash() : drawer.whoWasHandedCash()), isEveryone: listsStaff);
});

/// Loads everything about cash again with [invalidate], after a change to
/// any of it.
void reloadCash(void Function(ProviderOrFamily provider) invalidate) => [
  expectedCashProvider,
  cashCountsProvider,
  cashExpensesProvider,
  cashHandoversProvider,
  cashHandoverProvider,
  handoversToConfirmProvider,
].forEach(invalidate);
