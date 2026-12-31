import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/money.dart';
import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import 'desk_session.dart';
import 'desk_settings.dart';

/// The numbers in force at a branch: its own, or the gym's where it has none
/// (`GET branches/{id}/rules`, ADR 0087). A fee is null for none.
typedef BranchRules = ({int? insideMinutes, Money? classNoShowFee, Money? sessionNoShowFee});

final branchRulesProvider = FutureProvider.autoDispose.family<BranchRules, int>((ref, branchId) async {
  final session = ref.watch(deskSessionProvider);
  final data = dataObject(await ref.watch(apiClientProvider).get(deskPath(session, '/branches/$branchId/rules')));
  // Fees are charged with invoices, so a gym without them charges none.
  final charges = ref.watch(deskPackageProvider).starts(DeskFeature.invoices);
  return readResponse(() {
    final rules = data.optional<Map<String, dynamic>>('in_force') ?? const <String, dynamic>{};
    Money? fee(String name) => charges ? _amount(rules.optional<String>(name)) : null;
    return (
      insideMinutes: rules.optional<int>('inside_minutes'),
      classNoShowFee: fee('class_no_show_fee'),
      sessionNoShowFee: fee('session_no_show_fee'),
    );
  });
});

/// "150.00", as the API writes a fee; null for "0.00".
Money? _amount(String? text) {
  final match = RegExp(r'^(\d+)(?:\.(\d{2}))?$').firstMatch(text ?? '');
  if (match == null) return null;
  final minor = int.parse(match[1]!) * 100 + int.parse(match[2] ?? '0');
  return minor == 0 ? null : Money(minor, 'ETB');
}
