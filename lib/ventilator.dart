import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'package:flutterappventilator/component/database_helper.dart';
import 'package:flutterappventilator/component/info.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/dtmodel.dart';
import 'package:flutterappventilator/services/demo_ventilator_transport.dart';
import 'package:flutterappventilator/services/sound_service.dart';
import 'package:flutterappventilator/services/usb_serial_transport.dart';
import 'package:flutterappventilator/services/ventilator_transport.dart';

class Ventilator {
  late final VentilatorTransport _transport;
  late final SoundService _soundService;
  StreamSubscription<String>? _subscription;

  final DbHelper dbHelper = DbHelper();
  final Uuid uuid = const Uuid();

  List<double> _pawDS = <double>[];
  List<double> _vTidalDS = <double>[];
  List<double> _flowDS = <double>[];
  final List<DateTime> _createdAtDS = <DateTime>[];
  int? _dbDuration;

  static const String genderMale = 'MALE';
  static const String genderFemale = 'FEMALE';
  static const String modeCPAP = 'CPAP';
  static const String modeCMV = 'V-CMV';
  static const String modeSCMV = '(S)V-CMV';
  static const String modePSV = 'PSV';
  static const String modeSIMV = 'SIMV';
  static const String modePSIMV = 'P-SIMV';
  static const String modePCMV = 'P-CMV';
  static const String modeSpontaneous = 'SPONTAN';
  static const String optionAdult = 'ADULT';
  static const String optionPediatric = 'PEDIATRIC';
  static const String optionNeoNatal = 'NEO NATAL';
  static const String stringFiO2 = 'FiO2';
  static const String stringVTidal = 'VOLUME TIDAL';
  static const String stringPeep = 'PEEP';
  static const String stringPressure = 'PRESSURE';
  static const String stringFlow = 'FLOW';
  static const String stringHumidifier = 'HUMIDIFIER';
  static const String stringTemp = 'TEMPERATURE';
  static const String stringMinuteVentilation = 'MINUTE VENTILATION';
  static const String stringResRate = 'RESPIRATION RATE';
  static const String stringIERatio = 'I/E RATIO';
  static const String stringOverPressure = 'OVER PRESSURE';
  static const String stringSpontaneousBreath = 'SPONTANEOUS BREATH';
  static const String stringPTrigger = 'PRESSURE TRIGGER';
  static const String stringFTrigger = 'FLOW TRIGGER';

  String ventType;
  String patientType;
  final int patientHeight;
  final String patientGender;
  final bool isDemo;

  double _weight = 0.0;

  bool _ePeep = false;
  int _iLoop = 0;
  int _tempLoop = 0;
  double _tempResInTime = 0;
  int _tempLoopValue = 0;
  bool _cycleChanged = false;
  bool _insp = false;
  double _cycleTime = 0;
  double _resInTime = 0;
  double _resOutTime = 0;
  int _pPeakValue = 0;
  int _loopValue = 0;
  bool _calibrate = false;
  bool _initMachine = false;
  bool _sensorFlow = false;
  bool _sensorPressure = false;
  bool _sensorO2 = false;
  bool _airLeak = false;
  bool _reverseIE = false;
  bool _calibFlag = false;

  int _overPressure = 50;
  final double _minOverPressure = 50;
  final double _maxOverPressure = 80;

  bool _leakage = false;
  int _difPressure = 0;
  int _prevPressure = 0;

  String _triggerSelected = stringPTrigger;
  bool _triggered = false;
  int _pTriggerValue = -10;
  final double _minPTrigger = -20;
  final double _maxPTrigger = 0;
  int _currentPTrigger = 0;

  int _fTriggerValue = 10;
  final double _maxFTrigger = 20;
  final double _minFTrigger = 1;
  double _currentFTrigger = 0;

  int _fio2Value = 21;
  final double _minFiO2 = 21;
  final double _maxFiO2 = 100;

  int _peepValue = 0;
  final double _minPEEP = 0;
  final double _maxPEEP = 20;

  int _humidifierValue = 75;
  final double _minHumidifier = 0;
  final double _maxHumidifier = 100;

  int _resRateValue = 15;
  int _actualRRValue = 0;
  final double _minRestRate = 10;
  final double _maxRestRate = 30;

  double _ieRatioValue = 2;
  String _actualIERatio = 'I/E Ratio 1 : 2';
  final double _minIERatio = 1;
  final double _maxIERatio = 4;

  DateTime _start = DateTime.now();
  int _diff = 0;
  bool _isVenting = false;
  bool _respirationRateVisible = true;
  bool _flowVisible = true;
  bool _ieRatioVisible = true;
  bool _pressureVisible = false;
  bool _volumeVisible = true;
  bool _inspHold = false;
  bool _flagCPAP = false;
  int _actualLoop = 0;
  int _spontanBreathValue = 1;
  final double _minSpontanBreath = 1;
  final double _maxSpontanBreath = 2;
  int _flagSpontan = 0;
  bool _flagStartInsp = false;
  bool _setVT = false;

  bool _bluetoothError = false;

  int _pressureValue = 0;
  double _minPaw = 0;
  double _maxPaw = 80;
  final List<double> _pawDataSet = List<double>.filled(kDataWidth, 0.0);

  double _flowValue = 0;
  double _minFlow = 0;
  double _maxFlow = 40.5;
  final List<double> _flowDataSet = List<double>.filled(kDataWidth, 0.0);

  int _vTidalValue = 0;
  double _minVTidal = 0;
  double _maxVTidal = 900;
  final List<double> _vTidalDataSet = List<double>.filled(kDataWidth, 0.0);

  String _mode = '-';
  String _option = '-';
  String _command = '';
  bool _ventStart = true;

  int _index = 0;
  double _currentFlow = 0;
  double _currentVolume = 0;

  /// 5 charging/AC, 4 full (100%), 3 3/4 (75%), 2 half (50%), 1 quarter (25%)
  int _batteryStatus = 5;
  int _tempValue = 37;
  int _huValue = 75;
  int _o2Flag = 0;
  int _airFlag = 0;
  int _uvFlag = 0;
  int _currentFio2Value = 21;
  int _currentSPO2 = 98;
  final double _minSPO2 = 0;
  final double _maxSPO2 = 100;
  final List<double> _spo2DataSet = List<double>.filled(kDataWidth, 0.0);

  int _currentETCO2 = 38;
  final double _minETCO2 = 0;
  final double _maxETCO2 = 100;
  final List<double> _etco2DataSet = List<double>.filled(kDataWidth, 0.0);

  double _huAlarmMax = 90;
  double _huAlarmMin = 50;
  double _vteAlarmMax = 600;
  double _vteAlarmMin = 50;
  double _pAlarmMax = 80;
  double _pAlarmMin = 10;
  double _mveAlarmMax = 90;
  double _mveAlarmMin = 50;
  double _fioAlarmMax = 90;
  double _fioAlarmMin = 30;
  double _tempAlarmMax = 50;
  double _tempAlarmMin = 40;
  final double _minTemp = 0;
  final double _maxTemp = 100;
  final double _minMVe = 0;
  final double _maxMVe = 100;

