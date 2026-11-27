import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uzlex_ai/core/errors/app_exception.dart';
import 'package:uzlex_ai/core/network/api_client.dart';
import 'package:uzlex_ai/features/assistant/data/assistant_remote_data_source.dart';
import 'package:uzlex_ai/features/assistant/data/assistant_repository.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_models.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);
}

ResponseBody _jsonBody(Object data, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  RemoteAssistantRepository createRepo(
    Future<ResponseBody> Function(RequestOptions options) handler,
  ) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'));
    dio.httpClientAdapter = _StubAdapter(handler);
    return RemoteAssistantRepository(
      AssistantRemoteDataSource(ApiClient(dio: dio)),
    );
  }

  test('sends POST /chat with correct payload and parses response', () async {
    late RequestOptions captured;
    final repo = createRepo((options) async {
      captured = options;
      return _jsonBody({
        'conversation_id': 'conv-99',
        'answer': '25-moddada yashash huquqi belgilangan.',
        'sources': [
          {
            'article_number': 25,
            'article_id': 'article-025',
            'title': '25-modda.',
            'section': 'INSON VA FUQARONING ASOSIY HUQUQLARI',
            'chapter': 'Shaxsiy huquq va erkinliklar',
            'excerpt': 'Yashash huquqi har bir insonning ajralmas huquqidir.',
            'relevance_score': 0.85,
          },
        ],
        'confidence': 0.85,
        'model': 'gemini-3.5-flash-lite',
        'request_id': 'req-1',
      }, 200);
    });

    final result = await repo.sendMessage(
      const ChatRequest(message: 'Yashash huquqi?', language: 'uz'),
    );

    expect(captured.method, 'POST');
    expect(captured.path, '/chat');
    expect(captured.data, {'message': 'Yashash huquqi?', 'language': 'uz'});
    expect(result.conversationId, 'conv-99');
    expect(result.sources.single.articleNumber, 25);
  });

  test('maps HTTP error status codes to typed AppException', () async {
    final cases = <(int, Map<String, dynamic>, AppErrorType)>[
      (
        422,
        {
          'error': {'code': 'empty_question', 'message': 'Invalid'},
        },
        AppErrorType.validation,
      ),
      (
        429,
        {
          'error': {'code': 'rate_limit_exceeded', 'message': 'Quota'},
        },
        AppErrorType.rateLimit,
      ),
      (
        502,
        {
          'error': {'code': 'upstream_error', 'message': 'Upstream'},
        },
        AppErrorType.upstreamError,
      ),
      (
        503,
        {
          'error': {'code': 'service_not_configured', 'message': 'No key'},
        },
        AppErrorType.serviceNotConfigured,
      ),
      (
        503,
        {
          'error': {'code': 'corpus_not_loaded', 'message': 'No corpus'},
        },
        AppErrorType.serverUnavailable,
      ),
      (
        504,
        {
          'error': {'code': 'upstream_timeout', 'message': 'Timeout'},
        },
        AppErrorType.upstreamTimeout,
      ),
    ];

    for (final (status, body, expectedType) in cases) {
      final repo = createRepo((_) async => _jsonBody(body, status));
      await expectLater(
        () => repo.sendMessage(const ChatRequest(message: 'test')),
        throwsA(
          isA<AppException>().having((e) => e.type, 'type', expectedType),
        ),
      );
    }
  });

  test('maps timeout, network error and invalid JSON', () async {
    final timeoutRepo = createRepo((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });
    await expectLater(
      () => timeoutRepo.sendMessage(const ChatRequest(message: 'test')),
      throwsA(
        isA<AppException>().having((e) => e.type, 'type', AppErrorType.timeout),
      ),
    );

    final networkRepo = createRepo((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });
    await expectLater(
      () => networkRepo.sendMessage(const ChatRequest(message: 'test')),
      throwsA(
        isA<AppException>().having((e) => e.type, 'type', AppErrorType.network),
      ),
    );

    final invalidJsonRepo = createRepo(
      (_) async => ResponseBody.fromString('not-json', 200),
    );
    await expectLater(
      () => invalidJsonRepo.sendMessage(const ChatRequest(message: 'test')),
      throwsA(
        isA<AppException>().having(
          (e) => e.type,
          'type',
          AppErrorType.invalidResponse,
        ),
      ),
    );
  });
}
