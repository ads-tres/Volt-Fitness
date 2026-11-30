import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

/// A phone signed in as this person (`GET /me/devices`, the API's ADR
/// 0046), in the members app or the staff app.
final class SignedInDevice {
  const SignedInDevice({
    required this.id,
    required this.name,
    required this.isCurrent,
    this.isStaffApp = false,
    this.lastSeenAt,
    this.signedInAt,
  });

  final String id;
  final String name;

  /// Signed in to the front desk app rather than this one.
  final bool isStaffApp;

  /// In UTC.
  final DateTime? lastSeenAt;
  final DateTime? signedInAt;

  /// The phone this app runs on.
  final bool isCurrent;
}

DateTime? _time(String? iso) => iso == null ? null : DateTime.parse(iso).toUtc();

final devicesProvider = FutureProvider.autoDispose<List<SignedInDevice>>((ref) async {
  final response = await ref.watch(apiClientProvider).get('/me/devices');
  return readResponse(() {
    final json = response! as Map<String, dynamic>;
    return [
      for (final device in json.objects('data'))
        SignedInDevice(
          id: '${device.field<Object>('id')}',
          name: device.optional<String>('name') ?? '',
          isStaffApp: device.optional<String>('app') == 'staff',
          lastSeenAt: _time(device.optional<String>('last_used_at')),
          signedInAt: _time(device.optional<String>('signed_in_at')),
          isCurrent: device.optional<bool>('current') ?? false,
        ),
    ];
  });
});

/// Signs another phone out: its token and QR credential stop working.
Future<void> removeDevice(WidgetRef ref, String id) async {
  await ref.read(apiClientProvider).delete('/me/devices/$id');
  ref.invalidate(devicesProvider);
}