  double _currentMVe = 0;
  double _currentVTe = 0;
  double _currentVTi = 0;
  double _currentVT = 0;
  int _currentPeep = 0;
  double _currentPaw = 0;
  double _flowIns = 0;
  double _flowExp = 0;
  double _flow = 0;

  final List<GraphXYData> _volumeFlowDataSet = <GraphXYData>[];
  final List<GraphXYData> _pressureFlowDataSet = <GraphXYData>[];
  final List<GraphXYData> _pressureVolumeDataSet = <GraphXYData>[];

  Ventilator({
    required this.ventType,
    required this.patientType,
    required this.patientHeight,
    required this.patientGender,
    this.isDemo = false,
    VentilatorTransport? transport,
    SoundService? soundService,
  }) {
    final bool useDemo = isDemo || kIsWeb;
    _transport = transport ??
        (useDemo ? DemoVentilatorTransport() : createUsbSerialTransport());
    _soundService = soundService ?? SoundService();

    if (useDemo) {
      _fio2Value = 40;
      _currentFio2Value = 40;
      _peepValue = 5;
      _mveAlarmMin = 3;
      _tempAlarmMin = 34;
      _pPeakValue = 22;
      _currentMVe = 6.8;
      _currentVTi = 450;
      _currentVTe = 445;
    }

    dbHelper.configureMode(isDemo: _transport.isDemo);
    dbHelper.initgraphDb();
    checkOverData();
    getDBDuration();

    _start = DateTime.now();
    _inspHold = false;

    setVentType();
    initDataSet();
    calculateCycle();
    _calculateWeight();

    _subscription = _transport.lines.listen(
      _handleIncomingLine,
      onDone: () {
        _bluetoothError = true;
      },
    );

    _transport.connect().then((_) {
      if (_transport.isConnected) {
        sendAllParam();
      }
    });
  }

  bool get isDemoMode => _transport.isDemo;

  DemoScenario get demoScenario {
    final t = _transport;
    if (t is DemoVentilatorTransport) {
      return t.scenario;
    }
    return DemoScenario.normal;
  }

  void setDemoScenario(DemoScenario scenario) {
    final t = _transport;
    if (t is DemoVentilatorTransport) {
      t.setScenario(scenario);
    }
  }

  void autoPassDemoCalibration() {
    final t = _transport;
    if (t is DemoVentilatorTransport) {
      t.autoPassCalibration();
      _airLeak = true;
      _sensorFlow = true;
      _sensorPressure = true;
      _sensorO2 = true;
      _initMachine = true;
      _calibFlag = false;
      preCheckList();
    }
  }

  Future<void> _sendCommand(String cmd) async {
    if (!_transport.isConnected) return;
    await _transport.write(cmd);
  }

  double getMaxETCO2() => _maxETCO2;
  double getMinETCO2() => _minETCO2;
  double getMaxSPO2() => _maxSPO2;
  double getMinSPO2() => _minSPO2;
  List<double> getETCO2DataSet() => _etco2DataSet;
  List<double> getSPO2DataSet() => _spo2DataSet;
  String getSelectedTrigger() => _triggerSelected;
  int getPTrigger() => _pTriggerValue;
  int getFTrigger() => _fTriggerValue;
  int getCurrentPaw() => _currentPaw.toInt();
  int getCurrentPTrigger() => _currentPTrigger;
  double getCurrentFTrigger() => _currentFTrigger;
  double getCurrentVT() => _currentVT;
  bool isLeakageDetected() => _leakage;

  void setFTrigger(int value) {
    _fTriggerValue = value;
  }

  void setPTrigger(int value) {
    _pTriggerValue = value;
  }

  void switchTrigger() {
    _triggerSelected = _triggerSelected == Ventilator.stringPTrigger
        ? Ventilator.stringFTrigger
        : Ventilator.stringPTrigger;
  }

  int getSpontanBreath() => _spontanBreathValue;

  void setSpontanBreath(int value) {
    _spontanBreathValue = value;
    if (_index != 0) _cycleChanged = true;
    calculateCycle();
  }

  int getIdealVT() => _weight.toInt() * 4;

  void _calculateWeight() {
    if (patientGender == genderMale) {
      _weight = 30 + ((patientHeight - 130) / 2 * 1.8);
    } else {
      _weight = 25.6 + ((patientHeight - 130) / 2 * 1.85);
    }
    _calculateIdealVT();
  }

  int _calculateVT() {
    if (_resInTime <= 0) return _vTidalValue;
    return (_flowValue / 60 * 1000 * _resInTime).toInt();
  }

  double _calculateFlow() {
    if (_resInTime <= 0) return _flowValue;
    return _vTidalValue / 1000 / _resInTime * 60;
  }

  void _roundVT() {
    double roundVT = _vTidalValue / 100;
    final int tempRound = roundVT.toInt();
    final double tempDigit = (roundVT - tempRound) > 0.5 ? 1 : 0.5;
    roundVT = (tempRound.toDouble() + tempDigit) * 100;
    _vTidalValue = roundVT.toInt();
    _command = 'v.$_vTidalValue\n';
    unawaited(_sendCommand(_command));
  }

  void _calculateIdealVT() {
    _vTidalValue = (_weight * kVtIBW).toInt();
    _roundVT();
    final double newFlow = _calculateFlow();
    setFlowValue(_roundFlow(newFlow));
  }

  void setReverseIE() {
    _reverseIE = !_reverseIE;
    if (_reverseIE) {
      unawaited(_sendCommand('i.${_ieRatioValue * 10}\n'));
      unawaited(_sendCommand('e.10\n'));
    } else {
      unawaited(_sendCommand('i.10\n'));
      unawaited(_sendCommand('e.${_ieRatioValue * 10}\n'));
    }
    if (_index != 0) _cycleChanged = true;
    calculateCycle();
  }

  bool isReverseIE() => _reverseIE;
  double getWeight() => _weight;
  double getFlowInsp() => _flowIns;
  double getFlowExp() => _flowExp;

  void preCheckList() {
    if (_airLeak && _sensorPressure && _initMachine && _sensorFlow && _sensorO2) {
      _calibrate = true;
    }
  }

  int getBatteryStatus() => _batteryStatus;

  int getAutoPeep() =>
      _currentPeep <= _peepValue ? 0 : _currentPeep - _peepValue;

  double getvtIBW() => _weight > 0 ? _currentVTi / _weight : 0.0;
  double getFlowTotal() => _flowIns + _flowExp;
  int getSPO2Value() => _currentSPO2;
  int getETCO2Value() => _currentETCO2;
  int getCurrentFiO2Value() => _currentFio2Value;

