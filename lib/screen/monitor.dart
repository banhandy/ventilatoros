import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:flutterappventilator/component/alarmbox.dart';
import 'package:flutterappventilator/component/confirmdialog.dart';
import 'package:flutterappventilator/component/database_helper.dart';
import 'package:flutterappventilator/component/grafikwithpointer.dart';
import 'package:flutterappventilator/component/graphdbwithpointer.dart';
import 'package:flutterappventilator/component/info.dart';
import 'package:flutterappventilator/component/infobox.dart';
import 'package:flutterappventilator/component/informationdialogbox.dart';
import 'package:flutterappventilator/component/logcard.dart';
import 'package:flutterappventilator/component/rangevaluepickerdialog.dart';
import 'package:flutterappventilator/component/reusablecard.dart';
import 'package:flutterappventilator/component/settingbutton.dart';
import 'package:flutterappventilator/component/simplegraph.dart';
import 'package:flutterappventilator/component/valuepickerdialog.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/dtmodel.dart';
import 'package:flutterappventilator/screen/patientdetails.dart';
import 'package:flutterappventilator/services/demo_ventilator_transport.dart';
import 'package:flutterappventilator/services/sound_service.dart';
import 'package:flutterappventilator/ventilator.dart';

class MonitorPage extends StatefulWidget {
  static const String id = 'monitor_screen';

  final bool isDemo;

  const MonitorPage({super.key, this.isDemo = false});

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  final SoundService _soundService = SoundService();

  bool soundAlarm = true;
  int index = 0;
  int calibIndex = 0;
  Ventilator? _ventilator;
  String ventType = Ventilator.modeCMV;
  String patientType = Ventilator.optionAdult;
  String patientName = 'Demo Patient';
  String patientGender = Ventilator.genderMale;
  DateTime patientBirthDate = DateTime(1990, 1, 1);
  int patientAge = 35;
  int patientHeight = 170;
  Timer? _timer;
  bool _start = false;
  bool _calibStart = false;
  final int _refreshSpeed = 100;

  /// for DB
  final DbHelper dbHelper = DbHelper();
  List<InfoLog> _lInfo = <InfoLog>[];
  String prevAlarmText = '';
  bool _infGrph = true;
  int dbIndex = kDataWidth - 1;

  /// for blinking alarm for each second
  String alarmText = '';
  bool alarmTextBlink = false;
  bool airAlarm = false;
  bool o2Alarm = false;
  bool fiO2Alarm = false;
  bool mVeAlarm = false;
  bool pAlarm = false;
  bool vtEAlarm = false;
  bool hUAlarm = false;
  bool tAlarm = false;
  bool uvAlarm = false;
  bool acAlarm = false;
  bool batAlarm = false;

  int _flagSpeed = 0;
  int _flagAlarmSound = 0;
  bool _showSPO2Graph = false;
  bool _showETCO2Graph = false;

  String _selectedGraph = '';
  bool _graphPressed = false;
  String _selectedLoop = 'none';
  bool _showLog = false;
  bool _showInfo = false;

  int indexImage = 11;

  /// for state
  bool flagStatus = false;
  String stringStatus = '';
  String status = 'Idle';

  Future<void> _initVentilator() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      ventType = prefs.getString('ventType') ?? Ventilator.modeCMV;
      patientType = prefs.getString('patientType') ?? Ventilator.optionAdult;
      patientName = prefs.getString('patientName') ?? 'Demo Patient';
      patientHeight = prefs.getInt('patientHeight') ?? 170;
      patientGender = prefs.getString('patientGender') ?? Ventilator.genderMale;
      final birthStr = prefs.getString('birthdate');
      patientBirthDate =
          (birthStr != null ? DateTime.tryParse(birthStr) : null) ??
              DateTime(1990, 1, 1);
      patientAge =
          (DateTime.now().difference(patientBirthDate).inDays / 365).truncate();

      final vent = Ventilator(
        ventType: ventType,
        patientType: patientType,
        patientHeight: patientHeight,
        patientGender: patientGender,
        isDemo: widget.isDemo || kIsWeb,
        soundService: _soundService,
      );
      _ventilator = vent;

      await dbHelper.initgraphDb();
      await dbHelper.insertLogData(
        LogData(
          log:
              'Ventilator Setup For New Patient : $patientName, Age : $patientAge, Height : $patientHeight cm, Gender : $patientGender, Option : $patientType, Mode : $ventType${vent.isDemoMode ? ' [DEMO]' : ''}',
        ),
      );
      getLogCount();
      getLog();

