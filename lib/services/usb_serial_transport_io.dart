import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:usb_serial/transaction.dart';
import 'package:usb_serial/usb_serial.dart';

import 'ventilator_transport.dart';

VentilatorTransport createUsbSerialTransport() => UsbSerialTransport();

/// Android USB OTG serial transport speaking 115200 8N1 CRLF.
class UsbSerialTransport implements VentilatorTransport {
  final StreamController<String> _linesController =
      StreamController<String>.broadcast();

  UsbPort? _port;
  StreamSubscription<String>? _lineSub;
  StreamSubscription<UsbEvent>? _usbEventSub;
  Transaction<String>? _transaction;
  bool _connected = false;

  @override
  Stream<String> get lines => _linesController.stream;

  @override
  bool get isConnected => _connected;

  @override
  bool get isDemo => false;

  @override
  Future<void> connect() async {
    if (!Platform.isAndroid) {
      _connected = false;
      return;
    }

    _usbEventSub ??= UsbSerial.usbEventStream?.listen((UsbEvent event) {
      _scanAndConnect();
    });

    await _scanAndConnect();
  }

  Future<void> _scanAndConnect() async {
    if (!Platform.isAndroid) return;
    try {
      final devices = await UsbSerial.listDevices();
      await _connectTo(devices.isEmpty ? null : devices.first);
    } catch (_) {
      _connected = false;
    }
  }

  Future<bool> _connectTo(UsbDevice? device) async {
    await _closePortOnly();

    if (device == null) {
      _connected = false;
      return true;
    }

    final port = await device.create();
    if (port == null || !await port.open()) {
      _connected = false;
      return false;
    }

    _port = port;
    await port.setDTR(true);
    await port.setRTS(true);
    await port.setPortParameters(
      115200,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    final inputStream = port.inputStream;
    if (inputStream == null) {
      await _closePortOnly();
      _connected = false;
      return false;
    }

    final transaction = Transaction.stringTerminated(
      inputStream,
      Uint8List.fromList([13, 10]),
    );
    _transaction = transaction;

    _lineSub = transaction.stream.listen((String line) {
      if (!_linesController.isClosed) {
        _linesController.add(line);
      }
    });

    _connected = true;
    return true;
  }

  Future<void> _closePortOnly() async {
    await _lineSub?.cancel();
    _lineSub = null;
    _transaction?.dispose();
    _transaction = null;
    await _port?.close();
    _port = null;
  }

  @override
  Future<void> write(String command) async {
    final port = _port;
    if (!_connected || port == null) return;
    await port.write(Uint8List.fromList(command.codeUnits));
  }

  @override
  Future<void> disconnect() async {
    await _closePortOnly();
    _connected = false;
  }

  @override
  Future<void> dispose() async {
    await _usbEventSub?.cancel();
    _usbEventSub = null;
    await disconnect();
    if (!_linesController.isClosed) {
      await _linesController.close();
    }
  }
}
