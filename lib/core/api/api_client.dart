// import 'package:cookie_jar/cookie_jar.dart';
// import 'package:dio/dio.dart';
// import 'package:dio_cookie_manager/dio_cookie_manager.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:path_provider/path_provider.dart';
//
// final apiBaseUrlProvider = Provider<String>((_) {
//   // Android emulator: 10.0.2.2 maps to host. iOS sim: localhost.
//   // For physical device: replace with your LAN IP, e.g. http://192.168.1.20:8080
//   if (defaultTargetPlatform == TargetPlatform.android) {
//     return 'http://192.168.100.27:8080';
//   }
//   return 'http://localhost:8080';
// });
//
// class ApiClient {
//   final Dio dio;
//   final CookieJar cookieJar;
//
//   ApiClient._(this.dio, this.cookieJar);
//
//   static Future<ApiClient> create(String baseUrl) async {
//     final dir = await getApplicationSupportDirectory();
//
//     // ONE jar, used by both Dio and clearCookies()
//     final jar = PersistCookieJar(
//       ignoreExpires: false,
//       storage: FileStorage('${dir.path}/.cookies/'),
//     );
//
//     final dio = Dio(BaseOptions(
//       baseUrl: baseUrl,
//       connectTimeout: const Duration(seconds: 15),
//       receiveTimeout: const Duration(seconds: 30),
//       headers: {'Content-Type': 'application/json'},
//       validateStatus: (s) => s != null && s < 500,
//     ));
//
//     dio.interceptors.add(CookieManager(jar));
//
//     return ApiClient._(dio, jar);
//   }
//
//   Future<Response> get(String path, {Map<String, dynamic>? query}) =>
//       dio.get(path, queryParameters: query);
//
//   Future<Response> post(String path, {Object? data}) =>
//       dio.post(path, data: data);
//
//   Future<Response> put(String path, {Object? data}) =>
//       dio.put(path, data: data);
//
//   Future<Response> patch(String path, {Object? data}) =>
//       dio.patch(path, data: data);
//
//   Future<Response> delete(String path, {Object? data}) =>
//       dio.delete(path, data: data);
//
//   Future<void> clearCookies() => cookieJar.deleteAll();
//
//
// }
//
// final apiClientProvider = FutureProvider<ApiClient>((ref) async {
//   final baseUrl = ref.watch(apiBaseUrlProvider);
//   return ApiClient.create(baseUrl);
// });


import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_client_setup.dart';

final apiBaseUrlProvider = Provider<String>((_) {
  if (kIsWeb) {
    return 'http://localhost:8080';
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://192.168.0.105:8080';
  }
  return 'http://localhost:8080';
});

class ApiClient {
  final Dio dio;
  final Future<void> Function() _clearCookies;

  ApiClient._(this.dio, this._clearCookies);

  static Future<ApiClient> create(String baseUrl) async {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
      validateStatus: (s) => s != null && s < 500,
    ));

    final clearFn = await configureDioClient(dio);
    return ApiClient._(dio, clearFn);
  }

  Future<Response> get(String path, {Map<String, dynamic>? query}) =>
      dio.get(path, queryParameters: query);

  Future<Response> post(String path, {Object? data, Options? options}) =>
      dio.post(path, data: data, options: options);

  Future<Response> put(String path, {Object? data}) =>
      dio.put(path, data: data);

  Future<Response> patch(String path, {Object? data}) =>
      dio.patch(path, data: data);

  Future<Response> delete(String path, {Object? data}) =>
      dio.delete(path, data: data);

  Future<void> clearCookies() => _clearCookies();

  Future<List<int>> postForBytes(String path, {required Map<String, dynamic> data}) async {
    final res = await dio.post<List<int>>(
      path,
      data: data,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'audio/mpeg'},
      ),
    );
    if (res.statusCode != 200 || res.data == null) {
      throw Exception('Voice API failed (${res.statusCode})');
    }
    return res.data!;
  }
}

final apiClientProvider = FutureProvider<ApiClient>((ref) async {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return ApiClient.create(baseUrl);
});