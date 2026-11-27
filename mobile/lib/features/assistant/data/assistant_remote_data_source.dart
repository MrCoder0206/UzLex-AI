import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../domain/chat_models.dart';

class AssistantRemoteDataSource {
  AssistantRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<ChatResponse> sendChat(ChatRequest request) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        '/chat',
        data: request.toJson(),
      );

      final payload = response.data;
      if (payload is! Map<String, dynamic>) {
        throw const AppException(
          'Invalid response format',
          type: AppErrorType.invalidResponse,
        );
      }

      return ChatResponse.fromJson(payload);
    } on AppException {
      rethrow;
    } on FormatException catch (e) {
      throw AppException(e.message, type: AppErrorType.invalidResponse);
    } on TypeError {
      throw const AppException(
        'Invalid response payload',
        type: AppErrorType.invalidResponse,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (_) {
      throw const AppException('Unexpected error', type: AppErrorType.unknown);
    }
  }

  AppException _mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const AppException(
          'Request timed out',
          type: AppErrorType.timeout,
        );
      case DioExceptionType.connectionError:
        return const AppException(
          'Unable to connect to server',
          type: AppErrorType.network,
        );
      case DioExceptionType.badResponse:
        return _mapHttpResponse(error.response);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return const AppException(
            'Unable to connect to server',
            type: AppErrorType.network,
          );
        }
        return const AppException(
          'Unexpected network error',
          type: AppErrorType.unknown,
        );
    }
  }

  AppException _mapHttpResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    String? serverCode;
    String? serverMessage;

    final data = response?.data;
    if (data is Map<String, dynamic>) {
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        serverCode = errorObj['code'] as String?;
        serverMessage = errorObj['message'] as String?;
      }
    }

    return switch (statusCode) {
      422 => AppException(
        serverMessage ?? 'Invalid request',
        type: AppErrorType.validation,
        statusCode: statusCode,
      ),
      429 => AppException(
        serverMessage ?? 'Rate limit exceeded',
        type: AppErrorType.rateLimit,
        statusCode: statusCode,
      ),
      502 => AppException(
        serverMessage ?? 'AI service unavailable',
        type: AppErrorType.upstreamError,
        statusCode: statusCode,
      ),
      503 => AppException(
        serverMessage ?? 'Service unavailable',
        type: serverCode == 'service_not_configured'
            ? AppErrorType.serviceNotConfigured
            : AppErrorType.serverUnavailable,
        statusCode: statusCode,
      ),
      504 => AppException(
        serverMessage ?? 'AI service timed out',
        type: AppErrorType.upstreamTimeout,
        statusCode: statusCode,
      ),
      _ => AppException(
        serverMessage ?? 'Server error',
        type: AppErrorType.unknown,
        statusCode: statusCode,
      ),
    };
  }
}
