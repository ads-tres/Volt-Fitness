import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/failure_messages.dart';

/// How often the API has said the gym doesn't have something (the gym
/// platform's ADR 0081): in all, and to calls that would change something.
typedef PackageRefusalCounts = ({int all, int changes});

/// Counts the API's `403 NOT_IN_PACKAGE` answers. What the gym has changed
/// since the app last asked, so whatever shows its features watches this and
/// asks again. What a load depends on must only watch `changes`: watching a
/// refused load would load it again for ever.
final class PackageRefusals extends Notifier<PackageRefusalCounts> {
  @override
  PackageRefusalCounts build() => (all: 0, changes: 0);

  void add({required bool isChange}) => state = (all: state.all + 1, changes: state.changes + (isChange ? 1 : 0));
}

final packageRefusalsProvider = NotifierProvider<PackageRefusals, PackageRefusalCounts>(PackageRefusals.new);

/// Tells [onRefused] of each `403 NOT_IN_PACKAGE`.
final class PackageRefusalInterceptor extends Interceptor {
  PackageRefusalInterceptor({required this.onRefused});

  final void Function({required bool isChange}) onRefused;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response case Response(statusCode: 403, data: {'code': notInPackageCode})) {
      onRefused(isChange: err.requestOptions.method != 'GET');
    }
    handler.next(err);
  }
}
