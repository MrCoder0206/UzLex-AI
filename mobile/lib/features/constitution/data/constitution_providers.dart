import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/local_database.dart';
import '../domain/constitution_dataset.dart';
import 'constitution_repository.dart';

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  final database = LocalDatabase();
  ref.onDispose(database.close);
  return database;
});

final constitutionRepositoryProvider = Provider<ConstitutionRepository>(
  (ref) => ConstitutionRepository(database: ref.watch(localDatabaseProvider)),
);

final constitutionHomeProvider = FutureProvider<ConstitutionHomeData>(
  (ref) => ref.watch(constitutionRepositoryProvider).getHomeData(),
);

final constitutionSectionProvider =
    FutureProvider.family<ConstitutionSectionSummary?, int>(
      (ref, number) =>
          ref.watch(constitutionRepositoryProvider).getSectionByNumber(number),
    );

final constitutionArticleProvider =
    FutureProvider.family<ConstitutionArticleRecord?, int>(
      (ref, number) =>
          ref.watch(constitutionRepositoryProvider).getArticleByNumber(number),
    );

final constitutionSearchProvider =
    FutureProvider.family<List<ConstitutionSearchResult>, String>(
      (ref, query) =>
          ref.watch(constitutionRepositoryProvider).searchArticles(query),
    );

final savedArticlesProvider = FutureProvider<List<ConstitutionArticleRecord>>(
  (ref) => ref.watch(constitutionRepositoryProvider).getBookmarkedArticles(),
);

final constitutionChapterProvider =
    FutureProvider.family<ConstitutionChapterSummary?, String>(
      (ref, id) => ref.watch(constitutionRepositoryProvider).getChapter(id),
    );
