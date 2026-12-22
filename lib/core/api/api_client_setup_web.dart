import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

Future<Future<void> Function()> configureDioClient(Dio dio) async {
  dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
  return () async {};
}