  void resetCheckList() {
    _airLeak = false;
    _sensorO2 = false;
    _sensorPressure = false;
    _initMachine = false;
    _sensorFlow = false;
    _calibrate = false;
  }

  void clearDataSet() {
    for (int i = 0; i < kDataWidth; i++) {
      _pawDataSet[i] = 0;
      _flowDataSet[i] = 0;
      _vTidalDataSet[i] = 0;
    }
    _pressureFlowDataSet.clear();
    _pressureVolumeDataSet.clear();
    _volumeFlowDataSet.clear();
  }

  void checkPEEP() {
    if (_currentPaw <= _peepValue) {
      if (!_ePeep) {
        _ePeep = true;
        _command = 'D.\n';
        unawaited(_sendCommand(_command));
      }
    } else {
      if (_ePeep) {
        _ePeep = false;
        _command = 'C.\n';
        unawaited(_sendCommand(_command));
      }
    }
  }

  void calculateCycle() {
    switch (ventType) {
      case modePSIMV:
      case modeSIMV:
        _tempLoop = _iLoop;
        _tempResInTime = _resInTime;
        _tempLoopValue = (_cycleTime * 10).toInt();

        _cycleTime = 60 / (_resRateValue * (_spontanBreathValue + 1));
        _loopValue = (_cycleTime * 10).toInt();

        if (_reverseIE) {
          _resInTime = (_cycleTime / (1 + _ieRatioValue)) * _ieRatioValue;
          _resOutTime = (_cycleTime / (1 + _ieRatioValue)) * 1;
        } else {
          _resInTime = (_cycleTime / (1 + _ieRatioValue)) * 1;
          _resOutTime = (_cycleTime / (1 + _ieRatioValue)) * _ieRatioValue;
        }
        _flagSpontan = 0;
        _iLoop = 0;
        _actualLoop = 0;
        _pressureFlowDataSet.clear();
        _pressureVolumeDataSet.clear();
        _volumeFlowDataSet.clear();
        break;
      case modeCMV:
      case modePCMV:
      default:
        _tempLoop = _iLoop;
        _tempResInTime = _resInTime;
        _tempLoopValue = (_cycleTime * 10).toInt();

        _cycleTime = 60 / _resRateValue;
        _loopValue = (_cycleTime * 10).toInt();
        if (_reverseIE) {
          _resInTime = (_cycleTime / (1 + _ieRatioValue)) * _ieRatioValue;
          _resOutTime = (_cycleTime / (1 + _ieRatioValue)) * 1;
        } else {
          _resInTime = (_cycleTime / (1 + _ieRatioValue)) * 1;
          _resOutTime = (_cycleTime / (1 + _ieRatioValue)) * _ieRatioValue;
        }

        _iLoop = 0;
        _actualLoop = 0;
        _pressureFlowDataSet.clear();
        _pressureVolumeDataSet.clear();
        _volumeFlowDataSet.clear();
        break;
    }
  }

  bool getCalibrationStatus() => _calibrate;
  bool getInitMachineStatus() => _initMachine;
  bool getSensorFlowCheckStatus() => _sensorFlow;
  double getActualFlow() => _flow;
  bool getSensorO2CheckStatus() => _sensorO2;
  bool getSensorPressureCheckStatus() => _sensorPressure;
  bool getAirLeakCheckStatus() => _airLeak;
  double getCycleTime() => _cycleTime;
  double getResInTime() => _resInTime;
  double getResOutTime() => _resOutTime;
  double getCycle() => _cycleTime * 1000 / 200;
  double getCurrentMve() => _currentMVe;
  double getCurrentVTe() => _currentVTe;
  double getCurrentVTi() => _currentVTi;
  int getCurrentPEEP() => _currentPeep;

  void _triggerLeak() {
    _command = 'B.\n';
    unawaited(_sendCommand(_command));
  }

  void _psvMode() {
    if (_triggered) {
      if (_flagCPAP) _flagCPAP = false;
      if (_cycleChanged ? _tempLoop == 0 : _iLoop == 0) {
        _currentVTe = (_currentVTi - _currentVolume);
        _flowExp = _resOutTime > 0 ? _currentVTe / 1000 / _resOutTime * 60 : 0;
        _currentVT = _currentVTe + _currentVTi;
        _currentMVe = _currentVTi / 1000 * _resRateValue;
        _insp = true;
        _command = '1.\n';
        _currentVolume = 0;
        _pPeakValue = 0;
        _currentFlow = 0;
        _currentPeep = _currentPaw.toInt();
        _pressureFlowDataSet.clear();
        _pressureVolumeDataSet.clear();
        _volumeFlowDataSet.clear();
        unawaited(_sendCommand(_command));
      }
      if (_cycleChanged
          ? _tempLoop > _tempResInTime * 5 && _insp
          : _iLoop > _resInTime * 5 && _insp) {
        _command = '2.\n';
        unawaited(_sendCommand(_command));
        _insp = false;
        _currentVTi = _currentVolume;
        _flowIns = _resInTime > 0 ? _currentVTi / 1000 / _resInTime * 60 : 0;
      }

      if (_cycleChanged ? _tempLoop < _tempLoopValue : _iLoop < _loopValue) {
        _cycleChanged ? _tempLoop++ : _iLoop++;
      } else {
        _playSound();
        _cycleChanged = false;
        final denom = _cycleTime + (_actualLoop * 200 / 1000);
        _actualRRValue = denom > 0 ? 60 ~/ denom : _resRateValue;
        _iLoop = 0;
        _actualLoop = 0;
        _flagStartInsp = false;
        _triggered = false;
      }
    } else {
      _flagCPAP = true;
      _command = '4.\n';
      unawaited(_sendCommand(_command));
      _actualLoop++;
    }
  }

  void _cpapMode() {
    if (!_flagCPAP) {
      _flagCPAP = true;
      _command = '4.\n';
      unawaited(_sendCommand(_command));
    }

    if (_currentFlow > 0) _flagStartInsp = true;
    if (_flagStartInsp) _actualLoop++;

    if (_currentFlow >= 0 && !_insp && _actualLoop > _resInTime * 5) {
      _cycleTime = (_actualLoop - 1) * 200 / 1000;
      _resOutTime = _cycleTime - _resInTime;
      _actualRRValue = _cycleTime > 0 ? 60 ~/ _cycleTime : _resRateValue;
      _currentMVe = _currentVTi / 1000 * _actualRRValue;
      if (_resOutTime > _resInTime) {
        _actualIERatio =
            'I/E Ratio 1 : ${(_resInTime > 0 ? _resOutTime / _resInTime : 1).toStringAsFixed(1)}';
      } else {
        _actualIERatio =
            'I/E Ratio ${(_resOutTime > 0 ? _resInTime / _resOutTime : 1).toStringAsFixed(1)} : 1';
      }
      _actualLoop = 0;
      _playSound();
      _flagStartInsp = false;
    }

    if (_currentFlow > 0 && _actualLoop == 1) {
      _insp = true;
      _currentVTe = (_currentVTi - _currentVolume);
      _flowExp = _resOutTime > 0 ? _currentVTe / 1000 / _resOutTime * 60 : 0;
      _currentVT = _currentVTe + _currentVTi;

      _currentVolume = 0;
      _pPeakValue = 0;
      _currentFlow = 0;
      _currentPeep = _currentPaw.toInt();
      _pressureFlowDataSet.clear();
      _pressureVolumeDataSet.clear();
      _volumeFlowDataSet.clear();
    } else if (_currentFlow < 0 && _insp) {
      _insp = false;
      _currentVTi = _currentVolume;
      _resInTime = (_actualLoop - 1) * 200 / 1000;
      _flowIns = _resInTime > 0 ? _currentVTi / 1000 / _resInTime * 60 : 0;
    }
  }

