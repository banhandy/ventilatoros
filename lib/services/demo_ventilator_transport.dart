import 'dart:async';
import 'dart:math' as math;

import 'ventilator_transport.dart';

/// Interactive clinical scenarios supported by [DemoVentilatorTransport].
enum DemoScenario {
  normal('Normal Breathing', 'Stable physiological ventilation & vitals'),
  highPressure('High Peak Pressure', 'Triggers Paw > 80 cmH2O & Over-Pressure alert'),
  airwayLeak('Airway Leak / Low VT', 'Sudden pressure drop & low tidal volume'),
  lowFiO2('Low FiO2 / O2 Drop', 'O2 supply fault & inspired FiO2 at 19%'),
  lowBattery('Low Battery / AC Loss', 'Simulates AC disconnect & low battery'),
  patientTrigger('Patient Triggered Breath', 'Strong inspiratory effort for PSV/SIMV');

  final String label;
  final String description;

  const DemoScenario(this.label, this.description);
}

/// Protocol-accurate clinical ventilator simulator for Demo Mode (Android & Web).
///
/// Speaks the exact Zenmed+ serial wire protocol (`t.`, `a.`, `v.`, `l.`,
/// `w`/`x`/`y`/`z`/`m` incoming; `1.`-`5.`, `A.`, `V.`, `L.`, `W.`, `X.`-`M.`
/// and parameter commands outgoing).
class DemoVentilatorTransport implements VentilatorTransport {
  final StreamController<String> _linesController =
      StreamController<String>.broadcast();
  final Duration calibrationDelay;
  final math.Random _random = math.Random(42);

  bool _connected = false;
  bool _disposed = false;
  DemoScenario _scenario = DemoScenario.normal;

  // Simulated hardware parameters synced from outgoing commands.
  int _targetVTidal = 450;
  int _targetPressure = 24;
  double _targetFlow = 20.0;
  int _peep = 5;
  int _fio2 = 40;
  int _overPressure = 50;
  int _rr = 15;
  double _ieRatio = 2.0;
  int _modeCode = 1; // 1=V-CMV,2=SIMV,3=(S)V-CMV,4=PSV,5=P-CMV,6=P-SIMV,7=CPAP

  // Breath phase state
  bool _inInspiration = false;
  bool _inSpontaneousMode = false;
  bool _pausedExhale = false;
  int _phaseTick = 0;
  int _spontTick = 0;
  double _currentVolume = 0.0;
  double _currentPaw = 5.0;
  double _currentFlow = 0.0;
  double _peakInspVolume = 450.0;
  double _tickPhase = 0.0;
  bool _triggerPulsePending = false;

  DemoVentilatorTransport({
    this.calibrationDelay = const Duration(milliseconds: 250),
  });

  @override
  Stream<String> get lines => _linesController.stream;

  @override
  bool get isConnected => _connected;

  @override
  bool get isDemo => true;

  DemoScenario get scenario => _scenario;

  void setScenario(DemoScenario value) {
    _scenario = value;
    if (value == DemoScenario.patientTrigger) {
      _triggerPulsePending = true;
    }
  }

  /// Immediately completes all 5 pre-use calibration checks.
  void autoPassCalibration() {
    if (!_connected || _disposed) return;
    _emit('z');
    _emit('x');
    _emit('y');
    _emit('m');
    _emit('w');
  }

  @override
  Future<void> connect() async {
    if (_disposed) return;
    _connected = true;
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _connected = false;
    if (!_linesController.isClosed) {
      await _linesController.close();
    }
  }

  void _emit(String line) {
    if (!_disposed && _connected && !_linesController.isClosed) {
      _linesController.add(line);
    }
  }

