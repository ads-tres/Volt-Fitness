import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/photos/photo_picker.dart';
import '../data/member_photo_repository.dart';
import '../data/member_search.dart';
import '../../../../core/design/widgets/sheet.dart';

/// Take a member's photo at the desk, or remove the one there. The photo
/// is kept at every gym where their phone is registered.
Future<void> showMemberPhotoSheet(BuildContext context, DeskMember member, {required VoidCallback onChanged}) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showAppSheet<void>(
    context,
    builder: (context) => _MemberPhotoSheet(member: member, onChanged: onChanged),
  );
}

class _MemberPhotoSheet extends ConsumerWidget {
  const _MemberPhotoSheet({required this.member, required this.onChanged});

  final DeskMember member;
  final VoidCallback onChanged;

  /// Closes the sheet, then runs [action] with the app's providers, which
  /// outlive the sheet.
  Future<void> _run(
    BuildContext context,
    Future<void> Function(MemberPhotoRepository photos) action,
    String done,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final container = ProviderScope.containerOf(context, listen: false);
    Navigator.of(context).pop();
    try {
      await action(container.read(memberPhotoRepositoryProvider));
      onChanged();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on ValidationFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(failure.fieldErrors['photo']?.firstOrNull ?? failure.message ?? failureMessage(l10n, failure)),
        ),
      );
    } on Failure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SheetFrame(
      title: member.name,
      children: [
        TileLine(
          child: ListTile(
            leading: const Icon(VoltIcons.camera),
            title: Text(l10n.photoTake),
            onTap: () async {
              final photo = await ref.read(photoPickerProvider).take();
              if (photo == null || !context.mounted) return;
              unawaited(_run(context, (photos) => photos.upload(member.id, photo), l10n.deskPhotoSaved(member.name)));
            },
          ),
        ),
        if (member.photoUrl != null)
          TileLine(
            child: ListTile(
              leading: const Icon(VoltIcons.trash),
              title: Text(l10n.photoRemove),
              onTap: () =>
                  unawaited(_run(context, (photos) => photos.remove(member.id), l10n.deskPhotoRemoved(member.name))),
            ),
          ),
      ],
    );
  }
}
