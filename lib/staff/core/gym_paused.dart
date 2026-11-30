import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure_messages.dart';
import 'desk_session.dart';

/// Whether the desk's gym is open, paused by the platform for a while (the
/// API's ADR 0043), or closed for good (ADR 0048).
enum DeskGymStanding { open, paused, closed }

/// The desk gym's standing: as `GET /me` said at sign-in, then as the gym's
/// own routes answer. The inbox and Today, which the desk reloads every few
/// minutes, report each answer, so the banner comes and goes without signing
/// in again.
final class DeskGymPaused extends Notifier<DeskGymStanding> {
  @override
  DeskGymStanding build() => switch (ref.watch(deskSessionProvider)) {
    DeskSignedIn(gym: final gym?) when gym.closed => DeskGymStanding.closed,
    DeskSignedIn(gym: final gym?) when gym.paused => DeskGymStanding.paused,
    _ => DeskGymStanding.open,
  };

  /// [failure] is what a gym route threw, or null when it answered.
  void report(Object? failure) {
    if (failure == null) {
      state = DeskGymStanding.open;
    } else if (isGymClosed(failure)) {
      state = DeskGymStanding.closed;
    } else if (isGymPaused(failure)) {
      state = DeskGymStanding.paused;
    }
  }
}

final deskGymPausedProvider = NotifierProvider<DeskGymPaused, DeskGymStanding>(DeskGymPaused.new);
