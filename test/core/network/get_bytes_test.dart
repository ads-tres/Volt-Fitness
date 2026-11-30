import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';

import '../../support/test_doubles.dart';

void main() {
  Future<ApiClient> client(StubAdapter adapter) async {
    final container = ProviderContainer.test(overrides: await testOverrides());
    container.read(dioProvider).httpClientAdapter = adapter;
    return container.read(apiClientProvider);
  }

  test('a download comes back as its bytes', () async {
    final zip = [0x50, 0x4B, 0x03, 0x04, 1, 2, 3];
    final api = await client(StubAdapter((_) => ResponseBody.fromBytes(zip, 200, headers: {
      Headers.contentTypeHeader: ['application/zip'],
    })));

    expect(await api.getBytes('/me/gyms/demo/my-data'), zip);
  });

  test("a refused download still reads the API's JSON message", () async {
    final api = await client(
      StubAdapter(
        (_) => ResponseBody.fromBytes(
          utf8.encode(jsonEncode({'message': 'Too many downloads. Try again in an hour.'})),
          429,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      ),
    );

    await expectLater(
      api.getBytes('/me/gyms/demo/my-data'),
      throwsA(isA<RateLimitedFailure>().having((failure) => failure.message, 'message', 'Too many downloads. Try again in an hour.')),
    );
  });
}
