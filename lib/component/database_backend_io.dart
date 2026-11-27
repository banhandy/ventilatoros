import 'dart:io' show Directory, Platform;

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:flutterappventilator/component/database_backend_interface.dart';
import 'package:flutterappventilator/component/info.dart';

DatabaseBackend createSqliteBackend() => SqliteDatabaseBackend();

/// SQLite-backed persistence used on Android/iOS live hardware sessions.
class SqliteDatabaseBackend implements DatabaseBackend {
  Database? _database;

  bool get _isMobilePlatform => Platform.isAndroid || Platform.isIOS;

  Future<Database?> _getDb() async {
    if (!_isMobilePlatform) return null;
    if (_database != null && _database!.isOpen) return _database;
    final Directory directory = await getApplicationDocumentsDirectory();
    final String path = '${directory.path}/info.db';
    _database = await openDatabase(path, version: 1, onCreate: _createGraphDb);
    return _database;
  }

  Future<void> _createGraphDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE infograph (
        title TEXT,
        paw NUMERIC,
        vt NUMERIC,
        flow NUMERIC,
        guid TEXT,
        created_at TEXT DEFAULT (datetime('now','localtime'))
      )
    ''');

    await db.execute('''
      CREATE TABLE infographtemp (
        title TEXT,
        paw NUMERIC,
        vt NUMERIC,
        flow NUMERIC,
        guid TEXT,
        created_at TEXT DEFAULT (datetime('now','localtime'))
      )
    ''');

    await db.execute('''
      CREATE TABLE tbllog (
        datelog TEXT DEFAULT (datetime('now','localtime')),
        remark TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tblDuration (
        seconds INTEGER
      )
    ''');
  }

  @override
  Future<void> init() async {
    await _getDb();
  }

  @override
  Future<int> insertLog(InfoLog object) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.insert('tbllog', object.toMap());
  }

  @override
  Future<int> insertLogData(LogData object) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.insert('tbllog', object.toMap());
  }

  @override
  Future<int> selectLogCount() async {
    final db = await _getDb();
    if (db == null) return 0;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM tbllog'),
        ) ??
        0;
  }

  @override
  Future<List<Map<String, dynamic>>> selectLog(int start, int length) async {
    final db = await _getDb();
    if (db == null) return <Map<String, dynamic>>[];
    try {
      return await db.query(
        'tbllog',
        orderBy: 'datelog desc limit $start,$length',
      );
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<int> insertDuration(SecondsData object) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.insert('tblDuration', object.toMap());
  }

  @override
  Future<int> updateDuration(SecondsData object) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.update('tblDuration', object.toMap());
  }

  @override
  Future<int?> getDuration() async {
    final db = await _getDb();
    if (db == null) return 0;
    return Sqflite.firstIntValue(
      await db.rawQuery('SELECT seconds FROM tblDuration'),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> selectDBGraph(
    String startDate,
    int startDb,
  ) async {
    final db = await _getDb();
    if (db == null) return <Map<String, dynamic>>[];
    try {
      return await db.query(
        'infograph',
        where: "created_at < '$startDate'",
        orderBy: 'created_at desc, guid desc limit $startDb,300',
      );
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<int> insertGraph(InsGrafik object) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.insert('infograph', object.toMap());
  }

  @override
  Future<int> getCount() async {
    final db = await _getDb();
    if (db == null) return 0;
    return Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM infograph'),
        ) ??
        0;
  }

  @override
  Future<int> deleteFilter(int diffRec) async {
    final db = await _getDb();
    if (db == null) return 0;
    return db.delete(
      'infograph',
      where:
          'guid IN (select guid from infograph order by created_at asc, guid asc limit $diffRec)',
    );
  }

  @override
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }
}
