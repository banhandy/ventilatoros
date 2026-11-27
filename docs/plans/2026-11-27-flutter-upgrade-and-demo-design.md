# Zenmed+ Ventilator (VentilatorOS) — Flutter 3 Upgrade & Demo Mode Design

**Date:** 2026-11-27  
**Repository:** `https://github.com/banhandy/ventilatoros.git`  
**Target Platforms:** Android (USB OTG Serial + Demo) & Web (Demo)

---

## 1. Overview

Zenmed+ Ventilator (`flutterappventilator`) was originally built on pre-null-safety Flutter/Dart (`>=2.1.0 <3.0.0`) with Gradle 5 / AGP 3.5 targeting Android tablets exclusively. This upgrade modernizes the project to **Flutter 3.x / Dart 3 sound null safety**, adds **Web support**, updates **Android platform scaffolding**, and introduces a **Dynamic Clinical Demo Mode** with pre-seeded historical Trend and Machine Log data plus interactive clinical alarm scenarios.

---

## 2. Architecture (Approach A — Protocol-Level Transport & Platform Store)

### 2.1 `VentilatorTransport` Abstraction
Instead of scattering `isDemo` or `kIsWeb` flags throughout `Ventilator` cycle logic, hardware I/O is abstracted behind `lib/services/ventilator_transport.dart`:

- `UsbSerialTransport` (`lib/services/usb_serial_transport.dart`, conditional export `_io.dart` / `_stub.dart`):
  - Isolates `usb_serial` and `dart:io` from Web compilation.
  - Checks `Platform.isAndroid` at runtime before invoking USB serial platform channels.
  - Preserves 115200 baud 8N1 CRLF `Transaction.stringTerminated` communication.
- `DemoVentilatorTransport` (`lib/services/demo_ventilator_transport.dart`):
  - Speaks the exact Zenmed+ serial wire protocol (`t.`, `a.`, `v.`, `l.`, `w`/`x`/`y`/`z`/`m` incoming; `1.`–`5.`, `A.`, `V.`, `L.`, `W.`, `X.`–`M.`, parameter setters outgoing).
  - Drives realistic respiratory waveforms (Paw, Flow, VT, XY loops, SPO₂, ETCO₂) responding dynamically to mode (`V-CMV`, `P-CMV`, `SIMV`, `P-SIMV`, `(S)V-CMV`, `PSV`, `CPAP`), patient option (`ADULT` / `PEDIATRIC`), and parameter settings (`VTidal`, `Pressure`, `Flow`, `PEEP`, `FiO2`, `RR`, `I/E Ratio`, `Over Pressure`).
  - Supports interactive `DemoScenario` states (`normal`, `highPressure`, `airwayLeak`, `lowFiO2`, `lowBattery`, `patientTrigger`) and one-tap `autoPassCalibration()`.

### 2.2 Platform-Aware Storage (`DbHelper`) & Pre-Seeded Demo Data
- `lib/component/database_helper.dart` uses `sqflite` + `path_provider` on Android live mode and an in-memory store on Web or Demo Mode (preventing Demo sessions on Android from overwriting real patient SQLite records).
- `lib/demo/demo_seed_data.dart` pre-populates ~12 minutes (360 samples) of realistic historical Trend waveform data, ~18 timestamped Machine Log audit events, and accumulated runtime (`1 d 15:40:50`).

### 2.3 Cross-Platform Audio & Wakelock
- `lib/services/sound_service.dart` consolidates `soundpool`, `assets_audio_player`, and `flutter_beep` into `audioplayers`, loading `media/beep-02.wav` and `media/beep-09.wav` with `AudioCache(prefix: '')` and safe error handling for Web autoplay policies and headless tests.
- `wakelock` is replaced with `wakelock_plus` (guarded on `!kIsWeb`).

---

## 3. Dependency Upgrade Plan

| Old Dependency | New / Upgraded Dependency | Reason |
|---|---|---|
| `flutter_bluetooth_serial` | *Removed* | Unused (commented out in `ventilator.dart`) |
| `wakelock: ^0.1.4+2` | `wakelock_plus` | Null safety, Android + Web support |
| `soundpool`, `assets_audio_player`, `flutter_beep` | `audioplayers` | Single maintained cross-platform audio package |
| `usb_serial: ^0.2.4` | `usb_serial: ^0.6.0` | Null safety, Android-only guarded |
| `sqflite: ^1.3.1`, `path_provider: any` | `sqflite`, `path_provider` | Null safety, Android-only guarded |
| `shared_preferences: ^0.5.7+2` | `shared_preferences` | Null safety, Android + Web support |
| `font_awesome_flutter: ^8.8.1` | `font_awesome_flutter` | Null safety & modern Flutter compatibility |
| `uuid: ^2.2.0`, `cupertino_icons: ^0.1.2` | `uuid`, `cupertino_icons`, `intl` | Null safety & explicit `intl` dependency |

---

## 4. UI & Entry Flow
- **`PatientDetailsPage`**: Dual launch controls — **Launch Demo Mode** (Android & Web, with sensible defaults if fields are left blank) and **Connect To Machine** (Android USB Serial; displays informative dialog with 1-tap Demo fallback on Web).
- **`MonitorPage`**: Displays an amber **`DEMO MODE`** badge in the header when active, opening a **Demo Controls** dialog for switching `DemoScenario` states and triggering quick auto-pass calibration. `SystemChrome` orientation/immersive calls are moved out of `build()` into `initState()` and guarded behind `!kIsWeb`.
