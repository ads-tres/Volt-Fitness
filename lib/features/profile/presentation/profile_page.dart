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
import '../../../core/design/widgets/member_photo.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/device/app_info.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language.dart';
import '../../../core/time/date_text.dart';
import '../../../core/utils/ethiopian_phone.dart';
import '../../auth/presentation/sign_out.dart';
import '../../referrals/data/referrals_repository.dart';
import '../data/my_data.dart';
import '../data/my_photo.dart';
import 'calendar_sheet.dart';
import 'my_photo_sheet.dart';

/// The member, their gym, their settings and sign-out.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final appInfo = ref.watch(appInfoProvider);
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();
    final user = session.profile.user;
    final contactPhone = session.organization?.branding.contactPhone;
    final canRefer = ref.watch(referralsProvider).value?.isOffered ?? false;

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: ListView(
          key: const Key('profile'),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Center(
              child: Semantics(
                button: true,
                label: l10n.photoChange,
                child: InkWell(
                  key: const Key('my-photo'),
                  customBorder: const CircleBorder(),
                  onTap: () => showMyPhotoSheet(context, hasPhoto: ref.read(myPhotoUrlProvider).value != null),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      MemberPhoto(
                        url: ref.watch(myPhotoUrlProvider).value,
                        size: 80,
                        fallback: Initials(name: user.name ?? '', size: 80),
                      ),
                      PositionedDirectional(
                        end: -4,
                        bottom: -2,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.press,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.page, width: 2),
                          ),
                          child: const Icon(VoltIcons.camera, size: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (user.name case final name?)
              Semantics(
                header: true,
                child: Text(name, textAlign: TextAlign.center, style: textTheme.headlineSmall),
              ),
            const SizedBox(height: 2),
            Text(
              EthiopianPhone.format(user.phone),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            LineRow(
              lineAbove: true,
              child: Row(
                children: [
                  GymAvatar(brand: brand),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(brand.name, style: textTheme.titleSmall),
                        if (contactPhone != null) Text('${l10n.frontDesk} · $contactPhone', style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  if (session.profile.organizations.length > 1) ...[
                    const SizedBox(width: 12),
                    PrimaryButton(
                      label: l10n.switchGym,
                      tone: ButtonTone.quiet,
                      compact: true,
                      onPressed: () => context.push(AppRoutes.selectGym),
                    ),
                  ],
                ],
              ),
            ),
            SettingRow(
              key: const Key('language'),
              icon: VoltIcons.globe,
              label: l10n.language,
              value: languageName(context, ref),
              onTap: () => showLanguageSheet(context),
            ),
            SettingRow(
              icon: VoltIcons.calendar,
              label: l10n.calendar,
              value: calendarName(l10n, ref.watch(calendarProvider)),
              onTap: () => showCalendarSheet(context),
            ),
            SettingRow(icon: VoltIcons.clock, label: l10n.branchesTitle, onTap: () => context.go(AppRoutes.branches)),
            SettingRow(
              icon: VoltIcons.bell,
              label: l10n.notificationsTitle,
              onTap: () => context.go(AppRoutes.notificationSettings),
            ),
            SettingRow(icon: VoltIcons.phone, label: l10n.devices, onTap: () => context.go(AppRoutes.devices)),
            // Only while the gym gives something for a friend.
            if (canRefer)
              SettingRow(
                key: const Key('refer-friend'),
                icon: VoltIcons.gift,
                label: l10n.referTitle,
                onTap: () => context.go(AppRoutes.refer),
              ),
            SettingRow(
              key: const Key('my-data'),
              icon: VoltIcons.download,
              label: l10n.myData,
              line: false,
              onTap: () => _downloadMyData(context, ref),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => signOut(ref),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(l10n.signOut, style: textTheme.titleSmall),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.appVersion(appInfo.version, appInfo.buildNumber),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Fetches the member's data and opens the share sheet for it; a refusal
/// (3 an hour) shows the API's words.
Future<void> _downloadMyData(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  // Each message replaces the last at once, so taps in a row don't queue.
  final messenger = ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.myDataHint)));
  try {
    await ref.read(myDataSharerProvider)();
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.myDataReady)));
  } on Failure catch (failure) {
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message ?? failureMessage(l10n, failure))));
  }
}
