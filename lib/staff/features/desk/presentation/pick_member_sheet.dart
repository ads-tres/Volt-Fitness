import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../data/member_search.dart';

/// Finds a member by name or phone for the form underneath. Answers the one
/// tapped, or null when none was.
Future<DeskMember?> showPickMemberSheet(BuildContext context) =>
    showFormSheet<DeskMember>(context, const PickMemberSheet());

class PickMemberSheet extends ConsumerStatefulWidget {
  const PickMemberSheet({super.key, this.title, this.help, this.searchLabel, this.onPicked, this.otherChoice});

  /// What the member is chosen for; "Choose a member" without one.
  final String? title;
  final String? help;
  final String? searchLabel;

  /// Takes the member tapped, in place of closing the sheet with them.
  final ValueChanged<DeskMember>? onPicked;

  /// Another choice for what was typed, below the members found.
  final Widget? Function(String typed)? otherChoice;

  @override
  ConsumerState<PickMemberSheet> createState() => _PickMemberSheetState();
}

class _PickMemberSheetState extends ConsumerState<PickMemberSheet> {
  Timer? _debounce;
  var _typed = '';

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onTyped(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _typed = text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final otherChoice = widget.otherChoice?.call(_typed);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title ?? l10n.shopChooseMember, style: textTheme.titleLarge),
            if (widget.help case final help?) ...[
              const SizedBox(height: 6),
              Text(help, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 16),
            TextField(
              key: const Key('pick-member-search'),
              autofocus: true,
              onChanged: _onTyped,
              decoration: InputDecoration(
                labelText: widget.searchLabel ?? l10n.deskSearchMembers,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            ...switch (ref.watch(memberSearchProvider(_typed))) {
              AsyncData(value: []) when _typed.trim().length >= 2 && otherChoice == null => [
                Text(l10n.deskNoMembersFound, style: textTheme.bodyMedium),
              ],
              AsyncData(:final value) => [
                for (final member in value)
                  ListTile(
                    key: Key('pick-member-${member.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(member.name),
                    subtitle: Text([EthiopianPhone.format(member.phone), ?member.planName].join(' · ')),
                    onTap: () => switch (widget.onPicked) {
                      final onPicked? => onPicked(member),
                      null => Navigator.of(context).pop(member),
                    },
                  ),
              ],
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(memberSearchProvider(_typed)),
                ),
              ],
              _ => const [listLoading],
            },
            ?otherChoice,
          ],
        ),
      ),
    );
  }
}
