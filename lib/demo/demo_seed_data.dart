import 'dart:math' as math;

import 'package:flutterappventilator/component/info.dart';

/// Deterministic clinical seed dataset for Demo Mode (Trend graphs, Machine Log,
/// and accumulated machine usage duration).
class DemoSeedData {
  /// Default accumulated runtime (~1 day, 15 hours, 40 min, 50 sec).
  static const int defaultMachineDurationSeconds = 142850;

  /// Generates [count] realistic historical respiratory waveform samples ending
  /// shortly before [now].
  static List<InfoGrafik> generateTrendSamples({
    DateTime? now,
    int count = 360,
  }) {
    final reference = now ?? DateTime.now();
    final samples = <InfoGrafik>[];
    const cycleTicks = 20; // 4.0s breath cycle at 200ms sample spacing

    for (int i = 0; i < count; i++) {
      final tickInCycle = i % cycleTicks;
      final isInsp = tickInCycle < 7;
      double paw;
      double vt;
      double flow;

      if (isInsp) {
        final progress = (tickInCycle + 1) / 7.0;
        paw = 5.0 + 19.0 * progress;
        vt = 460.0 * progress;
        flow = 22.0 * (1.0 - 0.15 * progress);
      } else {
        final expFrac = (tickInCycle - 7) / 13.0;
        paw = 5.0 + 19.0 * math.exp(-3.4 * expFrac);
        vt = 460.0 * math.exp(-3.2 * expFrac);
        flow = -24.0 * math.exp(-3.0 * expFrac);
      }

      // Subtle physiological breath-to-breath variation
      final wave = math.sin(i * 0.15) * 0.6;
      paw = (paw + wave * 0.4).clamp(0.0, 80.0);
      vt = (vt + wave * 8.0).clamp(0.0, 900.0);
      flow = flow + wave * 0.5;

      final ts = reference.subtract(Duration(milliseconds: (count - i) * 2000));
      samples.add(
        InfoGrafik(
          'Demo Session',
          double.parse(paw.toStringAsFixed(1)),
          double.parse(vt.toStringAsFixed(1)),
          double.parse(flow.toStringAsFixed(1)),
          'demo-seed-${i.toString().padLeft(4, '0')}',
          ts,
        ),
      );
    }

    return samples;
  }

  /// Generates realistic historical machine audit log entries for Demo Mode.
  static List<InfoLog> generateMachineLogs({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final entries = <(Duration offset, String remark)>[
      (const Duration(minutes: 45), 'System Power On — Zenmed+ V-900-SE AHR'),
      (const Duration(minutes: 44), 'Pre Use Check :  Air Leakage Passed'),
      (const Duration(minutes: 43), 'Pre Use Check :  Sensor (Flow) Passed'),
      (const Duration(minutes: 42), 'Pre Use Check :  Sensor (Pressure) Passed'),
      (const Duration(minutes: 41), 'Pre Use Check :  Sensor (O2) Passed'),
      (const Duration(minutes: 40), 'Pre Use Check :  Machine Initialized'),
      (
        const Duration(minutes: 39),
        'Ventilator Setup : Demo Patient, Option : ADULT, Mode : V-CMV',
      ),
      (const Duration(minutes: 38), 'Ventilation :  Start'),
      (const Duration(minutes: 32), 'Set :  PEEP to 5 cmH2O'),
      (const Duration(minutes: 28), 'Set :  FiO2 to 40 %'),
      (const Duration(minutes: 22), 'Set :  VOLUME TIDAL to 450 ml'),
      (const Duration(minutes: 18), 'Set :  RESPIRATION RATE to 15 bpm'),
      (
        const Duration(minutes: 14),
        'Alarm :   |PRESSURE HIGH|  (Transient suctioning spike)',
      ),
      (const Duration(minutes: 13), 'Alarm Cleared : Pressure normalized'),
      (const Duration(minutes: 8), 'Set :  I/E RATIO to 1 : 2.0'),
      (const Duration(minutes: 4), 'Inspiration Hold maneuver completed (2.0s)'),
    ];

    return entries
        .map((e) => InfoLog(reference.subtract(e.$1), e.$2))
        .toList();
  }
}
