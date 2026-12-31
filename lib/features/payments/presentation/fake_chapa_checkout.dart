import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../domain/billing.dart';

/// Stands in for Chapa's checkout while dev builds run on the fake backend:
/// no web page, no money. Paying here tells the fake backend the member
/// paid, as Chapa's webhook would tell the API. Never shown in prod, so its
/// text is English only.
class FakeChapaCheckout extends ConsumerStatefulWidget {
  const FakeChapaCheckout({super.key, required this.attempt, required this.onPaid, required this.onCancel});

  final PaymentAttempt attempt;
  final VoidCallback onPaid;
  final VoidCallback onCancel;

  @override
  ConsumerState<FakeChapaCheckout> createState() => _FakeChapaCheckoutState();
}

class _FakeChapaCheckoutState extends ConsumerState<FakeChapaCheckout> {
  static const _methods = ['telebirr', 'CBE Birr', 'M-Pesa', 'Card'];
  var _method = _methods.first;
  var _paying = false;

  Future<void> _pay() async {
    setState(() => _paying = true);
    try {
      await ref.read(apiClientProvider).post('/dev/fake-chapa/${widget.attempt.id}/pay');
    } on Failure {
      // The result screen asks the API either way.
    }
    if (mounted) widget.onPaid();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final amount = widget.attempt.amount;
    final languageCode = ref.watch(languageCodeProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const NoticeBlock(
          icon: VoltIcons.info,
          title: 'Test checkout: the fake backend stands in for Chapa. No money moves.',
        ),
        const SizedBox(height: 22),
        Text(brand.name, style: textTheme.bodySmall),
        const SizedBox(height: 4),
        BigAmount(number: amount.number(languageCode), unit: amount.unit(languageCode)),
        const SizedBox(height: 14),
        for (final method in _methods)
          ChoiceRow(title: method, selected: _method == method, onTap: () => setState(() => _method = method)),
        const SizedBox(height: 20),
        PrimaryButton(label: 'Pay with $_method', isLoading: _paying, onPressed: () => unawaited(_pay())),
        const SizedBox(height: 8),
        PrimaryButton(label: 'Cancel payment', tone: ButtonTone.quiet, onPressed: widget.onCancel),
      ],
    );
  }
}
