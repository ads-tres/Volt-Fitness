import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_controller.dart';
import '../auth/token_store.dart';
import '../config/env.dart';
import '../device/app_info.dart';
import '../errors/failure.dart';
import '../localization/locale_controller.dart';
import '../time/clock.dart';
import 'api_headers.dart';
import 'error_mapper.dart';
import 'fake_backend.dart';
import 'interceptors.dart';
import 'package_refusals.dart';

/// The app's only way to call the API. Paths are relative to `/api/v1`.
/// Every method returns the decoded JSON body or throws a [Failure].
final class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  /// Pass [token] to call with a token that isn't stored yet, such as the
  /// one signing in just returned.
  Future<Object?> get(String path, {Map<String, Object?>? query, String? token}) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: query,
      options: token == null ? null : Options(headers: {ApiHeaders.authorization: 'Bearer $token'}),
    ),
  );

  /// Pass [idempotencyKey] when the call may be retried and must not take
  /// effect twice (payments, scans, offline sync).
  Future<Object?> post(String path, {Object? body, String? idempotencyKey}) => _send(
    () => _dio.post<Object?>(
      path,
      data: body,
      options: idempotencyKey == null ? null : Options(headers: {ApiHeaders.idempotencyKey: idempotencyKey}),
    ),
  );

  Future<Object?> put(String path, {Object? body}) => _send(() => _dio.put<Object?>(path, data: body));

  Future<Object?> patch(String path, {Object? body}) => _send(() => _dio.patch<Object?>(path, data: body));

  Future<Object?> delete(String path) => _send(() => _dio.delete<Object?>(path));

  /// A file the API sends, such as a ZIP, as its bytes. Errors map as for
  /// any other call.
  Future<List<int>> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
      return response.data ?? const [];
    } on DioException catch (error, stack) {
      Error.throwWithStackTrace(mapDioException(error), stack);
    }
  }

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      return (await request()).data;
    } on DioException catch (error, stack) {
      Error.throwWithStackTrace(mapDioException(error), stack);
    }
  }
}

final dioProvider = Provider<Dio>((ref) {
  final env = ref.watch(envProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {Headers.acceptHeader: Headers.jsonContentType},
    ),
  );
  dio.interceptors.addAll([
    ContextHeadersInterceptor(
      appInfo: ref.watch(appInfoProvider),
      languageCode: () => ref.read(languageCodeProvider),
    ),
    AuthInterceptor(tokenStore: ref.watch(tokenStoreProvider), onUnauthorized: () => ref.read(onUnauthorizedProvider)()),
    PackageRefusalInterceptor(
      onRefused: ({required isChange}) => ref.read(packageRefusalsProvider.notifier).add(isChange: isChange),
    ),
    ServerClockInterceptor(ref.watch(serverClockProvider)),
    if (env.logsNetwork) NetworkLogInterceptor(),
  ]);
  if (env.usesFakeBackend) dio.httpClientAdapter = ref.watch(fakeBackendProvider);
  ref.onDispose(dio.close);
  return dio;
});

/// Only read when `Env.usesFakeBackend` is on. The front desk app puts its
/// own fake here.
final fakeBackendProvider = Provider<HttpClientAdapter>((ref) => FakeBackend(now: ref.watch(clockProvider)));

/// What a 401 for the token in use does: ends the member's session. The
/// front desk app ends its own instead.
final onUnauthorizedProvider = Provider<void Function()>(
  (ref) =>
      () => unawaited(ref.read(sessionControllerProvider.notifier).signOut()),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));
