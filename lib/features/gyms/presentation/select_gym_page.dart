import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/auth/session.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language.dart';

/// Shown after sign-in when the member's number belongs to several gyms,
/// and from the profile to switch. Each gym is drawn in its own colours.
class SelectGymPage extends ConsumerWidget {
  const SelectGymPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              // First after signing in, before there is a profile to set the
              // language in.
              if (!context.canPop()) ...[
                const Align(alignment: AlignmentDirectional.centerEnd, child: LanguageSwitch()),
                const SizedBox(height: 14),
              ],
              ScreenHeader(onBack: context.canPop() ? () => context.pop() : null, title: l10n.selectGymTitle),
              const SizedBox(height: 14),
              Text(l10n.selectGymSubtitle, style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 10),
              for (final organization in session.profile.organizations)
                OpenRow(
                  leading: GymAvatar(brand: Brand.of(organization), size: 48),
                  title: organization.name,
                  subtitle: organization.closed
                      ? l10n.gymClosedTag
                      : organization.paused
                      ? l10n.gymPausedTag
                      : organization.branding.contactPhone,
                  subtitleColor: organization.paused || organization.closed ? AppColors.attention : null,
                  trailing: organization.id == session.organizationId
                      ? const Icon(VoltIcons.check, size: 20, color: AppColors.success)
                      : null,
                  onTap: () async {
                    await ref.read(sessionControllerProvider.notifier).selectOrganization(organization.id);
                    if (context.mounted) context.go(AppRoutes.home);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
