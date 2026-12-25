import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../design/widgets/controls.dart';
import '../errors/failure.dart';
import '../errors/failure_messages.dart';
import '../localization/l10n.dart';
import '../time/clock.dart';
import '../time/date_text.dart';
import '../time/local_date.dart';
import 'progress.dart';
import 'progress_source.dart';

/// Shows the sheet to record a day's measurements for [source]'s member.
Future<void> showRecordSheet(BuildContext context, ProgressOverview overview, {required ProgressSource source}) {
  // A message about the last change would cover the sheet's button.
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _RecordSheet(overview: overview, source: source),
  );
}

/// Weight first, then what was measured before, open; the other
/// measures under **More measures**.
List<Measure> _leading(ProgressOverview overview) => [
  for (final measure in overview.measures)
    if (measure.key == 'weight' || overview.latest.containsKey(measure.key)) measure,
];

class _RecordSheet extends ConsumerStatefulWidget {
  const _RecordSheet({required this.overview, required this.source});

  final ProgressOverview overview;
  final ProgressSource source;

  @override
  ConsumerState<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends ConsumerState<_RecordSheet> {
  late final _fields = {for (final measure in widget.overview.measures) measure.key: TextEditingController()};
  final _note = TextEditingController();
  late LocalDate _day = ref.read(todayProvider);
  var _more = false;
  var _saving = false;
  Map<String, String> _errors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final field in _fields.values) {
      field.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  Map<String, double> get _values => {
    for (final MapEntry(:key, :value) in _fields.entries) key: ?double.tryParse(value.text.trim().replaceAll(',', '.')),
  };

  Future<void> _pickDay() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.toDateTime(),
      firstDate: today.toDateTime().subtract(const Duration(days: 365 * 5)),
      lastDate: today.toDateTime(),
    );
    if (picked != null && mounted) setState(() => _day = LocalDate.of(picked));
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _errors = const {};
      _error = null;
    });
    try {
      await widget.source.repository.record(takenOn: _day, values: _values, note: _note.text);
      widget.source.reload();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.progressSaved)));
    } on ValidationFailure catch (failure) {
      // A value out of its limits is refused on its measure; nothing
      // measured, or a day in the future, on `measures` or `taken_on`.
      final errors = {
        for (final MapEntry(:key, :value) in failure.fieldErrors.entries)
          if (value.isNotEmpty) key: value.first,
      };
      if (mounted) {
        setState(() {
          _errors = errors;
          _more = _more || errors.keys.any((key) => !_leading(widget.overview).any((measure) => measure.key == key));
          _error =
              [
                for (final MapEntry(:key, :value) in errors.entries)
                  if (!_fields.containsKey(key)) value,
              ].firstOrNull ??
              (errors.isEmpty ? failure.message : null);
        });
      }
    } on Failure catch (failure) {
      if (mounted) setState(() => _error = failureMessage(l10n, failure));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(Measure measure) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: Key('measure-${measure.key}'),
      controller: _fields[measure.key],
      enabled: !_saving,
      keyboardType: TextInputType.numberWithOptions(decimal: measure.decimals > 0),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: measure.label,
        suffixText: measure.unit,
        hintText: '${measure.number(measure.least)}–${measure.number(measure.most)}',
        errorText: _errors[measure.key],
        errorMaxLines: 3,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final leading = _leading(widget.overview);
    final rest = [
      for (final measure in widget.overview.measures)
        if (!leading.contains(measure)) measure,
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.progressRecord, style: textTheme.headlineSmall),
              if (widget.source.memberName case final name?) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.deskProgressRecordHelp(name),
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(l10n.progressDay),
                trailing: Text(dates.date(_day), style: textTheme.titleSmall),
                onTap: _saving ? null : () => unawaited(_pickDay()),
              ),
              if (_errors['taken_on'] case final error?)
                Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
              const SizedBox(height: 8),
              for (final measure in leading) _field(measure),
              if (rest.isNotEmpty)
                if (_more)
                  for (final measure in rest) _field(measure)
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _more = true),
                      icon: const Icon(Icons.expand_more_rounded),
                      label: Text(l10n.progressMore),
                    ),
                  ),
              TextField(
                key: const Key('measurement-note'),
                controller: _note,
                enabled: !_saving,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.progressNote),
              ),
              if (_error case final error?) ...[const SizedBox(height: 8), FormMessage(error)],
              const SizedBox(height: 16),
              PrimaryButton(
                label: l10n.progressSave,
                isLoading: _saving,
                onPressed: _values.isEmpty ? null : () => unawaited(_save()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
