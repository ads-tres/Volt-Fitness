import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/branch_rules.dart';
import '../../../core/cancel_booked.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_classes_repository.dart';
import '../domain/desk_class.dart';
import 'book_member_sheet.dart';
import 'classes_page.dart';

/// One group class with its members. Before it starts, the desk books
/// members and gives up places; once it has started, it marks who came.
class ClassPage extends ConsumerStatefulWidget {
  const ClassPage({super.key, required this.classId});

  final int classId;

  @override
  ConsumerState<ClassPage> createState() => _ClassPageState();
}

class _ClassPageState extends ConsumerState<ClassPage> {
  /// Shows the marking buttons when the class starts while the page is open.
  Timer? _atStart;

  /// The place being changed, or 0 for the whole class.
  int? _busy;

  @override
  void dispose() {
    _atStart?.cancel();
    super.dispose();
  }

  DeskClassNotifier get _notifier => ref.read(deskClassProvider(widget.classId).notifier);

  void _watchForStart(DeskClass groupClass) {
    _atStart?.cancel();
    final wait = groupClass.startsIn(ref.read(serverClockProvider).now());
    if (wait <= Duration.zero || wait > const Duration(hours: 24)) return;
    _atStart = Timer(wait + const Duration(seconds: 1), () {
      if (mounted) setState(() {});
    });
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Runs [change] on the class. A refusal says why and loads it again, as
  /// someone else has likely changed it.
  Future<DeskClass?> _change(int busy, Future<DeskClass> Function(DeskClassNotifier notifier) change) async {
    final l10n = context.l10n;
    setState(() => _busy = busy);
    try {
      return await change(_notifier);
    } on Failure catch (failure) {
      if (!mounted) return null;
      _say(refusalMessage(l10n, failure));
      if (failure is ValidationFailure) ref.invalidate(deskClassProvider(widget.classId));
      return null;
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _book(DeskClass groupClass) async {
    final l10n = context.l10n;
    final place = await showBookMemberSheet(context, groupClass);
    if (place == null || !mounted) return;
    _say(
      place.status == DeskPlaceStatus.waiting
          ? l10n.deskClassMemberWaiting(place.memberName)
          : l10n.deskClassMemberBooked(place.memberName),
    );
  }

  Future<void> _giveUp(DeskPlace shown) async {
    final l10n = context.l10n;
    var place = shown;
    final waiting = place.status == DeskPlaceStatus.waiting;
    if (!waiting) {
      // It may have got too late to be free since the page loaded.
      final read = await _change(place.id, (notifier) => notifier.reload());
      if (read == null || !mounted) return;
      final now = read.places.where((each) => each.id == place.id).firstOrNull;
      if (now == null) return _say(l10n.deskClassGivenUp(place.memberName));
      if (read.hasStarted(ref.read(serverClockProvider).now())) return;
      place = now;
    }
    final fee = place.cancelFeeNow;
    final charge = await askToCancelForMember(
      context,
      title: waiting ? l10n.deskClassTakeOffTitle(place.memberName) : l10n.deskClassGiveUpTitle(place.memberName),
      body: waiting ? l10n.deskClassTakeOffBody : l10n.deskClassGiveUpBody,
      keepLabel: l10n.deskKeepMembership,
      confirmLabel: waiting ? l10n.deskClassTakeOffList : l10n.deskClassGiveUp,
      confirmKey: const Key('confirm-give-up'),
      fee: fee,
    );
    if (charge == null || !mounted) return;
    final before = ref.read(deskClassProvider(widget.classId)).value?.waitingList ?? const [];
    final changed = await _change(place.id, (notifier) => notifier.giveUp(place.id, chargeFee: charge));
    if (changed == null || !mounted) return;
    // Whoever waited and now has a place got this one.
    final next = [
      for (final waited in before)
        if (waited.id != place.id && changed.placeOf(waited.memberId)?.status == DeskPlaceStatus.booked) waited,
    ].firstOrNull;
    _say(
      [
        waiting
            ? l10n.deskClassTakenOff(place.memberName)
            : next == null
            ? l10n.deskClassGivenUp(place.memberName)
            : l10n.deskClassPassedOn(place.memberName, next.memberName),
        if (fee != null) lateFeeSaid(l10n, fee, charged: charge),
      ].join(' '),
    );
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final cancelled = await askToCancel(
      context,
      name: 'cancel-class',
      title: l10n.deskCancelClassTitle,
      body: l10n.deskCancelClassBody,
      confirmLabel: l10n.deskCancelClass,
      cancel: _notifier.cancel,
    );
    if (cancelled && mounted) _say(l10n.deskClassCancelled);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = deskClassProvider(widget.classId);
    final groupClass = ref.watch(provider);
    ref.listen(provider, (_, next) {
      if (next case AsyncData(:final value)) _watchForStart(value);
    });
    return Scaffold(
      appBar: AppBar(title: Text(groupClass.value?.name ?? l10n.deskClassTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (groupClass) {
            AsyncData(:final value) => _content(value),
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  List<Widget> _content(DeskClass groupClass) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final roles = ref.watch(deskRolesProvider);
    final started = groupClass.hasStarted(ref.read(serverClockProvider).now());
    final mayRun = roles.mayRunClasses && !groupClass.cancelled;
    final taken = groupClass.taken;
    final waitingList = groupClass.waitingList;
    final notMarked = groupClass.count(DeskPlaceStatus.booked);
    final noShowFee = groupClass.branchId == null || !mayRun || !started || taken.isEmpty
        ? null
        : ref.watch(branchRulesProvider(groupClass.branchId!)).value?.classNoShowFee;
    return [
      Text(
        l10n.sessionWhen(
          dates.weekdayDate(groupClass.startsAt.date),
          dates.time(groupClass.startsAt.wallClock),
          groupClass.minutes,
        ),
        style: textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      Text(
        [
          if (groupClass.trainerName case final trainer?) l10n.trainingWith(trainer) else l10n.deskClassNoTrainer,
          ?groupClass.room,
          groupClass.branchName,
        ].join(' · '),
        style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: 8),
      if (groupClass.cancelled)
        Text(
          switch (groupClass.cancelReason) {
            final reason? => l10n.deskClassCancelledBecause(reason),
            null => l10n.memberStatusCancelled,
          },
          key: const Key('class-cancelled'),
          style: textTheme.titleSmall?.copyWith(color: AppColors.danger),
        )
      else
        Text(
          key: const Key('class-places'),
          started && taken.isNotEmpty
              ? l10n.deskClassCameCount(groupClass.count(DeskPlaceStatus.attended), taken.length)
              : deskClassPlaces(context, groupClass),
          style: textTheme.titleSmall,
        ),
      if (mayRun && !started) ...[
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('book-member'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _busy == null ? () => _book(groupClass) : null,
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(l10n.deskClassBookMember),
        ),
      ],
      _Heading(l10n.deskClassMembers),
      if (taken.isEmpty) Text(l10n.deskClassNobody, style: textTheme.bodyMedium),
      for (final place in taken)
        _PlaceTile(
          key: Key('place-${place.id}'),
          place: place,
          busy: _busy == place.id,
          // Marked either way, until marked the other way.
          showMark: started && !groupClass.cancelled,
          onMark: mayRun && started && _busy == null
              ? (came) => _change(place.id, (notifier) => notifier.mark(place.id, came: came))
              : null,
          onGiveUp: mayRun && !started && _busy == null ? () => _giveUp(place) : null,
        ),
      if (mayRun && !started && taken.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(l10n.deskClassMarkHint, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        ),
      if (mayRun && started && notMarked > 0)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: OutlinedButton(
            key: const Key('mark-rest'),
            onPressed: _busy == null ? () => _change(0, (notifier) => notifier.markRestNoShow()) : null,
            child: Text(l10n.deskClassMarkRest),
          ),
        ),
      if (noShowFee != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            l10n.deskClassNoShowFee(noShowFee.format(l10n.localeName)),
            key: const Key('no-show-fee'),
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      if (waitingList.isNotEmpty) ...[
        _Heading(l10n.deskClassWaitingList),
        for (final (index, place) in waitingList.indexed)
          _PlaceTile(
            key: Key('place-${place.id}'),
            place: place,
            position: index + 1,
            busy: _busy == place.id,
            onGiveUp: mayRun && !started && _busy == null ? () => _giveUp(place) : null,
          ),
      ],
      if (roles.mayCancel && !started && !groupClass.cancelled) ...[
        const SizedBox(height: 24),
        TextButton.icon(
          key: const Key('cancel-class'),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: _busy == null ? _cancel : null,
          icon: const Icon(Icons.cancel_outlined, size: 18),
          label: Text(l10n.deskCancelClass),
        ),
      ],
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// A member on the class. Tapping them opens their page; [onMark] and
/// [onGiveUp] show only when the desk may do either now.
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    super.key,
    required this.place,
    required this.busy,
    this.position,
    this.showMark = false,
    this.onMark,
    this.onGiveUp,
  });

  final DeskPlace place;
  final bool busy;

  /// Their place in line, on the waiting list.
  final int? position;
  final bool showMark;
  final void Function(bool came)? onMark;
  final VoidCallback? onGiveUp;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final came = place.status == DeskPlaceStatus.attended;
    final noShow = place.status == DeskPlaceStatus.noShow;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => unawaited(context.push(StaffRoutes.member(place.memberId))),
      title: Text(position == null ? place.memberName : '$position. ${place.memberName}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text([EthiopianPhone.format(place.memberPhone), if (place.inTheApp) l10n.deskClassInTheApp].join(' · ')),
          if (showMark && onMark == null && !busy)
            Text(
              came
                  ? l10n.deskClassCame
                  : noShow
                  ? l10n.deskClassNoShow
                  : l10n.deskClassNotMarked,
              style: textTheme.labelLarge,
            )
          else if (showMark)
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  key: Key('came-${place.id}'),
                  label: Text(l10n.deskClassCame),
                  selected: came,
                  onSelected: onMark == null || came ? null : (_) => onMark!(true),
                ),
                ChoiceChip(
                  key: Key('no-show-${place.id}'),
                  label: Text(l10n.deskClassNoShow),
                  selected: noShow,
                  onSelected: onMark == null || noShow ? null : (_) => onMark!(false),
                ),
              ],
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          IconButton(
            tooltip: l10n.numbersCall(EthiopianPhone.format(place.memberPhone)),
            onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: place.memberPhone))),
            icon: const Icon(Icons.phone_rounded, size: 20),
          ),
          if (onGiveUp != null)
            IconButton(
              key: Key('give-up-${place.id}'),
              tooltip: position == null ? l10n.deskClassGiveUp : l10n.deskClassTakeOffList,
              onPressed: onGiveUp,
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
        ],
      ),
    );
  }
}