  int getActualRR() => _actualRRValue;
  String getActualIERatio() => _actualIERatio;

  void _newSimvMode() {
    if (_flagSpontan == 0) {
      if (_flagCPAP) _flagCPAP = false;
      if (_cycleChanged ? _tempLoop == 0 : _iLoop == 0) {
        _currentVTe = (_currentVTi - _currentVolume);
        _flowExp = _resOutTime > 0 ? _currentVTe / 1000 / _resOutTime * 60 : 0;
        _currentVT = _currentVTe + _currentVTi;
        _currentMVe = _currentVTi / 1000 * _resRateValue;
        _insp = true;
        _command = '1.\n';
        _currentVolume = 0;
        _pPeakValue = 0;
        _currentFlow = 0;
        _currentPeep = _currentPaw.toInt();
        _pressureFlowDataSet.clear();
        _pressureVolumeDataSet.clear();
        _volumeFlowDataSet.clear();
        unawaited(_sendCommand(_command));
      }
      if (_cycleChanged
          ? _tempLoop > _tempResInTime * 5 && _insp
          : _iLoop > _resInTime * 5 && _insp) {
        _command = '2.\n';
        unawaited(_sendCommand(_command));
        _insp = false;
        _currentVTi = _currentVolume;
        _flowIns = _resInTime > 0 ? _currentVTi / 1000 / _resInTime * 60 : 0;
      }

      if (_cycleChanged ? _tempLoop < _tempLoopValue : _iLoop < _loopValue) {
        _cycleChanged ? _tempLoop++ : _iLoop++;
      } else {
        _playSound();
        _cycleChanged = false;
        _iLoop = 0;
        _flagSpontan++;
        _actualLoop = 0;
        _flagStartInsp = false;
      }
    } else if (_iLoop < _loopValue) {
      if (!_flagCPAP) {
        _flagCPAP = true;
        _command = '4.\n';
        unawaited(_sendCommand(_command));
      }
      if (_currentFlow > 0) _flagStartInsp = true;
      if (_flagStartInsp) _actualLoop++;

      if (_currentFlow > 0 && !_insp && _actualLoop > _resInTime * 5) {
        if (_flagSpontan == 1) {
          _cycleTime = (_actualLoop - 2) * 200 / 1000;
        } else {
          _cycleTime = (_actualLoop - 1) * 200 / 1000;
        }
        _resOutTime = _cycleTime - _resInTime;
        _actualRRValue = _cycleTime > 0 ? 60 ~/ _cycleTime : _resRateValue;
        _currentMVe = _currentVTi / 1000 * _actualRRValue;
        if (_resOutTime > _resInTime) {
          _actualIERatio =
              'I/E Ratio 1 : ${(_resInTime > 0 ? _resOutTime / _resInTime : 1).toStringAsFixed(1)}';
        } else {
          _actualIERatio =
              'I/E Ratio ${(_resOutTime > 0 ? _resInTime / _resOutTime : 1).toStringAsFixed(1)} : 1';
        }
        if (_flagSpontan == 1) {
          _loopValue = _actualLoop - 2;
        } else {
          _loopValue = _actualLoop - 1;
        }
        _flagStartInsp = false;
        _actualLoop = 0;
        _iLoop = 0;
        _playSound();
        if (_flagSpontan >= _spontanBreathValue) {
          _flagSpontan = 0;
        } else {
          _flagSpontan++;
        }
      }

      if (_currentFlow > 0 && _actualLoop == 1) {
        _insp = true;
        _currentVTe = (_currentVTi - _currentVolume);
        _flowExp = _resOutTime > 0 ? _currentVTe / 1000 / _resOutTime * 60 : 0;
        _currentVT = _currentVTe + _currentVTi;

        _currentVolume = 0;
        _pPeakValue = 0;
        _currentFlow = 0;
        _currentPeep = _currentPaw.toInt();
        _pressureFlowDataSet.clear();
        _pressureVolumeDataSet.clear();
        _volumeFlowDataSet.clear();
      } else if (_currentFlow < 0 && _insp) {
        _insp = false;
        _currentVTi = _currentVolume;
        if (_flagSpontan == 1) {
          _resInTime = (_actualLoop - 2) * 200 / 1000;
        } else {
          _resInTime = (_actualLoop - 1) * 200 / 1000;
        }
        _flowIns = _resInTime > 0 ? _currentVTi / 1000 / _resInTime * 60 : 0;
      }
      _iLoop++;
    } else {
      if (_flagSpontan >= _spontanBreathValue) {
        _flagSpontan = 0;
      } else {
        _flagSpontan++;
      }
      _playSound();
      _actualLoop = 0;
      _iLoop = 0;
      _flagStartInsp = false;
    }
  }

  bool getFlagCPAP() => _flagCPAP;

  void _cmvMode() {
    if (_cycleChanged ? _tempLoop == 0 : _iLoop == 0) {
      _currentVTe = (_currentVTi - _currentVolume);
      _flowExp = _resOutTime > 0 ? _currentVTe / 1000 / _resOutTime * 60 : 0;
      _currentVT = _currentVTe + _currentVTi;
      _currentMVe = _currentVTi / 1000 * _resRateValue;
      _insp = true;
      _command = '1.\n';
      _currentVolume = 0;
      _pPeakValue = 0;
      _currentFlow = 0;
      _currentPeep = _currentPaw.toInt();
      _pressureFlowDataSet.clear();
      _pressureVolumeDataSet.clear();
      _volumeFlowDataSet.clear();
      unawaited(_sendCommand(_command));
    }
    if (_cycleChanged
        ? _tempLoop > _tempResInTime * 5 && _insp
        : _iLoop > _resInTime * 5 && _insp) {
      _command = '2.\n';
      unawaited(_sendCommand(_command));
      _insp = false;
      _currentVTi = _currentVolume;
      _flowIns = _resInTime > 0 ? _currentVTi / 1000 / _resInTime * 60 : 0;
    }

    if (_cycleChanged ? _tempLoop < _tempLoopValue : _iLoop < _loopValue) {
      _cycleChanged ? _tempLoop++ : _iLoop++;
    } else {
      _playSound();
      _cycleChanged = false;
      _iLoop = 0;
    }
  }

