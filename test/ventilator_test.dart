import 'package:flutter_test/flutter_test.dart';
import 'package:flutterappventilator/component/database_helper.dart';
import 'package:flutterappventilator/component/info.dart';
import 'package:flutterappventilator/constants.dart';
import 'package:flutterappventilator/services/demo_ventilator_transport.dart';
import 'package:flutterappventilator/services/sound_service.dart';
import 'package:flutterappventilator/ventilator.dart';

void main() {
  group('Ventilator Demo Core & DbHelper', () {
    late Ventilator vent;
    late DemoVentilatorTransport transport;

    setUp(() async {
      DbHelper().clearMemoryStore();
      transport = DemoVentilatorTransport(calibrationDelay: Duration.zero);
      vent = Ventilator(
        ventType: Ventilator.modeCMV,
        patientType: Ventilator.optionAdult,
        patientHeight: 170,
        patientGender: Ventilator.genderMale,
        isDemo: true,
        transport: transport,
        soundService: SoundService(enabled: false),
      );
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      await vent.connectionStop();
    });

    test('computes IBW, cycle timing, and connects in Demo mode', () {
      expect(vent.isDemoMode, isTrue);
      expect(vent.getConnection(), isTrue);
      // 30 + ((170 - 130) / 2 * 1.8) = 66.0
      expect(vent.getWeight(), closeTo(66.0, 0.01));
      expect(vent.getIdealVT(), equals(264));
      expect(vent.getCycleTime(), closeTo(4.0, 0.01));
    });

    test('autoPassDemoCalibration passes all pre-use checklist items', () {
      expect(vent.getCalibrationStatus(), isFalse);
      vent.autoPassDemoCalibration();
      expect(vent.getAirLeakCheckStatus(), isTrue);
      expect(vent.getSensorFlowCheckStatus(), isTrue);
      expect(vent.getSensorPressureCheckStatus(), isTrue);
      expect(vent.getSensorO2CheckStatus(), isTrue);
      expect(vent.getInitMachineStatus(), isTrue);
      expect(vent.getCalibrationStatus(), isTrue);
    });

    test('updates waveforms, XY loops, and vitals during simulated breathing', () async {
      vent.autoPassDemoCalibration();
      vent.continueVenting();

      for (int i = 0; i < 25; i++) {
        vent.startVenting(vent.getIndex());
        vent.getOtherMachineStatus();
        await Future<void>.delayed(Duration.zero);
      }

      expect(vent.getPPeakValue(), greaterThan(0));
      expect(vent.getCurrentVTi(), greaterThan(0));
      expect(vent.getSPO2Value(), greaterThanOrEqualTo(95));
      expect(vent.getETCO2Value(), greaterThanOrEqualTo(25));
      expect(vent.getPawDataSet().any((v) => v > 0), isTrue);
      expect(vent.getFlowDataSet().any((v) => v != 0), isTrue);
      expect(vent.getPressureVolumeDataSet(), isNotEmpty);
    });

    test('injects alarm scenarios cleanly', () async {
      vent.autoPassDemoCalibration();
      vent.setDemoScenario(DemoScenario.highPressure);
      vent.continueVenting();
      vent.startVenting(vent.getIndex());
      await Future<void>.delayed(Duration.zero);

      expect(vent.getPPeakValue(), greaterThan(80));

      vent.setDemoScenario(DemoScenario.lowFiO2);
      vent.getOtherMachineStatus();
      await Future<void>.delayed(Duration.zero);
      expect(vent.getO2Flag(), equals(1));
      expect(vent.getCurrentFiO2Value(), lessThan(30));

      vent.setDemoScenario(DemoScenario.lowBattery);
      vent.getOtherMachineStatus();
      await Future<void>.delayed(Duration.zero);
      expect(vent.getBatteryStatus(), equals(1));
    });

    test('DbHelper starts empty and records live received waveforms, logs, and duration', () async {
      final db = DbHelper();
      db.configureMode(isDemo: true, clearSession: true);

      InfoPage.startDate = DateTime.now().add(const Duration(seconds: 5)).toIso8601String();
      InfoPage.iStartDB = 0;
      expect(await db.getCount(), equals(0));
      expect(await db.selectLogCount(), equals(0));
      expect(await db.getDuration(), isNull);
      expect(await db.getDBGraph(), isEmpty);
      expect(await db.getViewLog(), isEmpty);

      vent.autoPassDemoCalibration();
      vent.continueVenting();
      for (int i = 0; i < 6; i++) {
        vent.startVenting(vent.getIndex());
        await Future<void>.delayed(Duration.zero);
      }
      await db.insertLogData(LogData(log: 'Ventilation :  Start'));
      vent.pauseVenting();
      await Future<void>.delayed(Duration.zero);

      InfoPage.startDate = DateTime.now().add(const Duration(seconds: 5)).toIso8601String();
      final trends = await db.getDBGraph();
      expect(trends, isNotEmpty);

      LogPage.iStart = 0;
      LogPage.iLength = 50;
      final logs = await db.getViewLog();
      expect(logs.length, equals(1));
      expect(logs.first.remark, equals('Ventilation :  Start'));
      expect(await db.getDuration(), greaterThanOrEqualTo(0));
    });
  });
}