  @override
  Future<void> write(String command) async {
    if (!_connected || _disposed) return;
    final trimmed = command.trim();
    if (trimmed.isEmpty) return;

    // Handle calibration & status commands
    switch (trimmed) {
      case 'Z.':
        _scheduleEmit('z');
        return;
      case 'X.':
        _scheduleEmit('x');
        return;
      case 'Y.':
        _scheduleEmit('y');
        return;
      case 'M.':
        _scheduleEmit('m');
        return;
      case 'W.':
        _scheduleEmit('w');
        return;
      case 'A.':
        _emitStatusPacket();
        return;
      case 'V.':
        _emitSpo2Packet();
        return;
      case 'L.':
        _emitEtco2Packet();
        return;
      case '1.':
        _inInspiration = true;
        _inSpontaneousMode = false;
        _pausedExhale = false;
        _phaseTick = 0;
        return;
      case '2.':
        _inInspiration = false;
        _inSpontaneousMode = false;
        _pausedExhale = false;
        _phaseTick = 0;
        _peakInspVolume = math.max(_currentVolume, _targetVTidal.toDouble() * 0.85);
        return;
      case '4.':
        _inSpontaneousMode = true;
        _pausedExhale = false;
        return;
      case '5.':
        _inInspiration = false;
        _inSpontaneousMode = false;
        _pausedExhale = true;
        _currentFlow = 0.0;
        return;
      case '3.':
        _emitSensorSample();
        return;
    }

    // Parameter updates: prefix.<number>
    final parts = trimmed.split('.');
    if (parts.length >= 2) {
      final key = parts[0];
      final rawVal = double.tryParse(parts.sublist(1).join('.'));
      if (rawVal == null) return;
      switch (key) {
        case 'v':
          _targetVTidal = rawVal.round().clamp(30, 900);
          break;
        case 'p':
          _targetPressure = rawVal.round().clamp(5, 80);
          break;
        case 'f':
          _targetFlow = (rawVal / 100.0).clamp(1.0, 60.0);
          break;
        case 'pe':
          _peep = rawVal.round().clamp(0, 25);
          break;
        case 'fi':
          _fio2 = rawVal.round().clamp(21, 100);
          break;
        case 'op':
          _overPressure = rawVal.round().clamp(20, 90);
          break;
        case 'rr':
          _rr = rawVal.round().clamp(5, 40);
          break;
        case 'i':
          if (rawVal > 10) {
            _ieRatio = (rawVal / 10.0).clamp(1.0, 4.0);
          }
          break;
        case 'e':
          if (rawVal > 10) {
            _ieRatio = (rawVal / 10.0).clamp(1.0, 4.0);
          }
          break;
        case 'mode':
          _modeCode = rawVal.round();
          break;
      }
    }
  }

  void _scheduleEmit(String line) {
    if (calibrationDelay == Duration.zero) {
      _emit(line);
    } else {
      Future<void>.delayed(calibrationDelay, () => _emit(line));
    }
  }