  int getIndex() => _index;

  void startCalib() {
    if (_index != 0 && !_calibFlag) _index = 0;
    if (!_calibFlag) _calibFlag = true;
    _command = '3.\n';
    unawaited(_sendCommand(_command));
  }

  void startVenting(int index) {
    if (_calibFlag) {
      _calibFlag = false;
      _index = 0;
    }

    if (_ventStart) {
      switch (ventType) {
        case modeCMV:
        case modePCMV:
        case modeSCMV:
          _cmvMode();
          break;
        case modeCPAP:
        case modeSpontaneous:
          _cpapMode();
          break;
        case modeSIMV:
        case modePSIMV:
          _newSimvMode();
          break;
        case modePSV:
          _psvMode();
          break;
      }
      unawaited(_sendCommand('3.\n'));
      unawaited(_sendCommand('L.\n'));
    }
  }

  void _playSound() {
    unawaited(_soundService.playCycleBeep());
  }

  List<GraphXYData> getPressureFlowDataSet() => _pressureFlowDataSet;
  List<GraphXYData> getVolumeFlowDataSet() => _volumeFlowDataSet;
  List<GraphXYData> getPressureVolumeDataSet() => _pressureVolumeDataSet;
  bool getConnection() => _transport.isConnected;

  Future<void> connectionStop() async {
    await _subscription?.cancel();
    _subscription = null;
    await _transport.dispose();
    await _soundService.dispose();
    await dbHelper.closeDB();
  }

  bool isBluetoothError() => _bluetoothError;

  void _handleIncomingLine(String rawLine) {
    final line = rawLine.trim();
    if (line.isEmpty) return;

    if (line.length > 1) {
      final dataSensor = line.split('.');
      try {
        if (dataSensor[0] == 't' && dataSensor.length >= 12) {
          final int flagFlow = int.parse(dataSensor[1]);
          _flow = int.parse(dataSensor[2]) + (int.parse(dataSensor[3]) / 100);
          _currentFlow = flagFlow == 1 ? _flow * -1 : _flow;

          _currentVolume = double.parse(dataSensor[11]);
          if (_currentVolume < 0) _currentVolume = 0;

          _prevPressure = _currentPaw.toInt();
          final int flagPaw = int.parse(dataSensor[4]);
          _currentPaw = int.parse(dataSensor[5]).toDouble();
          if (flagPaw == 1) _currentPaw = _currentPaw * -1;

          _difPressure = _prevPressure - _currentPaw.toInt();
          _leakage = _difPressure > 25;
          if (_leakage) _triggerLeak();

          final int flagFTrigger = int.parse(dataSensor[6]);
          _currentFTrigger =
              int.parse(dataSensor[7]) + (int.parse(dataSensor[8]) / 100);
          if (flagFTrigger == 1) {
            _currentFTrigger = _currentFTrigger * -1;
          }

          final int flagPTrigger = int.parse(dataSensor[9]);
          _currentPTrigger = int.parse(dataSensor[10]);
          if (flagPTrigger == 1) _currentPTrigger = _currentPTrigger * -1;

          if (_triggerSelected == Ventilator.stringFTrigger
              ? _currentFlow >= _fTriggerValue
              : _currentPaw <= _pTriggerValue) {
            _triggered = true;
          }

          if (_currentPaw > _pPeakValue) _pPeakValue = _currentPaw.toInt();

          final pf = GraphXYData(
            y: _currentPaw,
            x: _currentFlow < 0 ? _currentFlow * -1 : _currentFlow,
          );
          final vf = GraphXYData(
            y: _currentVolume,
            x: _currentFlow < 0 ? _currentFlow * -1 : _currentFlow,
          );
          final pV = GraphXYData(y: _currentPaw, x: _currentVolume);
          _volumeFlowDataSet.add(vf);
          _pressureVolumeDataSet.add(pV);
          _pressureFlowDataSet.add(pf);

          if (!_calibFlag) {
            final v1 = uuid.v1();
            unawaited(_inserDbGraph(_currentPaw, _currentVolume, _currentFlow, v1));
          }

          setFlowDataSet(_index, _currentFlow);
          setPawDataSet(_index, _currentPaw);
          setVTidalDataSet(_index, _currentVolume);

          checkPEEP();

          setSPO2DataSet(_index, _currentSPO2.toDouble());
          _index++;
          if (_index == kDataWidth) _index = 0;
        } else if (dataSensor[0] == 'a' && dataSensor.length >= 8) {
          _batteryStatus = int.parse(dataSensor[1]);
          _uvFlag = int.parse(dataSensor[2]);
          _o2Flag = int.parse(dataSensor[3]);
          _airFlag = int.parse(dataSensor[4]);
          _currentFio2Value = int.parse(dataSensor[5]);
          _tempValue = int.parse(dataSensor[6]);
          _huValue = int.parse(dataSensor[7]);
        } else if (dataSensor[0] == 'v' && dataSensor.length >= 2) {
          _currentSPO2 = int.parse(dataSensor[1]);
          setSPO2DataSet(_index, _currentSPO2.toDouble());
        } else if (dataSensor[0] == 'l' && dataSensor.length >= 2) {
          _currentETCO2 = int.parse(dataSensor[1]);
          setETCO2DataSet(_index, _currentETCO2.toDouble());
        }
      } catch (_) {
        // Ignore malformed packets from serial lines.
      }
    } else {
      switch (line) {
        case 'z':
          _airLeak = true;
          preCheckList();
          break;
        case 'w':
          _initMachine = true;
          preCheckList();
          break;
        case 'x':
          _sensorFlow = true;
          _calibFlag = false;
          preCheckList();
          break;
        case 'y':
          _sensorPressure = true;
          _calibFlag = false;
          preCheckList();
          break;
        case 'm':
          _sensorO2 = true;
          preCheckList();
          break;
      }
    }
  }

  void getOtherMachineStatus() {
    if (_transport.isConnected) {
      unawaited(_sendCommand('A.\n'));
      unawaited(_sendCommand('V.\n'));
    }
  }

