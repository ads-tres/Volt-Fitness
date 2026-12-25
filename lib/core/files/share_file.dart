import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a file or some text to the phone's share sheet, to save it or send
/// it on.
abstract interface class FileSharer {
  /// Saves [bytes] as [name] and opens the share sheet for it.
  Future<void> share(List<int> bytes, {required String name, required String mimeType});

  /// Opens the share sheet for [text], such as an invitation with a link.
  Future<void> shareText(String text);
}

/// Writes to the app's documents folder, so the file stays until replaced,
/// then shares it.
final class DeviceFileSharer implements FileSharer {
  const DeviceFileSharer();

  @override
  Future<void> share(List<int> bytes, {required String name, required String mimeType}) async {
    final folder = await getApplicationDocumentsDirectory();
    final file = File('${folder.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mimeType, bytes: Uint8List.fromList(bytes))]));
  }

  @override
  Future<void> shareText(String text) => SharePlus.instance.share(ShareParams(text: text));
}

final fileSharerProvider = Provider<FileSharer>((ref) => const DeviceFileSharer());
