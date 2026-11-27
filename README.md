# Zenmed+ Ventilator

A Flutter 3 / Dart 3 medical ventilator monitoring, control, and clinical simulation application for **Android tablets** and **Web browsers**. Zenmed+ provides real-time respiratory waveform visualization, patient parameter management, multi-mode ventilation control via USB serial on Android, and an interactive **Demo Mode** with provided clinical demo data.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Demo Mode & Provided Demo Data](#demo-mode--provided-demo-data)
- [Ventilation Modes](#ventilation-modes)
- [Screens](#screens)
- [Architecture](#architecture)
- [Hardware Communication](#hardware-communication)
- [Alarm System](#alarm-system)
- [Database & Logging](#database--logging)
- [Getting Started](#getting-started)
- [Dependencies](#dependencies)
- [Configuration](#configuration)

---

## Overview

Zenmed+ is a clinical ventilator companion app built for **Android** tablets connected to the **Zenmed 900 SE AHR Series** ventilator unit via USB OTG serial, as well as **Web** and standalone **Demo Mode** evaluation. It handles real-time sensor data acquisition, waveform & loop rendering, alarm management, and patient session logging.

---

## Features

- **Cross-platform support (Android & Web)** — Runs natively on Android tablets (USB OTG serial + SQLite) and in modern Web browsers (interactive clinical simulator + in-memory session storage).
- **Interactive Demo Mode** — Built-in protocol-level ventilator simulator with pre-seeded historical Trend and Machine Log data plus live clinical alarm scenarios.
- **Real-time waveform graphs** — Airway Pressure (`Paw`), Volume Tidal (`VT`), and `Flow` displayed as scrolling waveforms.
- **Loop graphs** — Volume–Flow, Pressure–Flow, and Pressure–Volume XY loop visualization.
- **Multi-mode ventilation** — Supports `V-CMV`, `SIMV`, `(S)V-CMV`, `PSV`, `P-CMV`, `P-SIMV`, `CPAP`, and `SPONTAN`.
- **Patient IBW calculation** — Ideal Body Weight computed from height and gender for tidal volume recommendations.
- **Alarm system** — Configurable high/low limits for FiO₂, MVe, Pressure, VT, Humidity, Temperature, plus O₂/Air/UV/AC/Battery flags.
- **SPO₂ & ETCO₂ monitoring** — Optional waveform display for pulse oximetry and capnography.
- **Trend viewer** — Historical waveform review with pan/zoom (`15s`–`1m`), backed by SQLite on Android or seeded in-memory history in Demo/Web.
- **Machine log** — Timestamped audit trail of parameter changes, alarms, calibration steps, and events with pagination.
- **Pre-use calibration checklist** — Step-by-step sensor validation (plus 1-click auto-pass in Demo Mode).
- **Inspiration Hold** — Manually hold inspiratory phase for clinical assessment.
- **Wakelock & Audio** — Screen stays awake on Android (`wakelock_plus`) with cross-platform audio alerts (`audioplayers`).

---

## Demo Mode & Provided Demo Data

Demo Mode is available on both **Android** and **Web** directly from the **Patient Details** launch screen via **Launch Demo Mode**:

1. **Dynamic Clinical Simulator (`DemoVentilatorTransport`)**:
   - Speaks the exact Zenmed+ serial wire protocol (`t.`, `a.`, `v.`, `l.`, `w`/`x`/`y`/`z`/`m` incoming; `1.`–`5.`, `A.`, `V.`, `L.`, `W.`, `X.`–`M.`, parameter commands outgoing).
   - Generates responsive `Paw`, `VT`, `Flow`, XY loops, `SPO₂`, and `ETCO₂` waveforms that adapt to the selected mode (`V-CMV`, `P-CMV`, `SIMV`, `P-SIMV`, `PSV`, `CPAP`), patient option (`ADULT` / `PEDIATRIC`), and live parameter settings.
2. **Pre-Seeded Demo Data (`DemoSeedData`)**:
   - Pre-populates **360 historical Trend waveform samples** (~12 minutes of realistic respiratory cycles) so the **Trend** viewer works immediately.
   - Pre-populates **16 timestamped Machine Log audit events** and **accumulated runtime (`1 d 15:40:50`)** without touching live Android patient SQLite records.
3. **Quick Auto-Pass Calibration & Live Alarm Scenarios**:
   - Use **Quick Auto-Pass All Checks (Demo)** on the Initial Calibration screen or test each check step-by-step.
   - Tap the **`DEMO MODE`** badge in the top bar at any time to switch between clinical scenarios:
     - *Normal Breathing*
     - *High Peak Pressure*
     - *Airway Leak / Low VT*
     - *Low FiO₂ / O₂ Drop*
     - *Low Battery / AC Loss*
     - *Patient Triggered Breath*

---

## Ventilation Modes

| Code | Full Name |
|------|-----------|
| `V-CMV` | Volume Controlled Mandatory Ventilation |
| `SIMV` | Synchronized Intermittent Mandatory Ventilation |
| `(S)V-CMV` | Sensing Volume Controlled Mandatory Ventilation |
| `PSV` | Pressure Support Ventilation |
| `P-CMV` | Pressure Controlled Mandatory Ventilation |
| `P-SIMV` | Pressure Controlled SIMV |
| `CPAP` | Continuous Positive Airway Pressure |

---

## Screens

1. **`PatientDetailsPage`** — Tabbed setup screen for patient demographics (name, height, birth date, gender), ventilator option (`ADULT` / `PEDIATRIC`), ventilation mode, and dual launch buttons (**Launch Demo Mode** and **Connect To Machine**).
2. **`VentSelectionPage`** — Backward-compatible route alias pointing to `PatientDetailsPage`.
3. **`MonitorPage`** — Full clinical monitoring interface (top status bar with `DEMO MODE` controls, scrolling waveforms / Trend / Log, lung animation / XY loops, side numeric readout panel, bottom parameter buttons, and alarm strip).

---

## Architecture

```
lib/
├── main.dart                          # App entry point, Material 3 dark theme & routing
├── ventilator.dart                    # Core clinical logic, cycle engine & protocol parser
├── constants.dart                     # App-wide constants & pagination state
├── dtmodel.dart                       # Data models (MinMaxData, GraphXYData)
├── demo/
│   └── demo_seed_data.dart            # Pre-seeded Trend samples, Machine Log & runtime
├── services/
│   ├── ventilator_transport.dart      # Abstract transport interface
│   ├── demo_ventilator_transport.dart # Dynamic clinical waveform & scenario simulator
│   ├── usb_serial_transport.dart      # Conditional export (Android IO / Web stub)
│   ├── usb_serial_transport_io.dart   # Android USB OTG 115200 8N1 serial transport
│   ├── usb_serial_transport_stub.dart # Web stub for hardware serial
│   └── sound_service.dart             # Cross-platform audio service (audioplayers)
├── screen/
│   ├── monitor.dart                   # Main monitoring & Demo controls screen
│   ├── patientdetails.dart            # Patient demographics, mode setup & launch screen
│   └── ventselection.dart             # Route alias for patient/mode selection
└── component/
    ├── database_helper.dart           # Platform-aware store (SQLite on Android, memory on Web/Demo)
    ├── database_backend*.dart         # Conditional SQLite vs Web stub backends
    ├── grafikwithpointer.dart         # Real-time scrolling waveform painter
    ├── graphdbwithpointer.dart        # Historical Trend waveform painter
    ├── simplegraph.dart               # XY loop painter
    └── ...                            # Cards, dialogs, alarm boxes, and log tiles
```

---

## Hardware Communication

Communication on Android is over **USB serial** at **115200 baud**, 8N1, using `usb_serial` with `Transaction.stringTerminated` (CRLF-delimited).

### Incoming data packets

| Prefix | Content |
|--------|---------|
| `t.` | Flow, pressure, trigger values, volume (12 fields) |
| `a.` | Battery, UV/O₂/Air flags, FiO₂, temperature, humidity |
| `v.` | SPO₂ value |
| `l.` | ETCO₂ value |
| `w` / `x` / `y` / `z` / `m` | Init, flow sensor, pressure sensor, air leak, and O₂ calibration OK |

---

## Alarm System

Alarms are evaluated every ~1 second during active ventilation with configurable **min/max** thresholds for FiO₂, MVe, Pressure, VT, Humidity, and Temperature, plus supply/power alerts (`O2`, `Air`, `UV`, `AC`, `BAT`). Double-tapping the alarm banner silences audio without clearing visual alerts.

---

## Database & Logging

- **Android Live Mode**: SQLite via `sqflite` (`infograph`, `tbllog`, `tblDuration`), retaining up to **1,296,000** waveform samples.
- **Web & Demo Mode**: Isolated in-memory store pre-seeded by `DemoSeedData`, preserving Trend navigation, paginated Machine Logs, and accumulated machine duration across platforms without requiring WASM SQLite workers or overwriting device records.

---

## Getting Started

### Prerequisites

- **Flutter SDK** ≥ 3.x (verified with Flutter 3.50.1 / Dart 3.14.0)
- **For Web**: Chrome or Edge browser
- **For Android hardware mode**: Android tablet (minSdk 21+) with USB OTG support and serial adapter

### Installation & Running

```bash
git clone https://github.com/banhandy/ventilatoros.git
cd ventilatoros
flutter pub get

# Run in Chrome (Web Demo Mode)
flutter run -d chrome

# Build production Web bundle
flutter build web --release

# Run tests & analyzer
flutter analyze --no-fatal-infos
flutter test

# Build / run on Android
flutter run
flutter build apk
```

---

## Dependencies

| Package | Purpose |
|---------|---------|
| `usb_serial` | Android USB OTG serial communication |
| `sqflite` & `path_provider` | On-device SQLite storage (Android live mode) |
| `shared_preferences` | Persist patient and ventilator configuration |
| `uuid` | Unique IDs for waveform records |
| `audioplayers` | Cross-platform cycle & alarm audio playback |
| `font_awesome_flutter` | Clinical & UI icon set |
| `wakelock_plus` | Keep screen awake during Android monitoring |
| `intl` | Number/date formatting |

---

## Configuration

Key constants are defined in `lib/constants.dart` (`kPrimaryColor`, `kAccentColor`, `kSecondaryColor`, `kDataWidth`, `kLineSegment`, `kVtIBW`, `kVentSeries`, `kSerialNumber`, `kMinHeight`, `kMaxHeight`).

---

## Disclaimer

This software is intended for educational, simulation, and trained clinical evaluation use. It must not be used as the sole means of patient monitoring. Always follow your institution's clinical protocols and verify all parameter settings before initiating ventilation.

---

## License

This project is proprietary. All rights reserved © Zenmed Medical.
