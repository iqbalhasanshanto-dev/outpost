// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guideline_dao.dart';

// ignore_for_file: type=lint
mixin _$GuidelineDaoMixin on DatabaseAccessor<AppDatabase> {
  $GuidelineChunksTable get guidelineChunks => attachedDatabase.guidelineChunks;
  GuidelineDaoManager get managers => GuidelineDaoManager(this);
}

class GuidelineDaoManager {
  final _$GuidelineDaoMixin _db;
  GuidelineDaoManager(this._db);
  $$GuidelineChunksTableTableManager get guidelineChunks =>
      $$GuidelineChunksTableTableManager(
        _db.attachedDatabase,
        _db.guidelineChunks,
      );
}
