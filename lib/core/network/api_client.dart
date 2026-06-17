import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

String _redactApiKey(Uri uri) {
  if (!uri.queryParameters.containsKey('key')) return uri.toString();
  final redactedParams = Map<String, String>.from(uri.queryParameters);
  redactedParams['key'] = '***';
  return uri.replace(queryParameters: redactedParams).toString();
}

class ApiClient {
  ApiClient()
    : _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 16),
          sendTimeout: const Duration(seconds: 12),
          headers: {'Accept': 'application/json'},
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('[API] ${options.method} ${_redactApiKey(options.uri)}');
          handler.next(options);
        },
        onError: (error, handler) {
          debugPrint(
            '[API ERROR] ${_redactApiKey(error.requestOptions.uri)} ${error.message}',
          );
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;

  Future<Map<String, dynamic>> getMap(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<dynamic>(
      url,
      queryParameters: queryParameters,
    );
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw ApiException('Expected JSON object from $url');
  }

  Future<List<dynamic>> getList(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<dynamic>(
      url,
      queryParameters: queryParameters,
    );
    final data = response.data;
    if (data is List) return data;
    throw ApiException('Expected JSON list from $url');
  }

  Future<String> getString(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<String>(
      url,
      queryParameters: queryParameters,
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  }

  Future<void> download(String url, String savePath) async {
    final response = await _dio.download(
      url,
      savePath,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': '*/*'},
        followRedirects: true,
        maxRedirects: 5,
        validateStatus: (status) => status != null && status < 400,
      ),
    );
    if (response.statusCode != null && response.statusCode! >= 400) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        message: 'HTTP ${response.statusCode}',
      );
    }
  }
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
