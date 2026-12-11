import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../payments/data/desk_payments_repository.dart';

/// What money is spent on: built in (rent, salaries, ...) or the gym's own.
final class ExpenseCategory {
  const ExpenseCategory({required this.id, required this.name, this.builtIn = false});

  final int id;
  final String name;
  final bool builtIn;
}

/// Money the gym spent (the API's ADR 0047). [branchName] is null for an
/// expense of the whole gym.
final class Expense {
  const Expense({
    required this.id,
    required this.categoryName,
    required this.amount,
    required this.paidOn,
    required this.method,
    required this.recordedBy,
    this.categoryId,
    this.branchId,
    this.branchName,
    this.payee,
    this.reference,
    this.note,
    this.receiptUrl,
    this.repeatingExpenseId,
    this.voided = false,
    this.voidReason,
  });

  final int id;
  final int? categoryId;
  final String categoryName;
  final Money amount;
  final LocalDate paidOn;

  /// The API's method: `cash`, `telebirr`, `cbe_birr` or `bank_transfer`.
  final String method;
  final int? branchId;
  final String? branchName;
  final String? payee;
  final String? reference;
  final String? note;

  /// A link to the receipt that works for a few minutes.
  final String? receiptUrl;
  final String recordedBy;
  final int? repeatingExpenseId;
  final bool voided;
  final String? voidReason;

  bool get forWholeGym => branchName == null;
}

/// An expense recorded on the same day each month until stopped or ended.
final class RepeatingExpense {
  const RepeatingExpense({
    required this.id,
    required this.categoryName,
    required this.amount,
    required this.method,
    required this.dayOfMonth,
    required this.startsOn,
    this.branchName,
    this.payee,
    this.note,
    this.endsOn,
    this.nextOn,
    this.stopped = false,
  });

  final int id;
  final String categoryName;
  final Money amount;
  final String method;
  final String? branchName;
  final String? payee;
  final String? note;
  final int dayOfMonth;
  final LocalDate startsOn;
  final LocalDate? endsOn;

  /// When it is next recorded; null once stopped or past its end.
  final LocalDate? nextOn;
  final bool stopped;
}

/// The expenses in a range, with what they add up to.
final class ExpenseList {
  const ExpenseList({required this.expenses, required this.spent, required this.count});

  final List<Expense> expenses;
  final Money spent;
  final int count;
}

/// Which expenses to list: a range of days, and optionally one branch
/// (`0` for the whole gym's own), one category and voided ones too.
final class ExpenseQuery {
  const ExpenseQuery({required this.from, required this.to, this.branchId, this.categoryId, this.withVoided = false});

  final LocalDate from;
  final LocalDate to;
  final int? branchId;
  final int? categoryId;
  final bool withVoided;

  ExpenseQuery copyWith({LocalDate? from, LocalDate? to, int? Function()? branchId, int? Function()? categoryId, bool? withVoided}) =>
      ExpenseQuery(
        from: from ?? this.from,
        to: to ?? this.to,
        branchId: branchId == null ? this.branchId : branchId(),
        categoryId: categoryId == null ? this.categoryId : categoryId(),
        withVoided: withVoided ?? this.withVoided,
      );

  @override
  bool operator ==(Object other) =>
      other is ExpenseQuery &&
      other.from == from &&
      other.to == to &&
      other.branchId == branchId &&
      other.categoryId == categoryId &&
      other.withVoided == withVoided;

  @override
  int get hashCode => Object.hash(from, to, branchId, categoryId, withVoided);
}

/// What the desk sends to record an expense or start a repeating one.
/// [branchId] null is the whole gym.
final class NewExpense {
  const NewExpense({
    required this.categoryId,
    required this.amount,
    required this.method,
    this.branchId,
    this.paidOn,
    this.payee,
    this.reference,
    this.note,
  });

  final int categoryId;
  final Money amount;
  final DeskPaymentMethod method;
  final int? branchId;
  final LocalDate? paidOn;
  final String? payee;
  final String? reference;
  final String? note;
}

