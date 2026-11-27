# Offline Constitution reader

The reader imports `data/constitution/constitution.json` (a repository-root app asset) into the versioned SQLite database on first use. `ConstitutionRepository` validates the Phase 3 structure before starting a transaction, imports section/chapter/article hierarchy and preamble, checks record counts, and records the source checksum. Matching datasets are not imported again. Database failures during import roll back the active transaction.

All Constitution SQL is kept in `lib/features/constitution/data/constitution_repository.dart`. The repository provides section and chapter navigation, article details and adjacent articles, local number/text search, and persistent bookmarks. Search remains on-device. Original Uzbek content is displayed as supplied by the validated dataset; this feature does not generate legal text or AI answers.

Tests use `sqflite_common_ffi` and the same Phase 3 JSON asset. Run them from `mobile/` with `flutter test`.
