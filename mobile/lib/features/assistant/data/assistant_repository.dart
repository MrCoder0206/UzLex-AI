import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/chat_models.dart';
import 'assistant_remote_data_source.dart';

abstract class AssistantRepository {
  Future<ChatResponse> sendMessage(ChatRequest request);
}

class RemoteAssistantRepository implements AssistantRepository {
  RemoteAssistantRepository(this._remoteDataSource);

  final AssistantRemoteDataSource _remoteDataSource;

  @override
  Future<ChatResponse> sendMessage(ChatRequest request) {
    return _remoteDataSource.sendChat(request);
  }
}

final assistantRemoteDataSourceProvider = Provider<AssistantRemoteDataSource>((
  ref,
) {
  return AssistantRemoteDataSource(ref.watch(apiClientProvider));
});

final assistantRepositoryProvider = Provider<AssistantRepository>((ref) {
  return RemoteAssistantRepository(
    ref.watch(assistantRemoteDataSourceProvider),
  );
});
