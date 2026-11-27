import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutterappventilator/component/database_backend.dart';
import 'package:flutterappventilator/component/database_backend_interface.dart';
import 'package:flutterappventilator/component/info.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/demo/demo_seed_data.dart';

/// Platform-aware persistence helper.
///
/// Uses SQLite via [DatabaseBackend] on Android live sessions, and an in-memory
/// store (pre-seeded from [DemoSeedData]) on Web and Demo Mode sessions.
class DbHelper {
  static final DbHelper _instance = DbHelper._createObject();

  factory DbHelper() => _instance;

  DbHelper._createObject();

  final DatabaseBackend _sqliteBackend = createSqliteBackend();

  bool _useMemoryStore = kIsWeb;
  bool _demoSeeded = false;
  final List<InfoGrafik> _memoryGraphs = <InfoGrafik>[];
  final List<InfoLog> _memoryLogs = <InfoLog>[];
  int? _memoryDurationSeconds;

  bool get isMemoryMode => kIsWeb || _useMemoryStore;

  /// Configures whether [DbHelper] uses an isolated in-memory store (Demo/Web)
  /// or on-device SQLite (Android hardware mode).
  void configureMode({required bool isDemo, bool forceReseed = false}) {
    _useMemoryStore = kIsWeb || isDemo;
    if (isDemo && (!_demoSeeded || forceReseed)) {
      _memoryGraphs
        ..clear()
        ..addAll(DemoSeedData.generateTrendSamples());
      _memoryLogs
        ..clear()
        ..addAll(DemoSeedData.generateMachineLogs());
      _memoryDurationSeconds = DemoSeedData.defaultMachineDurationSeconds;
      _demoSeeded = true;
    }
  }

  Future<void> initgraphDb() async {
    if (isMemoryMode) return;
    await _sqliteBackend.init();
  }

  Future<int> insertLog(InfoLog object) async {
    if (isMemoryMode) {
      _memoryLogs.add(object);
      return 1;
    }
    return _sqliteBackend.insertLog(object);
  }

  Future<List<InfoLog>> getViewLog() async {
    final mapList = await selectLog();
    return mapList.map(InfoLog.fromMap).toList();
  }

  Future<int> insertLogData(LogData object) async {
    if (isMemoryMode) {
      _memoryLogs.add(InfoLog(DateTime.now(), object.log));
      return 1;
    }
    return _sqliteBackend.insertLogData(object);
  }

  Future<int> selectLogCount() async {
    if (isMemoryMode) {
      return _memoryLogs.length;
    }
    return _sqliteBackend.selectLogCount();
  }

  Future<List<Map<String, dynamic>>> selectLog() async {
    if (isMemoryMode) {
      final sorted = List<InfoLog>.from(_memoryLogs)
        ..sort((a, b) => b.datelog.compareTo(a.datelog));
      final start = LogPage.iStart.clamp(0, sorted.length);
      final end = (start + LogPage.iLength).clamp(0, sorted.length);
      return sorted.sublist(start, end).map((e) => e.toMap()).toList();
    }
    return _sqliteBackend.selectLog(LogPage.iStart, LogPage.iLength);
  }

  Future<int> insertDuration(SecondsData object) async {
    if (isMemoryMode) {
      _memoryDurationSeconds = object.seconds;
      return 1;
    }
    return _sqliteBackend.insertDuration(object);
  }

  Future<int> updateDuration(SecondsData object) async {
    if (isMemoryMode) {
      _memoryDurationSeconds = object.seconds;
      return 1;
    }
    return _sqliteBackend.updateDuration(object);
  }

  Future<int?> getDuration() async {
    if (isMemoryMode) {
      return _memoryDurationSeconds;
    }
    return _sqliteBackend.getDuration();
  }

  Future<List<Map<String, dynamic>>> selectDBGraph() async {
    if (isMemoryMode) {
      final cutoff = InfoPage.startDate.isNotEmpty
          ? DateTime.tryParse(InfoPage.startDate)
          : null;
      final filtered = _memoryGraphs.where((g) {
        if (cutoff == null) return true;
        return g.created_at.isBefore(cutoff) ||
            g.created_at.isAtSameMomentAs(cutoff);
      }).toList()
        ..sort((a, b) {
          final cmp = b.created_at.compareTo(a.created_at);
          return cmp != 0 ? cmp : b.guid.compareTo(a.guid);
        });
      final start = InfoPage.iStartDB.clamp(0, filtered.length);
      final end = (start + 300).clamp(0, filtered.length);
      return filtered.sublist(start, end).map((g) {
        return <String, dynamic>{
          'title': g.title,
          'paw': g.paw,
          'vt': g.vt,
          'flow': g.flow,
          'guid': g.guid,
          'created_at': g.created_at.toIso8601String(),
        };
      }).toList();
    }
    return _sqliteBackend.selectDBGraph(InfoPage.startDate, InfoPage.iStartDB);
  }

  Future<int> insertGraph(InsGrafik object) async {
    if (isMemoryMode) {
      _memoryGraphs.add(
        InfoGrafik(
          'Session',
          object.paw,
          object.vt,
          object.flow,
          object.guid,
          DateTime.now(),
        ),
      );
      return 1;
    }
    return _sqliteBackend.insertGraph(object);
  }

  Future<int> getCount() async {
    if (isMemoryMode) {
      return _memoryGraphs.length;
    }
    return _sqliteBackend.getCount();
  }

  Future<int> deleteFilter(int diffRec) async {
    if (isMemoryMode) {
      if (diffRec <= 0 || _memoryGraphs.isEmpty) return 0;
      final count = diffRec.clamp(0, _memoryGraphs.length);
      _memoryGraphs.removeRange(0, count);
      return count;
    }
    return _sqliteBackend.deleteFilter(diffRec);
  }

  Future<List<InfoGrafik>> getDBGraph() async {
    final mapList = await selectDBGraph();
    return mapList.map(InfoGrafik.fromMap).toList();
  }

  Future<void> closeDB() async {
    if (isMemoryMode) return;
    await _sqliteBackend.close();
  }
}
