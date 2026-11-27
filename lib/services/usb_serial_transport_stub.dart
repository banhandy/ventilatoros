import 'dart:async';

import 'ventilator_transport.dart';

VentilatorTransport createUsbSerialTransport() => UsbSerialTransportStub();

/// Web stub for USB serial transport (hardware OTG is Android-only).
class UsbSerialTransportStub implements VentilatorTransport {
  final StreamController<String> _linesController =
      StreamController<String>.broadcast();

  @override
  Stream<String> get lines => _linesController.stream;

  @override
  bool get isConnected => false;

  @override
  bool get isDemo => false;

  @override
  Future<void> connect() async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> write(String command) async {}

  @override
  Future<void> dispose() async {
    if (!_linesController.isClosed) {
      await _linesController.close();
    }
  }
}
