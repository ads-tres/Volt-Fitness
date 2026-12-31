import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/day_switcher.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/desk_training_repository.dart';
import '../domain/desk_training.dart';
import 'member_training_tile.dart';
import 'session_card.dart';

/// Personal training: the sessions of a day, with what waits for an answer
/// or a mark, and everyone's training running now. A trainer sees their own.
/// The API doesn't tell a session's branch, so staff of several branches see
/// all of theirs.
class TrainingPage extends StatelessWidget {
  const TrainingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: PageBar(
          title: l10n.trainingTitle,
          bottom: PageTabs(
            tabs: [
              Tab(text: l10n.trainingSessionsTitle),
              Tab(text: l10n.deskMembersTraining),
            ],
          ),
        ),
        body: const TabBarView(children: [_Sessions(), _CurrentTraining()]),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(top: 22), child: SectionHeader(text, space: 4));
}

class _Sessions extends ConsumerStatefulWidget {
  const _Sessions();

  @override
  ConsumerState<_Sessions> createState() => _SessionsState();
}

class _SessionsState extends ConsumerState<_Sessions> {
  /// Null is today, also once midnight has passed.
  LocalDate? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final LocalDate day = _chosen ?? ref.watch(todayProvider);
    final sessions = ref.watch(daySessionsProvider(day));
    // Not loaded, it is left out: the day's sessions say what went wrong.
    final waiting = ref.watch(waitingSessionsProvider).value;

    Widget card(DeskTrainingSession session, {bool showDay = false}) => SessionCard(
      session: session,
      showDay: showDay,
      onTap: () => unawaited(context.push(StaffRoutes.memberTraining(session.trainingId))),
    );

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(waitingSessionsProvider);
        await ref.refresh(daySessionsProvider(day).future).then((_) {}, onError: (_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          DaySwitcher(day: _chosen, onChanged: (day) => setState(() => _chosen = day)),
          if (waiting != null && waiting.asked.isNotEmpty) ...[
            _Heading(l10n.deskSessionsAsked),
            for (final session in waiting.asked) card(session, showDay: true),
          ],
          const SizedBox(height: 22),
          SectionHeader(
            l10n.trainingSessionsTitle,
            space: 4,
            action: DayPicker(name: 'sessions', day: _chosen, onChanged: (day) => setState(() => _chosen = day)),
          ),
          ...switch (sessions) {
            AsyncData(value: []) => [EmptyNote(l10n.deskSessionsNoneThisDay)],
            AsyncData(:final value) => [for (final session in value) card(session)],
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref
                  ..invalidate(daySessionsProvider(day))
                  ..invalidate(waitingSessionsProvider),
              ),
            ],
            _ => const [listLoading],
          },
          if (waiting != null && waiting.toMark.isNotEmpty) ...[
            _Heading(l10n.deskSessionsToMark),
            for (final session in waiting.toMark) card(session, showDay: true),
          ],
          const SizedBox(height: 22),
          SettingRow(
            key: const Key('trainer-hours'),
            icon: VoltIcons.clock,
            label: l10n.deskTrainerHours,
            lineAbove: true,
            onTap: () => unawaited(context.push(StaffRoutes.trainerHours)),
          ),
        ],
      ),
    );
  }
}

class _CurrentTraining extends ConsumerWidget {
  const _CurrentTraining();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final training = ref.watch(currentTrainingProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(currentTrainingProvider.future).then((_) {}, onError: (_) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: switch (training) {
          AsyncData(value: []) => [EmptyNote(context.l10n.deskMembersTrainingNone)],
          AsyncData(:final value) => [
            for (final each in value)
              MemberTrainingTile(
                key: Key('training-${each.id}'),
                training: each,
                showMember: true,
                onTap: () => unawaited(context.push(StaffRoutes.memberTraining(each.id))),
              ),
          ],
          AsyncError(:final error) => [
            LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(currentTrainingProvider),
            ),
          ],
          _ => const [listLoading],
        },
      ),
    );
  }
}
