import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';

/// Asks once more before answering or taking back what someone asked for, or
/// before changing their shifts and times, with a note when [asksWhy], which
/// they can't leave out when it [needsNote]. The API's refusal shows in the
/// dialog; [forbidden] says it when they may no longer answer. True once
/// [answer] is done. The button has the key
/// `confirm-{name}`, and the note `{name}-note`.
Future<bool> askToAnswer(
  BuildContext context, {
  required String name,
  required String title,
  required List<String> body,
  required String confirmLabel,
  required Future<void> Function(String? note) answer,
  bool asksWhy = false,
  String? noteLabel,
  String? noteHelp,
  bool needsNote = false,
  bool isRefusal = false,
  String? forbidden,
}) async {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  final done = await showDialog<bool>(
    context: context,
    builder: (context) => _AnswerDialog(
      name: name,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      answer: answer,
      asksWhy: asksWhy,
      noteLabel: noteLabel,
      noteHelp: noteHelp,
      needsNote: needsNote,
      isRefusal: isRefusal,
      forbidden: forbidden,
    ),
  );
  return done ?? false;
}

class _AnswerDialog extends StatefulWidget {
  const _AnswerDialog({
    required this.name,
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.answer,
    required this.asksWhy,
    required this.noteLabel,
    required this.noteHelp,
    required this.needsNote,
    required this.isRefusal,
    required this.forbidden,
  });

  final String name;
  final String title;
  final List<String> body;
  final String confirmLabel;
  final Future<void> Function(String? note) answer;
  final bool asksWhy;
  final String? noteLabel;
  final String? noteHelp;
  final bool needsNote;
  final bool isRefusal;
  final String? forbidden;

  @override
  State<_AnswerDialog> createState() => _AnswerDialogState();
}

class _AnswerDialogState extends State<_AnswerDialog> {
  final _note = TextEditingController();
  var _answering = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _answer() async {
    final l10n = context.l10n;
    setState(() {
      _answering = true;
      _error = null;
    });
    try {
      await widget.answer(widget.asksWhy ? _note.text : null);
      // Closed while it was being sent, there is no dialog left to close.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _answering = false;
        _error = switch (failure) {
          ForbiddenFailure(code: null) => widget.forbidden ?? refusalMessage(l10n, failure),
          _ => refusalMessage(l10n, failure),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, line) in widget.body.indexed) ...[if (index > 0) const SizedBox(height: 8), Text(line)],
          if (widget.asksWhy) ...[
            const SizedBox(height: 16),
            FieldLabel(
              widget.noteLabel ?? l10n.requestWhy,
              child: TextField(
                key: Key('${widget.name}-note'),
                controller: _note,
                enabled: !_answering,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                onChanged: widget.needsNote ? (_) => setState(() {}) : null,
                decoration: InputDecoration(
                  helperText: widget.noteHelp ?? l10n.requestWhySeen,
                  helperMaxLines: 3,
                  counterText: '',
                ),
              ),
            ),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(error, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.attention)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _answering ? null : () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: Key('confirm-${widget.name}'),
          style: widget.isRefusal ? FilledButton.styleFrom(backgroundColor: AppColors.attention) : null,
          onPressed: _answering || (widget.needsNote && _note.text.trim().isEmpty) ? null : _answer,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
