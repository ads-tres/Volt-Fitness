import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/session.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/balanced_text.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language.dart';
import '../../../core/utils/ethiopian_phone.dart';
import '../../auth/presentation/sign_out.dart';

/// The code was right, but no gym has this number. Members are registered
/// by their gym, so the way forward is the front desk or another number.
class NoGymPage extends ConsumerWidget {
  const NoGymPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final phone = switch (ref.watch(sessionControllerProvider)) {
      SignedIn(:final profile) => EthiopianPhone.format(profile.user.phone),
      SignedOut() => '',
    };

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                const Align(alignment: AlignmentDirectional.centerEnd, child: LanguageSwitch()),
                const Spacer(),
                Center(
                  child: Dial(size: 136, total: Dial.most, left: 0, child: const Icon(VoltIcons.search, size: 40)),
                ),
                const SizedBox(height: 28),
                Text(l10n.noGymTitle, textAlign: TextAlign.center, style: textTheme.headlineLarge),
                const SizedBox(height: 10),
                BalancedText(
                  l10n.noGymMessage(phone),
                  style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                ),
                const Spacer(),
                PrimaryButton(label: l10n.useAnotherNumber, onPressed: () => signOut(ref)),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
