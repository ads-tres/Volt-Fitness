import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/balanced_text.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/paper.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/language.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/money/money.dart';
import '../../../core/money/payment_methods.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';

/// The welcome pages before the first sign-in: a photo per page fading into
/// white, with a piece of the app on it, and a round button in a dial that
/// fills as the pages go by.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _pages = PageController();
  var _index = 0;

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// The router moves on to sign-in once this is recorded.
  Future<void> _finish() => ref.read(onboardingDoneProvider.notifier).complete();

  void _next() {
    if (_isLast) {
      unawaited(_finish());
    } else {
      unawaited(_pages.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The photos run under the status bar.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.page,
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) => _SlideView(slide: _slides[index]),
                  ),
                ),
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 20),
                  child: _NextButton(
                    label: _isLast ? l10n.getStarted : l10n.next,
                    page: _index + 1,
                    pages: _slides.length,
                    onTap: _next,
                  ),
                ),
              ],
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 24, end: 14, top: 10),
                child: Row(
                  children: [
                    Image.asset('assets/brand/volt_mark_white.png', width: 32, height: 30),
                    const Spacer(),
                    const LanguageSwitch(onPhoto: true),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _finish,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        l10n.skip,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A photo as the design crops it: how wide it is drawn and where its left
/// and top edges are, as shares of the page's width.
final class _Crop {
  const _Crop({required this.width, this.left = 0, this.top = 0});

  final double width;
  final double left;
  final double top;
}

final class _Slide {
  const _Slide({required this.photo, required this.crop, required this.title, required this.body, required this.piece});

  final String photo;
  final _Crop crop;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) body;

  /// The piece of the app on the photo.
  final Widget piece;
}

final _slides = [
  _Slide(
    photo: 'assets/photos/onboarding_train.jpg',
    crop: const _Crop(width: 480 / 390, top: -34 / 390),
    title: (l10n) => l10n.onboardingTrainTitle,
    body: (l10n) => l10n.onboardingTrainBody,
    piece: const _DaysPiece(),
  ),
  _Slide(
    photo: 'assets/photos/onboarding_check_in.jpg',
    crop: const _Crop(width: 480 / 390, left: -47 / 390),
    title: (l10n) => l10n.onboardingCheckInTitle,
    body: (l10n) => l10n.onboardingCheckInBody,
    piece: const _CheckedInPiece(),
  ),
  _Slide(
    photo: 'assets/photos/onboarding_renew.jpg',
    crop: const _Crop(width: 460 / 390, left: -70 / 390),
    title: (l10n) => l10n.onboardingRenewTitle,
    body: (l10n) => l10n.onboardingRenewBody,
    piece: const _PaidPiece(),
  ),
];

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          // Gives way to the words on a short phone or at large text.
          Flexible(
            child: SizedBox(
              height: max(constraints.maxWidth * 500 / 390, constraints.maxHeight * 0.68),
              width: double.infinity,
              child: _Photo(slide: slide),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
            child: Column(
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    slide.title(l10n),
                    textAlign: TextAlign.center,
                    style: textTheme.headlineLarge?.copyWith(fontSize: 32, height: 38 / 32),
                  ),
                ),
                const SizedBox(height: 10),
                BalancedText(slide.body(l10n), style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final page = constraints.maxWidth;
      final top = page * slide.crop.top;
      final width = page * slide.crop.width;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: page * slide.crop.left,
            top: top,
            width: width,
            height: max(width * 4 / 3, constraints.maxHeight - top),
            child: Image.asset(slide.photo, fit: BoxFit.cover),
          ),
          // Keeps the status bar and the buttons over the photo readable.
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 150,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.45, 1],
                  colors: [Color(0x9E16181E), Color(0x6116181E), Color(0x0016181E)],
                ),
              ),
            ),
          ),
          // Fades the photo into the page.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 270,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.22, 0.48, 0.74, 0.92],
                  colors: [Color(0x00FFFFFF), Color(0x29FFFFFF), Color(0x8CFFFFFF), Color(0xE6FFFFFF), AppColors.page],
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 10,
            child: Center(
              // Part of the picture: it needn't grow with the text.
              child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: slide.piece),
            ),
          ),
        ],
      );
    },
  );
}

/// "18 days left" on its dial.
class _DaysPiece extends StatelessWidget {
  const _DaysPiece();

  @override
  Widget build(BuildContext context) => Container(
    width: 176,
    height: 176,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.page,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFDCDDE3)),
    ),
    child: Dial(
      size: 152,
      total: 30,
      left: 18,
      child: DialNumber('18', size: 50, label: context.l10n.daysLeftWord(18)),
    ),
  );
}

/// "Checked in 6:42 AM".
class _CheckedInPiece extends ConsumerWidget {
  const _CheckedInPiece();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsetsDirectional.only(start: 11, end: 24),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadii.sheet),
        border: Border.all(color: const Color(0xFFDCDDE3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
            child: const Icon(VoltIcons.check, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Flexible(child: Text(context.l10n.visitCheckedIn, style: textTheme.titleMedium)),
          const SizedBox(width: 12),
          Text(
            ref.watch(dateTextProvider).time(DateTime(2026, 12, 19, 6, 42)),
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// A paid receipt.
class _PaidPiece extends ConsumerWidget {
  const _PaidPiece();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return TornPaper(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 192, maxWidth: 240),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusText.success(l10n.invoiceStatusPaid, icon: VoltIcons.check),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                const Money(150000, 'ETB').format(ref.watch(languageCodeProvider)),
                style: textTheme.headlineLarge?.copyWith(fontSize: 32, height: 38 / 32),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${paymentMethodName(l10n, 'telebirr')} · '
              '${ref.watch(dateTextProvider).dayMonth(const LocalDate(2026, 12, 19))}',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// An arrow in the gym's colour inside a dial that fills page by page, with
/// what it does under it.
class _NextButton extends StatelessWidget {
  const _NextButton({required this.label, required this.page, required this.pages, required this.onTap});

  final String label;
  final int page;
  final int pages;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Semantics(
      button: true,
      value: context.l10n.onboardingPage(page, pages),
      child: InkResponse(
        onTap: onTap,
        radius: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Dial(
              size: 88,
              total: Dial.most,
              left: Dial.most * page ~/ pages,
              offColor: const Color(0xFFD3D5DC),
              mark: const Size(3, 9),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(color: brand.primary, shape: BoxShape.circle),
                child: Icon(VoltIcons.next, size: 24, color: brand.onPrimary),
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}