  void sendAllParam() {
    unawaited(_sendCommand('v.$_vTidalValue\n'));
    unawaited(_sendCommand('p.$_pressureValue\n'));
    unawaited(_sendCommand('f.${_flowValue * 100}\n'));
    unawaited(_sendCommand('rr.$_resRateValue\n'));
    if (_reverseIE) {
      unawaited(_sendCommand('i.${_ieRatioValue * 10}\n'));
      unawaited(_sendCommand('e.10\n'));
    } else {
      unawaited(_sendCommand('i.10\n'));
      unawaited(_sendCommand('e.${_ieRatioValue * 10}\n'));
    }
    unawaited(_sendCommand('mode.${getModeCode(ventType)}\n'));
    unawaited(_sendCommand('fi.$_fio2Value\n'));
    unawaited(_sendCommand('op.$_overPressure\n'));
    unawaited(_sendCommand('pe.$_peepValue\n'));
    unawaited(_sendCommand('W.\n'));
  }

  void initMachine() {
    if (_transport.isConnected) {
      sendAllParam();
    }
  }

  void checkO2() {
    if (_transport.isConnected) {
      unawaited(_sendCommand('M.\n'));
    }
  }

  void checkPressure() {
    if (_transport.isConnected) {
      unawaited(_sendCommand('Y.\n'));
    }
  }

  void checkFlow() {
    if (_transport.isConnected) {
      unawaited(_sendCommand('X.\n'));
    }
  }

  void checkAirLeak() {
    if (_transport.isConnected) {
      unawaited(_sendCommand('Z.\n'));
    }
  }

  int getModeCode(String mode) {
    switch (mode) {
      case modeCMV:
        return 1;
      case modePCMV:
        return 5;
      case modeSIMV:
        return 2;
      case modePSIMV:
        return 6;
      case modeCPAP:
      case modeSpontaneous:
        return 7;
      case modePSV:
        return 4;
      case modeSCMV:
        return 3;
      default:
        return 0;
    }
  }

  void reconnectToMachine() {
    unawaited(_transport.connect());
  }

  void continueVenting() {
    _isVenting = true;
    _start = DateTime.now();
    if (_insp && ventType != modeCPAP) {
      _command = '1.\n';
    } else {
      _command = '4.\n';
    }
    unawaited(_sendCommand(_command));
  }

  void pauseVenting() {
    _isVenting = false;
    _diff += DateTime.now().difference(_start).inMilliseconds;
    unawaited(_saveDuration(DateTime.now().difference(_start).inSeconds));
    if (_insp && ventType != modeCPAP) {
      _command = '2.\n';
    } else {
      _flagCPAP = false;
      _command = '5.\n';
    }
    unawaited(_sendCommand(_command));
  }

  void switchInspHold() {
    _inspHold = !_inspHold;
    if (_inspHold) {
      _ventStart = false;
      _command = '1.\n';
      unawaited(_sendCommand(_command));
    } else {
      _ventStart = true;
    }
  }

  bool isInspHold() => _inspHold;

  double getMinSettingValue(String setString) {
    switch (setString) {
      case stringFTrigger:
        return _minFTrigger;
      case stringPTrigger:
        return _minPTrigger;
      case stringSpontaneousBreath:
        return _minSpontanBreath;
      case stringOverPressure:
        return _minOverPressure;
      case stringFiO2:
        return _minFiO2;
      case stringVTidal:
        return _minVTidal;
      case stringPeep:
        return _minPEEP;
      case stringPressure:
        return _minPaw;
      case stringFlow:
        return _minFlow;
      case stringHumidifier:
        return _minHumidifier;
      case stringResRate:
        return ventType == modeSIMV || ventType == modePSIMV
            ? _minRestRate / 2
            : _minRestRate;
      case stringIERatio:
        return _minIERatio;
      case stringTemp:
        return _minTemp;
      case stringMinuteVentilation:
        return _minMVe;
      default:
        return 0;
    }
  }

  void setMaxAlarmValue(String setString, double value) {
    switch (setString) {
      case stringFiO2:
        _fioAlarmMax = value;
        break;
      case stringHumidifier:
        _huAlarmMax = value;
        break;
      case stringPressure:
        _pAlarmMax = value;
        break;
      case stringVTidal:
        _vteAlarmMax = value;
        break;
      case stringTemp:
        _tempAlarmMax = value;
        break;
      case stringMinuteVentilation:
        _mveAlarmMax = value;
        break;
    }
  }

  void setMinAlarmValue(String setString, double value) {
    switch (setString) {
      case stringFiO2:
        _fioAlarmMin = value;
        break;
      case stringHumidifier:
        _huAlarmMin = value;
        break;
      case stringPressure:
        _pAlarmMin = value;
        break;
      case stringVTidal:
        _vteAlarmMin = value;
        break;
      case stringTemp:
        _tempAlarmMin = value;
        break;
      case stringMinuteVentilation:
        _mveAlarmMin = value;
        break;
    }
  }

  double getMaxAlarmValue(String setString) {
    switch (setString) {
      case stringFiO2:
        return _fioAlarmMax;
      case stringHumidifier:
        return _huAlarmMax;
      case stringPressure:
        return _pAlarmMax;
      case stringVTidal:
        return _vteAlarmMax;
      case stringTemp:
        return _tempAlarmMax;
      case stringMinuteVentilation:
        return _mveAlarmMax;
      default:
        return 0;
    }
  }

  double getMinAlarmValue(String setString) {
    switch (setString) {
      case stringFiO2:
        return _fioAlarmMin;
      case stringHumidifier:
        return _huAlarmMin;
      case stringPressure:
        return _pAlarmMin;
      case stringVTidal:
        return _vteAlarmMin;
      case stringTemp:
        return _tempAlarmMin;
      case stringMinuteVentilation:
        return _mveAlarmMin;
      default:
        return 0;
    }
  }

  double getMaxSettingValue(String setString) {
    switch (setString) {
      case stringFTrigger:
        return _maxFTrigger;
      case stringPTrigger:
        return _maxPTrigger;
      case stringSpontaneousBreath:
        return _maxSpontanBreath;
      case stringOverPressure:
        return _maxOverPressure;
      case stringFiO2:
        return _maxFiO2;
      case stringVTidal:
        return _maxVTidal;
      case stringPeep:
        return _maxPEEP;
      case stringPressure:
        return _maxPaw;
      case stringFlow:
        return _maxFlow;
      case stringHumidifier:
        return _maxHumidifier;
      case stringResRate:
        return ventType == modeSIMV || ventType == modePSIMV
            ? _maxRestRate / 2
            : _maxRestRate;
      case stringIERatio:
        return _maxIERatio;
      case stringTemp:
        return _maxTemp;
      case stringMinuteVentilation:
        return _maxMVe;
      default:
        return 100;
    }
  }

  double getFlowValue() => _flowValue;
  double getCurrentFlowValue() => _currentFlow;

  void setPeepValue(int value) {
    _peepValue = value;
    _command = 'pe.$_peepValue\n';
    unawaited(_sendCommand(_command));
  }

  void setFlowValue(double value) {
    _flowValue = value;
    _command = 'f.${_flowValue * 100}\n';
    unawaited(_sendCommand(_command));
    if (!_setVT) {
      _vTidalValue = _calculateVT();
      _roundVT();
    } else {
      _setVT = false;
    }
  }

