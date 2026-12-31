import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/network/package_refusals.dart';

import '../../support/test_doubles.dart';

/// The API's `403 NOT_IN_PACKAGE` (the gym platform's ADR 0081).
void main() {
  test('counts what the gym does not have, apart from loads, and no other refusal', () async {
    var code = 'NOT_IN_PACKAGE';
    final adapter = StubAdapter((_) => jsonResponse(403, {'message': 'No.', 'code': code}));
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final api = container.read(apiClientProvider);
    Matcher refused(String code) => throwsA(isA<ForbiddenFailure>().having((failure) => failure.code, 'code', code));

    await expectLater(api.get('/x'), refused('NOT_IN_PACKAGE'));
    expect(container.read(packageRefusalsProvider), (all: 1, changes: 0));
    await expectLater(api.post('/x'), refused('NOT_IN_PACKAGE'));
    expect(container.read(packageRefusalsProvider), (all: 2, changes: 1));

    code = 'GYM_PAUSED';
    await expectLater(api.post('/x'), refused('GYM_PAUSED'));
    expect(container.read(packageRefusalsProvider), (all: 2, changes: 1));
  });
}
