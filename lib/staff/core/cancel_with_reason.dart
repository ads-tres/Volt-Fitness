import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/failure_messages.dart';
import '../../core/localization/l10n.dart';

/// Asks why something is cancelled, then cancels it with [cancel]. The API's
/// refusal shows in the dialog. True once it is cancelled. The reason field
/// has the key `{name}-reason` and the button `confirm-{name}`.
Future<bool> askToCancel(
  BuildContext context, {
  required String name,
  required String title,
  required String body,
  required String confirmLabel,
  required Future<void> Function(String reason) cancel,
}) async {
  final cancelled = await showDialog<bool>(
    context: context,
    builder: (context) =>
        _CancelDialog(name: name, title: title, body: body, confirmLabel: confirmLabel, cancel: cancel),
  );
  return cancelled ?? false;
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog({
    required this.name,
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.cancel,
  });

  final String name;
  final String title;
  final String body;
  final String confirmLabel;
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
    final l10n = context.l10n;
    return AlertDialog(
      icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.body),
          const SizedBox(height: 16),
          TextField(
            key: Key('${widget.name}-reason'),
            controller: _reason,
            enabled: !_cancelling,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.deskCancelReason,
              counterText: '',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _cancelling ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.deskKeepMembership),
        ),
        FilledButton(
          key: Key('confirm-${widget.name}'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _cancelling ? null : _cancel,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
