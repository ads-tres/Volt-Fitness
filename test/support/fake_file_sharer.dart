import 'package:gym_mobile/core/files/share_file.dart';

/// Stands in for the share sheet: keeps what would have been shared.
final class FakeFileSharer implements FileSharer {
  final shared = <({String name, String mimeType, int size})>[];
  final texts = <String>[];

  @override
  Future<void> share(List<int> bytes, {required String name, required String mimeType}) async {
    shared.add((name: name, mimeType: mimeType, size: bytes.length));
  }

  @override
  Future<void> shareText(String text) async => texts.add(text);
}
