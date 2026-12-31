import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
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
import '../../../core/page_bar.dart';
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
      appBar: PageBar(title: groupClass.value?.name ?? l10n.deskClassTitle),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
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
    final came = groupClass.count(DeskPlaceStatus.attended);
    final marking = started && taken.isNotEmpty && !groupClass.cancelled;
    return [
      Row(
        children: [
          Dial(
            size: 96,
            // Who is on it before it starts, then who of them came.
            total: marking ? taken.length : groupClass.capacity,
            left: groupClass.cancelled ? 0 : (marking ? came : groupClass.booked),
            color: marking ? AppColors.success : AppColors.ink,
            child: ExcludeSemantics(child: DialNumber('${marking ? came : groupClass.booked}', size: 28)),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (groupClass.cancelled)
                  Text(
                    switch (groupClass.cancelReason) {
                      final reason? => l10n.deskClassCancelledBecause(reason),
                      null => l10n.memberStatusCancelled,
                    },
                    key: const Key('class-cancelled'),
                    style: textTheme.titleSmall?.copyWith(color: AppColors.attention),
                  )
                else
                  Text(
                    marking ? l10n.deskClassCameCount(came, taken.length) : deskClassPlaces(context, groupClass),
                    key: const Key('class-places'),
                    style: textTheme.titleMedium,
                  ),
                const SizedBox(height: 2),
                Text(
                  l10n.sessionWhen(
                    dates.weekdayDate(groupClass.startsAt.date),
                    dates.time(groupClass.startsAt.wallClock),
                    groupClass.minutes,
                  ),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (groupClass.trainerName case final trainer?)
                      l10n.trainingWith(trainer)
                    else
                      l10n.deskClassNoTrainer,
                    ?groupClass.room,
                    groupClass.branchName,
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
      if (mayRun && !started) ...[
        const SizedBox(height: 18),
        PrimaryButton(
          key: const Key('book-member'),
          label: l10n.deskClassBookMember,
          icon: VoltIcons.plus,
          tone: ButtonTone.second,
          onPressed: _busy == null ? () => _book(groupClass) : null,
        ),
      ],
      if (mayRun && started && notMarked > 0) ...[
        const SizedBox(height: 18),
        PrimaryButton(
          key: const Key('mark-rest'),
          label: l10n.deskClassMarkRest,
          tone: ButtonTone.quiet,
          compact: true,
          onPressed: _busy == null ? () => _change(0, (notifier) => notifier.markRestNoShow()) : null,
        ),
      ],
      _Heading(l10n.deskClassMembers),
      if (taken.isEmpty) EmptyNote(l10n.deskClassNobody),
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
          padding: const EdgeInsets.only(top: 12),
          child: Text(l10n.deskClassMarkHint, style: textTheme.bodySmall),
        ),
      if (noShowFee != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            l10n.deskClassNoShowFee(noShowFee.format(l10n.localeName)),
            key: const Key('no-show-fee'),
            style: textTheme.bodySmall,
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
        const SizedBox(height: 28),
        PrimaryButton(
          key: const Key('cancel-class'),
          label: l10n.deskCancelClass,
          tone: ButtonTone.quiet,
          onPressed: _busy == null ? _cancel : null,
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
    padding: const EdgeInsets.only(top: AppSpace.section),
    child: SectionHeader(text, space: 4),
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
    final (state, color) = came
        ? (l10n.deskClassCame, AppColors.success)
        : noShow
        ? (l10n.deskClassNoShow, AppColors.attention)
        : (l10n.deskClassNotMarked, AppColors.textSecondary);

    Widget mark(String name, {required bool as, required bool chosen}) => Semantics(
      selected: chosen,
      child: RoundButton(
        key: Key('$name-${place.id}'),
        icon: as ? VoltIcons.check : VoltIcons.close,
        tooltip: as ? l10n.deskClassCame : l10n.deskClassNoShow,
        background: chosen ? (as ? AppColors.success : AppColors.attention) : AppColors.press,
        color: chosen ? Colors.white : AppColors.ink,
        // The chosen one stays in its colour, and does nothing.
        onPressed: chosen ? () {} : (onMark == null ? null : () => onMark!(as)),
      ),
    );

    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 11),
      onTap: () => unawaited(context.push(StaffRoutes.member(place.memberId))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  position == null ? place.memberName : '$position. ${place.memberName}',
                  style: textTheme.titleSmall,
                ),
                if (showMark)
                  Text(state, style: textTheme.labelMedium?.copyWith(color: color))
                else
                  Text(
                    [EthiopianPhone.format(place.memberPhone), if (place.inTheApp) l10n.deskClassInTheApp].join(' · '),
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (showMark && (onMark != null || came || noShow)) ...[
            if (onMark != null || noShow) mark('no-show', as: false, chosen: noShow),
            const SizedBox(width: 12),
            if (onMark != null || came) mark('came', as: true, chosen: came),
          ] else ...[
            RoundButton(
              icon: VoltIcons.call,
              tooltip: l10n.numbersCall(EthiopianPhone.format(place.memberPhone)),
              onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: place.memberPhone))),
            ),
            if (onGiveUp != null) ...[
              const SizedBox(width: 10),
              RoundButton(
                key: Key('give-up-${place.id}'),
                icon: VoltIcons.close,
                tooltip: position == null ? l10n.deskClassGiveUp : l10n.deskClassTakeOffList,
                onPressed: onGiveUp,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
