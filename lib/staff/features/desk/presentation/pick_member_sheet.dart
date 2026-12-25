import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    showFormSheet<DeskMember>(context, const _PickMemberSheet());

class _PickMemberSheet extends ConsumerStatefulWidget {
  const _PickMemberSheet();

  @override
  ConsumerState<_PickMemberSheet> createState() => _PickMemberSheetState();
}

class _PickMemberSheetState extends ConsumerState<_PickMemberSheet> {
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.shopChooseMember, style: textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              key: const Key('pick-member-search'),
              autofocus: true,
              onChanged: _onTyped,
              decoration: InputDecoration(
                labelText: l10n.deskSearchMembers,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            ...switch (ref.watch(memberSearchProvider(_typed))) {
              AsyncData(value: []) when _typed.trim().length >= 2 => [
                Text(l10n.deskNoMembersFound, style: textTheme.bodyMedium),
              ],
              AsyncData(:final value) => [
                for (final member in value)
                  ListTile(
                    key: Key('pick-member-${member.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(member.name),
                    subtitle: Text([EthiopianPhone.format(member.phone), ?member.planName].join(' · ')),
                    onTap: () => Navigator.of(context).pop(member),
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
          ],
        ),
      ),
    );
  }
}
