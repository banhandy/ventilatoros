# Zenmed+ Ventilator

A Flutter 3 / Dart 3 medical ventilator monitoring, control, and clinical simulation application for **Android tablets** and **Web browsers**. Zenmed+ provides real-time respiratory waveform visualization, patient parameter management, multi-mode ventilation control via USB serial on Android, and an interactive **Demo Mode** clinical simulator.

---

## Table of Contents

- [Overview](#overview)
- [Demo Walkthrough & Screenshots](#demo-walkthrough--screenshots)
- [Features](#features)
- [Demo Mode & Live Simulation](#demo-mode--live-simulation)
- [Ventilation Modes](#ventilation-modes)
- [Screens](#screens)
- [Architecture](#architecture)
- [Hardware Communication](#hardware-communication)
- [Alarm System](#alarm-system)
- [Database & Logging](#database--logging)
- [Getting Started](#getting-started)
- [Live Web Deployment (GitHub Pages & Vercel)](#live-web-deployment-github-pages--vercel)
- [Dependencies](#dependencies)
- [Configuration](#configuration)

---

## Overview

Zenmed+ is a clinical ventilator companion app built for **Android** tablets connected to the **Zenmed 900 SE AHR Series** ventilator unit via USB OTG serial, as well as **Web** and standalone **Demo Mode** evaluation. It handles real-time sensor data acquisition, waveform & loop rendering, alarm management, and patient session logging.

> **Project History:** Originally started in **2022** and developed using an early pre-null-safety version of Flutter (Dart 2.x), this codebase has now been migrated and updated to the **latest Flutter 3 / Dart 3** (verified with Flutter 3.50.1 / Dart 3.14.0) with null safety, Material 3 UI updates, cross-platform Android & Web targets, and an interactive Demo Mode simulator.

---

## Demo Walkthrough & Screenshots

### Full Animated Walkthrough

![Zenmed+ Ventilator Full Demo Walkthrough](docs/screenshots/demo-walkthrough.gif)

### 1. Patient Setup, Mode Selection & Calibration

| Patient Details & Launch Options | Ventilation Option & Mode Selection | Initial Pre-Use Calibration (Demo Auto-Pass) |
|:---:|:---:|:---:|
| ![Patient Details Setup](docs/screenshots/01-patient-setup.png) | ![Mode Selection Tab](docs/screenshots/02-mode-setup.png) | ![Initial Calibration](docs/screenshots/03-initial-calibration.png) |

### 2. Live Ventilation Waveforms, XY Loops, Capnography & No-Graph Indicators

| Live Paw / VT / Flow Waveforms | Volume vs Flow XY Loop | Dedicated ETCO₂ Capnography Graph | No-Graph Numeric Indicator Grid |
|:---:|:---:|:---:|:---:|
| ![Live Waveforms](docs/screenshots/04-monitor-live-waveforms.png) | ![XY Loop View](docs/screenshots/05-xy-loop-view.png) | ![ETCO2 Waveform](docs/screenshots/06-spo2-etco2-graph.png) | ![No-Graph Indicators](docs/screenshots/07-no-graph-indicators.png) |

### 3. Historical Trend Graph & Machine Log Table

| Live-Recorded Historical Trend Viewer | Paginated Machine Log & Usage Time |
|:---:|:---:|
| ![Trend Graph](docs/screenshots/08-trend-graph.png) | ![Machine Log Table](docs/screenshots/09-machine-log-table.png) |

### 4. Clinical Controls, Modals & Live Alarm Simulation

| Change Ventilation Mode | Alarm Limit Range Picker | Patient Info & IBW Calculation |
|:---:|:---:|:---:|
| ![Change Ventilation Mode](docs/screenshots/10-change-ventilation-mode.png) | ![Alarm Limit Range Picker](docs/screenshots/11-alarm-limit-picker.png) | ![Patient Info Dialog](docs/screenshots/12-patient-info-dialog.png) |

| Demo Simulator Scenario Selector | High Peak Pressure Live Alarm |
|:---:|:---:|
| ![Demo Simulator Controls](docs/screenshots/13-demo-simulator-controls.png) | ![High Peak Pressure Alarm](docs/screenshots/14-high-pressure-alarm.png) |

---

## Features

- **Cross-platform support (Android & Web)** — Runs natively on Android tablets (USB OTG serial + SQLite) and in modern Web browsers (interactive clinical simulator + live session storage).
- **Interactive Demo Mode** — Built-in protocol-level ventilator simulator with live-recorded Trend and Machine Log history plus switchable clinical alarm scenarios.
- **Real-time waveform graphs** — Airway Pressure (`Paw`), Volume Tidal (`VT`), and `Flow` displayed as scrolling waveforms.
- **Loop graphs** — Volume–Flow, Pressure–Flow, and Pressure–Volume XY loop visualization.
- **Multi-mode ventilation** — Supports `V-CMV`, `SIMV`, `(S)V-CMV`, `PSV`, `P-CMV`, `P-SIMV`, `CPAP`, and `SPONTAN`.
- **Patient IBW calculation** — Ideal Body Weight computed from height and gender for tidal volume recommendations.
- **Alarm system** — Configurable high/low limits for FiO₂, MVe, Pressure, VT, Humidity, Temperature, plus O₂/Air/UV/AC/Battery flags.
- **SPO₂ & ETCO₂ monitoring** — Optional waveform display for pulse oximetry and capnography.
- **Trend viewer** — Historical waveform review with pan/zoom (`15s`–`1m`), recorded live from incoming packets (SQLite on Android, session memory in Demo/Web).
- **Machine log** — Timestamped audit trail recording patient setup, button/parameter/mode changes, alarms, and calibration steps from system start, with pagination.
- **Pre-use calibration checklist** — Step-by-step sensor validation (plus 1-click auto-pass in Demo Mode).
- **Inspiration Hold** — Manually hold inspiratory phase for clinical assessment.
- **Wakelock & Audio** — Screen stays awake on Android (`wakelock_plus`) with cross-platform audio alerts (`audioplayers`).

---

## Demo Mode & Live Simulation

Demo Mode is available on both **Android** and **Web** directly from the **Patient Details** launch screen via **Launch Demo Mode**:

1. **Dynamic Clinical Simulator (`DemoVentilatorTransport`)**:
   - Speaks the exact Zenmed+ serial wire protocol (`t.`, `a.`, `v.`, `l.`, `w`/`x`/`y`/`z`/`m` incoming; `1.`–`5.`, `A.`, `V.`, `L.`, `W.`, `X.`–`M.`, parameter commands outgoing).
   - Generates responsive `Paw`, `VT`, `Flow`, XY loops, `SPO₂`, and `ETCO₂` waveforms that adapt to the selected mode (`V-CMV`, `P-CMV`, `SIMV`, `P-SIMV`, `PSV`, `CPAP`), patient option (`ADULT` / `PEDIATRIC`), and live parameter settings.
2. **Live Session Logging & Trend Recording (`DbHelper`)**:
   - Starts completely clean on every session with **no preloaded data**—every Trend point, Machine Log entry, and Usage Time counter is recorded live from the moment the monitor starts (patient setup, calibration actions, button presses, parameter/mode changes, alarms, and incoming sensor data), without touching live Android patient SQLite records.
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

- **Live Session Recording (No Preloaded Data)**: Starting cleanly from system startup, the database and session store record only live activity as it happens—entered patient details (`Patient Details` & initial mode/option setup), calibration actions & pass results, ventilation start/pause, button presses (`Mode`, `Option`, `INSP HOLD`, `Switch Trigger`, `Reverse I/E`, alarm audio mute/unmute, `Stop Monitoring`), parameter & alarm-limit edits, active alarms, accumulated usage time, and received incoming sensor waveform packets (`Paw`, `VT`, `Flow`).
- **Android Live Mode**: Persisted on-device in SQLite via `sqflite` (`infograph`, `tbllog`, `tblDuration`), retaining up to **1,296,000** waveform samples.
- **Web & Demo Mode**: Isolated in-memory store starting empty on each fresh session without requiring WASM SQLite workers or touching device SQLite records.
- **Data Notice**: All logs, trend curves, and runtime counters shown in screenshots, walkthrough captures, or simulator sessions are **testing/simulated data** generated for demonstration and verification—**not original clinical or real patient data**.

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

## Live Web Deployment (GitHub Pages & Vercel)

The interactive Flutter Web Demo runs completely client-side in Chrome, Edge, or Safari with zero backend required. Both **GitHub Pages** and **Vercel** deployment configurations are included in this repository:

### Option 1 — GitHub Pages (Built into GitHub — Recommended)

1. Push to `main`. The included workflow [`.github/workflows/deploy-web.yml`](.github/workflows/deploy-web.yml) automatically installs Flutter stable, runs tests, builds the release web bundle with `--base-href "/ventilatoros/"`, and uploads it to GitHub Pages.
2. In your GitHub repository, open **Settings → Pages → Build and deployment → Source** and select **GitHub Actions**.
3. Once the workflow finishes, your live Demo is accessible at:
   `https://banhandy.github.io/ventilatoros/`

### Option 2 — Vercel

1. Import `banhandy/ventilatoros` in the **Vercel Dashboard** and deploy. The repository includes [`vercel.json`](vercel.json) and [`scripts/vercel-build.sh`](scripts/vercel-build.sh), which automatically install the Flutter SDK during the Vercel build and publish `build/web` at the root URL (`/`).
2. Alternatively, build locally with `flutter build web --release` and publish the compiled output directly via Vercel CLI:
   ```bash
   npx vercel --prod build/web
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