  void _emitSensorSample() {
    _tickPhase += 0.2;
    _phaseTick++;

    final jitter = (_random.nextDouble() - 0.5) * 0.8;
    double flowTrigger = 0.0;
    double pawTrigger = _peep.toDouble();

    if (_pausedExhale) {
      _currentFlow = 0.0;
      _currentPaw = _peep.toDouble();
      _currentVolume = math.max(0.0, _currentVolume * 0.5);
    } else if (_inSpontaneousMode) {
      // Simulate spontaneous breathing cycle (~15 bpm -> 30 ticks at 200ms)
      _spontTick = (_spontTick + 1) % 30;
      final isSpontInsp = _spontTick < 10;
      if (isSpontInsp) {
        final phase = (_spontTick + 1) / 10.0;
        _currentFlow = math.sin(phase * math.pi) * 18.0 + jitter * 0.4;
        _currentVolume =
            (_targetVTidal * 0.78 * math.sin(phase * math.pi * 0.5))
                .clamp(0.0, 900.0);
        _currentPaw = _peep + 3.0 + math.sin(phase * math.pi) * 4.0;
      } else {
        final expFrac = (_spontTick - 10) / 20.0;
        _currentFlow = -15.0 * math.exp(-3.2 * expFrac) + jitter * 0.3;
        _currentVolume =
            (_targetVTidal * 0.78 * math.exp(-3.5 * expFrac)).clamp(0.0, 900.0);
        _currentPaw = _peep + 2.0 * math.exp(-3.0 * expFrac);
      }
    } else if (_inInspiration) {
      final cycleSec = 60.0 / math.max(_rr, 6);
      final inspTicks =
          math.max(3, ((cycleSec / (1.0 + _ieRatio)) * 5.0).round());
      final progress = (_phaseTick / inspTicks).clamp(0.0, 1.0);
      final isPressureMode =
          _modeCode == 4 || _modeCode == 5 || _modeCode == 6;

      if (isPressureMode) {
        final peakTarget =
            math.max(_peep + 10.0, math.min(_targetPressure.toDouble(), 32.0));
        _currentPaw = _peep +
            (peakTarget - _peep) * (1.0 - math.exp(-4.5 * progress)) +
            jitter * 0.5;
        final peakFlow = math.max(_targetFlow, 22.0);
        _currentFlow =
            peakFlow * math.exp(-1.6 * progress) + jitter * 0.5;
        _currentVolume = _targetVTidal *
            (1.0 - math.exp(-3.2 * progress)) /
            (1.0 - math.exp(-3.2));
      } else {
        // Volume-targeted (V-CMV, SIMV, (S)V-CMV)
        final expectedPeakPaw =
            (_peep + (_targetVTidal / 28.0) + (_targetFlow * 0.22))
                .clamp(_peep + 8.0, 38.0);
        _currentPaw =
            _peep + (expectedPeakPaw - _peep) * progress + jitter * 0.5;
        _currentFlow = math.max(8.0, _targetFlow) + jitter * 0.6;
        _currentVolume = (_targetVTidal * progress).clamp(0.0, 900.0);
      }
      _peakInspVolume = math.max(_peakInspVolume, _currentVolume);
    } else {
      // Expiration phase
      final expProgress = (_phaseTick / 10.0).clamp(0.0, 2.0);
      _currentPaw = _peep +
          math.max(0.0, (_currentPaw - _peep) * 0.55) +
          jitter * 0.3;
      if (expProgress < 1.2) {
        _currentFlow = -math.max(12.0, _targetFlow * 1.1) *
                math.exp(-2.8 * expProgress) +
            jitter * 0.4;
      } else {
        _currentFlow = jitter * 0.2;
      }
      _currentVolume =
          (_peakInspVolume * math.exp(-3.0 * expProgress)).clamp(0.0, 900.0);
      if (_currentVolume < 4.0) _currentVolume = 0.0;
    }

    // Apply clinical scenario modifiers
    switch (_scenario) {
      case DemoScenario.normal:
        break;
      case DemoScenario.highPressure:
        if (_inInspiration) {
          _currentPaw = math.max(_overPressure + 15.0, 86.0) + jitter;
        }
        break;
      case DemoScenario.airwayLeak:
        if (_inInspiration) {
          _currentPaw = _peep + 2.0;
          _currentVolume = 24.0;
        } else {
          // Sharp pressure drop triggers _difPressure > 25 check on first exp tick
          _currentPaw = _phaseTick == 1 ? 0.0 : _peep.toDouble();
          _currentVolume = 0.0;
        }
        break;
      case DemoScenario.lowFiO2:
      case DemoScenario.lowBattery:
        break;
      case DemoScenario.patientTrigger:
        if (_triggerPulsePending || (!_inInspiration && _phaseTick >= 6)) {
          _currentPaw = -12.0;
          _currentFlow = 14.0;
          pawTrigger = -12.0;
          flowTrigger = 14.0;
          _triggerPulsePending = false;
        }
        break;
    }

    final flowFlag = _currentFlow < 0 ? 1 : 0;
    final absFlow = _currentFlow.abs();
    final flowInt = absFlow.floor();
    final flowDec = ((absFlow - flowInt) * 100).round().clamp(0, 99);

    final pawFlag = _currentPaw < 0 ? 1 : 0;
    final pawInt = _currentPaw.abs().round();

    final fTrigFlag = flowTrigger < 0 ? 1 : 0;
    final absFTrig = flowTrigger.abs();
    final fTrigInt = absFTrig.floor();
    final fTrigDec = ((absFTrig - fTrigInt) * 100).round().clamp(0, 99);

    final pTrigFlag = pawTrigger < 0 ? 1 : 0;
    final pTrigInt = pawTrigger.abs().round();

    final volumeInt = _currentVolume.round().clamp(0, 2000);

    _emit(
      't.$flowFlag.$flowInt.$flowDec.$pawFlag.$pawInt.$fTrigFlag.$fTrigInt.$fTrigDec.$pTrigFlag.$pTrigInt.$volumeInt',
    );
  }

  void _emitStatusPacket() {
    final batteryStatus = _scenario == DemoScenario.lowBattery ? 1 : 5;
    const uvFlag = 0;
    final o2Flag = _scenario == DemoScenario.lowFiO2 ? 1 : 0;
    const airFlag = 0;
    final currentFiO2 = _scenario == DemoScenario.lowFiO2
        ? 19
        : (_fio2 + (_random.nextInt(3) - 1)).clamp(21, 100);
    final temp = 37;
    final humidity = 75;
    _emit(
      'a.$batteryStatus.$uvFlag.$o2Flag.$airFlag.$currentFiO2.$temp.$humidity',
    );
  }

  void _emitSpo2Packet() {
    final baseSpo2 = _scenario == DemoScenario.lowFiO2 ? 89 : 98;
    final spo2 = (baseSpo2 + (_random.nextInt(2))).clamp(70, 100);
    _emit('v.$spo2');
  }

  void _emitEtco2Packet() {
    final wave = (math.sin(_tickPhase) * 2).round();
    final etco2 = (37 + wave).clamp(20, 60);
    _emit('l.$etco2');
  }
}
