import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart' show clockProvider;
import '../../../../core/utils/uuid.dart';
import '../../../app/staff_routes.dart';
import '../../desk/data/new_member_repository.dart';
import '../../memberships/presentation/membership_sheet.dart';
import '../../offline/data/door_list_controller.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../../plans/presentation/sell_plan_sheet.dart';
import '../../shifts/data/shifts_repository.dart';
import '../data/check_in_repository.dart';
import '../data/scan_outbox.dart';
import '../domain/desk_check_in.dart';
import 'check_in_result.dart';
import 'code_camera.dart';
import 'desk_app_bar.dart';

/// Where the front desk scans members' QR codes. Each GQ1 code goes to the
/// API once; the answer fills the screen, then the camera is back. Without
/// internet the desk decides from its door list, as the server would, and
/// keeps the scan to send later.
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key});

  /// How long the answer stays up before scanning again.
  static const resultShownFor = Duration(seconds: 5);

  /// A code still in front of the camera isn't sent again within this time.
  static const sameCodeIgnoredFor = Duration(seconds: 15);

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage> {
  var _sending = false;
  DeskCheckIn? _result;
  Timer? _hideResult;
  String? _lastCode;
  DateTime? _lastCodeAt;

  @override
  void dispose() {
    _hideResult?.cancel();
    super.dispose();
  }

  Future<void> _onCode(String code) async {
    if (!code.startsWith('GQ1:') || _sending || _result != null) return;
    final now = DateTime.now();
    if (code == _lastCode && now.difference(_lastCodeAt!) < ScanPage.sameCodeIgnoredFor) return;
    _lastCode = code;
    _lastCodeAt = now;
    setState(() => _sending = true);
    final idempotencyKey = uuidV4();
    try {
      final checkIn = await ref.read(checkInRepositoryProvider).scan(code, idempotencyKey: idempotencyKey);
      unawaited(ref.read(scanOutboxProvider.notifier).flush());
      if (!mounted) return;
      setState(() => _result = checkIn);
      _hideResult = Timer(ScanPage.resultShownFor, _done);
    } on NetworkFailure {
      final now = ref.read(clockProvider)().toUtc();
      final decision = await ref.read(doorListProvider.notifier).decide(code);
      if (decision != null) {
        await ref.read(scanOutboxProvider.notifier).add(code, letIn: decision.letIn, reasonCode: decision.reasonCode);
      }
      if (!mounted) return;
      setState(
        () => _result = decision == null
            ? DeskCheckIn(id: 0, letIn: false, reasonCode: noDoorList, checkedInAt: now, offline: true)
            : DeskCheckIn(
                id: 0,
                letIn: decision.letIn,
                reasonCode: decision.reasonCode,
                checkedInAt: now,
                memberName: decision.credential?.memberName,
                memberPhotoUrl: decision.credential?.photoUrl,
                planName: decision.day?.planName,
                offline: true,
              ),
      );
      _hideResult = Timer(ScanPage.resultShownFor, _done);
    } on Failure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Closes the result and takes what the member owes.
  void _takePayment(DeskCheckIn checkIn) {
    _done();
    unawaited(
      showTakePaymentSheet(
        context,
        (id: checkIn.memberId!, name: checkIn.memberName ?? '', phone: checkIn.memberPhone ?? ''),
        payFor: checkIn.late.firstOrNull?.payFor,
        onPaid: () {},
      ),
    );
  }

  /// Closes the result and sells the member a plan.
  void _renew(DeskCheckIn checkIn) {
    _done();
    unawaited(
      showSellPlanSheet(
        context,
        (id: checkIn.memberId!, name: checkIn.memberName ?? '', phone: checkIn.memberPhone ?? ''),
        currentPlanName: checkIn.planName,
        onSold: () {},
      ),
    );
  }

  /// Closes the result and opens the member's memberships, to end the
  /// freeze that turned them away.
  void _endFreeze(DeskCheckIn checkIn) {
    _done();
    unawaited(
      showMembershipSheet(context, (
        id: checkIn.memberId!,
        name: checkIn.memberName ?? '',
        phone: checkIn.memberPhone ?? '',
      ), onChanged: () {}),
    );
  }

  void _done() {
    _hideResult?.cancel();
    if (mounted) {
      setState(() => _result = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The top bar is gone while an answer shows. Its clock is kept, so it isn't
    // asked for again after every check-in.
    ref.listen(clockStatusProvider, (_, _) {});
    final result = _result;
    // The answer fills the screen over the camera, so the desk can read it
    // from where it stands.
    if (result != null) {
      return CheckInResultView(
        checkIn: result,
        onDone: _done,
        onTakePayment: () => _takePayment(result),
        onRenew: ref.watch(deskRolesProvider).maySell ? () => _renew(result) : null,
        onEndFreeze: ref.watch(deskRolesProvider).mayFreeze ? () => _endFreeze(result) : null,
        onOpenMember: () {
          _done();
          unawaited(context.push(StaffRoutes.member(result.memberId!)));
        },
      );
    }
    return Scaffold(
      appBar: const DeskAppBar(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.sheet),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ref.watch(codeCameraProvider).build(context, _onCode),
              const IgnorePointer(child: _Viewfinder()),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.page,
                      borderRadius: BorderRadius.circular(AppRadii.block),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_sending)
                              const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4))
                            else
                              const Icon(VoltIcons.scan, size: 18),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                l10n.deskPointCamera,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four corners around where the code goes.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, -0.08),
    child: FractionallySizedBox(
      widthFactor: 0.75,
      child: AspectRatio(
        aspectRatio: 262 / 313,
        child: CustomPaint(painter: _CornersPainter()),
      ),
    ),
  );
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const long = 48.0;
    const round = Radius.circular(16);
    final pen = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final (w, h) = (size.width, size.height);
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, long)
          ..lineTo(0, 16)
          ..arcToPoint(const Offset(16, 0), radius: round)
          ..lineTo(long, 0),
        pen,
      )
      ..drawPath(
        Path()
          ..moveTo(w - long, 0)
          ..lineTo(w - 16, 0)
          ..arcToPoint(Offset(w, 16), radius: round)
          ..lineTo(w, long),
        pen,
      )
      ..drawPath(
        Path()
          ..moveTo(w, h - long)
          ..lineTo(w, h - 16)
          ..arcToPoint(Offset(w - 16, h), radius: round)
          ..lineTo(w - long, h),
        pen,
      )
      ..drawPath(
        Path()
          ..moveTo(long, h)
          ..lineTo(16, h)
          ..arcToPoint(Offset(0, h - 16), radius: round)
          ..lineTo(0, h - long),
        pen,
      );
  }

  @override
  bool shouldRepaint(_CornersPainter old) => false;
}
