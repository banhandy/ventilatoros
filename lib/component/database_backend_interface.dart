import 'package:flutterappventilator/component/info.dart';

/// Platform-agnostic interface for [DbHelper] persistence.
abstract class DatabaseBackend {
  Future<void> init();
  Future<int> insertLog(InfoLog object);
  Future<int> insertLogData(LogData object);
  Future<int> selectLogCount();
  Future<List<Map<String, dynamic>>> selectLog(int start, int length);
  Future<int> insertDuration(SecondsData object);
  Future<int> updateDuration(SecondsData object);
  Future<int?> getDuration();
  Future<List<Map<String, dynamic>>> selectDBGraph(
    String startDate,
    int startDb,
  );
  Future<int> insertGraph(InsGrafik object);
  Future<int> getCount();
  Future<int> deleteFilter(int diffRec);
  Future<void> close();
}
