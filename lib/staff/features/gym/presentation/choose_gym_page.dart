import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/desk_session.dart';

/// For staff who work at more than one gym.
class ChooseGymPage extends ConsumerWidget {
  const ChooseGymPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(deskSessionProvider);
    final gyms = session is DeskSignedIn ? session.gyms : const <DeskGym>[];
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
          children: [
            Semantics(header: true, child: Text(l10n.deskChooseGym, style: Theme.of(context).textTheme.headlineLarge)),
            const SizedBox(height: 18),
            for (final gym in gyms)
              OpenRow(
                leading: Initials(name: gym.name),
                title: gym.name,
                subtitle: gym.closed
                    ? l10n.gymClosedTag
                    : gym.paused
                    ? l10n.gymPausedTag
                    : null,
                subtitleColor: AppColors.attention,
                onTap: () => ref.read(deskSessionProvider.notifier).selectGym(gym),
              ),
          ],
        ),
      ),
    );
  }
}
