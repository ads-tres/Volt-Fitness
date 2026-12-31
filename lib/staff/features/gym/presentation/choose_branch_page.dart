import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/brand.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/desk_session.dart';
import '../data/branches_repository.dart';

/// Which branch's door this phone is at. A staff member at one branch has
/// it chosen for them.
class ChooseBranchPage extends ConsumerWidget {
  const ChooseBranchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(deskSessionProvider);
    ref.listen(deskBranchesProvider, (_, next) {
      if (next.value case [final only]) ref.read(deskSessionProvider.notifier).selectBranch(only);
    });
    final textTheme = Theme.of(context).textTheme;
    final gym = session is DeskSignedIn ? session.gym : null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
          children: [
            if (gym != null) ...[
              Text(gym.name, style: textTheme.labelLarge?.copyWith(color: context.brand.primary)),
              const SizedBox(height: 8),
            ],
            Semantics(header: true, child: Text(l10n.deskChooseBranch, style: textTheme.headlineLarge)),
            const SizedBox(height: 18),
            switch (ref.watch(deskBranchesProvider)) {
              AsyncData(value: []) => EmptyNote(l10n.deskNoBranches),
              AsyncData(:final value) => Column(
                children: [
                  for (final branch in value)
                    OpenRow(
                      leading: const IconCircle(icon: VoltIcons.pin),
                      title: branch.name,
                      onTap: () => ref.read(deskSessionProvider.notifier).selectBranch(branch),
                    ),
                ],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(deskBranchesProvider),
              ),
              _ => const LoadingNote(),
            },
            if (session case DeskSignedIn(gyms: [_, _, ...])) ...[
              const SizedBox(height: 22),
              PrimaryButton(
                label: l10n.deskChooseGym,
                icon: VoltIcons.swap,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: () => ref.read(deskSessionProvider.notifier).chooseAgain(gym: true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