      _timer = Timer.periodic(
        Duration(milliseconds: _refreshSpeed),
        _loopVentilator,
      );
      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Fall back to defaults if SharedPreferences fails.
    }
  }

  void getLogGraph() {
    dbHelper.getDBGraph().then((tableList) {
      InfoDS.linfoDS = tableList;
      _ventilator?.setUPDBData();
      if (mounted) setState(() {});
    });
  }

  void getLog() {
    dbHelper.getViewLog().then((tableList) {
      if (!mounted) return;
      setState(() {
        _lInfo = tableList;
      });
    });
  }

  void getLogCount() {
    dbHelper.selectLogCount().then((value) {
      LogPage.iTotalData = value;
    });
  }

  @override
  void initState() {
    super.initState();

    if (!kIsWeb) {
      try {
        WakelockPlus.enable();
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        SystemChrome.setPreferredOrientations(<DeviceOrientation>[
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } catch (_) {
        // Ignore platform channel errors in headless tests.
      }
    }

    InfoIdle.bdelay = false;
    InfoPage.iStart = 0;
    InfoPage.iLength = kDataWidth;
    InfoPage.bInfo = false;
    LogPage.iStart = 0;
    LogPage.iLength = 50;

    _initVentilator();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    unawaited(_ventilator?.connectionStop());
    unawaited(_soundService.dispose());
    super.dispose();
  }

  void _loopVentilator(Timer t) {
    final vent = _ventilator;
    if (!mounted || vent == null) return;

    setState(() {
      if (vent.getConnection()) {
        if (stringStatus == '' || status == 'Connecting') {
          status = vent.isDemoMode ? 'Demo Simulator Connected' : 'Machine Connected';
        }
        _flagSpeed++;
        _flagAlarmSound++;
        if (_flagAlarmSound > 2000 / _refreshSpeed) {
          _flagAlarmSound = 1;
        }

        if (_flagSpeed > 1000 / _refreshSpeed) {
          _flagSpeed = 1;
          if (_start) _checkAlarm(vent);
        }

        if (_calibStart) {
          vent.startCalib();
          index = vent.getIndex();
        }
        if (_start) {
          vent.startVenting(index);
          index = vent.getIndex();
        } else {
          if (flagStatus) {
            switch (stringStatus) {
              case 'Air':
                if (vent.getAirLeakCheckStatus()) {
                  status = 'Success';
                  flagStatus = false;
                } else {
                  status += '.';
                }
                break;
              case 'Flow':
                if (vent.getSensorFlowCheckStatus()) {
                  index = 0;
                  _calibStart = false;
                  status = 'Success';
                  flagStatus = false;
                } else {
                  status += '.';
                }
                break;
              case 'Pressure':
                if (vent.getSensorPressureCheckStatus()) {
                  index = 0;
                  _calibStart = false;
                  status = 'Success';
                  flagStatus = false;
                } else {
                  status += '.';
                }
                break;
              case 'O2 Cell':
                if (vent.getSensorO2CheckStatus()) {
                  status = 'Success';
                  flagStatus = false;
                } else {
                  status += '.';
                }
                break;
              case 'Init':
                if (vent.getInitMachineStatus()) {
                  status = 'Success';
                  flagStatus = false;
                } else {
                  status += '.';
                }
                break;
            }
            if (!flagStatus && status == 'Success') {
              unawaited(
                dbHelper.insertLogData(
                  LogData(log: 'Pre Use Check Passed :  $stringStatus'),
                ),
              );
            }
          }
        }
      } else {
        vent.resetCheckList();
        status = 'Connecting';
        stringStatus = '';
        flagStatus = false;
        _calibStart = false;
      }
    });
  }

  void _checkAlarm(Ventilator vent) {
    vent.getOtherMachineStatus();
    if (vent.getBatteryStatus() == 5) {
      acAlarm = false;
      batAlarm = false;
    } else if (vent.getBatteryStatus() == 1) {
      batAlarm = true;
      acAlarm = true;
    } else {
      batAlarm = false;
      acAlarm = true;
    }
    o2Alarm = vent.getO2Flag() == 1;
    airAlarm = vent.getAirFlag() == 1;
    uvAlarm = vent.getUvFlag() == 1;

    if (vent.getCurrentHuValue() <
        vent.getMinAlarmValue(Ventilator.stringHumidifier)) {
      hUAlarm = true;
      alarmText = ' |HU LOW| ';
    } else if (vent.getCurrentHuValue() >
        vent.getMaxAlarmValue(Ventilator.stringHumidifier)) {
      hUAlarm = true;
      alarmText = ' |HU HIGH| ';
    } else {
      hUAlarm = false;
      alarmText = '';
    }

    if (vent.getTemperatureValue() <
        vent.getMinAlarmValue(Ventilator.stringTemp)) {
      tAlarm = true;
      alarmText += ' |TEMP LOW| ';
    } else if (vent.getTemperatureValue() >
        vent.getMaxAlarmValue(Ventilator.stringTemp)) {
      tAlarm = true;
      alarmText += ' |TEMP HIGH| ';
    } else {
      tAlarm = false;
    }

    if (vent.getCurrentFiO2Value() <
        vent.getMinAlarmValue(Ventilator.stringFiO2)) {
      fiO2Alarm = true;
      alarmText += ' |FIO2 LOW| ';
    } else if (vent.getCurrentFiO2Value() >
        vent.getMaxAlarmValue(Ventilator.stringFiO2)) {
      fiO2Alarm = true;
      alarmText += ' |FIO2 HIGH| ';
    } else {
      fiO2Alarm = false;
    }

    if (vent.getPPeakValue() <
        vent.getMinAlarmValue(Ventilator.stringPressure)) {
      pAlarm = true;
      alarmText += ' |PRESSURE LOW| ';
    } else if (vent.getPPeakValue() >
        vent.getMaxAlarmValue(Ventilator.stringPressure)) {
      pAlarm = true;
      alarmText += ' |PRESSURE HIGH| ';
    } else {
      pAlarm = false;
    }

    if (vent.getCurrentMve() <
        vent.getMinAlarmValue(Ventilator.stringMinuteVentilation)) {
      mVeAlarm = true;
      alarmText += ' |MVe LOW| ';
    } else if (vent.getCurrentMve() >
        vent.getMaxAlarmValue(Ventilator.stringMinuteVentilation)) {
      mVeAlarm = true;
      alarmText += ' |MVe HIGH| ';
    } else {
      mVeAlarm = false;
    }

    if (vent.getCurrentVTi() < vent.getMinAlarmValue(Ventilator.stringVTidal)) {
      vtEAlarm = true;
      alarmText += ' |VT LOW| ';
    } else if (vent.getCurrentVTi() >
        vent.getMaxAlarmValue(Ventilator.stringVTidal)) {
      vtEAlarm = true;
      alarmText += ' |VT HIGH| ';
    } else {
      vtEAlarm = false;
    }

    if (alarmText.isNotEmpty) {
      alarmTextBlink = true;
      if (prevAlarmText.compareTo(alarmText) != 0) {
        prevAlarmText = alarmText;
        dbHelper.insertLogData(LogData(log: 'Alarm :  $alarmText'));
      }
    } else {
      alarmTextBlink = false;
      prevAlarmText = '';
    }
  }

  bool _blinkAlarm(bool alarm) {
    if (alarm) {
      if (_flagSpeed == 1000 / _refreshSpeed) {
        if (_start && soundAlarm && _flagAlarmSound == 2000 / _refreshSpeed) {
          unawaited(_soundService.playAlarmBeep());
        }
        return true;
      }
    }
    return false;
  }

  Widget _buildDemoBadge(Ventilator vent) {
    final scenario = vent.demoScenario;
    final label = scenario == DemoScenario.normal
        ? 'DEMO MODE'
        : 'DEMO • ${scenario.label.toUpperCase()}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(20.0),
        onTap: _showDemoControlsDialog,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: Colors.amber.shade700,
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.science, size: 18.0, color: Colors.black),
              const SizedBox(width: 6.0),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDemoControlsDialog() async {
    final vent = _ventilator;
    if (vent == null) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: kSecondaryColor,
            title: const Row(
              children: <Widget>[
                Icon(Icons.science, color: Colors.amber),
                SizedBox(width: 10.0),
                Text('Demo Simulator Controls'),
              ],
            ),
            content: SizedBox(
              width: 480.0,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (!vent.getCalibrationStatus()) ...<Widget>[
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade700,
                          foregroundColor: Colors.black,
                        ),
                        icon: const Icon(Icons.check_circle),
                        label: const Text('Auto-Pass All Calibration Checks'),
                        onPressed: () {
                          vent.autoPassDemoCalibration();
                          dbHelper.insertLogData(
                            LogData(log: 'Demo Mode : Auto-Pass Calibration'),
                          );
                          setState(() {
                            status = 'Demo Ready';
                            flagStatus = false;
                            _calibStart = false;
                          });
                          setDialogState(() {});
                        },
                      ),
                      const SizedBox(height: 12.0),
                    ],
                    const Text(
                      'Select Clinical Scenario:',
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    ...DemoScenario.values.map((scenario) {
                      final selected = vent.demoScenario == scenario;
                      return Card(
                        color: selected ? kAccentColor : kPrimaryColor,
                        child: ListTile(
                          leading: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: Colors.white,
                          ),
                          title: Text(scenario.label),
                          subtitle: Text(
                            scenario.description,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          onTap: () {
                            vent.setDemoScenario(scenario);
                            dbHelper.insertLogData(
                              LogData(
                                log: 'Demo Scenario : ${scenario.label}',
                              ),
                            );
                            setState(() {});
                            setDialogState(() {});
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('CLOSE'),
              ),
            ],
          );
        },
      ),
    );
  }

  PreferredSizeWidget? _generateHeader(Ventilator vent) {
    final bool ready = vent.getCalibrationStatus() && vent.getConnection();
    if (!ready && !vent.isDemoMode) return null;

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: _blinkAlarm(alarmTextBlink) && _start
          ? kAccentColor
          : kPrimaryColor,
      title: alarmTextBlink && _start
          ? GestureDetector(
              onDoubleTap: () {
                soundAlarm = !soundAlarm;
                unawaited(
                  dbHelper.insertLogData(
                    LogData(
                      log:
                          'Alarm Audio :  ${soundAlarm ? 'Unmuted' : 'Muted'}',
                    ),
                  ),
                );
              },
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  alarmText,
                  style: const TextStyle(
                    fontSize: 22.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Hero(
                    tag: 'logo',
                    child: Image.asset(
                      'images/logo.png',
                      height: 36.0,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  const Text('Ventilator'),
                ],
              ),
            ),
      actions: <Widget>[
        if (vent.isDemoMode) _buildDemoBadge(vent),
        Visibility(
          visible: !(alarmTextBlink && _start),
          child: Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  kVentSeries,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 22.0),
                ),
                Text(
                  kSerialNumber,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 13.0),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<bool?> _showInformationDialog(
    String title,
    Widget child,
    Color bgColor,
    Color btnOkColor,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => InfoDialog(
        childWidget: child,
        title: title,
        bgColor: bgColor,
        btnOkColor: btnOkColor,
      ),
    );
  }

  Future<bool> _showConfirmationDialog(String title, Widget child) async {
    final bool? selectedValue = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        childWidget: child,
        title: title,
        bgColor: kSecondaryColor,
        btnNoColor: kAccentColor,
        btnYesColor: kSecondaryColor,
      ),
    );
    return selectedValue ?? false;
  }

  Future<double?> _showValuePickerDialogDecimal(
    String title,
    double value,
    String unit,
    Color bgColor,
    Color btnColor,
    bool unitFront,
    double division,
  ) {
    final vent = _ventilator!;
    return showDialog<double>(
      context: context,
      builder: (context) => ValuePickerDialog(
        initialValue: value,
        minValue: vent.getMinSettingValue(title),
        maxValue: vent.getMaxSettingValue(title),
        title: title,
        unit: unit,
        bgColor: bgColor,
        btnColor: btnColor,
        unitFront: unitFront,
        isDecimal: true,
        division: division,
      ),
    );
  }

  Future<MinMaxData?> _showRangeValuePickerDialogInt(
    String title,
    MinMaxData minMaxData,
    String unit,
    Color bgColor,
    Color btnColor,
    bool unitFront,
    double division,
  ) {
    final vent = _ventilator!;
    return showDialog<MinMaxData>(
      context: context,
      builder: (context) => RangeValuePickerDialog(
        minMaxData: minMaxData,
        minValue: vent.getMinSettingValue(title),
        maxValue: vent.getMaxSettingValue(title),
        title: title,
        unit: unit,
        bgColor: bgColor,
        btnColor: btnColor,
        unitFront: unitFront,
        division: division,
      ),
    );
  }

  Future<int?> _showValuePickerDialogInt(
    String title,
    int value,
    String unit,
    Color bgColor,
    Color btnColor,
    bool unitFront,
    double division,
  ) async {
    final vent = _ventilator!;
    final double? selectedValue = await showDialog<double>(
      context: context,
      builder: (context) => ValuePickerDialog(
        initialValue: value.toDouble(),
        minValue: vent.getMinSettingValue(title),
        maxValue: vent.getMaxSettingValue(title),
        title: title,
        unit: unit,
        bgColor: bgColor,
        btnColor: btnColor,
        unitFront: unitFront,
        division: division,
      ),
    );
    return selectedValue?.toInt();
  }

  List<Widget> _generateStatusText(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: !vent.isBluetoothError()
            ? Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Status : $status',
                    style: const TextStyle(fontSize: 26.0),
                  ),
                ),
              )
            : MaterialButton(
                color: kAccentColor,
                child: const Text(
                  'Connect To Machine',
                  style: TextStyle(fontSize: 26.0),
                ),
                onPressed: () {
                  vent.reconnectToMachine();
                },
              ),
      ),
    ];
  }

  List<Widget> _generateSettingButtons(Ventilator vent) {
    return <Widget>[
      SettingButton(
        btnColor: kSecondaryColor,
        title: Ventilator.stringFiO2,
        unit: '%',
        value: vent.getFiO2Value(),
        onPress: () async {
          final int? selectedValue = await _showValuePickerDialogInt(
            Ventilator.stringFiO2,
            vent.getFiO2Value(),
            '%',
            kSecondaryColor,
            kAccentColor,
            false,
            10,
          );
          if (selectedValue != null) {
            vent.setFiO2Value(selectedValue);
            unawaited(
              dbHelper.insertLogData(
                LogData(log: 'Set :  ${Ventilator.stringFiO2} to $selectedValue'),
              ),
            );
          }
        },
      ),
      Visibility(
        visible: vent.isVisibleVolume(),
        child: SettingButton(
          btnColor: kSecondaryColor,
          title: Ventilator.stringVTidal,
          unit: 'ml',
          value: vent.getVTidalValue(),
          onPress: () async {
            final int? selectedValue = await _showValuePickerDialogInt(
              Ventilator.stringVTidal,
              vent.getVTidalValue(),
              'ml',
              kSecondaryColor,
              kAccentColor,
              false,
              50,
            );
            if (selectedValue != null) {
              vent.setVTidalValue(selectedValue);
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log: 'Set :  ${Ventilator.stringVTidal} to $selectedValue',
                  ),
                ),
              );
            }
          },
        ),
      ),
      SettingButton(
        btnColor: kSecondaryColor,
        title: Ventilator.stringPeep,
        unit: 'cmH2O',
        value: vent.getPeepValue(),
        onPress: () async {
          final int? selectedValue = await _showValuePickerDialogInt(
            Ventilator.stringPeep,
            vent.getPeepValue(),
            'cmH2O',
            kSecondaryColor,
            kAccentColor,
            false,
            1,
          );
          if (selectedValue != null) {
            vent.setPeepValue(selectedValue);
            unawaited(
              dbHelper.insertLogData(
                LogData(log: 'Set :  ${Ventilator.stringPeep} to $selectedValue'),
              ),
            );
          }
        },
      ),
      Visibility(
        visible: vent.isVisiblePressure(),
        child: SettingButton(
          btnColor: kSecondaryColor,
          title: Ventilator.stringPressure,
          unit: 'cmH2O',
          value: vent.getPressureValue(),
          onPress: () async {
            final int? selectedValue = await _showValuePickerDialogInt(
              Ventilator.stringPressure,
              vent.getPressureValue(),
              'cmH2O',
              kSecondaryColor,
              kAccentColor,
              false,
              10,
            );
            if (selectedValue != null) {
              vent.setPressureValue(selectedValue);
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log: 'Set :  ${Ventilator.stringPressure} to $selectedValue',
                  ),
                ),
              );
            }
          },
        ),
      ),
      Visibility(
        visible: vent.isVisibleFlow(),
        child: SettingButton(
          btnColor: kSecondaryColor,
          title: Ventilator.stringFlow,
          unit: 'lpm',
          decimalValue: vent.getFlowValue(),
          isDecimal: true,
          onPress: () async {
            final double? selectedValue = await _showValuePickerDialogDecimal(
              Ventilator.stringFlow,
              vent.getFlowValue(),
              'lpm',
              kSecondaryColor,
              kAccentColor,
              false,
              0.5,
            );
            if (selectedValue != null) {
              vent.setFlowValue(double.parse(selectedValue.toStringAsFixed(1)));
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log:
                        'Set :  ${Ventilator.stringFlow} to ${selectedValue.toStringAsFixed(1)}',
                  ),
                ),
              );
            }
          },
        ),
      ),
      SettingButton(
        btnColor: kSecondaryColor,
        title: Ventilator.stringOverPressure,
        unit: 'cmH2O',
        value: vent.getOverPressureValue(),
        onPress: () async {
          final int? selectedValue = await _showValuePickerDialogInt(
            Ventilator.stringOverPressure,
            vent.getOverPressureValue(),
            'cmH2O',
            kSecondaryColor,
            kAccentColor,
            false,
            10,
          );
          if (selectedValue != null) {
            vent.setOverPressureValue(selectedValue);
            unawaited(
              dbHelper.insertLogData(
                LogData(
                  log: 'Set :  ${Ventilator.stringOverPressure} to $selectedValue',
                ),
              ),
            );
          }
        },
      ),
      Visibility(
        visible: ventType == Ventilator.modePSV,
        child: SettingButton(
          onLongPress: () async {
            final bool switchConfirmed = await _showConfirmationDialog(
              'Switch Trigger',
              Text(
                vent.getSelectedTrigger() == Ventilator.stringPTrigger
                    ? 'Switch To ${Ventilator.stringFTrigger} ?'
                    : 'Switch To ${Ventilator.stringPTrigger}?',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20.0),
              ),
            );
            if (switchConfirmed) {
              vent.switchTrigger();
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log: 'Switch Trigger :  ${vent.getSelectedTrigger()}',
                  ),
                ),
              );
            }
          },
          btnColor: kSecondaryColor,
          title: vent.getSelectedTrigger(),
          unit: vent.getSelectedTrigger() == Ventilator.stringPTrigger
              ? 'cmH2O'
              : 'lpm',
          value: vent.getSelectedTrigger() == Ventilator.stringPTrigger
              ? vent.getPTrigger()
              : vent.getFTrigger(),
          onPress: () async {
            final int? selectedValue = await _showValuePickerDialogInt(
              vent.getSelectedTrigger(),
              vent.getSelectedTrigger() == Ventilator.stringPTrigger
                  ? vent.getPTrigger()
                  : vent.getFTrigger(),
              vent.getSelectedTrigger() == Ventilator.stringPTrigger
                  ? 'cmH2O'
                  : 'lpm',
              kSecondaryColor,
              kAccentColor,
              false,
              1,
            );
            if (selectedValue != null) {
              if (vent.getSelectedTrigger() == Ventilator.stringPTrigger) {
                vent.setPTrigger(selectedValue);
              } else {
                vent.setFTrigger(selectedValue);
              }
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log: 'Set :  ${vent.getSelectedTrigger()} to $selectedValue',
                  ),
                ),
              );
            }
          },
        ),
      ),
      Visibility(
        visible:
            ventType == Ventilator.modeSIMV || ventType == Ventilator.modePSIMV,
        child: SettingButton(
          btnColor: kSecondaryColor,
          title: Ventilator.stringSpontaneousBreath,
          unit: 'cycle',
          value: vent.getSpontanBreath(),
          onPress: () async {
            final int? selectedValue = await _showValuePickerDialogInt(
              Ventilator.stringSpontaneousBreath,
              vent.getSpontanBreath(),
              'cycle',
              kSecondaryColor,
              kAccentColor,
              false,
              1,
            );
            if (selectedValue != null) {
              vent.setSpontanBreath(selectedValue);
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log:
                        'Set :  ${Ventilator.stringSpontaneousBreath} to $selectedValue',
                  ),
                ),
              );
            }
          },
        ),
      ),
      Visibility(
        visible: vent.isVisibleIERatio(),
        child: SettingButton(
          onLongPress: () async {
            final bool reverseIE = await _showConfirmationDialog(
              'Reverse IE Ratio',
              const Text(
                'Do You Want to Reverse I/E Ratio?',
                style: TextStyle(fontSize: 20.0),
              ),
            );
            if (reverseIE) {
              vent.setReverseIE();
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log:
                        'Reverse I/E Ratio :  ${vent.isReverseIE() ? 'Enabled' : 'Disabled'}',
                  ),
                ),
              );
            }
          },
          btnColor: kSecondaryColor,
          title: Ventilator.stringIERatio,
          unit: vent.isReverseIE() ? '/ 1' : '1 /',
          decimalValue: vent.getIERatioValue(),
          unitFront: !vent.isReverseIE(),
          isDecimal: true,
          onPress: () async {
            final double? selectedValue = await _showValuePickerDialogDecimal(
              Ventilator.stringIERatio,
              vent.getIERatioValue(),
              vent.isReverseIE() ? '/ 1' : '1 /',
              kSecondaryColor,
              kAccentColor,
              !vent.isReverseIE(),
              0.1,
            );
            if (selectedValue != null) {
              vent.setIERatioValue(
                double.parse(selectedValue.toStringAsFixed(1)),
              );
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log:
                        'Set :  ${Ventilator.stringIERatio} to ${selectedValue.toStringAsFixed(1)}',
                  ),
                ),
              );
            }
          },
        ),
      ),
      Visibility(
        visible: vent.isVisibleRespiration(),
        child: SettingButton(
          btnColor: kSecondaryColor,
          title: Ventilator.stringResRate,
          unit: 'bpm',
          value: vent.getRestRateValue(),
          onPress: () async {
            final int? selectedValue = await _showValuePickerDialogInt(
              Ventilator.stringResRate,
              vent.getRestRateValue(),
              'bpm',
              kSecondaryColor,
              kAccentColor,
              false,
              1,
            );
            if (selectedValue != null) {
              vent.setRestRateValue(selectedValue);
              unawaited(
                dbHelper.insertLogData(
                  LogData(
                    log:
                        'Set :  ${Ventilator.stringResRate} to $selectedValue',
                  ),
                ),
              );
            }
          },
        ),
      ),
    ];
  }

  List<Widget> _generateStatusRow(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: ReusableCard(
          onPress: () {
            _showInformationDialog(
              'Patient Information',
              Column(
                children: <Widget>[
                  const Center(
                    child: FaIcon(FontAwesomeIcons.userInjured, size: 44.0),
                  ),
                  const SizedBox(height: 16.0),
                  Text('Name : $patientName', style: const TextStyle(fontSize: 22.0)),
                  const SizedBox(height: 10.0),
                  Text('Age : $patientAge', style: const TextStyle(fontSize: 22.0)),
                  const SizedBox(height: 10.0),
                  Text(
                    'Height : $patientHeight cm',
                    style: const TextStyle(fontSize: 22.0),
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    'Gender : $patientGender',
                    style: const TextStyle(fontSize: 22.0),
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    'IBW : ${vent.getWeight().toStringAsFixed(1)} kg',
                    style: const TextStyle(fontSize: 22.0),
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    'Ideal TV ($kVtIBW ml/kg) : ${vent.getIdealVT()} ml',
                    style: const TextStyle(fontSize: 22.0),
                  ),
                ],
              ),
              kSecondaryColor,
              kAccentColor,
            );
          },
          colour: kSecondaryColor,
          cardChild: const Center(
            child: FaIcon(FontAwesomeIcons.userInjured, size: 34.0),
          ),
        ),
      ),
      Expanded(
        flex: 3,
        child: ReusableCard(
          colour: kSecondaryColor,
          onPress: () async {
            if (!_start) {
              final StreamController<String> controller =
                  StreamController<String>.broadcast();
              final bool? selectedValue = await showDialog<bool>(
                context: context,
                builder: (context) => _generateVentSelection(controller, vent),
              );
              await controller.close();
              if (selectedValue == true && mounted) {
                setState(() {});
              }
            }
          },
          cardChild: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Text('Mode', style: TextStyle(fontSize: 16.0)),
                    Text(
                      vent.getMode(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16.0),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: ReusableCard(
          colour: kSecondaryColor,
          onPress: () async {
            if (!_start) {
              final StreamController<String> controller =
                  StreamController<String>.broadcast();
              final bool? selectedValue = await showDialog<bool>(
                context: context,
                builder: (context) => _generateOptionSelection(controller, vent),
              );
              await controller.close();
              if (selectedValue == true && mounted) {
                setState(() {});
              }
            }
          },
          cardChild: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Text('Option', style: TextStyle(fontSize: 16.0)),
                    Text(
                      vent.getOption(),
                      style: const TextStyle(fontSize: 16.0),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: ReusableCard(
          colour: vent.isInspHold() ? Colors.green : kSecondaryColor,
          cardChild: const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Text('INSP', style: TextStyle(fontSize: 16.0)),
                    Text('HOLD', style: TextStyle(fontSize: 16.0)),
                  ],
                ),
              ),
            ),
          ),
          onPress: () async {
            if (_start) {
              final bool inshold = await _showConfirmationDialog(
                'Inspiration Hold',
                Text(
                  vent.isInspHold()
                      ? 'Do You Want to Stop Inspiration Hold?'
                      : 'Do You Want to Start Inspiration Hold?',
                  style: const TextStyle(fontSize: 20.0),
                ),
              );
              if (inshold) {
                vent.switchInspHold();
                unawaited(
                  dbHelper.insertLogData(
                    LogData(
                      log:
                          'Inspiration Hold :  ${vent.isInspHold() ? 'Start' : 'Stop'}',
                    ),
                  ),
                );
              }
            }
          },
        ),
      ),
      Expanded(
        child: ReusableCard(
          colour: vent.getConnection() ? Colors.green : kSecondaryColor,
          onPress: () {
            if (!vent.getConnection()) vent.reconnectToMachine();
          },
          cardChild: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Text('Duration', style: TextStyle(fontSize: 16.0)),
                    Text(
                      vent.getDuration(),
                      style: const TextStyle(fontSize: 16.0),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: ReusableCard(
          colour: kSecondaryColor,
          cardChild: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Text('Status', style: TextStyle(fontSize: 16.0)),
                    FaIcon(
                      vent.getBatteryStatus() == 5
                          ? FontAwesomeIcons.plug
                          : vent.getBatteryStatus() == 4
                              ? FontAwesomeIcons.batteryFull
                              : vent.getBatteryStatus() == 3
                                  ? FontAwesomeIcons.batteryThreeQuarters
                                  : vent.getBatteryStatus() == 2
                                      ? FontAwesomeIcons.batteryHalf
                                      : FontAwesomeIcons.batteryQuarter,
                      size: 24.0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: ReusableCard(
          key: const Key('start_pause_button'),
          colour: _start ? kSecondaryColor : kAccentColor,
          cardChild: Center(
            child: FaIcon(
              _start
                  ? FontAwesomeIcons.circlePause
                  : FontAwesomeIcons.circlePlay,
              key: Key(_start ? 'pause_icon' : 'play_icon'),
              size: 36.0,
            ),
          ),
          onPress: () async {
            if (vent.getCalibrationStatus() && vent.getConnection()) {
              final bool flagAnswer = await _showConfirmationDialog(
                _start ? 'Pause Ventilation' : 'Start Ventilation',
                Text(
                  _start
                      ? 'Do You Want to Pause Ventilation?'
                      : 'Do You Want to Start Ventilation?',
                  style: const TextStyle(fontSize: 20.0),
                ),
              );
              if (flagAnswer) {
                setState(() {
                  if (_start) {
                    vent.pauseVenting();
                    unawaited(
                      dbHelper.insertLogData(LogData(log: 'Ventilation :  Paused')),
                    );
                  } else {
                    vent.continueVenting();
                    unawaited(
                      dbHelper.insertLogData(LogData(log: 'Ventilation :  Start')),
                    );
                  }
                  _start = !_start;
                });
              }
            }
          },
        ),
      ),
      Expanded(
        child: ReusableCard(
          colour: kSecondaryColor,
          cardChild: const Center(
            child: FaIcon(FontAwesomeIcons.powerOff, size: 34.0),
          ),
          onPress: () async {
            if (!_start) {
              final bool exit = await _showConfirmationDialog(
                'Stop Monitoring?',
                const Text(
                  'Do You Want to Stop Monitoring Machine?',
                  style: TextStyle(fontSize: 20.0),
                ),
              );
              if (exit) {
                await dbHelper.insertLogData(
                  LogData(log: 'Monitoring :  Stopped'),
                );
                await vent.connectionStop();
                if (!mounted) return;
                await Navigator.pushReplacementNamed(
                  context,
                  PatientDetailsPage.id,
                );
              }
            }
          },
        ),
      ),
    ];
  }

  Future<void> _editAlarmRange(
    Ventilator vent,
    String paramKey,
    String unit,
  ) async {
    final MinMaxData? selectedValue = await _showRangeValuePickerDialogInt(
      paramKey,
      MinMaxData(
        min: vent.getMinAlarmValue(paramKey),
        max: vent.getMaxAlarmValue(paramKey),
      ),
      unit,
      kSecondaryColor,
      kAccentColor,
      false,
      1,
    );
    if (selectedValue != null) {
      vent.setMinAlarmValue(paramKey, selectedValue.min);
      vent.setMaxAlarmValue(paramKey, selectedValue.max);
      unawaited(
        dbHelper.insertLogData(
          LogData(
            log:
                'Set Alarm Limit : $paramKey between ${selectedValue.min.toStringAsFixed(0)} to ${selectedValue.max.toStringAsFixed(0)}',
          ),
        ),
      );
    }
  }

  List<Widget> _generateAlarmButtonSideWay(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'O2',
              lowerText: 'Supply Down',
              bgColor: _blinkAlarm(o2Alarm) ? kAccentColor : kSecondaryColor,
            ),
            AlarmBox(
              upperText: 'Air',
              lowerText: 'Supply Down',
              bgColor: _blinkAlarm(airAlarm) ? kAccentColor : kSecondaryColor,
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'FiO2',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(fiO2Alarm) ? kAccentColor : kSecondaryColor,
              onPress: () => _editAlarmRange(vent, Ventilator.stringFiO2, '%'),
            ),
            AlarmBox(
              upperText: 'MVe',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(mVeAlarm) ? kAccentColor : kSecondaryColor,
              onPress: () => _editAlarmRange(
                vent,
                Ventilator.stringMinuteVentilation,
                'lpm',
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'P',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(pAlarm) ? kAccentColor : kSecondaryColor,
              onPress: () =>
                  _editAlarmRange(vent, Ventilator.stringPressure, 'cmH2O'),
            ),
            AlarmBox(
              upperText: 'VT',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(vtEAlarm) ? kAccentColor : kSecondaryColor,
              onPress: () =>
                  _editAlarmRange(vent, Ventilator.stringVTidal, 'ml'),
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'HU',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(hUAlarm) ? kAccentColor : kSecondaryColor,
              onPress: () =>
                  _editAlarmRange(vent, Ventilator.stringHumidifier, '%'),
            ),
            AlarmBox(
              upperText: 'T',
              lowerText: 'High/Low',
              bgColor: _blinkAlarm(tAlarm) ? kAccentColor : kSecondaryColor,
              onPress: () =>
                  _editAlarmRange(vent, Ventilator.stringTemp, '°C'),
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'UV',
              lowerText: 'Off',
              bgColor: _blinkAlarm(uvAlarm) ? kAccentColor : kSecondaryColor,
            ),
            AlarmBox(
              upperText: 'AC',
              lowerText: 'Off',
              bgColor: _blinkAlarm(acAlarm) ? kAccentColor : kSecondaryColor,
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          children: <Widget>[
            AlarmBox(
              upperText: 'BAT',
              lowerText: 'Low',
              bgColor: _blinkAlarm(batAlarm) ? kAccentColor : kSecondaryColor,
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateAlarmButton(Ventilator vent) {
    return <Widget>[
      AlarmBox(
        upperText: 'O2',
        lowerText: 'Supply Down',
        bgColor: _blinkAlarm(o2Alarm) ? kAccentColor : kSecondaryColor,
      ),
      AlarmBox(
        upperText: 'Air',
        lowerText: 'Supply Down',
        bgColor: _blinkAlarm(airAlarm) ? kAccentColor : kSecondaryColor,
      ),
      AlarmBox(
        upperText: 'FiO2',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(fiO2Alarm) ? kAccentColor : kSecondaryColor,
        onPress: () => _editAlarmRange(vent, Ventilator.stringFiO2, '%'),
      ),
      AlarmBox(
        upperText: 'MVe',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(mVeAlarm) ? kAccentColor : kSecondaryColor,
        onPress: () =>
            _editAlarmRange(vent, Ventilator.stringMinuteVentilation, 'lpm'),
      ),
      AlarmBox(
        upperText: 'P',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(pAlarm) ? kAccentColor : kSecondaryColor,
        onPress: () =>
            _editAlarmRange(vent, Ventilator.stringPressure, 'cmH2O'),
      ),
      AlarmBox(
        upperText: 'VT',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(vtEAlarm) ? kAccentColor : kSecondaryColor,
        onPress: () => _editAlarmRange(vent, Ventilator.stringVTidal, 'ml'),
      ),
      AlarmBox(
        upperText: 'HU',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(hUAlarm) ? kAccentColor : kSecondaryColor,
        onPress: () =>
            _editAlarmRange(vent, Ventilator.stringHumidifier, '%'),
      ),
      AlarmBox(
        upperText: 'T',
        lowerText: 'High/Low',
        bgColor: _blinkAlarm(tAlarm) ? kAccentColor : kSecondaryColor,
        onPress: () => _editAlarmRange(vent, Ventilator.stringTemp, '°C'),
      ),
      AlarmBox(
        upperText: 'UV',
        lowerText: 'Off',
        bgColor: _blinkAlarm(uvAlarm) ? kAccentColor : kSecondaryColor,
      ),
      AlarmBox(
        upperText: 'AC',
        lowerText: 'Off',
        bgColor: _blinkAlarm(acAlarm) ? kAccentColor : kSecondaryColor,
      ),
      AlarmBox(
        upperText: 'BAT',
        lowerText: 'Low',
        bgColor: _blinkAlarm(batAlarm) ? kAccentColor : kSecondaryColor,
      ),
    ];
  }

  String _generateLungMovement(Ventilator vent, double value) {
    final int vt = vent.getIdealVT();
    final double rangeVT = vt > 0 ? vt / 8 : 50;
    final double indexImageValue = value / rangeVT;
    indexImage = (10 + indexImageValue.toInt()).clamp(13, 19);
    return 'images/$indexImage.png';
  }

  List<Widget> _generateControlDB(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          const FaIcon(FontAwesomeIcons.magnifyingGlassPlus, size: 32.0),
                          const SizedBox(height: 4.0),
                          Text(
                            InfoPage.iLength * 2 == 600 || InfoPage.iLength == 600
                                ? '1 Minute'
                                : '${((InfoPage.iLength * 2) / 5).toStringAsFixed(0)} seconds',
                            style: const TextStyle(fontSize: 18.0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    if (InfoPage.iLength >= 300) {
                      InfoPage.iLength = 600;
                    } else {
                      InfoPage.iLength = InfoPage.iLength * 2;
                    }
                    vent.setUPDBData();
                  });
                },
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          const FaIcon(FontAwesomeIcons.magnifyingGlassMinus, size: 32.0),
                          const SizedBox(height: 4.0),
                          Text(
                            InfoPage.iLength == 75 || InfoPage.iLength / 2 == 75
                                ? '15 seconds'
                                : '${(InfoPage.iLength / 2 / 5).toStringAsFixed(0)} seconds',
                            style: const TextStyle(fontSize: 18.0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    InfoPage.iLength = (InfoPage.iLength ~/ 2);
                    if (InfoPage.iLength <= kDataWidth) {
                      InfoPage.iLength = kDataWidth;
                    }
                    dbIndex = 0;
                    vent.setUPDBData();
                  });
                },
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.backwardFast, size: 32.0),
                          SizedBox(height: 4.0),
                          Text('Previous', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    if (InfoPage.iStart + InfoPage.iLength == 600) {
                      if (InfoDS.linfoDS.length == 600) {
                        InfoPage.iStartDB += 600;
                        getLogGraph();
                        InfoPage.iStart = 0;
                        dbIndex = InfoPage.iLength - 1;
                      }
                    } else {
                      if (InfoPage.iStart + InfoPage.iLength <
                          InfoDS.linfoDS.length) {
                        InfoPage.iStart += InfoPage.iLength;
                      }
                    }
                    vent.setUPDBData();
                  });
                },
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.forwardFast, size: 32.0),
                          SizedBox(height: 4.0),
                          Text('Next', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    if (InfoPage.iStart == 0) {
                      if (InfoPage.iStartDB != 0) {
                        InfoPage.iStartDB =
                            (InfoPage.iStartDB - 600).clamp(0, 1000000);
                        getLogGraph();
                        InfoPage.iStart = 600 - InfoPage.iLength;
                      }
                    } else {
                      InfoPage.iStart =
                          (InfoPage.iStart - InfoPage.iLength).clamp(0, 1000000);
                      dbIndex = 0;
                    }
                    vent.setUPDBData();
                  });
                },
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          const FaIcon(FontAwesomeIcons.clock, size: 30.0),
                          const SizedBox(height: 4.0),
                          Text(
                            vent.getCreatedDS(dbIndex),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14.0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kAccentColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.rotateLeft, size: 30.0),
                          SizedBox(height: 4.0),
                          Text('Return', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    _infGrph = !_infGrph;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateLung(Ventilator vent) {
    return <Widget>[
      Visibility(
        visible: _selectedLoop == 'none',
        child: Expanded(
          flex: 5,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedLoop = 'vf';
              });
            },
            child: Column(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Image.asset(
                    _generateLungMovement(vent, vent.getCurrentVolume()),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: <Widget>[
                        const Text('VT/ml', style: TextStyle(fontSize: 40.0)),
                        const SizedBox(width: 16.0),
                        Text(
                          vent.getCurrentVTi().toInt().toString(),
                          style: const TextStyle(fontSize: 64.0),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Visibility(
        visible: _selectedLoop == 'vf',
        child: Expanded(
          flex: 5,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedLoop = 'pf';
              });
            },
            child: Column(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: SimpleGraph(
                    minY: vent.getMinVTidal(),
                    maxY: vent.getMaxVTidal(),
                    minX: vent.getMinFlow(),
                    maxX: vent.getMaxFlow(),
                    totalSegmentY: kLineSegment,
                    dataSet: vent.getVolumeFlowDataSet(),
                    backgroundColor: kPrimaryColor,
                    lineColor: Colors.orangeAccent,
                    segmentYColor: Colors.white,
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Volume VS Flow',
                        style: TextStyle(fontSize: 26.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Visibility(
        visible: _selectedLoop == 'pf',
        child: Expanded(
          flex: 5,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedLoop = 'pv';
              });
            },
            child: Column(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: SimpleGraph(
                    minY: vent.getMinPaw(),
                    maxY: vent.getMaxPaw(),
                    minX: vent.getMinFlow(),
                    maxX: vent.getMaxFlow(),
                    totalSegmentY: kLineSegment,
                    dataSet: vent.getPressureFlowDataSet(),
                    backgroundColor: kPrimaryColor,
                    lineColor: Colors.greenAccent,
                    segmentYColor: Colors.white,
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Pressure VS Flow',
                        style: TextStyle(fontSize: 26.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Visibility(
        visible: _selectedLoop == 'pv',
        child: Expanded(
          flex: 5,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedLoop = 'none';
              });
            },
            child: Column(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: SimpleGraph(
                    minY: vent.getMinPaw(),
                    maxY: vent.getMaxPaw(),
                    minX: vent.getMinVTidal(),
                    maxX: vent.getMaxVTidal(),
                    totalSegmentY: kLineSegment,
                    dataSet: vent.getPressureVolumeDataSet(),
                    backgroundColor: kPrimaryColor,
                    lineColor: Colors.yellowAccent,
                    segmentYColor: Colors.white,
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Pressure VS Volume',
                        style: TextStyle(fontSize: 26.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Row(
          children: <Widget>[
            InfoBox(
              value: vent.getSPO2Value().toDouble(),
              upperText: 'SPO2',
              lowerText: '%',
              bgColor: kSecondaryColor,
              isInteger: true,
              onPress: () {
                setState(() {
                  if (_showETCO2Graph) _showETCO2Graph = false;
                  _showSPO2Graph = !_showSPO2Graph;
                });
              },
            ),
            InfoBox(
              value: vent.getETCO2Value().toDouble(),
              upperText: 'ETCO2',
              lowerText: 'mmHg',
              bgColor: kSecondaryColor,
              isInteger: true,
              onPress: () {
                setState(() {
                  if (_showSPO2Graph) _showSPO2Graph = false;
                  _showETCO2Graph = !_showETCO2Graph;
                });
              },
            ),
          ],
        ),
      ),
      Expanded(
        flex: 2,
        child: Row(
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                onPress: () {
                  setState(() {
                    if (_showETCO2Graph) _showETCO2Graph = false;
                    if (_showSPO2Graph) _showSPO2Graph = false;
                    InfoPage.iLength = kDataWidth;
                    InfoPage.iStartDB = 0;
                    InfoPage.iStart = 0;
                    InfoPage.startDate = DateTime.now().toIso8601String();
                    dbIndex = InfoPage.iLength - 1;
                    getLogGraph();
                    _infGrph = !_infGrph;
                  });
                },
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.chartLine, size: 26.0),
                          Text('Trend', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                onPress: () {
                  setState(() {
                    _showInfo = true;
                  });
                },
                cardChild: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            'Cycle : ${vent.getCycleTime().toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16.0),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'I : ${vent.getResInTime().toStringAsFixed(2)}\nE : ${vent.getResOutTime().toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 15.0),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ReusableCard(
                onPress: () {
                  setState(() {
                    getLogCount();
                    LogPage.iStart = 0;
                    LogPage.iLength = 50;
                    getLog();
                    _showLog = true;
                  });
                },
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.list, size: 26.0),
                          Text('Log', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateInformationBlock(Ventilator vent) {
    return <Widget>[
      Expanded(
        flex: 3,
        child: Column(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: Row(
                children: <Widget>[
                  InfoBox(
                    value: vent.getPPeakValue().toDouble(),
                    upperText: 'PPEAK',
                    lowerText: 'cmH2O',
                    bgColor: kSecondaryColor,
                    isInteger: true,
                  ),
                  InfoBox(
                    value: vent.getCurrentVTe(),
                    upperText: 'VTe',
                    lowerText: 'ml',
                    bgColor: kSecondaryColor,
                    isInteger: true,
                  ),
                  InfoBox(
                    value: vent.getCurrentVTi(),
                    upperText: 'VTi',
                    lowerText: 'ml',
                    bgColor: kSecondaryColor,
                    isInteger: true,
                  ),
                  InfoBox(
                    value: vent.getCurrentMve(),
                    upperText: 'MVe',
                    lowerText: 'l/m',
                    bgColor: kSecondaryColor,
                    isInteger: false,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Row(
                children: <Widget>[
                  InfoBox(
                    value: vent.getPeepValue().toDouble(),
                    upperText: 'PEEP',
                    lowerText: 'cmH2O',
                    bgColor: kSecondaryColor,
                    isInteger: true,
                  ),
                  InfoBox(
                    value: vent.getFlowInsp(),
                    upperText: 'Flow Insp',
                    lowerText: 'lpm',
                    bgColor: kSecondaryColor,
                    isInteger: false,
                  ),
                  InfoBox(
                    value: vent.getFlowExp(),
                    upperText: 'Flow Resp',
                    lowerText: 'lpm',
                    bgColor: kSecondaryColor,
                    isInteger: false,
                  ),
                  InfoBox(
                    value: ventType != Ventilator.modeCMV &&
                            ventType != Ventilator.modePCMV
                        ? (vent.getResOutTime() > vent.getResInTime()
                            ? double.parse(
                                (vent.getResOutTime() / vent.getResInTime())
                                    .toStringAsFixed(1),
                              )
                            : double.parse(
                                (vent.getResInTime() / vent.getResOutTime())
                                    .toStringAsFixed(1),
                              ))
                        : vent.getIERatioValue(),
                    upperText: 'I/E Ratio',
                    lowerText: ventType != Ventilator.modeCMV &&
                            ventType != Ventilator.modePCMV
                        ? (vent.getResOutTime() > vent.getResInTime()
                            ? '1 / '
                            : ' / 1')
                        : (vent.isReverseIE() ? ' / 1' : '1 / '),
                    bgColor: kSecondaryColor,
                    isInteger: false,
                    frontUnit: ventType != Ventilator.modeCMV &&
                            ventType != Ventilator.modePCMV
                        ? vent.getResOutTime() > vent.getResInTime()
                        : !vent.isReverseIE(),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Row(
                children: <Widget>[
                  InfoBox(
                    value: vent.getFlowTotal(),
                    upperText: 'Flow Total',
                    lowerText: 'lpm',
                    bgColor: kSecondaryColor,
                    isInteger: false,
                  ),
                  InfoBox(
                    value: vent.getAutoPeep().toDouble(),
                    upperText: 'Auto Peep',
                    lowerText: 'cmH2O',
                    bgColor: kSecondaryColor,
                    isInteger: true,
                  ),
                  InfoBox(
                    value: vent.getvtIBW(),
                    upperText: 'VT/IBW',
                    lowerText: 'ml/kg',
                    bgColor: kSecondaryColor,
                    isInteger: false,
                  ),
                  Expanded(
                    child: ReusableCard(
                      colour: kAccentColor,
                      cardChild: const Center(
                        child: Padding(
                          padding: EdgeInsets.all(4.0),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                FaIcon(FontAwesomeIcons.rotateLeft, size: 32.0),
                                Text('Return', style: TextStyle(fontSize: 18.0)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      onPress: () {
                        setState(() {
                          _showInfo = false;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: Column(
          children: _generateAlarmButtonSideWay(vent),
        ),
      ),
    ];
  }

  List<Widget> _generateLogInfo(Ventilator vent) {
    return <Widget>[
      Expanded(
        flex: 5,
        child: Column(
          children: <Widget>[
            Expanded(
              flex: 1,
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 10.0),
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Machine Log',
                          style: TextStyle(fontSize: 28.0),
                          textAlign: TextAlign.left,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Usage Time : ${vent.getDBDurationString()}',
                          style: const TextStyle(fontSize: 26.0),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              flex: 7,
              child: _lInfo.isNotEmpty
                  ? LogList(_lInfo)
                  : const Center(child: Text('No log entries yet')),
            ),
          ],
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.forwardFast, size: 32.0),
                          Text('Next', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  if (LogPage.iStart != 0) {
                    LogPage.iStart =
                        (LogPage.iStart - LogPage.iLength).clamp(0, 1000000);
                  }
                  getLog();
                },
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.backwardFast, size: 32.0),
                          Text('Previous', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  getLogCount();
                  if (LogPage.iStart + LogPage.iLength < LogPage.iTotalData) {
                    LogPage.iLength = 50;
                    LogPage.iStart = LogPage.iStart + LogPage.iLength;
                    getLog();
                  }
                },
              ),
            ),
            Expanded(
              child: ReusableCard(
                colour: kAccentColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          FaIcon(FontAwesomeIcons.rotateLeft, size: 32.0),
                          Text('Return', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
                onPress: () {
                  setState(() {
                    _showLog = false;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateGraphETCO2(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Text('ETCO2', style: TextStyle(fontSize: 26.0)),
                          Text('mmHg', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: GraphWithPointer(
                index: index,
                maxY: vent.getMaxETCO2(),
                minY: vent.getMinETCO2(),
                totalSegmentY: kLineSegment,
                dataSet: vent.getETCO2DataSet(),
                backgroundColor: kPrimaryColor,
                lineColor: Colors.red,
                segmentYColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateGraphSPO2(Ventilator vent) {
    return <Widget>[
      Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ReusableCard(
                colour: kSecondaryColor,
                cardChild: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(4.0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Text('SPO2', style: TextStyle(fontSize: 26.0)),
                          Text('%', style: TextStyle(fontSize: 18.0)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: GraphWithPointer(
                index: index,
                maxY: vent.getMaxSPO2(),
                minY: vent.getMinSPO2(),
                totalSegmentY: kLineSegment,
                dataSet: vent.getSPO2DataSet(),
                backgroundColor: kPrimaryColor,
                lineColor: Colors.blue,
                segmentYColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _generateGraph(Ventilator vent) {
    return <Widget>[
      Visibility(
        visible: _graphPressed ? _selectedGraph == 'paw' : true,
        child: Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _graphPressed = !_graphPressed;
                _selectedGraph = 'paw';
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: ReusableCard(
                    colour: kSecondaryColor,
                    cardChild: const Center(
                      child: Padding(
                        padding: EdgeInsets.all(4.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Text('Paw', style: TextStyle(fontSize: 26.0)),
                              Text('cmH2O', style: TextStyle(fontSize: 18.0)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: _infGrph,
                  replacement: Expanded(
                    flex: 4,
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          if (details.delta.dx > 0) {
                            dbIndex =
                                (dbIndex + 1).clamp(0, InfoPage.iLength - 1);
                          } else {
                            dbIndex =
                                (dbIndex - 1).clamp(0, InfoPage.iLength - 1);
                          }
                        });
                      },
                      child: GraphDBWithPointer(
                        index: dbIndex,
                        maxY: vent.getMaxPaw(),
                        minY: vent.getMinPaw(),
                        totalSegmentY: kLineSegment,
                        dataSet: vent.getPawDS(),
                        backgroundColor: kPrimaryColor,
                        lineColor: Colors.orangeAccent,
                        segmentYColor: Colors.white,
                      ),
                    ),
                  ),
                  child: Expanded(
                    flex: 4,
                    child: GraphWithPointer(
                      index: index,
                      maxY: vent.getMaxPaw(),
                      minY: vent.getMinPaw(),
                      totalSegmentY: kLineSegment,
                      dataSet: vent.getPawDataSet(),
                      backgroundColor: kPrimaryColor,
                      lineColor: Colors.orangeAccent,
                      segmentYColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Visibility(
        visible: _graphPressed ? _selectedGraph == 'vol' : true,
        child: Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _graphPressed = !_graphPressed;
                _selectedGraph = 'vol';
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: ReusableCard(
                    colour: kSecondaryColor,
                    cardChild: const Center(
                      child: Padding(
                        padding: EdgeInsets.all(4.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Text('VT', style: TextStyle(fontSize: 26.0)),
                              Text('ml', style: TextStyle(fontSize: 18.0)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: _infGrph,
                  replacement: Expanded(
                    flex: 4,
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          if (details.delta.dx > 0) {
                            dbIndex =
                                (dbIndex + 1).clamp(0, InfoPage.iLength - 1);
                          } else {
                            dbIndex =
                                (dbIndex - 1).clamp(0, InfoPage.iLength - 1);
                          }
                        });
                      },
                      child: GraphDBWithPointer(
                        index: dbIndex,
                        maxY: vent.getMaxVTidal(),
                        minY: vent.getMinVTidal(),
                        totalSegmentY: kLineSegment,
                        dataSet: vent.getVTidalDS(),
                        backgroundColor: kPrimaryColor,
                        lineColor: Colors.yellowAccent,
                        segmentYColor: Colors.white,
                      ),
                    ),
                  ),
                  child: Expanded(
                    flex: 4,
                    child: GraphWithPointer(
                      index: index,
                      maxY: vent.getMaxVTidal(),
                      minY: vent.getMinVTidal(),
                      totalSegmentY: kLineSegment,
                      dataSet: vent.getVTidalDataSet(),
                      backgroundColor: kPrimaryColor,
                      lineColor: Colors.yellowAccent,
                      segmentYColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Visibility(
        visible: _graphPressed ? _selectedGraph == 'flow' : true,
        child: Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _graphPressed = !_graphPressed;
                _selectedGraph = 'flow';
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: ReusableCard(
                    colour: kSecondaryColor,
                    cardChild: const Center(
                      child: Padding(
                        padding: EdgeInsets.all(4.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Text('Flow', style: TextStyle(fontSize: 26.0)),
                              Text('lpm', style: TextStyle(fontSize: 18.0)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: _infGrph,
                  replacement: Expanded(
                    flex: 4,
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          if (details.delta.dx > 0) {
                            dbIndex =
                                (dbIndex + 1).clamp(0, InfoPage.iLength - 1);
                          } else {
                            dbIndex =
                                (dbIndex - 1).clamp(0, InfoPage.iLength - 1);
                          }
                        });
                      },
                      child: GraphDBWithPointer(
                        index: dbIndex,
                        maxY: vent.getMaxFlow(),
                        minY: vent.getMaxFlow() * -1,
                        totalSegmentY: kLineSegment,
                        dataSet: vent.getFlowDS(),
                        backgroundColor: kPrimaryColor,
                        lineColor: Colors.greenAccent,
                        segmentYColor: Colors.white,
                      ),
                    ),
                  ),
                  child: Expanded(
                    flex: 4,
                    child: GraphWithPointer(
                      index: index,
                      maxY: vent.getMaxFlow(),
                      minY: vent.getMaxFlow() * -1,
                      totalSegmentY: kLineSegment,
                      dataSet: vent.getFlowDataSet(),
                      backgroundColor: kPrimaryColor,
                      lineColor: Colors.greenAccent,
                      segmentYColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _generateCalibrationScreen(Ventilator vent) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (vent.isDemoMode) ...<Widget>[
              SizedBox(
                height: 46.0,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade700,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  icon: const Icon(Icons.bolt),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Quick Auto-Pass All Checks (Demo)',
                      style: TextStyle(
                        fontSize: 18.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      vent.autoPassDemoCalibration();
                      status = 'Demo Ready';
                      flagStatus = false;
                      _calibStart = false;
                    });
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Demo Mode : Auto-Pass Calibration Completed'),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8.0),
            ],
            Expanded(
              child: ReusableCard(
                colour: !vent.getConnection()
                    ? kSecondaryColor
                    : vent.getAirLeakCheckStatus()
                        ? Colors.green
                        : kAccentColor,
                cardChild: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Air Leakage', style: TextStyle(fontSize: 26.0)),
                  ),
                ),
                onPress: () {
                  if (vent.getConnection() &&
                      !flagStatus &&
                      !vent.getAirLeakCheckStatus()) {
                    vent.checkAirLeak();
                    stringStatus = 'Air';
                    status = 'Checking';
                    flagStatus = true;
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Pre Use Check :  $stringStatus'),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 6.0),
            Expanded(
              child: ReusableCard(
                colour: !vent.getConnection()
                    ? kSecondaryColor
                    : vent.getSensorFlowCheckStatus()
                        ? Colors.green
                        : kAccentColor,
                cardChild: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Sensor (Flow)', style: TextStyle(fontSize: 26.0)),
                  ),
                ),
                onPress: () {
                  if (vent.getConnection() &&
                      !flagStatus &&
                      !vent.getSensorFlowCheckStatus()) {
                    vent.clearDataSet();
                    _calibStart = true;
                    vent.checkFlow();
                    stringStatus = 'Flow';
                    status = 'Checking';
                    flagStatus = true;
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Pre Use Check :  $stringStatus'),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 6.0),
            Expanded(
              child: ReusableCard(
                colour: !vent.getConnection()
                    ? kSecondaryColor
                    : vent.getSensorPressureCheckStatus()
                        ? Colors.green
                        : kAccentColor,
                cardChild: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Sensor (Pressure)',
                      style: TextStyle(fontSize: 26.0),
                    ),
                  ),
                ),
                onPress: () {
                  if (vent.getConnection() &&
                      !flagStatus &&
                      !vent.getSensorPressureCheckStatus()) {
                    vent.clearDataSet();
                    _calibStart = true;
                    vent.checkPressure();
                    stringStatus = 'Pressure';
                    status = 'Checking';
                    flagStatus = true;
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Pre Use Check :  $stringStatus'),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 6.0),
            Expanded(
              child: ReusableCard(
                colour: !vent.getConnection()
                    ? kSecondaryColor
                    : vent.getSensorO2CheckStatus()
                        ? Colors.green
                        : kAccentColor,
                cardChild: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Sensor (O2)', style: TextStyle(fontSize: 26.0)),
                  ),
                ),
                onPress: () {
                  if (vent.getConnection() &&
                      !flagStatus &&
                      !vent.getSensorO2CheckStatus()) {
                    vent.checkO2();
                    stringStatus = 'O2 Cell';
                    status = 'Checking';
                    flagStatus = true;
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Pre Use Check :  $stringStatus'),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 6.0),
            Expanded(
              child: ReusableCard(
                colour: !vent.getConnection()
                    ? kSecondaryColor
                    : vent.getInitMachineStatus()
                        ? Colors.green
                        : kAccentColor,
                cardChild: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Initialize Machine',
                      style: TextStyle(fontSize: 26.0),
                    ),
                  ),
                ),
                onPress: () {
                  if (vent.getConnection() &&
                      !flagStatus &&
                      !vent.getInitMachineStatus()) {
                    vent.initMachine();
                    vent.clearDataSet();
                    stringStatus = 'Init';
                    status = 'Checking';
                    flagStatus = true;
                    unawaited(
                      dbHelper.insertLogData(
                        LogData(log: 'Pre Use Check :  $stringStatus'),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _generateOptionSelection(
    StreamController<String> controller,
    Ventilator vent,
  ) {
    return AlertDialog(
      title: const Text(
        'Patient Option',
        style: TextStyle(fontSize: 28.0),
        textAlign: TextAlign.center,
      ),
      backgroundColor: kSecondaryColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10.0)),
      ),
      content: StreamBuilder<String>(
        stream: controller.stream,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          final currentSelection = snapshot.data ?? patientType;
          return SizedBox(
            height: 200.0,
            width: 500.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Expanded(
                        child: Center(
                          child: Text('Option', style: TextStyle(fontSize: 20.0)),
                        ),
                      ),
                      const SizedBox(width: 24.0),
                      Expanded(
                        child: ReusableCard(
                          colour: currentSelection == Ventilator.optionAdult
                              ? kAccentColor
                              : kSecondaryColor,
                          cardChild: const Center(
                            child: Text(
                              Ventilator.optionAdult,
                              style: TextStyle(fontSize: 20.0),
                            ),
                          ),
                          onPress: () => controller.add(Ventilator.optionAdult),
                        ),
                      ),
                      const SizedBox(width: 10.0),
                      Expanded(
                        child: ReusableCard(
                          colour: currentSelection == Ventilator.optionPediatric
                              ? kAccentColor
                              : kSecondaryColor,
                          cardChild: const Center(
                            child: Text(
                              Ventilator.optionPediatric,
                              style: TextStyle(fontSize: 20.0),
                            ),
                          ),
                          onPress: () =>
                              controller.add(Ventilator.optionPediatric),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    Expanded(
                      child: MaterialButton(
                        height: 50.0,
                        elevation: 2.0,
                        color: kSecondaryColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10.0)),
                        ),
                        onPressed: () {
                          patientType = currentSelection;
                          vent.setPatientType(patientType);
                          unawaited(
                            dbHelper.insertLogData(
                              LogData(log: 'Set :  Option to $patientType'),
                            ),
                          );
                          Navigator.pop(context, true);
                        },
                        child: const Text('YES', style: TextStyle(fontSize: 20.0)),
                      ),
                    ),
                    const SizedBox(width: 30.0),
                    Expanded(
                      child: MaterialButton(
                        height: 50.0,
                        elevation: 2.0,
                        color: kAccentColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10.0)),
                        ),
                        onPressed: () {
                          Navigator.pop(context, false);
                        },
                        child: const Text('NO', style: TextStyle(fontSize: 20.0)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _generateVentSelection(
    StreamController<String> controller,
    Ventilator vent,
  ) {
    Widget modeTile(String current, String modeCode) {
      return Expanded(
        child: ReusableCard(
          colour: current == modeCode ? kAccentColor : kSecondaryColor,
          cardChild: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(modeCode, style: const TextStyle(fontSize: 18.0)),
            ),
          ),
          onPress: () => controller.add(modeCode),
        ),
      );
    }

    return AlertDialog(
      title: const Text(
        'Ventilation Mode',
        style: TextStyle(fontSize: 28.0),
        textAlign: TextAlign.center,
      ),
      backgroundColor: kSecondaryColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10.0)),
      ),
      content: StreamBuilder<String>(
        stream: controller.stream,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          final currentSelection = snapshot.data ?? ventType;
          return SizedBox(
            height: 360.0,
            width: 680.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Volume Cycle',
                            style: TextStyle(fontSize: 18.0),
                          ),
                        ),
                      ),
                      const Spacer(),
                      modeTile(currentSelection, Ventilator.modeCMV),
                      modeTile(currentSelection, Ventilator.modeSIMV),
                      modeTile(currentSelection, Ventilator.modeSCMV),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Pressure Cycle',
                            style: TextStyle(fontSize: 18.0),
                          ),
                        ),
                      ),
                      modeTile(currentSelection, Ventilator.modePSV),
                      modeTile(currentSelection, Ventilator.modePCMV),
                      modeTile(currentSelection, Ventilator.modePSIMV),
                      modeTile(currentSelection, Ventilator.modeCPAP),
                    ],
                  ),
                ),
                const SizedBox(height: 20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    Expanded(
                      child: MaterialButton(
                        height: 50.0,
                        elevation: 2.0,
                        color: kSecondaryColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10.0)),
                        ),
                        onPressed: () {
                          ventType = currentSelection;
                          vent.setVentMode(ventType);
                          unawaited(
                            dbHelper.insertLogData(
                              LogData(log: 'Set :  Mode to $ventType'),
                            ),
                          );
                          Navigator.pop(context, true);
                        },
                        child: const Text('YES', style: TextStyle(fontSize: 20.0)),
                      ),
                    ),
                    const SizedBox(width: 30.0),
                    Expanded(
                      child: MaterialButton(
                        height: 50.0,
                        elevation: 2.0,
                        color: kAccentColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10.0)),
                        ),
                        onPressed: () {
                          Navigator.pop(context, false);
                        },
                        child: const Text('NO', style: TextStyle(fontSize: 20.0)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _generateInformationScreen(Ventilator vent) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'PPeak',
                            style: TextStyle(
                              fontSize: 18.0,
                              color: Colors.yellowAccent,
                            ),
                          ),
                        ),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              vent.getPPeakValue().toString(),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 64.0,
                                fontWeight: FontWeight.bold,
                                color: Colors.yellowAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'AUTO PEEP',
                            style: TextStyle(
                              fontSize: 18.0,
                              color: Colors.yellowAccent,
                            ),
                          ),
                        ),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              vent.getAutoPeep().toString(),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 64.0,
                                fontWeight: FontWeight.bold,
                                color: Colors.yellowAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'RR (bpm)',
                              style: TextStyle(
                                fontSize: 18.0,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      ventType != Ventilator.modeCMV &&
                                              ventType != Ventilator.modePCMV
                                          ? vent.getActualRR().toString()
                                          : vent.getRestRateValue().toString(),
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 64.0,
                                        fontWeight: FontWeight.bold,
                                        color: vent.getFlagCPAP()
                                            ? Colors.blueAccent
                                            : Colors.greenAccent,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    children: <Widget>[
                                      Expanded(
                                        child: Container(
                                          margin: const EdgeInsets.all(2.0),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.greenAccent,
                                            ),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                vent
                                                    .getMaxSettingValue(
                                                      Ventilator.stringResRate,
                                                    )
                                                    .toInt()
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 16.0,
                                                  color: Colors.greenAccent,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          margin: const EdgeInsets.all(2.0),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.greenAccent,
                                            ),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                vent
                                                    .getMinSettingValue(
                                                      Ventilator.stringResRate,
                                                    )
                                                    .toInt()
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 16.0,
                                                  color: Colors.greenAccent,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'FiO2 (%)',
                              style: TextStyle(
                                fontSize: 18.0,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      vent.getCurrentFiO2Value().toString(),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 64.0,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.greenAccent,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    children: <Widget>[
                                      Expanded(
                                        child: Container(
                                          margin: const EdgeInsets.all(2.0),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.greenAccent,
                                            ),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                vent
                                                    .getMaxSettingValue(
                                                      Ventilator.stringFiO2,
                                                    )
                                                    .toInt()
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 16.0,
                                                  color: Colors.greenAccent,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          margin: const EdgeInsets.all(2.0),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.greenAccent,
                                            ),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                vent
                                                    .getMinSettingValue(
                                                      Ventilator.stringFiO2,
                                                    )
                                                    .toInt()
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontSize: 16.0,
                                                  color: Colors.greenAccent,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    ventType != Ventilator.modeCMV &&
                            ventType != Ventilator.modePCMV
                        ? vent.getActualIERatio()
                        : (vent.isReverseIE()
                            ? 'I/E Ratio ${vent.getIERatioValue()} : 1'
                            : 'I/E Ratio 1 : ${vent.getIERatioValue()}'),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 48.0,
                      fontWeight: FontWeight.bold,
                      color: vent.getFlagCPAP()
                          ? Colors.blueAccent
                          : Colors.greenAccent,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Flow (lpm)',
                            style: TextStyle(fontSize: 18.0, color: Colors.cyan),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                flex: 2,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    vent
                                        .getCurrentFlowValue()
                                        .toStringAsFixed(1),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 64.0,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.cyan,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  children: <Widget>[
                                    Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.all(2.0),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.cyan),
                                        ),
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              vent.getMaxFlow().toInt().toString(),
                                              style: const TextStyle(
                                                fontSize: 16.0,
                                                color: Colors.cyan,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.all(2.0),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.cyan),
                                        ),
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              vent.getMinFlow().toInt().toString(),
                                              style: const TextStyle(
                                                fontSize: 16.0,
                                                color: Colors.cyan,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                const Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'HU (%)',
                                      style: TextStyle(
                                        fontSize: 22.0,
                                        color: Colors.cyan,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      vent.getCurrentHuValue().toString(),
                                      style: const TextStyle(
                                        fontSize: 22.0,
                                        color: Colors.cyan,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                const Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'T (C)',
                                      style: TextStyle(
                                        fontSize: 22.0,
                                        color: Colors.cyan,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      vent.getTemperatureValue().toString(),
                                      style: const TextStyle(
                                        fontSize: 22.0,
                                        color: Colors.cyan,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _generateMonitorScreen(Ventilator vent) {
    return Row(
      children: _showInfo
          ? _generateInformationBlock(vent)
          : <Widget>[
              Expanded(
                flex: 3,
                child: Column(
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: _showLog
                            ? _generateLogInfo(vent)
                            : <Widget>[
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    children: _showSPO2Graph
                                        ? _generateGraphSPO2(vent)
                                        : _showETCO2Graph
                                            ? _generateGraphETCO2(vent)
                                            : _generateGraph(vent),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: _infGrph
                                        ? _generateLung(vent)
                                        : _generateControlDB(vent),
                                  ),
                                ),
                              ],
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Row(
                        children: _generateAlarmButton(vent),
                      ),
                    ),
                  ],
                ),
              ),
              _generateInformationScreen(vent),
            ],
    );
  }

  Widget _ventilatorSeries() {
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Hero(
                  tag: 'logo',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420.0),
                    child: Image.asset('images/logo.png', fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(height: 12.0),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Ventilator',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 32.0),
                ),
              ),
              const Divider(height: 30.0),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '900 SE AHR Series',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 32.0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _generateInitialScreen(Ventilator vent) {
    return Column(
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'INITIAL CALIBRATION',
              style: TextStyle(fontSize: 32.0, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        const Divider(height: 12.0),
        Expanded(
          flex: 5,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Visibility(
                visible: stringStatus == 'Flow',
                child: Expanded(
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: ReusableCard(
                          colour: kSecondaryColor,
                          cardChild: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Text('Flow', style: TextStyle(fontSize: 26.0)),
                              Text('lpm', style: TextStyle(fontSize: 18.0)),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: GraphWithPointer(
                          index: index,
                          maxY: vent.getMaxFlow(),
                          minY: vent.getMaxFlow() * -1,
                          totalSegmentY: kLineSegment,
                          dataSet: vent.getFlowDataSet(),
                          backgroundColor: kPrimaryColor,
                          lineColor: Colors.greenAccent,
                          segmentYColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Visibility(
                visible: stringStatus == 'Pressure',
                child: Expanded(
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: ReusableCard(
                          colour: kSecondaryColor,
                          cardChild: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Text('Paw', style: TextStyle(fontSize: 26.0)),
                              Text('cmH2O', style: TextStyle(fontSize: 18.0)),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: GraphWithPointer(
                          index: index,
                          maxY: vent.getMaxPaw(),
                          minY: vent.getMinPaw(),
                          totalSegmentY: kLineSegment,
                          dataSet: vent.getPawDataSet(),
                          backgroundColor: kPrimaryColor,
                          lineColor: Colors.orangeAccent,
                          segmentYColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Visibility(
                visible: stringStatus != 'Flow' && stringStatus != 'Pressure',
                child: _ventilatorSeries(),
              ),
              Expanded(
                child: Column(
                  children: <Widget>[
                    _generateCalibrationScreen(vent),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10.0),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vent = _ventilator;
    if (vent == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final bool calibratedAndConnected =
        vent.getCalibrationStatus() && vent.getConnection();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        final bool exit = await _showConfirmationDialog(
          'Stop Monitoring?',
          const Text(
            'Do You Want to Stop Monitoring Machine?',
            style: TextStyle(fontSize: 20.0),
          ),
        );
        if (exit) {
          await dbHelper.insertLogData(
            LogData(log: 'Monitoring :  Stopped'),
          );
          await vent.connectionStop();
          if (!context.mounted) return;
          await Navigator.pushReplacementNamed(context, PatientDetailsPage.id);
        }
      },
      child: Scaffold(
        appBar: _generateHeader(vent),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              if (calibratedAndConnected)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _generateStatusRow(vent),
                  ),
                )
              else
                const SizedBox.shrink(),
              Expanded(
                flex: 5,
                child: calibratedAndConnected
                    ? _generateMonitorScreen(vent)
                    : _generateInitialScreen(vent),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: calibratedAndConnected
                      ? _generateSettingButtons(vent)
                      : _generateStatusText(vent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LogList extends StatefulWidget {
  final List<InfoLog> logList;

  const LogList(this.logList, {super.key});

  @override
  State<LogList> createState() => _LogListState();
}

class _LogListState extends State<LogList> {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: widget.logList.length,
      itemBuilder: (BuildContext context, int index) {
        return LogCard(
          date: widget.logList[index].datelog,
          log: widget.logList[index].remark,
        );
      },
    );
  }
}
