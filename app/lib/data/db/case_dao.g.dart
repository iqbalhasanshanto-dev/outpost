// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_dao.dart';

// ignore_for_file: type=lint
mixin _$CaseDaoMixin on DatabaseAccessor<AppDatabase> {
  $CasesTable get cases => attachedDatabase.cases;
  CaseDaoManager get managers => CaseDaoManager(this);
}

class CaseDaoManager {
  final _$CaseDaoMixin _db;
  CaseDaoManager(this._db);
  $$CasesTableTableManager get cases =>
      $$CasesTableTableManager(_db.attachedDatabase, _db.cases);
}
