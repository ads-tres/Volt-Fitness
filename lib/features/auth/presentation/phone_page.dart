import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/config/env.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/balanced_text.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language.dart';
import '../../../core/network/fake_backend.dart';
import 'sign_in_controller.dart';
import 'sign_in_messages.dart';

/// Step one of sign-in: the member's phone number. Always drawn in Volt's
/// brand, since no gym is known yet.
class PhonePage extends ConsumerStatefulWidget {
  const PhonePage({super.key});

  @override
  ConsumerState<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends ConsumerState<PhonePage> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();
    final sent = await ref.read(signInControllerProvider.notifier).requestCode(_phone.text);
    if (sent && mounted) await context.push(AppRoutes.verify);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(signInControllerProvider);
    final problem = state.problem;

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: AlignmentDirectional.centerEnd, child: LanguageSwitch()),
                  const SizedBox(height: 20),
                  Center(
                    child: Dial(
                      // Smaller where the button would be off a short phone.
                      size: constraints.maxHeight < 700 ? 176 : 228,
                      total: Dial.most,
                      left: Dial.most,
                      mark: const Size(6, 20),
                      semanticLabel: 'Volt',
                      child: Image.asset('assets/brand/volt_mark_red.png', width: 84, height: 78),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    header: true,
                    child: Text(l10n.welcomeTitle, textAlign: TextAlign.center, style: textTheme.headlineLarge),
                  ),
                  const SizedBox(height: 8),
                  BalancedText(
                    l10n.welcomeSubtitle,
                    style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 30),
                  FieldLabel(
                    l10n.phoneLabel,
                    child: TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                        LengthLimitingTextInputFormatter(16),
                      ],
                      style: textTheme.titleMedium?.copyWith(fontSize: 17),
                      onChanged: (_) => ref.read(signInControllerProvider.notifier).clearProblem(),
                      onSubmitted: (_) => _continue(),
                      decoration: InputDecoration(
                        hintText: '0911 23 45 67',
                        prefixIcon: const Icon(VoltIcons.phone, size: 22),
                        errorText: problem == null ? null : '',
                        errorStyle: const TextStyle(height: 0, fontSize: 0),
                      ),
                    ),
                  ),
                  if (problem != null) ...[const SizedBox(height: 8), FormMessage(signInProblemText(l10n, problem))],
                  const SizedBox(height: 14),
                  PrimaryButton(label: l10n.continueButton, isLoading: state.isBusy, onPressed: _continue),
                  const SizedBox(height: 16),
                  Text(l10n.smsNotice, textAlign: TextAlign.center, style: textTheme.bodySmall),
                  if (ref.watch(envProvider).usesFakeBackend) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.testModeNotice(FakeBackend.validCode),
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
