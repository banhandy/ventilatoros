import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutterappventilator/services/demo_ventilator_transport.dart';

void main() {
  group('DemoVentilatorTransport', () {
    late DemoVentilatorTransport transport;
    late List<String> received;
    late StreamSubscription<String> sub;

    setUp(() async {
      transport = DemoVentilatorTransport(calibrationDelay: Duration.zero);
      received = <String>[];
      sub = transport.lines.listen(received.add);
      await transport.connect();
    });

    tearDown(() async {
      await sub.cancel();
      await transport.dispose();
    });

    test('connects as demo and responds to calibration handshakes', () async {
      expect(transport.isDemo, isTrue);
      expect(transport.isConnected, isTrue);

      await transport.write('Z.\n');
      await transport.write('X.\n');
      await transport.write('Y.\n');
      await transport.write('M.\n');
      await transport.write('W.\n');
      await Future<void>.delayed(Duration.zero);

      expect(received, containsAllInOrder(<String>['z', 'x', 'y', 'm', 'w']));
    });

    test('autoPassCalibration emits all five calibration confirmations', () async {
      transport.autoPassCalibration();
      await Future<void>.delayed(Duration.zero);

      expect(received, equals(<String>['z', 'x', 'y', 'm', 'w']));
    });

    test('emits parseable t., a., v., l. packets in V-CMV inspiration/expiration', () async {
      await transport.write('v.500\n');
      await transport.write('pe.5\n');
      await transport.write('fi.45\n');
      await transport.write('mode.1\n');

      // Inspiration ticks
      await transport.write('1.\n');
      for (int i = 0; i < 4; i++) {
        await transport.write('3.\n');
      }
      // Expiration ticks
      await transport.write('2.\n');
      await transport.write('3.\n');
      await transport.write('A.\n');
      await transport.write('V.\n');
      await transport.write('L.\n');
      await Future<void>.delayed(Duration.zero);

      final tPackets = received.where((l) => l.startsWith('t.')).toList();
      expect(tPackets.length, equals(5));
      for (final pkt in tPackets) {
        final parts = pkt.split('.');
        expect(parts.length, equals(12));
        for (int i = 1; i < parts.length; i++) {
          expect(int.tryParse(parts[i]), isNotNull);
        }
      }

      final aPkt = received.firstWhere((l) => l.startsWith('a.')).split('.');
      expect(aPkt.length, equals(8));
      expect(int.parse(aPkt[1]), equals(5)); // AC connected

      final vPkt = received.firstWhere((l) => l.startsWith('v.')).split('.');
      expect(int.parse(vPkt[1]), greaterThanOrEqualTo(95));

      final lPkt = received.firstWhere((l) => l.startsWith('l.')).split('.');
      expect(int.parse(lPkt[1]), inInclusiveRange(25, 50));
    });

    test('supports highPressure, lowFiO2, lowBattery, and airwayLeak scenarios', () async {
      // High Pressure
      transport.setScenario(DemoScenario.highPressure);
      await transport.write('1.\n');
      await transport.write('3.\n');
      await Future<void>.delayed(Duration.zero);
      final highPPkt = received.last.split('.');
      expect(int.parse(highPPkt[5]), greaterThan(80));

      // Low FiO2
      received.clear();
      transport.setScenario(DemoScenario.lowFiO2);
      await transport.write('A.\n');
      await Future<void>.delayed(Duration.zero);
      final lowFio2Pkt = received.last.split('.');
      expect(int.parse(lowFio2Pkt[3]), equals(1)); // o2Flag == 1
      expect(int.parse(lowFio2Pkt[5]), lessThan(30));

      // Low Battery
      received.clear();
      transport.setScenario(DemoScenario.lowBattery);
      await transport.write('A.\n');
      await Future<void>.delayed(Duration.zero);
      final lowBatPkt = received.last.split('.');
      expect(int.parse(lowBatPkt[1]), equals(1)); // batteryStatus == 1

      // Airway Leak
      received.clear();
      transport.setScenario(DemoScenario.airwayLeak);
      await transport.write('1.\n');
      await transport.write('3.\n');
      await Future<void>.delayed(Duration.zero);
      final leakPkt = received.last.split('.');
      expect(int.parse(leakPkt[11]), lessThan(50));
    });
  });
}
