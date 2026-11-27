class LogData {
  String log;

  LogData({required this.log});

  LogData.fromMap(Map<String, dynamic> map)
      : log = (map['remark'] as String?) ?? '';

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'remark': log,
    };
  }
}

class SecondsData {
  int seconds;

  SecondsData({required this.seconds});

  SecondsData.fromMap(Map<String, dynamic> map)
      : seconds = (map['seconds'] as num?)?.toInt() ?? 0;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'seconds': seconds,
    };
  }
}

class InfoLog {
  DateTime datelog;
  String remark;

  InfoLog(this.datelog, this.remark);

  InfoLog.fromMap(Map<String, dynamic> map)
      : datelog = DateTime.tryParse(map['datelog']?.toString() ?? '') ??
            DateTime.now(),
        remark = (map['remark'] as String?) ?? '';

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'datelog': datelog.toIso8601String(),
      'remark': remark,
    };
  }
}

class InfoGrafik {
  String title;
  double paw;
  double vt;
  double flow;
  String guid;
  // ignore: non_constant_identifier_names
  DateTime created_at;

  InfoGrafik(
    this.title,
    this.paw,
    this.vt,
    this.flow,
    this.guid,
    this.created_at,
  );

  InfoGrafik.fromMap(Map<String, dynamic> map)
      : title = (map['title'] as String?) ?? '',
        paw = (map['paw'] as num?)?.toDouble() ?? 0.0,
        vt = (map['vt'] as num?)?.toDouble() ?? 0.0,
        flow = (map['flow'] as num?)?.toDouble() ?? 0.0,
        guid = (map['guid'] as String?) ?? '',
        created_at =
            DateTime.tryParse(map['created_at']?.toString() ?? '') ??
                DateTime.now();

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'title': title,
      'paw': paw,
      'vt': vt,
      'guid': guid,
      'flow': flow,
    };
  }
}

class InsGrafik {
  double paw;
  double vt;
  double flow;
  String guid;

  InsGrafik(this.paw, this.vt, this.flow, this.guid);

  InsGrafik.fromMap(Map<String, dynamic> map)
      : paw = (map['paw'] as num?)?.toDouble() ?? 0.0,
        vt = (map['vt'] as num?)?.toDouble() ?? 0.0,
        flow = (map['flow'] as num?)?.toDouble() ?? 0.0,
        guid = (map['guid'] as String?) ?? '';

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'paw': paw,
      'vt': vt,
      'flow': flow,
      'guid': guid,
    };
  }
}

class InfoDS {
  static List<InfoGrafik> linfoDS = <InfoGrafik>[];
}