  int getVTidalValue() => _vTidalValue;
  int getPPeakValue() => _pPeakValue;
  void setPPeakValue(int value) {
    _pPeakValue = value;
  }

  double _roundFlow(double flowValue) {
    final int tempRound = flowValue.toInt();
    final double tempDigit = (flowValue - tempRound) > 0.5 ? 1 : 0.5;
    return tempRound.toDouble() + tempDigit;
  }

  void setVTidalValue(int value) {
    _vTidalValue = value;
    _command = 'v.$_vTidalValue\n';
    unawaited(_sendCommand(_command));
    _setVT = true;
    final double newFlow = _calculateFlow();
    setFlowValue(_roundFlow(newFlow));
  }

  int getPressureValue() => _pressureValue;
  int getOverPressureValue() => _overPressure;

  void setOverPressureValue(int value) {
    _overPressure = value;
    _command = 'op.$_overPressure\n';
    unawaited(_sendCommand(_command));
  }

  void setPressureValue(int value) {
    _pressureValue = value;
    _command = 'p.$_pressureValue\n';
    unawaited(_sendCommand(_command));
  }

  double getIERatioValue() => _ieRatioValue;

  void setIERatioValue(double value) {
    _ieRatioValue = value;
    if (_reverseIE) {
      unawaited(_sendCommand('i.${_ieRatioValue * 10}\n'));
      unawaited(_sendCommand('e.10\n'));
    } else {
      unawaited(_sendCommand('i.10\n'));
      unawaited(_sendCommand('e.${_ieRatioValue * 10}\n'));
    }
    if (_index != 0) _cycleChanged = true;
    calculateCycle();
  }

  int getRestRateValue() => _resRateValue;

  void setRestRateValue(int value) {
    _resRateValue = value;
    _command = 'rr.$_resRateValue\n';
    unawaited(_sendCommand(_command));
    if (_index != 0) _cycleChanged = true;
    calculateCycle();
  }

  int getHumidifierValue() => _humidifierValue;
  int getTemperatureValue() => _tempValue;
  int getCurrentHuValue() => _huValue;
  int getO2Flag() => _o2Flag;
  int getAirFlag() => _airFlag;
  int getUvFlag() => _uvFlag;

  void setHumidifierValue(int value) {
    _humidifierValue = value;
  }

  int getFiO2Value() => _fio2Value;

  void setFiO2Value(int value) {
    _fio2Value = value;
    _command = 'fi.$_fio2Value\n';
    unawaited(_sendCommand(_command));
  }

  int getPeepValue() => _peepValue;

  String getDuration() {
    final int miliSecond = _isVenting
        ? DateTime.now().difference(_start).inMilliseconds + _diff
        : _diff;
    final int seconds = (miliSecond / 1000).truncate();
    final int minutes = (seconds / 60).truncate();
    final int hours = (minutes / 60).truncate();
    final int days = (hours / 24).truncate();
    final String dayStr = days.toString().padLeft(2, '0');
    final String hourStr = (hours % 24).toString().padLeft(2, '0');
    final String minutesStr = (minutes % 60).toString().padLeft(2, '0');
    final String secondsStr = (seconds % 60).toString().padLeft(2, '0');
    return '$dayStr d $hourStr:$minutesStr:$secondsStr';
  }

  String getDBDurationString() {
    final int machDuration = _dbDuration ?? 0;
    final int seconds = _isVenting
        ? DateTime.now().difference(_start).inSeconds +
            (_diff / 1000).truncate() +
            machDuration
        : (_diff / 1000).truncate() + machDuration;

    final int minutes = (seconds / 60).truncate();
    final int hours = (minutes / 60).truncate();
    final int days = (hours / 24).truncate();
    final String dayStr = days.toString().padLeft(1, '0');
    final String hourStr = (hours % 24).toString().padLeft(2, '0');
    final String minutesStr = (minutes % 60).toString().padLeft(2, '0');
    final String secondsStr = (seconds % 60).toString().padLeft(2, '0');
    return '$dayStr d $hourStr:$minutesStr:$secondsStr';
  }

  Future<void> _saveDuration(int seconds) async {
    final int? rowHsl = await dbHelper.getDuration();
    if (rowHsl == null) {
      await dbHelper.insertDuration(SecondsData(seconds: seconds));
    } else {
      await dbHelper.updateDuration(SecondsData(seconds: rowHsl + seconds));
    }
  }

  void getDBDuration() async {
    _dbDuration = await dbHelper.getDuration();
  }

  void setPawDS(double value) => _pawDS.add(value);
  void setVTidalDS(double value) => _vTidalDS.add(value);
  void setFlowDS(double value) => _flowDS.add(value);
  void setCreatedAtDS(DateTime value) => _createdAtDS.add(value);

  void setUPDBData() {
    _pawDS.clear();
    _vTidalDS.clear();
    _flowDS.clear();
    _createdAtDS.clear();

    final int iStart = InfoPage.iStart;
    final int ivList = InfoDS.linfoDS.length;
    if (ivList == 0) {
      _pawDS = generateDataSet();
      _flowDS = generateDataSet();
      _vTidalDS = generateDataSet();
      return;
    }

    int iReverse = iStart + InfoPage.iLength - 1;

    if (iStart + InfoPage.iLength > ivList) {
      final int noData = iStart + InfoPage.iLength - ivList;
      for (int i = 0; i < noData; i++) {
        setVTidalDS(0);
        setPawDS(0);
        setFlowDS(0);
        setCreatedAtDS(DateTime.now());
        iReverse--;
      }
      for (int i = iStart; i < iStart + InfoPage.iLength - noData; i++) {
        if (iReverse >= 0 && iReverse < ivList) {
          setVTidalDS(InfoDS.linfoDS[iReverse].vt);
          setPawDS(InfoDS.linfoDS[iReverse].paw);
          setFlowDS(InfoDS.linfoDS[iReverse].flow);
          setCreatedAtDS(InfoDS.linfoDS[iReverse].created_at);
        }
        iReverse--;
      }
    } else {
      for (int i = iStart; i < iStart + InfoPage.iLength; i++) {
        if (iReverse >= 0 && iReverse < ivList) {
          setVTidalDS(InfoDS.linfoDS[iReverse].vt);
          setPawDS(InfoDS.linfoDS[iReverse].paw);
          setFlowDS(InfoDS.linfoDS[iReverse].flow);
          setCreatedAtDS(InfoDS.linfoDS[iReverse].created_at);
        }
        iReverse--;
      }
    }
  }

  void checkOverData() async {
    final int iData = await dbHelper.getCount();
    if (iData > 1296000) {
      final int iCount = iData - 1296000;
      await dbHelper.deleteFilter(iCount);
    }
  }

  String getCreatedDS(int index) {
    if (index >= 0 && index < _createdAtDS.length) {
      return _createdAtDS[index].toString();
    }
    return '';
  }