String? _text(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

Expense expenseFromJson(Map<String, dynamic> json) {
  final category = json.optional<Map<String, dynamic>>('category');
  final branch = json.optional<Map<String, dynamic>>('branch');
  return Expense(
    id: json.field<int>('id'),
    categoryId: category?.optional<int>('id'),
    categoryName: category?.optional<String>('name') ?? '',
    amount: Money.fromJson(json.field<Map<String, dynamic>>('amount')),
    paidOn: LocalDate.parse(json.field<String>('paid_on')),
    method: json.field<String>('method'),
    branchId: branch?.optional<int>('id'),
    branchName: branch?.optional<String>('name'),
    payee: json.optional<String>('payee'),
    reference: json.optional<String>('reference'),
    note: json.optional<String>('note'),
    receiptUrl: json.optional<String>('receipt_url'),
    recordedBy: json.optional<Map<String, dynamic>>('recorded_by')?.optional<String>('name') ?? '',
    repeatingExpenseId: json.optional<int>('repeating_expense_id'),
    voided: json.optional<bool>('voided') ?? false,
    voidReason: json.optional<String>('void_reason'),
  );
}

RepeatingExpense repeatingExpenseFromJson(Map<String, dynamic> json) {
  LocalDate? date(String key) => switch (json.optional<String>(key)) {
    final String iso => LocalDate.parse(iso),
    null => null,
  };
  return RepeatingExpense(
    id: json.field<int>('id'),
    categoryName: json.optional<Map<String, dynamic>>('category')?.optional<String>('name') ?? '',
    amount: Money.fromJson(json.field<Map<String, dynamic>>('amount')),
    method: json.field<String>('method'),
    branchName: json.optional<Map<String, dynamic>>('branch')?.optional<String>('name'),
    payee: json.optional<String>('payee'),
    note: json.optional<String>('note'),
    dayOfMonth: json.field<int>('day_of_month'),
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: date('ends_on'),
    nextOn: date('next_on'),
    stopped: json.optional<bool>('stopped') ?? false,
  );
}

/// What the gym spends, recorded at the desk (`expenses`,
/// `repeating-expenses`, the API's ADR 0047), by owners, accountants and
/// managers. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s on the field they are about.
final class ExpensesRepository {
  const ExpensesRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  Future<List<ExpenseCategory>> categories() async {
    final response = await _api.get(_path('/expense-categories'));
    return readResponse(
      () => [
        for (final category in (response! as Map<String, dynamic>).objects('data'))
          ExpenseCategory(
            id: category.field<int>('id'),
            name: category.field<String>('name'),
            builtIn: category.optional<bool>('built_in') ?? false,
          ),
      ],
    );
  }

  Future<ExpenseList> list(ExpenseQuery query) async {
    final response = await _api.get(
      _path('/expenses'),
      query: {
        'from': query.from.toIso(),
        'to': query.to.toIso(),
        'branch_id': ?(query.branchId == 0 ? 'gym' : query.branchId),
        'expense_category_id': ?query.categoryId,
        'voided': ?(query.withVoided ? null : 0),
      },
    );
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      final totals = json.field<Map<String, dynamic>>('totals');
      return ExpenseList(
        expenses: [for (final expense in json.objects('data')) expenseFromJson(expense)],
        spent: Money.fromJson(totals.field<Map<String, dynamic>>('spent')),
        count: totals.field<int>('count'),
      );
    });
  }

  /// Records [expense], as multipart with [receipt] when there is one.
  Future<Expense> record(NewExpense expense, {PickedPhoto? receipt}) async {
    final fields = <String, Object?>{
      'expense_category_id': expense.categoryId,
      'amount': DeskPaymentsRepository.amountText(expense.amount),
      'method': expense.method.api,
      'branch_id': expense.branchId,
      'paid_on': ?expense.paidOn?.toIso(),
      'payee': ?_text(expense.payee),
      'reference': ?_text(expense.reference),
      'note': ?_text(expense.note),
    };
    final response = await _api.post(
      _path('/expenses'),
      body: receipt == null
          ? fields
          : FormData.fromMap({
              for (final MapEntry(:key, :value) in fields.entries)
                if (value != null) key: '$value',
              'receipt': MultipartFile.fromBytes(receipt.bytes, filename: receipt.name),
            }),
    );
    return readResponse(() => expenseFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
  }

  Future<Expense> attachReceipt(int id, PickedPhoto receipt) async {
    final response = await _api.post(
      _path('/expenses/$id/receipt'),
      body: FormData.fromMap({'receipt': MultipartFile.fromBytes(receipt.bytes, filename: receipt.name)}),
    );
    return readResponse(() => expenseFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
  }

  Future<Expense> voidExpense(int id, String reason) async {
    final response = await _api.post(_path('/expenses/$id/void'), body: {'reason': reason.trim()});
    return readResponse(() => expenseFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
  }

  /// Running ones, or the stopped ones when [stopped].
  Future<List<RepeatingExpense>> repeating({bool stopped = false}) async {
    final response = await _api.get(_path('/repeating-expenses'), query: {'stopped': stopped ? 1 : 0});
    return readResponse(
      () => [for (final each in (response! as Map<String, dynamic>).objects('data')) repeatingExpenseFromJson(each)],
    );
  }

  Future<RepeatingExpense> addRepeating(
    NewExpense expense, {
    required int dayOfMonth,
    required LocalDate startsOn,
    LocalDate? endsOn,
  }) async {
    final response = await _api.post(
      _path('/repeating-expenses'),
      body: {
        'expense_category_id': expense.categoryId,
        'amount': DeskPaymentsRepository.amountText(expense.amount),
        'method': expense.method.api,
        'branch_id': expense.branchId,
        'day_of_month': dayOfMonth,
        'starts_on': startsOn.toIso(),
        'ends_on': ?endsOn?.toIso(),
        'payee': ?_text(expense.payee),
        'note': ?_text(expense.note),
      },
    );
    return readResponse(() => repeatingExpenseFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')));
  }

  Future<void> stop(int id) => _api.post(_path('/repeating-expenses/$id/stop'));
}

final expensesRepositoryProvider = Provider<ExpensesRepository>(
  (ref) => ExpensesRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

final expenseCategoriesProvider = FutureProvider.autoDispose<List<ExpenseCategory>>(
  (ref) => ref.watch(expensesRepositoryProvider).categories(),
);

final expensesProvider = FutureProvider.autoDispose.family<ExpenseList, ExpenseQuery>(
  (ref, query) => ref.watch(expensesRepositoryProvider).list(query),
);

/// Running repeating expenses, or the stopped ones.
final repeatingExpensesProvider = FutureProvider.autoDispose.family<List<RepeatingExpense>, bool>(
  (ref, stopped) => ref.watch(expensesRepositoryProvider).repeating(stopped: stopped),
);
