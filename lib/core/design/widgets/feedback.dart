import 'package:material_ui/material_ui.dart';

import '../../errors/failure.dart';
import '../../errors/failure_messages.dart';
import '../../localization/l10n.dart';
import '../tokens.dart';
import '../volt_icons.dart';
import 'controls.dart';

/// Shown when a load failed and there is nothing cached to show instead.
class LoadFailedCard extends StatelessWidget {
  const LoadFailedCard({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        children: [
          Text(l10n.loadFailed, textAlign: TextAlign.center, style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            failureMessage(l10n, failure),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: l10n.retry, onPressed: onRetry, tone: ButtonTone.quiet, compact: true),
        ],
      ),
    );
  }
}

/// A list with nothing in it yet.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key}) : inSection = false;

  /// Small, as one of several sections with nothing in it.
  const EmptyNote.inSection(this.text, {super.key}) : inSection = true;

  final String text;
  final bool inSection;

  @override
  Widget build(BuildContext context) => inSection
      ? _small(context)
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
        );

  Widget _small(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
  );
}

/// Loading, where what loads will be.
class LoadingNote extends StatelessWidget {
  const LoadingNote({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(40),
    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
  );
}

/// Something the page has to say before its own content, in a soft block:
/// amber when it needs doing something about, grey when it only informs.
class NoticeBlock extends StatelessWidget {
  const NoticeBlock({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.below,
    this.quiet = false,
  });

  final IconData icon;
  final String title;
  final String? body;

  /// At the end, such as a button.
  final Widget? action;

  /// Under the text, for a button that needs the room.
  final Widget? below;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: quiet ? AppColors.press : AppColors.attentionTint,
        borderRadius: BorderRadius.circular(AppRadii.block),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 14, 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: quiet ? AppColors.textSecondary : AppColors.attention),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: body == null ? textTheme.labelLarge : textTheme.titleSmall),
                  if (body case final body?) ...[
                    const SizedBox(height: 2),
                    Text(body, style: textTheme.bodySmall?.copyWith(color: AppColors.ink)),
                  ],
                  if (below case final below?) ...[const SizedBox(height: 12), below],
                ],
              ),
            ),
            if (action case final action?) ...[const SizedBox(width: 12), action],
          ],
        ),
      ),
    );
  }
}

/// A slim note that the screen shows the last copy because a refresh failed.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key});

  @override
  Widget build(BuildContext context) =>
      NoticeBlock(icon: VoltIcons.offline, title: context.l10n.offlineNotice, quiet: true);
}

/// A photo with what it explains under it, for a state with nothing else to
/// show, such as no plan or a QR that needs setting up.
class PhotoMessageCard extends StatelessWidget {
  const PhotoMessageCard({super.key, required this.photo, required this.title, required this.body, this.action});

  /// An asset path under `assets/photos/`.
  final String photo;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.block),
          child: Image.asset(photo, height: 220, fit: BoxFit.cover),
        ),
        const SizedBox(height: 22),
        Text(title, textAlign: TextAlign.center, style: textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
        if (action case final action?) ...[const SizedBox(height: 22), action],
      ],
    );
  }
}