  List<double> getVTidalDS() => _vTidalDS;
  List<double> getPawDS() => _pawDS;
  List<double> getFlowDS() => _flowDS;

  Future<void> _inserDbGraph(
    double par1,
    double par2,
    double par3,
    String par4,
  ) async {
    final insertGraph = InsGrafik(par1, par2, par3, par4);
    await dbHelper.insertGraph(insertGraph);
  }

  List<double> generateDataSet() =>
      List<double>.filled(kDataWidth, 0.0, growable: true);

  void initDataSet() {
    for (int i = 0; i < kDataWidth; i++) {
      _pawDataSet[i] = 0;
      _flowDataSet[i] = 0;
      _vTidalDataSet[i] = 0;
      _spo2DataSet[i] = 0;
      _etco2DataSet[i] = 0;
    }
    _pawDS = generateDataSet();
    _flowDS = generateDataSet();
    _vTidalDS = generateDataSet();
  }

  void setPatientType(String type) {
    patientType = type;
    setMinMaxDataSet();
  }

  void setVentMode(String mode) {
    ventType = mode;
    _flagCPAP = false;
    setVentType();
  }

  void setMinMaxDataSet() {
    switch (patientType) {
      case optionAdult:
        _minPaw = 0.0;
        _maxPaw = ventType == modeCPAP ? 20.0 : 80.0;
        _minFlow = 0.0;
        _maxFlow = 40.5;
        _minVTidal = 0.0;
        _maxVTidal = 900.0;
        _option = 'ADULT';
        if (ventType == modeCPAP) {
          if (_calibrate) {
            setPressureValue(0);
          } else {
            _pressureValue = 0;
          }
        } else {
          if (_calibrate) {
            setPressureValue(40);
          } else {
            _pressureValue = 40;
          }
        }
        break;
      case optionNeoNatal:
        _minPaw = 0.0;
        _maxPaw = 30.0;
        _minFlow = 0.0;
        _maxFlow = 3.0;
        _minVTidal = 0.0;
        _maxVTidal = 50.0;
        _option = 'NEO NATAL';
        _pressureValue = 20;
        _vTidalValue = 30;
        _flowValue = 2.0;
        break;
      case optionPediatric:
        _minPaw = 0.0;
        _maxPaw = ventType == modeCPAP ? 20.0 : 50.0;
        _minFlow = 0.0;
        _maxFlow = 6.0;
        _minVTidal = 0.0;
        _maxVTidal = 200.0;
        setVTidalValue(100);
        _option = 'PEDIATRIC';
        if (ventType == modeCPAP) {
          if (_calibrate) {
            setPressureValue(0);
          } else {
            _pressureValue = 0;
          }
        } else {
          if (_calibrate) {
            setPressureValue(20);
          } else {
            _pressureValue = 20;
          }
        }
        if (_vTidalValue > _maxVTidal) {
          if (_calibrate) {
            setVTidalValue(180);
          } else {
            _vTidalValue = 180;
          }
        }
        break;
    }
    if ((ventType == modeSIMV || ventType == modePSIMV) && _resRateValue > 15) {
      setRestRateValue(_resRateValue ~/ 2);
    }
    if (ventType != modeSIMV && ventType != modePSIMV && _resRateValue < 10) {
      setRestRateValue(_resRateValue * 2);
    }
  }

  void setVentType() {
    switch (ventType) {
      case modeSpontaneous:
        _mode = 'SPONTANEOUS';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = false;
        _pressureVisible = true;
        _volumeVisible = false;
        break;
      case modePCMV:
        _mode = 'PRESSURED CONTROLLED MANDATORY VENTILATION (P-CMV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = false;
        _pressureVisible = true;
        _volumeVisible = false;
        break;
      case modePSIMV:
        _mode =
            'PRESSURE CONTROLLED SYNCHRONIZED INTERMITTENT MANDATORY VENTILATION (P-SIMV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = false;
        _pressureVisible = true;
        _volumeVisible = false;
        break;
      case modeSIMV:
        _mode = 'SYNCHRONIZED INTERMITTENT MANDATORY VENTILATION (SIMV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = true;
        _pressureVisible = false;
        _volumeVisible = true;
        break;
      case modeSCMV:
        _mode = 'SENSING VOLUME CONTROLLED MANDATORY VENTILATION ((S)V-CMV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = true;
        _pressureVisible = false;
        _volumeVisible = true;
        break;
      case modeCPAP:
        _mode = 'CONTINUOUS POSITIVE AIRWAY PRESSURE (CPAP)';
        _ieRatioVisible = false;
        _respirationRateVisible = false;
        _flowVisible = true;
        _pressureVisible = true;
        _volumeVisible = true;
        break;
      case modeCMV:
        _mode = 'VOLUME CONTROLLED MANDATORY VENTILATION (V-CMV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = true;
        _pressureVisible = false;
        _volumeVisible = true;
        break;
      case modePSV:
        _mode = 'PRESSURE SUPPORT VENTILATION (PSV)';
        _ieRatioVisible = true;
        _respirationRateVisible = true;
        _flowVisible = true;
        _pressureVisible = false;
        _volumeVisible = false;
        break;
    }
    setMinMaxDataSet();
    calculateCycle();
    sendAllParam();
  }

  bool isVisibleFlow() => _flowVisible;
  bool isVisiblePressure() => _pressureVisible;
  bool isVisibleVolume() => _volumeVisible;
  bool isVisibleRespiration() => _respirationRateVisible;
  bool isVisibleIERatio() => _ieRatioVisible;

  double getVTidalDataAtIndex(int index) => _vTidalDataSet[index];
  double getCurrentVolume() => _currentVolume;
  double getFlowDataAtIndex(int index) => _flowDataSet[index];
  double getPawDataAtIndex(int index) => _pawDataSet[index];

  void setPawDataSet(int index, double value) {
    _pawDataSet[index] = value;
  }

  List<double> getPawDataSet() => _pawDataSet;

  void setVTidalDataSet(int index, double value) {
    _vTidalDataSet[index] = value;
  }

  List<double> getVTidalDataSet() => _vTidalDataSet;

  void setETCO2DataSet(int index, double value) {
    _etco2DataSet[index] = value;
  }

  void setSPO2DataSet(int index, double value) {
    _spo2DataSet[index] = value;
  }

  void setFlowDataSet(int index, double value) {
    _flowDataSet[index] = value;
  }

  List<double> getFlowDataSet() => _flowDataSet;
  String getMode() => _mode;
  String getOption() => _option;
  double getMinPaw() => _minPaw;
  double getMaxPaw() => _maxPaw;
  double getMinFlow() => _minFlow;
  double getMaxFlow() => _maxFlow;
  double getMinVTidal() => _minVTidal;
  double getMaxVTidal() => _maxVTidal;
}
