import 'package:flutterappventilator/component/database_backend_interface.dart';
import 'package:flutterappventilator/component/info.dart';

DatabaseBackend createSqliteBackend() => StubDatabaseBackend();

/// Web / fallback no-op SQLite backend (Web & Demo mode use in-memory store).
class StubDatabaseBackend implements DatabaseBackend {
  @override
  Future<void> init() async {}

  @override
  Future<int> insertLog(InfoLog object) async => 1;

  @override
  Future<int> insertLogData(LogData object) async => 1;

  @override
  Future<int> selectLogCount() async => 0;

  @override
  Future<List<Map<String, dynamic>>> selectLog(int start, int length) async =>
      <Map<String, dynamic>>[];

  @override
  Future<int> insertDuration(SecondsData object) async => 1;

  @override
  Future<int> updateDuration(SecondsData object) async => 1;

  @override
  Future<int?> getDuration() async => 0;

  @override
  Future<List<Map<String, dynamic>>> selectDBGraph(
    String startDate,
    int startDb,
  ) async =>
      <Map<String, dynamic>>[];

  @override
  Future<int> insertGraph(InsGrafik object) async => 1;

  @override
  Future<int> getCount() async => 0;

  @override
  Future<int> deleteFilter(int diffRec) async => 0;

  @override
  Future<void> close() async {}
}
