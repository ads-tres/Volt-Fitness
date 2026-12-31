import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/volt_icons.dart';
import '../../core/design/widgets/controls.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/failure_messages.dart';
import '../../core/localization/l10n.dart';

/// Asks why something is cancelled, then cancels it with [cancel]. The API's
/// refusal shows in the dialog. True once it is cancelled. The reason field
/// has the key `{name}-reason` and the button `confirm-{name}`; it and the
/// button to stop say [reasonLabel] and [keepLabel] when given.
Future<bool> askToCancel(
  BuildContext context, {
  required String name,
  required String title,
  required String body,
  required String confirmLabel,
  String? reasonLabel,
  String? keepLabel,
  required Future<void> Function(String reason) cancel,
}) async {
  final cancelled = await showDialog<bool>(
    context: context,
    builder: (context) => _CancelDialog(
      name: name,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      reasonLabel: reasonLabel ?? context.l10n.deskCancelReason,
      keepLabel: keepLabel ?? context.l10n.deskKeepMembership,
      cancel: cancel,
    ),
  );
  return cancelled ?? false;
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog({
    required this.name,
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.reasonLabel,
    required this.keepLabel,
    required this.cancel,
  });

  final String name;
  final String title;
  final String body;
  final String confirmLabel;
  final String reasonLabel;
  final String keepLabel;
  final Future<void> Function(String reason) cancel;

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();
  var _cancelling = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _cancelling = true;
      _error = null;
    });
    try {
      await widget.cancel(_reason.text);
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _cancelling = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(VoltIcons.closeCircle, color: AppColors.attention),
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.body),
          const SizedBox(height: 16),
          FieldLabel(
            widget.reasonLabel,
            child: TextField(
              key: Key('${widget.name}-reason'),
              controller: _reason,
              enabled: !_cancelling,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(counterText: '', errorText: _error, errorMaxLines: 3),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _cancelling ? null : () => Navigator.of(context).pop(false),
          child: Text(widget.keepLabel),
        ),
        FilledButton(
          key: Key('confirm-${widget.name}'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.attention),
          onPressed: _cancelling ? null : _cancel,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
