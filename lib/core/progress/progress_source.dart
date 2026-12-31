import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'progress.dart';
import 'progress_repository.dart';

/// Whose progress a page shows, where it loads from and what may be done
/// with it: the member's own in their app, or one member's at the desk.
@immutable
final class ProgressSource {
  const ProgressSource({
    required this.repository,
    required this.goals,
    required this.measurements,
    required this.series,
    required this.reload,
    required this.mayDelete,
    this.mayRecord = true,
    this.memberName,
  });

  final ProgressRepository repository;
  final ProviderListenable<AsyncValue<List<Goal>>> goals;
  final ProviderListenable<AsyncValue<List<Measurement>>> measurements;

  /// The days one measure was measured, for its chart.
  final ProviderListenable<AsyncValue<List<Measurement>>> Function(String measure) series;

  /// Loads everything again after a change. It may be called once the page
  /// is gone, when an answer comes late.
  final VoidCallback reload;
  final bool Function(Measurement measurement) mayDelete;

  /// Whether staff may record and set goals; the member's own overview says
  /// so itself.
  final bool mayRecord;

  /// Whose it is, when staff look at it; null for the member's own.
  final String? memberName;
}
