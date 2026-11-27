import 'package:dio/dio.dart';

import '../constants/api_config.dart';

class ApiClient {
  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: '${ApiConfig.baseUrl}${ApiConfig.apiPrefix}',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: const {'Accept': 'application/json'},
        ),
      );

  final Dio dio;
}
