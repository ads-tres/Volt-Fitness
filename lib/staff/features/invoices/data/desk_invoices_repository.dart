import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../domain/desk_invoice.dart';

/// An invoice from the staff API's `InvoiceResource`.
DeskInvoice deskInvoiceFromJson(Map<String, dynamic> json) {
  final member = json.field<Map<String, dynamic>>('member');
  final note = json.optional<String>('note')?.trim();
  return DeskInvoice(
    id: json.field<int>('id'),
    number: json.field<String>('number'),
    memberId: member.field<int>('id'),
    memberName: member.optional<String>('full_name') ?? '',
    memberPhone: member.optional<String>('phone') ?? '',
    status: DeskInvoiceStatus.values.firstWhere(
      (status) => status.api == json.optional<String>('status'),
      orElse: () => DeskInvoiceStatus.unknown,
    ),
    overdue: json.optional<bool>('overdue') ?? false,
    issuedOn: LocalDate.parse(json.field<String>('issued_on')),
    dueOn: switch (json.optional<String>('due_on')) {
      final day? => LocalDate.parse(day),
      null => null,
    },
    lines: [
      for (final line in json.objects('lines'))
        DeskInvoiceLine(
          description: line.field<String>('description'),
          quantity: line.optional<int>('quantity') ?? 1,
          unitPrice: Money.fromJson(line.field<Map<String, dynamic>>('unit_price')),
          amount: Money.fromJson(line.field<Map<String, dynamic>>('amount')),
        ),
    ],
    total: Money.fromJson(json.field<Map<String, dynamic>>('total')),
    amountPaid: Money.fromJson(json.field<Map<String, dynamic>>('amount_paid')),
    balanceDue: Money.fromJson(json.field<Map<String, dynamic>>('balance_due')),
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
    note: note == null || note.isEmpty ? null : note,
    issuedBy: json.optional<Map<String, dynamic>>('issued_by')?.optional<String>('name'),
    cancelReason: json.optional<Map<String, dynamic>>('cancelled')?.optional<String>('reason'),
    repeats: json.optional<Map<String, dynamic>>('repeating') != null,
  );
}

/// Invoices at the desk (the gym platform's ADR 0071): the price list, the
/// invoices of the branches the staff member works at, raising and
/// cancelling one. Payments go through the payment sheet. Every call throws
/// a [Failure]; the API's refusals are [ValidationFailure]s.
final class DeskInvoicesRepository {
  const DeskInvoicesRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The gym's price list of charges, by name.
  Future<List<DeskCharge>> charges() async {
    final response = await _api.get(_path('/charges'));
    return readResponse(
      () => [
        for (final charge in (response! as Map<String, dynamic>).objects('data'))
          DeskCharge(
            id: charge.field<int>('id'),
            name: charge.field<String>('name'),
            price: Money.fromJson(charge.field<Map<String, dynamic>>('price')),
          ),
      ],
    );
  }

  /// Invoices newest first, 50 a page, of one member when asked.
  Future<DeskPage<DeskInvoice>> invoices({
    int? memberId,
    InvoiceFilter filter = InvoiceFilter.all,
    int page = 1,
  }) async {
    final response = await _api.get(
      _path('/invoices'),
      query: {
        'member_id': ?memberId,
        'status': ?switch (filter) {
          InvoiceFilter.open => DeskInvoiceStatus.open.api,
          InvoiceFilter.partPaid => DeskInvoiceStatus.partPaid.api,
          InvoiceFilter.paid => DeskInvoiceStatus.paid.api,
          InvoiceFilter.overdue || InvoiceFilter.all => null,
        },
        if (filter == InvoiceFilter.overdue) 'overdue': 1,
        'page': page,
      },
    );
    return deskPageFromJson(response, deskInvoiceFromJson);
  }

  /// Raises an invoice to the member at the desk's branch; they are told.
  Future<DeskInvoice> raise(int memberId, List<NewInvoiceLine> lines, {LocalDate? dueOn, String? note}) async {
    final session = _session();
    final branchId = switch (session) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => throw StateError('No branch is chosen'),
    };
    final trimmed = note?.trim() ?? '';
    final response = await _api.post(
      _path('/invoices'),
      body: {
        'member_id': memberId,
        'branch_id': branchId,
        'lines': [
          for (final line in lines)
            {
              'charge_id': ?line.chargeId,
              'description': ?line.description?.trim(),
              'unit_price': ?switch (line.unitPrice) {
                final price? => DeskPaymentsRepository.amountText(price),
                null => null,
              },
              'quantity': line.quantity,
            },
        ],
        'due_on': ?dueOn?.toIso(),
        if (trimmed.isNotEmpty) 'note': trimmed,
      },
    );
    return _read(response);
  }

  /// Cancels an invoice nothing is paid on, for owners and managers.
  Future<DeskInvoice> cancel(int invoiceId, {required String reason}) async =>
      _read(await _api.post(_path('/invoices/$invoiceId/cancel'), body: {'reason': reason.trim()}));

  DeskInvoice _read(Object? response) =>
      readResponse(() => deskInvoiceFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
}

final deskInvoicesRepositoryProvider = Provider<DeskInvoicesRepository>(
  (ref) => DeskInvoicesRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

final deskChargesProvider = FutureProvider.autoDispose<List<DeskCharge>>(
  (ref) => ref.read(deskInvoicesRepositoryProvider).charges(),
);

/// Whose invoices, or everyone's, and which.
typedef InvoiceQuery = ({int? memberId, InvoiceFilter filter});

final class InvoicePages extends PagedNotifier<DeskInvoice> {
  InvoicePages(this.query);

  final InvoiceQuery query;

  @override
  Future<DeskPage<DeskInvoice>> fetch(int page) =>
      ref.read(deskInvoicesRepositoryProvider).invoices(memberId: query.memberId, filter: query.filter, page: page);
}

final deskInvoicesProvider = NotifierProvider.autoDispose.family<InvoicePages, PagedList<DeskInvoice>, InvoiceQuery>(
  InvoicePages.new,
);
