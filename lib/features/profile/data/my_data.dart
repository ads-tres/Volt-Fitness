import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/files/share_file.dart';
import '../../../core/network/api_client.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';

/// Everything the gym holds about the member, as a ZIP to save or share
/// (`GET /me/gyms/{gym}/my-data`, the API's ADR 0049). The API allows 3 an
/// hour. Throws a [Failure].
Future<void> shareMyData(Ref ref) async {
  final slug = ref.read(selectedOrganizationProvider)?.id;
  final bytes = await ref.read(apiClientProvider).getBytes(gymPath(slug, '/my-data'));
  await ref.read(fileSharerProvider).share(bytes, name: 'my-data-$slug.zip', mimeType: 'application/zip');
}

/// For widgets: [shareMyData] with their container.
final myDataSharerProvider = Provider<Future<void> Function()>((ref) => () => shareMyData(ref));
