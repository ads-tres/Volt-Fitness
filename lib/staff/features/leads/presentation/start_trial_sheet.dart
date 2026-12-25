import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/sale_price.dart';
import '../../../core/form_sheet.dart';
import '../../plans/data/desk_plans_repository.dart';
import '../../plans/presentation/sell_plan_sheet.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';

/// Gives [lead] a free trial from today at the desk's branch, on one of
/// [plans]: they become a member, whom the desk and the door let in. True
/// once it has started.
Future<bool> showStartTrialSheet(BuildContext context, DeskLead lead, List<DeskPlan> plans) async =>
    await showFormSheet<bool>(context, _StartTrialSheet(lead: lead, plans: plans)) ?? false;

class _StartTrialSheet extends ConsumerStatefulWidget {
  const _StartTrialSheet({required this.lead, required this.plans});

  final DeskLead lead;

  /// Never empty.
  final List<DeskPlan> plans;

  @override
  ConsumerState<_StartTrialSheet> createState() => _StartTrialSheetState();
}

class _StartTrialSheetState extends ConsumerState<_StartTrialSheet> {
  late int _planId = widget.plans.first.id;
  var _saving = false;
  String? _error;

  Future<void> _start() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(deskLeadsRepositoryProvider).startTrial(widget.lead.id, _planId);
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheet(
      name: 'lead',
      title: l10n.leadStartTrialTitle(widget.lead.name),
      body: l10n.leadStartTrialBody(widget.lead.name),
      saveLabel: l10n.leadStartTrial,
      isSaving: _saving,
      onSave: _start,
      error: _error,
      children: [
        for (final plan in widget.plans)
          SaleChoice(
            key: Key('trial-plan-${plan.id}'),
            name: plan.name,
            details: deskPlanLength(l10n, plan),
            price: plan.price,
            selected: plan.id == _planId,
            onTap: _saving ? null : () => setState(() => _planId = plan.id),
          ),
      ],
    );
  }
}
